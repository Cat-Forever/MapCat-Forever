-- A single three-column shell. Blizzard owns the world map and its focus
-- boundary. MapCat owns everything inside the two journal panes.
local _, M = ...
local T = M.T
local min,max,abs = math.min,math.max,math.abs
local ui, layout, state
local UP,DOWN = GAMEPAD_DPAD_TOP or 'PADDUP', GAMEPAD_DPAD_BOTTOM or 'PADDDOWN'
local LEFT,RIGHT = GAMEPAD_DPAD_LEFT or 'PADDLEFT', GAMEPAD_DPAD_RIGHT or 'PADDRIGHT'
local OK,BACK = GAMEPAD_FACE_BOTTOM or 'PAD1', GAMEPAD_FACE_RIGHT or 'PAD2'
local FOCUS,MENU = GAMEPAD_FACE_LEFT or 'PAD3', GAMEPAD_FACE_TOP or 'PAD4'
local SEARCH = GAMEPAD_MENU_LEFT or 'PADBACK'

local function menuOpen()
    local manager = Menu and Menu.GetManager and Menu.GetManager()
    return manager and manager.IsAnyMenuOpen and manager:IsAnyMenuOpen()
end
-- Losing journal focus to a popup is not a switch to the map.
local function focusOwner()
    if not state or not ui.root:IsVisible() or menuOpen() then return end
    local map,nav = M.map,SmartNavigation
    local active = nav and nav.GetActiveFrame and nav:GetActiveFrame()
    if active and active~=map then return end
    local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
    if focus and focus~=ui.search or GamepadRadial and GamepadRadial:IsShown()
        or GameMenuFrame and GameMenuFrame:IsShown() or StaticPopup1 and StaticPopup1:IsVisible() then return end
    if map:IsQuestFocused() or map:IsQuestDetailsFocused() then return 'journal' end
    if M.HasCanvasFocus() then return 'map' end
end
local function focused() return focusOwner()=='journal' end
function M.IsJournalRow(b)
    return state and b and not (b.IsForbidden and b:IsForbidden()) and b.pos and ui.buttons[b.pos]==b
end

local function selectRow(s,pos,deliberate)
    local r = s.rows[pos]
    local key = r and r.key
    s.pos = pos
    if s.key~=key then
        M.HoldPreview()
        s.key,s.inspect,s.reward,s.moved = key,false,0,deliberate
        ui.offset = 0
        s.load = true
    end
    s.paint = true
end
local function rebuild(s,now)
    local query = ui.search:GetText() or ''
    local previous = s.rows[s.pos]
    s.rows,s.count = M.JournalRows(query,M.foldedZones,s.revealed)
    local pos,first,parent
    for i,r in ipairs(s.rows) do
        if r.id and not first then first=i end
        if r.key==s.key then pos=i end
        -- When a search or tracker reveal ends, return to the folded header.
        if r.closed and previous and previous.key==s.key and r.key==previous.headerKey then parent=i end
    end
    M.rowCount = #s.rows
    selectRow(s,pos or parent or (query~='' and first) or (s.key and max(1,min(s.pos,#s.rows))) or first or 1,false)
    s.load, M.dirty, s.nextRead = true,false,now+2
end
local function loadPage(s,now)
    local r = s.rows[s.pos]
    s.page = r and r.id and M.JournalPage(r.id) or nil
    s.reward = min(s.reward,s.page and #s.page.items or 0)
    s.load,s.paint = false,true
    if r and r.id and (not s.page or s.page.pending) then s.nextRead=now+.5 end
end
local function switchSound()
    if not M.Locked() and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_TAB then
        PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
    end
end
local function inspect(s,on,manual)
    if manual and s.inspect~=on and s.owner=='journal' then switchSound() end
    s.inspect,s.reward,s.paint = on,0,true
    s.held,s.neutral=nil,true
    ui:HideItem()
end
local function closeOptions(s)
    s.options,s.held,s.neutral,s.paint=nil,nil,true,true
    ui:Options(s)
end
local function options(s,detail)
    local row=s.rows[s.pos]
    if not row or (detail and not row.id) or M.Locked() then return end
    local actions=M.JournalActions(row,detail)
    if #actions==0 then return end
    M.HoldPreview(); ui:HideItem()
    s.options={key=row.key,id=row.id,actions=actions,pos=1,detail=detail}
    s.held,s.neutral,s.paint=nil,true,true
end
function M.ChooseJournalAction(i)
    local s=state
    local menu=s and s.options
    if not menu then return end
    closeOptions(s)
    local action=menu.actions[i]
    if not (action and menu.key==s.key and focused()) or M.Locked() then return end
    if menu.id then
        local index=C_QuestLog.GetLogIndexForQuestID(menu.id)
        local info=M.idOK(index) and C_QuestLog.GetInfo(index)
        if not info or not M.idOK(info.questID) or info.questID~=menu.id then M.dirty=true; return end
    end
    local ok,result=pcall(action.run)
    if not ok then
        M.lastError='Journal action: '..tostring(result)
        result=T('操作未完成，请用 /mapcat status 查看原因。','Action failed. See /mapcat status.')
    end
    if type(result)=='string' then print('|cffffcd73MapCat|r  '..result) end
    M.dirty=true
end
function M.JournalMove(delta)
    local s = state
    if not s or not focused() or ui.search:HasFocus() then return end
    if s.options then
        local menu=s.options
        menu.pos=max(1,min(#menu.actions,menu.pos+delta))
        ui:Options(s)
    elseif s.inspect then
        local n = s.page and #s.page.items or 0
        if n>0 then
            s.reward = s.reward==0 and (delta<0 and n or 1) or max(1,min(n,s.reward+delta))
            ui:Rewards(s)
        end
    elseif s.rows[s.pos+delta] then selectRow(s,s.pos+delta,true) end
end
-- Dragging the native list scrollbar keeps the selected row in the viewport.
function M.JournalScrollList(top,visible)
    local s = state
    if not s or s.inspect or s.options or ui.search:HasFocus() or not focused() then return end
    s.top = top
    selectRow(s,max(top,min(s.pos,top+visible-1)),true)
end
local function activate(s)
    local r = s.rows[s.pos]
    if not r then return end
    if r.header then
        if ui.search:GetText()~='' then ui.search:SetText('') end
        if s.revealed==r.key then s.revealed=nil end
        M.foldedZones[r.key] = not r.closed or nil
        M.dirty=true
    elseif r.id then inspect(s,true,true) end
end
function M.JournalClick(i,button)
    local s = state
    if not s or not s.rows[i] or not focused() then return end
    if s.options then closeOptions(s); return end
    selectRow(s,i,true)
    if button=='RightButton' then options(s,false) else activate(s) end
end
function M.JournalItemClick(i)
    local s = state
    if s and s.options then closeOptions(s); return end
    if s and s.page and s.page.items[i] and focused() then
        if not s.inspect then inspect(s,true,true) end
        s.reward,s.paint=i,true
    end
end

local function press(s,key)
    local r = s.rows[s.pos]
    if s.options and key~=UP and key~=DOWN then
        if key==OK then M.ChooseJournalAction(s.options.pos)
        elseif key==BACK or key==MENU or key==LEFT then closeOptions(s) end
    elseif key==SEARCH then
        if ui.search:HasFocus() then ui.search:ClearFocus() else inspect(s,false); ui.search:SetFocus() end
    elseif ui.search:HasFocus() then
        if key==BACK then ui.search:SetText(''); ui.search:ClearFocus() end
    elseif key==UP or key==DOWN then
        M.JournalMove(key==UP and -1 or 1)
        s.held,s.repeatAt=key,GetTime()+.36
    elseif key==MENU then options(s,s.inspect)
    elseif key==FOCUS then
        if r and r.id and C_SuperTrack and not M.Locked() then
            if C_SuperTrack.GetSuperTrackedQuestID()==r.id then C_SuperTrack.ClearAllSuperTracked()
            else C_SuperTrack.SetSuperTrackedQuestID(r.id) end
            M.dirty=true
        end
    elseif s.inspect then
        if key==LEFT or key==BACK then inspect(s,false,true)
        elseif key==RIGHT and s.page and s.page.id==s.key then M.TryJournalItem(s.page,s.page.items[s.reward]) end
    elseif key==OK or (key==RIGHT and r and r.id) then activate(s)
    elseif key==BACK and ui.search:GetText()~='' then ui.search:SetText('') end
end
local function handles(s,key)
    if not focused() then return false end
    if s.options and (key==LEFT or key==BACK) then return true end
    if ui.search:HasFocus() then return key==BACK or key==SEARCH end
    if key==BACK and s.external and M.map:IsQuestDetailsFocused() then return false end
    if key==LEFT or key==BACK then return s.inspect or (key==BACK and ui.search:GetText()~='') end
    -- Right opens quests but must not toggle a header or jump to a reward.
    return key==UP or key==DOWN or key==RIGHT or key==OK or key==MENU or key==FOCUS or key==SEARCH
end
local function rightStick(name)
    return name=='Right' or name=='Camera' or name=='RightStick' or name=='Look'
end
local function bindInput()
    local f = CreateFrame('Frame',nil,ui.root)
    f:Hide(); f:SetSize(1,1); f:SetPoint('TOPLEFT'); f:SetFrameStrata('DIALOG')
    f:EnableGamePadButton(true); f:EnableGamePadStick(true)
    -- A Right press that started on the map also belongs to it on release.
    f:SetScript('OnGamePadButtonDown',function(self,key)
        local s = state
        if not s or M.Locked() then return end
        local consume = s.down[key] or handles(s,key)
        self:SetPropagateKeyboardInput(not consume)
        if not consume or s.down[key] then return end
        s.down[key]=true
        local ok,err = pcall(press,s,key)
        if not ok then M.lastError='Journal: '..tostring(err) end
    end)
    f:SetScript('OnGamePadButtonUp',function(self,key)
        local s = state
        if not s or M.Locked() then return end
        self:SetPropagateKeyboardInput(not s.down[key])
        s.down[key] = nil
        if s.held==key then s.held=nil end
    end)
    f:SetScript('OnGamePadStick',function(self,name,_,y)
        local s = state
        if not s or M.Locked() then return end
        local consume = rightStick(name) and focused() and not ui.search:HasFocus()
        self:SetPropagateKeyboardInput(not consume)
        if consume then s.axis=y end
    end)
    ui.input=f
end
function M.SuspendJournalInput()
    if ui then ui:Focus() end
    if ui and ui.input then ui.input:Hide() end
    if state then
        if state.options then closeOptions(state) end
        wipe(state.down)
        state.held,state.axis,state.dir,state.neutral=nil,0,nil,true
        if state.inspect then inspect(state,false) end
    end
end
local function axis(s)
    local api = C_GamePad
    if not (api and api.GetDeviceMappedState and api.StickIndexToConfigName) then return s.axis end
    local ok, device = pcall(api.GetDeviceMappedState)
    if not ok or not device or not device.sticks then return s.axis end
    local y = s.axis
    for i,stick in ipairs(device.sticks) do
        local name = api.StickIndexToConfigName(i-1)
        if rightStick(name) and not (issecretvalue and issecretvalue(stick.y)) then
            y=stick.y
            if name=='Right' then break end
        end
    end
    return y
end
local function tickInput(s,now,dt)
    if s.owner~='journal' or ui.search:HasFocus() then s.dir,s.held=nil,nil; return end
    if M.Locked() then
        -- No binding, cursor or propagation writes in combat. Follow the
        -- game's own focus on our visible buttons instead.
        local b = SmartNavigation and SmartNavigation:GetCurrentButton()
        if M.IsJournalRow(b) and b:IsVisible() and s.rows[b.pos] and s.pos~=b.pos then selectRow(s,b.pos,true) end
        return
    end
    if s.held then
        if now>=s.repeatAt then M.JournalMove(s.held==UP and -1 or 1);s.repeatAt=now+.13 end
        return
    end
    local y = axis(s) or 0
    if abs(y)<=.24 then s.dir,s.neutral=nil,false;return end
    if s.neutral then return end
    if s.inspect and not s.options then ui:Scroll(-y*dt*325);return end
    if not M.db.stick and not s.options then return end
    local dir = y>0 and -1 or 1
    if dir~=s.dir then
        if abs(y)<.46 then return end
        s.dir,s.stepAt=dir,now+.36
    elseif now>=s.stepAt then s.stepAt=now+.145
    else return end
    M.JournalMove(dir)
end

local function focus(s,dt)
    local nav=SmartNavigation
    local owns=s.owner=='journal' and not M.Locked() and nav and nav.activeInfo and nav.activeInfo.frame==M.map
        and not nav.isCursorSuspended and nav.SetTargetButtonForFrame
    local reading=owns and s.inspect and not (s.options or ui.focusItem or ui.search:HasFocus())
    ui:Focus(s,dt,reading and nav.Pointer)
    if not owns then return end
    if s.newButtons and nav.RefreshButtonGroups then
        nav:RefreshButtonGroups(M.map)
        s.newButtons = nil
    end
    local target = s.options and ui.options.buttons[s.options.pos]
        or ui.search:HasFocus() and ui.search or ui.focusItem or ui.buttons[s.pos]
    if not target or not target:IsVisible() then target=ui.search end
    if nav:GetCurrentButton()~=target then
        nav:SetTargetButtonForFrame(M.map,target)
        if nav.activeInfo and nav.activeInfo.targetButton==target then nav:SetTargetButtonForFrame(M.map,nil) end
    end
end

-- Changing the spacer, rather than the map canvas, keeps the native soft
-- cursor, map labels, edge panning and the HUD on the same rectangle.
local function corner(frame)
    for i=1,frame:GetNumPoints() do
        local pt, target, edge, x, y = frame:GetPoint(i)
        if pt=='BOTTOMRIGHT' then return target,edge,x,y end
    end
end
local function near(a,b) return a and b and abs(a-b)<.6 end
local function refreshCursor(map)
    local cursor = _G.SoftCursor
    if not M.Locked() and map:IsVisible() and map:IsCanvasGamepadFocus() and M.CanArrange(cursor)
        and cursor:IsShown() and cursor.boundsFunc and cursor.RefreshBounds then
        pcall(cursor.RefreshBounds,cursor)
    end
end
local function restore()
    if ui then
        M.SuspendJournalInput(); ui:HideItem(); ui.root:Hide()
        if ui.search:HasFocus() then ui.search:ClearFocus() end
    end
    state, M.columnStatus, M.rowCount = nil,nil,0
    M.HoldPreview()
    local l = layout
    if not l then return end
    if l.hidden and M.CanArrange(l.host) then l.host:Show(); l.hidden=false end
    if not (M.CanArrange(l.map) and M.CanArrange(l.spacer)) or l.hidden then return end
    local target,edge,x = corner(l.spacer)
    if target==l.map and edge=='TOPRIGHT' and near(x,l.x-l.step) then
        l.spacer:SetPoint('BOTTOMRIGHT',l.map,'TOPRIGHT',l.x,l.y)
    end
    if near(l.map:GetWidth(),l.width) and not l.map:IsMaximized() then l.map:SetWidth(l.base) end
    layout=nil
    refreshCursor(l.map)
end
function M.ReleaseColumns()
    local ok,err=pcall(restore)
    if not ok then M.lastError='Journal: '..tostring(err) end
end
local function arrange(map,log,now)
    local spacer, host = map.TitleCanvasSpacerFrame, log.QuestsFrame
    local target,edge,x,y = corner(spacer)
    local step = map.questLogWidth
    if target~=map or edge~='TOPRIGHT' or not x or not y then return end
    if not layout then
        if not host:IsShown() then return end
        if not near(x,-3-step) or not near(map:GetWidth(),map.minimizedWidth+step) then return end
        if not (M.CanArrange(spacer) and M.CanArrange(host)) then return end
        layout={map=map,spacer=spacer,host=host,base=map:GetWidth(),step=step,x=x,y=y}
    end
    local l=layout
    if not (near(x,l.x) or near(x,l.x-l.step)) then return end
    local left,right = map:GetLeft(),map:GetRight()
    if not left or not right then return end
    local screen = UIParent:GetWidth()*UIParent:GetEffectiveScale()/map:GetEffectiveScale()
    local pt = map:GetPoint(1) or 'CENTER'
    local room = pt:find('LEFT') and screen-right or pt:find('RIGHT') and left or 2*min(left,screen-right)
    -- With the client's left anchor, trim the empty right edge on headers.
    -- Remove the same width from the window and the spacer reservation so
    -- neither the map viewport nor the list moves when crossing a header.
    local trim = state and state.header and pt:find('LEFT') and step or 0
    if not (M.CanArrange(map) and M.CanArrange(spacer)) then trim=l.trim or 0 end
    local width = max(l.base,min(l.base+step,math.floor(map:GetWidth()+room-16)))-trim
    local offset = l.x-step+trim
    if not near(offset,x) and not M.CanArrange(spacer) then return end
    local resized = false
    if not near(map:GetWidth(),width) and M.CanArrange(map) then
        l.width=width; map:SetWidth(width); resized=true
    end
    if not near(x,offset) then
        spacer:SetPoint('BOTTOMRIGHT',map,'TOPRIGHT',offset,y); resized=true
    end
    if resized then refreshCursor(map) end
    if not ui then ui=M.NewJournal(log,log:GetWidth(),step) end
    if trim~=l.trim then
        -- Keep the two child panes adjacent even if combat defers restoring
        -- the outer frame. The hidden detail pane never covers the list.
        ui.root:SetPoint('TOPRIGHT',log,'TOPRIGHT',trim,0)
        ui.root:SetPoint('BOTTOMRIGHT',log,'BOTTOMRIGHT',trim,0)
        l.trim=trim
    end
    if host:IsShown() then
        if not M.CanArrange(host) then return end
        host:Hide(); l.hidden=true
    end
    if not state then
        state={rows={},pos=1,top=1,reward=0,nextRead=0,down={},axis=0,last=now,neutral=true}
        ui.search:SetText(''); ui.offset=0; ui.root:Show()
        state.newButtons = true
    end
    l.check=now+.25
    M.columnStatus=('%.0f | %.0f | %.0f'):format(map.ScrollContainer:GetWidth(),step,state.header and 0 or log:GetWidth())
    return true
end

function M.UpdateColumns(now)
    local map,log=M.map,_G.QuestMapFrame
    if not (log and log==map.QuestLog and log.QuestsFrame and map.TitleCanvasSpacerFrame
            and not map:IsMaximized() and log:IsVisible()) then
        if layout then M.ReleaseColumns() end
        return
    end
    if not state or now>=layout.check or layout.host:IsShown() then
        if not arrange(map,log,now) then
            if layout then M.ReleaseColumns() end
            M.columnStatus=T('等待地图窗口可调整','Waiting for a resizable map window')
            return
        end
    end
    local s=state
    if M.Locked() then
        if ui.input and ui.input:IsShown() then M.SuspendJournalInput() end
    else
        if not ui.input then bindInput() end
        if not ui.input:IsShown() then ui.input:SetPropagateKeyboardInput(true); ui.input:Show() end
    end
    local owner=focusOwner()
    local active=owner=='journal'
    if owner~=s.owner then
        -- Observe Blizzard's actual handoff rather than consuming Left/Right.
        -- Initial open and returning from another window are silent.
        if owner and s.owner then switchSound() end
        s.owner,s.paint,s.neutral=owner,true,true
        if not active then s.held=nil; M.HoldPreview(); ui:HideItem() end
    end
    if s.options and (not active or ui.search:HasFocus()) then closeOptions(s) end
    local dt=min(.1,now-s.last);s.last=now
    if menuOpen() then ui:Focus(); return end -- menu callbacks refer to their precise owner
    if s.inspect and ui.search:HasFocus() then inspect(s,false) end
    -- A tracker can request a specific quest before our first frame. Consume
    -- its ID once; our own A/Right never calls QuestMapFrame_ShowQuestDetails.
    local d=log.DetailsFrame
    local external=d and d:IsShown() and M.idOK(d.questID) and d.questID or nil
    if external~=s.external then
        if s.options then closeOptions(s) end
        s.external=external
        s.revealed=external and next(M.foldedZones) and M.JournalHeaderKey(external)
        if external then
            ui.search:SetText(''); s.key=external; ui.offset=0
        end
        inspect(s,external~=nil); M.HoldPreview(); M.dirty=true
    end
    if not s.options and (M.dirty or now>=s.nextRead) then rebuild(s,now) end
    tickInput(s,now,dt)
    if s.load then loadPage(s,now) end
    if s.paint then
        local header = s.rows[s.pos] and s.rows[s.pos].header or false
        if header~=s.header then
            s.header=header
            if not M.Locked() then arrange(map,log,now) end
        end
        local before = #ui.buttons+#ui.items
        ui:List(s); ui:Details(s); ui:Options(s)
        if before~=#ui.buttons+#ui.items or s.options then s.newButtons=true end
    end
    focus(s,dt)
    s.paint,s.hints=false,false
    if active and not s.options then M.TickQuestPreview(s.page and s.page.id,s.moved,now) end
    s.moved=false
end

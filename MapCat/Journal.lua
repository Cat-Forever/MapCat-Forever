-- Both pages are drawn here, including the focused and unfocused states.
-- Use the client's quest book artwork and fonts, not its pooled quest widgets.
local _, M = ...
local T = M.T
local min, max = math.min, math.max
local GOLD, IVORY, INK, BROWN = {1,.82,.34}, {.98,.94,.82}, {.17,.105,.055}, {.39,.17,.05}
local ROW, ITEM, MAX_ITEMS = 29, 34, 4
local HEADER_PAD, SCROLL_GUTTER = 9, 22
local LIST_TOP, COMBAT_LIST_TOP = 69, 40
local HINT_HEIGHT, BAR_INSET, BAR_GAP = 24, 6, 5
local MIN_BAR_HEIGHT, MAX_BAR_HEIGHT = HINT_HEIGHT + 2*6, HINT_HEIGHT + 2*10
local DETAIL_BAR_HEIGHT = 52
local STORY_TOP, REWARD_TOP, REWARD_INSET = 43, 52, 16
local REWARD_HEADING_GAP = 6
local REWARD_TEXT = {.902,.788,.671}
local UI = {}
UI.__index = UI

local function texture(parent,layer,atlas)
    local t = parent:CreateTexture(nil,layer)
    if atlas then t:SetAtlas(atlas) end
    return t
end
local function fill(parent,layer,atlas)
    local t = texture(parent,layer,atlas)
    t:SetAllPoints()
    return t
end
local function label(parent,font,color,align)
    local s = parent:CreateFontString(nil,'OVERLAY',font or 'GameFontHighlight')
    s:SetTextColor(unpack(color or IVORY)); s:SetJustifyH(align or 'LEFT'); s:SetWordWrap(false)
    if color==INK or color==BROWN then s:SetShadowOffset(0,0) end
    return s
end

-- SmartNavigation hooks CreateFrame(parent) and refreshes the open panel's
-- button groups. Attach lazy controls after creation during combat, just as
-- the atlas does, including when using an external map provider.
local function newControl(kind,parent,template)
    if not M.Locked() then return CreateFrame(kind,nil,parent,template) end
    local control=CreateFrame(kind,nil,nil,template)
    control:SetParent(parent)
    return control
end

-- Native prompts subscribe to the active controller icon set. These are
-- display-only: do not add another binding group or navigation target.
local H = {
    select = {T('选择','Select'),GAMEPAD_DPAD_VERTICAL},
    focus = {T('聚焦','Focus'),GAMEPAD_FACE_LEFT},
    unfocus = {T('取消聚焦','Unfocus'),GAMEPAD_FACE_LEFT},
    options = {T('选项','Options'),GAMEPAD_FACE_TOP},
    confirm = {T('确定','Confirm'),GAMEPAD_FACE_BOTTOM},
    details = {T('查看详情','Details'),GAMEPAD_DPAD_RIGHT},
    openPage = {T('查看详情','Details'),GAMEPAD_FACE_BOTTOM},
    expand = {T('展开','Expand'),GAMEPAD_FACE_BOTTOM},
    collapse = {T('收起','Collapse'),GAMEPAD_FACE_BOTTOM},
    rewards = {T('奖励','Items'),GAMEPAD_DPAD_VERTICAL},
    try = {T('试穿','Try on'),GAMEPAD_DPAD_RIGHT},
    close = {T('关闭地图','Close map'),GAMEPAD_FACE_RIGHT},
    back = {T('返回','Back'),GAMEPAD_FACE_RIGHT},
}
local function prompts(panel,...)
    local holder, pool = panel.hint, panel.prompts
    for _,p in pairs(pool) do p:Hide() end
    local width = 0
    for i=1,select('#',...) do
        local spec = select(i,...)
        if spec then
            local p = pool[spec]
            if not p then
                p = newControl('Frame',holder,'InputPromptOneIconWithTextTemplate')
                p:SetPromptInputIconKey(1,spec[2])
                p:SetPromptFont('GameFontHighlight')
                p:SetPromptText(spec[1]); p:EnablePrompt()
                pool[spec] = p
            end
            if width>0 then width=width+12 end
            p:SetPoint('LEFT',holder,'LEFT',width,0); p:Show()
            width=width+p:GetWidth()
        end
    end
    holder:SetWidth(max(1,width))
    holder:SetScale(min(1,(panel:GetWidth()-26)/max(1,width)))
end

-- All three outlines share the window's top and bottom, including its title
-- bar. The details outline also spans the scrollbar up to the window edge.
local function focusBorder(panel,layout,rightEdge)
    local layer=CreateFrame('Frame',nil,panel)
    layer:SetPoint('TOP',M.map,'TOP')
    layer:SetPoint('BOTTOM',M.map,'BOTTOM')
    layer:SetPoint('LEFT',panel,'LEFT')
    layer:SetPoint('RIGHT',rightEdge or panel,'RIGHT')
    layer:SetFrameLevel(panel:GetFrameLevel()+7)
    -- FrameGlowTemplate reads its parent's layout on load. Fade the parent
    -- independently of the opacity set by the client's focus preference.
    layer.layoutType=layout or 'ButtonFrameTemplateNoPortrait'
    local glow=CreateFrame('Frame',nil,layer,'FrameGlowTemplate')
    local source=glow.GlowTexture
    source:SetAllPoints(glow)
    -- Reinforce the same native contour, including the map's book portrait.
    local light=texture(glow,'ARTWORK',source:GetAtlas())
    light:SetScale(source:GetScale()); light:SetAllPoints(glow)
    light:SetBlendMode('ADD'); light:SetAlpha(.85)
    table.insert(glow.glowTextures,light)
    -- The template listens for changes, but these panes load after login.
    local color=tonumber(C_CVar.GetCVar('GamepadFocusStateColor'))
    for _,t in ipairs(glow.glowTextures) do
        if color==2 then t:SetVertexColor(0,0,0)
        elseif color==3 then t:SetVertexColor(.3,.5,1)
        else t:SetVertexColor(1,.9,.4) end
    end
    glow:SetAlpha(tonumber(C_CVar.GetCVar('GamepadFocusStateOpacity')) or 1)
    layer.amount=0; layer:Hide()
    return layer
end
local function fadeBorder(layer,on,step)
    local alpha=on and min(1,layer.amount+step) or max(0,layer.amount-step)
    if alpha==layer.amount then return end
    layer.amount=alpha; layer:SetAlpha(alpha); layer:SetShown(alpha>0)
end

local function panel(parent,side,width,paper)
    local f = CreateFrame('Frame',nil,parent)
    local x=paper and -SCROLL_GUTTER or 0
    f:SetPoint('TOP'..side,parent,'TOP'..side,x,-1)
    f:SetPoint('BOTTOM'..side,parent,'BOTTOM'..side,x,1)
    f:SetWidth(width); f:EnableMouse(true); f:EnableMouseWheel(true)
    local bg = fill(f,'BACKGROUND')
    if paper then bg:SetColorTexture(.88,.76,.53,1) else bg:SetColorTexture(.07,.055,.035,1) end
    f.background=fill(f,'BORDER',paper and 'QuestDetailsBackgrounds' or 'QuestLog-main-background')
    if paper then
        f.material=texture(f,'ARTWORK')
        f.material:SetPoint('TOP',0,-40); f.material:Hide()
    end
    fill(f,'OVERLAY','questlog-frame')
    local trim = texture(f,'OVERLAY')
    trim:SetAtlas('questlog-frame-filigree',true); trim:SetPoint('TOP',0,1)
    f.prompts = {}
    f.hint = CreateFrame('Frame',nil,f)
    f.hint:SetHeight(HINT_HEIGHT)
    if paper then
        -- The native details page reserves its top frame for Back and
        -- actions, leaving the quest title inside the scrolling parchment.
        local top = texture(f,'ARTWORK','questlog-reward-top-frame')
        top:SetPoint('TOPLEFT'); top:SetPoint('TOPRIGHT'); top:SetHeight(DETAIL_BAR_HEIGHT)
        f.hint:SetPoint('TOP',0,-10)
    else
        local bar = texture(f,'ARTWORK','common-button-list-collapseExpand')
        bar:SetPoint('BOTTOMLEFT',BAR_INSET,BAR_INSET); bar:SetPoint('BOTTOMRIGHT',-BAR_INSET,BAR_INSET)
        bar:SetHeight(MIN_BAR_HEIGHT)
        f.hintBar=bar
        f.hint:SetPoint('CENTER',bar,'CENTER')
        f.title = label(f,'GameFontNormalLarge',GOLD,'CENTER')
        f.title:SetScale(.9); f.title:SetPoint('TOP',0,-17); f.title:SetWidth(width-30)
    end
    return f
end
local function clipped(parent,x,y,w)
    local f = CreateFrame('Frame',nil,parent)
    f:SetPoint('TOPLEFT',parent,'TOPLEFT',x,-y); f:SetWidth(w); f:SetClipsChildren(true)
    return f
end
local function rowButton(ui,i)
    local b = newControl('Button',ui.listClip)
    b:SetSize(ui.listClip:GetWidth(),ROW-1); b.pos=i
    b.header = fill(b,'BACKGROUND','common-button-list-collapseExpand')
    b.glow = fill(b,'ARTWORK','questlog-quest-glow-yellow')
    -- Match Blizzard's list expander and the normal/super-tracked quest POI.
    b.fold = texture(b,'OVERLAY'); b.fold:SetPoint('RIGHT',-HEADER_PAD,0)
    b.halo = texture(b,'BORDER','UI-QuestPoi-OuterGlow'); b.halo:SetSize(36,36); b.halo:SetBlendMode('ADD')
    b.poi = texture(b,'ARTWORK'); b.poi:SetPoint('LEFT',5,0); b.poi:SetSize(28,28)
    b.halo:SetPoint('CENTER',b.poi)
    b.symbol = texture(b,'OVERLAY'); b.symbol:SetPoint('CENTER',b.poi); b.symbol:SetSize(20,20)
    b.title = label(b)
    b.check = texture(b,'OVERLAY','questlog-icon-checkmark-yellow'); b.check:SetPoint('RIGHT',-6,0); b.check:SetSize(18,18)
    b:RegisterForClicks('LeftButtonUp','RightButtonUp')
    b:SetScript('OnClick',function(self,button) M.JournalClick(self.pos,button) end)
    ui.buttons[i] = b
    return b
end
-- Use private instances of the client's scroll bar and thumb hint. The global
-- GamepadScrollBarHint remains attached to Blizzard's own scroll frames.
local function scrollBar(parent,x,y,onScroll)
    local bar=CreateFrame('EventFrame',nil,parent,'MinimalScrollBar')
    bar:Hide(); bar:SetPoint('TOPRIGHT',parent,'TOPRIGHT',x,-y)
    local thumb=bar:GetThumb()
    local hint=CreateFrame('Frame',nil,thumb,'GamepadScrollBarHintTemplate')
    hint:SetPoint('CENTER'); hint:SetFrameLevel(thumb:GetFrameLevel()+2)
    local function refreshGlyph()
        local icons=InputIconTextureSetUtility
        if not (icons and icons.GetNormalActiveInputIconButtonTexture and InputDeviceIconVariant) then return end
        local ok,atlas=pcall(icons.GetNormalActiveInputIconButtonTexture,GAMEPAD_STICK_RIGHT_VERTICAL,InputDeviceIconVariant.NoShadow)
        if ok and atlas then hint.Texture:SetAtlas(atlas) end
    end
    refreshGlyph()
    if InputDeviceIconSetManager and InputDeviceIconSetManager.RegisterActiveInputDeviceIconSetUpdatedCallback then
        InputDeviceIconSetManager:RegisterActiveInputDeviceIconSetUpdatedCallback(refreshGlyph,hint)
    end
    local control={bar=bar,hint=hint}
    bar:RegisterCallback('OnScroll',function()
        if not control.sync and bar:IsVisible() then onScroll(bar:GetScrollPercentage()) end
    end,control)
    return control
end
local function scrollPosition(control,height,offset,visible,total,step)
    local bar,range=control.bar,total-visible
    if range<=0 or height<64 then control.hint:Hide();bar:Hide();return end
    control.sync=true
    if control.height~=height or control.visible~=visible or control.total~=total then
        bar:SetHeight(height)
        bar:SetVisibleExtentPercentage(visible/total)
        bar:SetPanExtentPercentage(min(1,step/range))
        control.height,control.visible,control.total=height,visible,total
    end
    bar:Show()
    local fraction=max(0,min(1,offset/range))
    if bar:GetScrollPercentage()~=fraction then bar:SetScrollPercentage(fraction,true) end
    control.sync=false
end

-- Same 30px icon, two-unit gap and QuestItemBorder as SmallItemButtonTemplate.
-- The XP and money plates are Frames: neither becomes a SmartNavigation stop.
local function rewardCell(parent,width,font,icon)
    local b=newControl(icon and 'Frame' or 'Button',parent)
    b:SetSize(width,30)
    b.icon=texture(b,'BACKGROUND'); b.icon:SetPoint('TOPLEFT'); b.icon:SetSize(30,30)
    if icon then b.icon:SetTexture(icon) end
    local plate=texture(b,'BACKGROUND')
    plate:SetAtlas('QuestItemBorder',true)
    plate:SetPoint('LEFT',b.icon,'RIGHT',2,0); plate:SetWidth(width-32)
    if plate.SetTextureSliceMargins then plate:SetTextureSliceMargins(12,8,12,8) end
    b.title=b:CreateFontString(nil,'OVERLAY',font)
    b.title:SetPoint('LEFT',plate,'LEFT',4,0); b.title:SetWidth(width-42)
    b.title:SetJustifyH('LEFT'); b.title:SetWordWrap(false)
    return b
end
local function itemButton(ui,i)
    local b=rewardCell(ui.rewards,ui.rewards:GetWidth()-2*REWARD_INSET,'GameFontHighlightSmall')
    b.pos=i
    b.glow=fill(b,'ARTWORK')
    b.glow:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]]); b.glow:SetBlendMode('ADD')
    b.tag=label(b,'GameFontWhiteTiny',IVORY,'RIGHT'); b.tag:SetPoint('RIGHT',-7,0)
    b.count=label(b,'NumberFontNormalSmall',IVORY,'RIGHT'); b.count:SetPoint('BOTTOMRIGHT',b.icon,'BOTTOMRIGHT',-1,1)
    b:SetScript('OnClick',function(self) M.JournalItemClick(self.itemIndex) end)
    b:SetScript('OnEnter',function(self) ui:ShowItem(self) end)
    b:SetScript('OnLeave',function(self) ui:HideItem(self) end)
    ui.items[i]=b
    return b
end
local function makeRewards(detail)
    local f=CreateFrame('Frame',nil,detail)
    f:SetWidth(detail:GetWidth()-1); f:SetPoint('BOTTOM',0,3)
    local top=texture(f,'BORDER'); top:SetAtlas('questlog-reward-header-top',true); top:SetPoint('TOPLEFT')
    local bottom=texture(f,'BORDER'); bottom:SetAtlas('questlog-reward-bottom',true); bottom:SetPoint('BOTTOMLEFT')
    local tile=texture(f,'BACKGROUND','questlog-reward-tile-vertical')
    tile:SetPoint('TOPLEFT',top,'BOTTOMLEFT'); tile:SetPoint('BOTTOMRIGHT',bottom,'BOTTOMRIGHT')
    f.title=label(f,'QuestFont_Huge',REWARD_TEXT,'CENTER'); f.title:SetPoint('TOP',0,-22)
    f.choice=label(f,'QuestMapRewardsFont',REWARD_TEXT); f.receive=label(f,'QuestMapRewardsFont',REWARD_TEXT)
    for _,heading in ipairs({f.choice,f.receive}) do
        heading:SetWidth(f:GetWidth()-2*REWARD_INSET); heading:SetWordWrap(true)
    end
    f.xp=rewardCell(f,134,'NumberFontNormal',[[Interface\Icons\XP_Icon]])
    f.money=rewardCell(f,134,'GameFontHighlight',[[Interface\Icons\inv_misc_coin_01]])
    return f
end

function M.NewJournal(log,width,step)
    local ui = setmetatable({buttons={},items={},target=false},UI)
    -- Build the subtree off the live map. Templates such as FrameGlow need
    -- their real immediate parent during OnLoad, even on a combat-first open.
    local root = CreateFrame('Frame',nil,UIParent)
    root:Hide(); root:SetWidth(step+width)
    ui.root,ui.listTop = root,LIST_TOP
    -- Cover the scroll gutter as well if lockdown keeps the stock log visible.
    ui.backing=fill(root,'BACKGROUND'); ui.backing:SetColorTexture(.07,.055,.035,1); ui.backing:Hide()
    local list=panel(root,'LEFT',step-3)
    local detail=panel(root,'RIGHT',width-SCROLL_GUTTER,true)
    ui.list,ui.detail = list,detail
    list.border=focusBorder(list)
    detail.border=focusBorder(detail,nil,M.map)
    -- The book sits on the outer frame. Stop at the moving map/list divider.
    ui.canvas=CreateFrame('Frame',nil,root)
    ui.canvas:SetPoint('TOPLEFT',M.map,'TOPLEFT')
    ui.canvas:SetPoint('BOTTOMLEFT',M.map,'BOTTOMLEFT')
    ui.canvas:SetPoint('RIGHT',M.map.ScrollContainer,'RIGHT')
    ui.canvas:EnableMouse(false)
    ui.canvas.border=focusBorder(ui.canvas,'PortraitFrameTemplateMinimizable')
    local search = CreateFrame('EditBox','MapCatQuestSearch',list,'SearchBoxTemplate')
    search:SetAutoFocus(false); search:SetSize(step-70,20); search:SetPoint('TOP',14,-41)
    local searchKey = CreateFrame('Frame',nil,list,'InputIconTextureFrameTemplate')
    searchKey:SetInputKey(GAMEPAD_MENU_LEFT); searchKey:SetSize(21,21)
    searchKey:SetPoint('RIGHT',search,'LEFT',-7,0)
    search:HookScript('OnTextChanged',function() M.dirty=true end)
    search:SetScript('OnEnterPressed',function(box) box:ClearFocus() end)
    search:SetScript('OnEscapePressed',function(box) box:SetText(''); box:ClearFocus() end)
    ui.search,ui.searchKey = search,searchKey
    ui.listClip = clipped(list,9,LIST_TOP,list:GetWidth()-34)
    ui.listBar=scrollBar(list,-9,LIST_TOP,function(fraction)
        local n=ui.listBar.visible
        M.JournalScrollList(1+math.floor((ui.listBar.total-n)*fraction+.5),n)
    end)
    list:SetScript('OnMouseWheel',function(_,delta) M.JournalMove(-delta) end)
    local textWidth=detail:GetWidth()-19
    ui.story=clipped(detail,10,STORY_TOP,textWidth)
    ui.body=CreateFrame('Frame',nil,ui.story); ui.body:SetWidth(textWidth)
    ui.storyBar=scrollBar(detail,15,STORY_TOP+8,function(fraction)
        ui:Scroll(fraction*(ui.body:GetHeight()-ui.story:GetHeight())-ui.offset)
    end)
    ui.sections={}
    for i=1,5 do
        local heading=i==1 or i==4
        local s=label(ui.body,heading and 'QuestTitleFont' or 'QuestFont',heading and BROWN or INK)
        s:SetWidth(textWidth); s:SetWordWrap(true); s:SetJustifyV('TOP')
        ui.sections[i]=s
    end
    ui.signature=label(ui.body,'QuestFont_Huge',INK);ui.signature:SetWidth(160);ui.signature:SetWordWrap(true)
    ui.seal=texture(ui.body,'ARTWORK')
    ui.rewards=makeRewards(detail)
    detail:SetScript('OnMouseWheel',function(_,delta) ui:Scroll(-delta*38) end)
    root:SetParent(log)
    -- SetParent can inherit HIGH from QuestMapFrame. Keep the entire pane,
    -- including its opaque backing, above the native scroll rows and search.
    root:SetFrameStrata('DIALOG')
    root:SetFixedFrameStrata(true)
    root:SetFrameLevel(max(16,log:GetFrameLevel()+1))
    return ui
end

function UI:ShowItem(b)
    if not (b and b.link and M.CanArrange(GameTooltip)) then return end
    if self.tip==b and self.link==b.link and GameTooltip:IsShown() and GameTooltip:GetOwner()==b then return end
    GameTooltip:SetOwner(b,'ANCHOR_LEFT')
    if pcall(GameTooltip.SetHyperlink,GameTooltip,b.link) then
        self.tip,self.link=b,b.link
    else GameTooltip:Hide() end
end
function UI:HideItem(owner)
    if not self.tip or owner and owner~=self.tip then return end
    if M.CanArrange(GameTooltip) and GameTooltip:GetOwner()==self.tip then GameTooltip:Hide() end
    self.tip, self.link = nil,nil
end
function UI:Scroll(by)
    self.offset = max(0,min((self.offset or 0)+by,self.body:GetHeight()-self.story:GetHeight()))
    self.body:SetPoint('TOPLEFT',self.story,'TOPLEFT',0,self.offset)
    scrollPosition(self.storyBar,self.story:GetHeight()-16,self.offset,self.story:GetHeight(),self.body:GetHeight(),38)
end
-- Use the map's native entrance icons at their own colors, regardless of
-- quest difficulty. Keep markup out of the searchable name and detail title.
local portals = {}
for _,atlas in ipairs({'dungeon','raid'}) do
    if CreateAtlasMarkup and C_Texture.GetAtlasInfo(atlas) then
        portals[atlas]=CreateAtlasMarkup(atlas,16,16,0,0,255,255,255)
    end
end
local function listTitle(row)
    local icon=portals[row.instance]
    if not row.level then return icon and icon..'  '..row.title or row.title end
    local suffix=row.elite and '+' or ''
    if icon then suffix=suffix..' '..icon end
    return '['..row.level..suffix..']  '..row.title
end
function UI:SetCompact(compact)
    self.backing:SetShown(compact)
    self.search:SetShown(not compact)
    self.searchKey:Hide()
    self.listTop=compact and COMBAT_LIST_TOP or LIST_TOP
    self.listClip:SetPoint('TOPLEFT',self.list,'TOPLEFT',9,-self.listTop)
    self.listBar.bar:SetPoint('TOPRIGHT',self.list,'TOPRIGHT',-9,-self.listTop)
end

-- The two panes share the same rectangle in combat. Do not paint or leave
-- navigation targets on the inactive page. Keep s.top and s.pos on a swap.
function UI:Paint(s)
    self.list:SetShown(not s.compact or not s.inspect)
    if self.list:IsShown() then self:List(s) end
    if s.compact and not s.inspect then
        self:HideItem(); self.focusItem=nil; self.detail:Hide()
    else self:Details(s) end
    self:Options(s)
end
function UI:List(s)
    local rows = s.rows
    self.list.title:SetText(T('任务日志','Quest log')..'  ·  '..s.count)
    -- Size the banner after fitting whole rows. Grow it upward into the
    -- leftover space, keeping the prompts centered without dropping a row.
    local room=self.list:GetHeight()-self.listTop-BAR_INSET-BAR_GAP
    local n=max(1,math.floor((room-MIN_BAR_HEIGHT)/ROW))
    local rowsHeight=n*ROW
    self.list.hintBar:SetHeight(max(MIN_BAR_HEIGHT,min(MAX_BAR_HEIGHT,room-rowsHeight)))
    self.listClip:SetHeight(rowsHeight)
    s.top = max(1,min(max(s.top or 1,s.pos-n+1),s.pos,max(1,#rows-n+1)))
    scrollPosition(self.listBar,rowsHeight,s.top-1,n,#rows,1)
    for i,r in ipairs(rows) do
        local b = self.buttons[i] or rowButton(self,i)
        b:SetPoint('TOPLEFT',self.listClip,'TOPLEFT',0,-(i-s.top)*ROW)
        b.questID,b.questLogIndex = r.id,r.index
        b.header:SetShown(r.header==true); b.check:SetShown(r.watched==true)
        local inset = r.header and HEADER_PAD or 36
        b.title:SetPoint('LEFT',b,'LEFT',inset,0); b.title:SetWidth(b:GetWidth()-inset-30)
        b.fold:SetShown(r.header==true)
        b.poi:SetShown(not r.header); b.symbol:SetShown(not r.header); b.halo:SetShown(r.focused==true)
        if r.header then
            b.fold:SetAtlas(r.closed and 'common-button-list-plus' or 'common-button-list-minus',true)
        else
            b.poi:SetAtlas(r.focused and 'UI-QuestPoi-QuestNumber-SuperTracked' or 'UI-QuestPoi-QuestNumber')
            b.symbol:SetAtlas(r.done and 'UI-QuestIcon-TurnIn-Normal' or
                (r.focused and 'Quest-In-Progress-Icon-Brown' or 'Quest-In-Progress-Icon-yellow'))
        end
        b.title:SetText(listTitle(r))
        if r.header then b.title:SetTextColor(unpack(GOLD))
        elseif r.failed then b.title:SetTextColor(1,.29,.21)
        elseif r.color then b.title:SetTextColor(r.color.r,r.color.g,r.color.b)
        else b.title:SetTextColor(unpack(IVORY)) end
        b.glow:SetShown(i==s.pos)
        b:Show()
    end
    for i=#rows+1,#self.buttons do self.buttons[i]:Hide() end
end
-- Match QUEST_TEMPLATE_MAP_DETAILS: title, objective text/progress, then
-- description and any signature or seal. The complete story scrolls together.
function UI:Details(s)
    local r,page=s.rows[s.pos],s.page
    if r and r.header then
        self:HideItem(); self.focusItem=nil
        self.detail:Hide()
        return
    end
    self.detail:Show()
    local contrast=QuestTextContrast and QuestTextContrast.IsEnabled()
    local light=QuestTextContrast and QuestTextContrast.UseLightText()
    local normal,heading=GetMaterialTextColors(light and 'Stone' or 'Default')
    local background=QuestTextContrast and QuestTextContrast.GetDefaultDetailsBackgroundAtlas()
    self.detail.background:SetAtlas(background or 'QuestDetailsBackgrounds')
    local art=not contrast and page and page.background
    self.detail.material:SetShown(not not art)
    if art then self.detail.material:SetAtlas(art,true) end
    local title = r and r.title or T('没有匹配的任务','No matching quests')
    if r and r.id and QuestUtils_DecorateQuestText then
        local ok,text=pcall(QuestUtils_DecorateQuestText,r.id,title,true)
        if ok and not (issecretvalue and issecretvalue(text)) and type(text)=='string' then title=text end
    end
    if r and r.failed then title=(QUEST_TITLE_FORMAT_FAILED or '%s'):format(title) end
    local contents={title}
    if page then
        contents[2]=page.goal
        contents[3]=table.concat(page.progress,'\n')
        if page.desc and page.desc~=page.goal then
            contents[4],contents[5]=QUEST_DESCRIPTION or T('任务描述','Description'),page.desc
        end
    else contents[2]=r and T('正在读取任务…','Loading quest…') or T('请选择任务或调整搜索条件。','Select a quest or change the search.') end
    local gaps={10,5,10,20,5}
    local y=0
    for i,f in ipairs(self.sections) do
        if contents[i] and contents[i]~='' then
            y=y+gaps[i]
            f:SetTextColor(unpack((i==1 or i==4) and heading or normal))
            f:SetPoint('TOPLEFT',self.body,'TOPLEFT',0,-y); f:SetText(contents[i]); f:Show()
            y=y+math.ceil(f:GetStringHeight())
        else f:Hide() end
    end
    local signature=not contrast and page and page.signature
    local seal=not contrast and page and page.seal
    self.signature:SetShown(not not signature);self.seal:SetShown(not not seal)
    if signature or seal then
        if signature then
            self.signature:SetTextColor(unpack(normal));self.signature:SetText(signature)
            self.signature:SetPoint('TOPLEFT',self.body,'TOPLEFT',5,-y-27)
        end
        if seal then self.seal:SetAtlas(seal,true); self.seal:SetPoint('TOPLEFT',self.body,'TOPLEFT',156,-y-6) end
        y=y+max(78,signature and self.signature:GetStringHeight()+30 or 0)
    end
    self.body:SetHeight(y+10)
    self:Rewards(s)
    self:Scroll(0)
end

local function itemRow(b,item,index,y,selected)
    b.itemIndex,b.link=index,item.link
    b:SetPoint('TOPLEFT',b:GetParent(),'TOPLEFT',REWARD_INSET,-y)
    b.icon:SetTexture(item.icon); b.count:SetText(item.amount>1 and item.amount or '')
    local color=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
    b.title:SetText(item.name)
    if color then b.title:SetTextColor(color.r,color.g,color.b) else b.title:SetTextColor(unpack(IVORY)) end
    b.tag:SetText(item.slot or '')
    local room=b:GetWidth()-47
    local extra=item.slot and math.ceil(b.tag:GetStringWidth())+8 or 0
    if extra>0 and b.title.GetUnboundedStringWidth and b.title:GetUnboundedStringWidth()>room-extra then
        b.tag:SetText(''); extra=0
    end
    b.title:SetWidth(room-extra)
    b.glow:SetShown(selected); b:Show()
end
local function groupHeading(label,text)
    label:SetShown(not not text)
    if not text then return 0 end
    label:SetText(text)
    return REWARD_HEADING_GAP+max(16,math.ceil(label:GetStringHeight()))+5
end
function UI:Rewards(s)
    local f,page=self.rewards,s.page
    local items=page and page.items or {}
    local choices=page and page.choices or 0
    local xp,money=page and page.xp,page and page.money
    local totals=xp~=nil or money~=nil
    local guaranteed=#items>choices or totals
    local first=max(1,s.reward-MAX_ITEMS+1)
    local last=min(first+MAX_ITEMS-1,#items)
    local count=last-first+1
    local only=REWARD_ITEMS_ONLY or T('你将得到：','You will receive:')
    local chooseHeight=groupHeading(f.choice,choices>0 and (choices==1 and only or REWARD_CHOICES or T('选择一件奖励：','Choose one:')))
    local receiveHeight=groupHeading(f.receive,guaranteed and (choices>0 and (REWARD_ITEMS or T('你还将得到：','You will also receive:')) or only))
    -- Reserve both group headings even across a long item list so browsing
    -- rewards never jumps the story or its right-stick thumb.
    local height=(count>0 or totals) and REWARD_TOP+chooseHeight+receiveHeight+count*ITEM+(totals and ITEM or 0)+10 or 59
    f:SetHeight(height)
    self.story:SetHeight(max(64,self.detail:GetHeight()-STORY_TOP-height-5))
    f.title:SetShown(#items>0 or totals)
    f.title:SetText((REWARDS or T('奖励','Rewards'))..(#items>MAX_ITEMS and ('   '..max(1,s.reward)..' / '..#items) or ''))
    f.choice:SetShown(first<=choices)
    f.receive:SetShown(last>choices or totals)
    local y=REWARD_TOP
    if first<=choices then
        f.choice:SetPoint('TOPLEFT',f,'TOPLEFT',REWARD_INSET,-y-REWARD_HEADING_GAP)
        y=y+chooseHeight
    end
    local current
    for i=1,count do
        local index=first+i-1
        if index==max(first,choices+1) then
            f.receive:SetPoint('TOPLEFT',f,'TOPLEFT',REWARD_INSET,-y-REWARD_HEADING_GAP)
            y=y+receiveHeight
        end
        local b=self.items[i] or itemButton(self,i)
        local selected=s.inspect and index==s.reward
        itemRow(b,items[index],index,y,selected)
        if selected then current=b end
        y=y+ITEM
    end
    for i=count+1,#self.items do self.items[i]:Hide() end
    if totals and last<=choices then f.receive:SetPoint('TOPLEFT',f,'TOPLEFT',REWARD_INSET,-y-REWARD_HEADING_GAP) end
    f.xp:SetShown(not not xp); f.money:SetShown(not not money)
    if xp then
        f.xp:SetPoint('BOTTOMLEFT',f,'BOTTOMLEFT',REWARD_INSET,12)
        f.xp.title:SetText(xp)
    end
    if money then
        f.money:SetPoint('BOTTOMLEFT',f,'BOTTOMLEFT',REWARD_INSET+(xp and 142 or 0),12)
        f.money.title:SetText(money)
        if f.money.title.GetUnboundedStringWidth and f.money.title.SetScale then
            f.money.title:SetScale(1)
            local textWidth=f.money.title:GetUnboundedStringWidth()
            local scale=min(1,92/max(1,textWidth))
            f.money.title:SetWidth(92/scale); f.money.title:SetScale(scale)
        end
    end
    if current and s.owner=='journal' and not s.options and current.link then self:ShowItem(current) else self:HideItem() end
    self.focusItem=current
    s.hints=true
end

-- The arrow marks a concrete button, not the text being read. Mask only
-- its artwork with our own animation; leave selection and bindings intact.
local function pointerMask(root,pointer)
    local group=root:CreateAnimationGroup()
    local alpha=group:CreateAnimation('Alpha')
    alpha:SetTarget(pointer); alpha:SetFromAlpha(0); alpha:SetToAlpha(0)
    alpha:SetDuration(3600); group:SetLooping('REPEAT')
    return group
end
-- The first journal may open in combat. Prepare the animation on the
-- map HUD beforehand, without showing it or changing the cursor's state.
local preparedMask
function M.PrepareJournalPointer()
    if preparedMask or not (M.hud and SmartNavigation and SmartNavigation.Pointer) then return end
    local ok,mask=pcall(pointerMask,M.hud,SmartNavigation.Pointer)
    if ok then preparedMask=mask end
end
-- Change only the displayed labels, never the native binding definitions.
local listLabel=T('列表','List')
local function footerLabels(footer,showList,closeMap)
    local legend=footer.inputLegend
    if not (legend and legend.ApplyDefaultPromptPositioning and footer.promptedBindingsActive
        and M.CanArrange(legend) and M.CanArrange(legend.promptContainerFrame)) then return end
    for _,binding in ipairs(footer.promptedBindingsActive) do
        local key,prompt=binding:GetKeyForIndex(1),binding.promptFrame
        if (key==GAMEPAD_DPAD_LEFT or key==GAMEPAD_FACE_RIGHT) and M.CanArrange(prompt) then
            local label=key==GAMEPAD_DPAD_LEFT and showList and listLabel
                or key==GAMEPAD_FACE_RIGHT and closeMap and H.close[1]
            prompt:SetPromptText(label or binding:GetFooterBindingLabel())
        end
    end
    legend:ApplyDefaultPromptPositioning()
end
function UI:Focus(s,dt,pointer)
    if not self.mask and preparedMask then self.mask=preparedMask end
    if pointer and self.mask==nil then
        local ok,mask=pcall(pointerMask,self.root,pointer)
        self.mask=ok and mask or false
    end
    if self.mask then
        if pointer and not self.mask:IsPlaying() then self.mask:Play()
        elseif not pointer and self.mask:IsPlaying() then self.mask:Stop() end
    end

    local target
    if s and s.owner=='map' then
        target=self.canvas
    elseif s and s.owner=='journal' then
        target=s.options and self.options or self.search:HasFocus() and self.search
            or s.inspect and self.detail or self.list
    end
    local step=target and dt/.15 or 1
    local list,detail=target==self.list,target==self.detail
    local listMenu=target and target==self.list.options
    local detailMenu=target and target==self.detail.options
    -- Blizzard rebuilds the active footer on selection and quest updates,
    -- even when our focus hasn't moved. A new binding group marks a refresh.
    local footer=(detail or detailMenu) and not s.compact and M.map:GetActiveFooter() or nil
    if self.detailFooter and self.detailFooter~=footer then footerLabels(self.detailFooter) end
    if footer and (footer~=self.detailFooter or footer.bindings~=self.footerBindings or target~=self.target) then
        footerLabels(footer,true,detail)
    end
    self.detailFooter,self.footerBindings=footer,footer and footer.bindings
    fadeBorder(self.canvas.border,target==self.canvas,step)
    fadeBorder(self.list.border,list or target==self.search or listMenu,step)
    fadeBorder(self.detail.border,detail or detailMenu,step)
    if target==self.target and not (s and (s.paint or s.hints)) then return end
    self.target=target
    self.searchKey:SetShown((list or target==self.search) and not s.compact)
    self.storyBar.hint:SetShown(detail and self.storyBar.bar:IsShown())
    self.listBar.hint:SetShown(list and M.db.stick and self.listBar.bar:IsShown())
    local row=s and s.rows[s.pos]
    if s and s.compact then
        local action=row and (row.header and (row.closed and H.expand or H.collapse) or H.openPage)
        prompts(self.list,list and H.select,list and action)
        prompts(self.detail,detail and H.back)
        return
    end
    if list then
        local action=row and (row.header and (row.closed and H.expand or H.collapse) or (row.focused and H.unfocus or H.focus))
        prompts(self.list,H.select,action,row and H.options)
    elseif listMenu then prompts(self.list,H.select,H.confirm,H.back)
    elseif target==self.search then prompts(self.list,H.back)
    else prompts(self.list) end
    if detail then
        local items=s.page and s.page.items
        local item=items and items[s.reward]
        prompts(self.detail,items and #items>0 and H.rewards,
            item and item.dress and not M.Locked() and H.try,not M.Locked() and H.options,H.close)
    elseif detailMenu then prompts(self.detail,H.select,H.confirm,H.back)
    else prompts(self.detail,list and row and row.id and H.details) end
end

-- Borrow the client's context menu *drawing* only. The style mixin needs a
-- texture factory, not a menu proxy, secure owner, or Blizzard quest button.
local function menuSkin(f)
    local ok,style=pcall(MenuVariants and MenuVariants.GetDefaultContextMenuMixin)
    if not ok or not style then style=MenuStyle1Mixin or MenuStyle2Mixin end
    local canvas={AttachTexture=function() return f:CreateTexture(nil,'BACKGROUND',nil,1) end}
    if style and style.Generate and style.GetInset and pcall(style.Generate,canvas) then
        return style:GetInset(),style.GetChildExtentPadding and style:GetChildExtentPadding() or {width=0,height=0}
    end
    -- The shared context-menu atlas and its native insets on clients that
    -- do not publish a game-specific MenuVariants implementation.
    local bg=texture(f,'BACKGROUND','common-dropdown-c-bg')
    bg:SetPoint('TOPLEFT',-17,12); bg:SetPoint('BOTTOMRIGHT',17,-22)
    return {left=3,right=3,top=6,bottom=7},{width=0,height=0}
end
local function optionButton(f,i)
    local b=CreateFrame('Button',nil,f); b.pos=i
    -- SmartNavigation normally puts the pointer ten units inside the button.
    -- Moving the popup alone would move the arrow along with the text.
    if SmartNavigation_SetCustomCursorAnchorPointForFrame and CreateAnchor and not M.Locked() then
        SmartNavigation_SetCustomCursorAnchorPointForFrame(b,CreateAnchor('RIGHT',b,'LEFT',-3,0))
    end
    b.glow=fill(b,'BACKGROUND')
    b.glow:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]]); b.glow:SetBlendMode('ADD')
    b.title=b:CreateFontString(nil,'OVERLAY','GameFontHighlight')
    b.title:SetPoint('LEFT',f.textInset,0); b.title:SetHeight(20); b.title:SetJustifyH('LEFT'); b.title:SetWordWrap(false)
    b:SetScript('OnClick',function(self) M.ChooseJournalAction(self.pos) end)
    f.buttons[i]=b
    return b
end
function UI:Options(s)
    local menu=s.options
    if not menu then
        if self.options then self.options:Hide() end
        return
    end
    local panel=menu.detail and self.detail or self.list
    local f=panel.options
    if not f then
        f=CreateFrame('Frame',nil,panel)
        f:EnableMouse(true); f:EnableMouseWheel(true)
        f:SetFrameLevel(panel:GetFrameLevel()+12)
        f:SetScript('OnMouseWheel',function(_,delta) M.JournalMove(-delta) end)
        f.pad,f.extent=menuSkin(f)
        f.textInset=SmartNavigation_SetCustomCursorAnchorPointForFrame and CreateAnchor and 0 or 12
        f.divider=texture(f,'ARTWORK')
        f.divider:SetTexture([[Interface\Common\UI-TooltipDivider-Transparent]])
        f.divider:SetHeight(13)
        f.buttons={}
        panel.options=f
    end
    self.options=f
    local pad,extent=f.pad,f.extent
    local line=20+extent.height
    local content=50
    for i,action in ipairs(menu.actions) do
        local b=f.buttons[i] or optionButton(f,i)
        b.title:SetText(action.title)
        content=max(content,math.ceil(b.title:GetUnboundedStringWidth()))
        b.glow:SetShown(menu.pos==i); b:Show()
    end
    content=min(panel:GetWidth()-pad.left-pad.right-40,content+extent.width+f.textInset)
    local split=menu.actions.trackerStart
    local gap=split and split>1 and 13 or 0
    f.divider:SetShown(gap>0)
    if gap>0 then
        f.divider:SetWidth(content)
        f.divider:SetPoint('TOPLEFT',f,'TOPLEFT',pad.left,-pad.top-(split-1)*line)
    end
    for i=1,#menu.actions do
        local b=f.buttons[i]
        b:SetSize(content,line); b.title:SetWidth(content-f.textInset)
        b:SetPoint('TOPLEFT',f,'TOPLEFT',pad.left,-pad.top-(i-1)*line-(split and i>=split and gap or 0))
    end
    for i=#menu.actions+1,#f.buttons do f.buttons[i]:Hide() end
    local height=pad.top+pad.bottom+#menu.actions*line+gap
    local y=DETAIL_BAR_HEIGHT -- independent of the selected list row
    if not menu.detail then
        y=self.listTop+(s.pos-s.top)*ROW
        if y+ROW+height>self.listTop+self.listClip:GetHeight() then y=y-height else y=y+ROW end
    end
    f:SetSize(content+pad.left+pad.right,height)
    f:SetPoint('TOPRIGHT',panel,'TOPRIGHT',-13,-y)
    f:Show()
end

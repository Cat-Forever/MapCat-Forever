# MapCat 0.5.3 · 魔兽世界：无限

适用于 1.60.1（Interface 16001）的原生手柄模式。世界地图沿用游戏的窗口，任务列表和详情由 MapCat 使用游戏内的字体、边框、底纹和物品图标绘制。

**非战斗时，手柄窗口为三列：世界地图｜任务列表｜任务详情。** 选中任务即可看目标、进度、正文和奖励。选中任务后按 **A** 或 **十字键 →** 进入详情，右栏提示「→ 查看详情」。进入详情后，右下角的「← 地图」变为「← 列表」。按 **←** 返回同一行，按 **B** 直接关闭地图。全屏只看地图，按 ↑ 返回窗口模式。`/mapcat preview` 只控制地图是否自动定位。

## 安装与使用

将压缩包内的 MapCat 文件夹放到 `_forever_\Interface\AddOns`，确保 `MapCat\MapCat.toc` 只套一层目录。完全退出并重启游戏，启用 MapCat 和原生手柄界面。独立包使用自己的 `MapCat/Media/`，无需安装 OpenMap。中文客户端使用中文提示，英文客户端使用英文提示。其他语言默认使用英文，地名和物品名优先采用游戏客户端提供的文本。

- **双肩键 + 左侧面键**：在原生双肩快捷栏中（含战斗），用地图替换收拔武器。Xbox / Steam Deck 为 LB + RB + X，PS 为 L1 + R1 + □，任天堂布局为 L + R + Y。不会改变单按 X 的操作或永久键位。在 **选项 → 插件 → MapCat** 取消勾选「使用 LB + RB + X 打开地图」，即可保留原操作。
- **战斗中**：窗口自动切换为「地图｜MapCat 任务栏」两列。右栏先显示任务列表，选中任务按 **A** 后只显示详情。按 **B** 回到原任务行，列表保留滚动位置。列表中再按 **B** 关闭地图。战斗中隐藏搜索框和导航箭头，选中行由底色标记。列表和详情均停用 X 聚焦和 Y 选项。脱战后自动恢复三列，不必重新开图。
- **战场**：内置地图在战场里让出左栏，显示游戏原生战场地图，选中任务不会平移地图。窗口模式仍保留任务列表和详情。离开战场后自动恢复无缝地图和原有预览设置。
- **跟随 M 键**：如果 M 原本绑定世界地图，而 DungeonNav 在副本内临时将它绑定到自己的按钮，组合键也会开关 DungeonNav。离开副本或关闭 DungeonNav 的地图键接管后，组合键恢复打开世界地图。战斗中沿用战前绑定，脱战后更新。输入 `/mapcat status` 查看当前目标。
- 窗口和全屏模式都隐藏原生标题文字，玩家坐标保留在标题栏左侧，切到列表或详情时也保留。Questie 写入坐标时只取 `Player:` 部分；否则 MapCat 直接读取玩家所在区域的坐标。光标旁的坐标独立显示。
- **Questie 图标**：内置手柄地图放大到 2.5 倍起显示，全球视图和独立副本楼层不显示。任务筛选仍由 Questie 控制。使用共享图层的版本（如 12.22.1）可在开图后输入 `/mapcat diag` 查看接入状态。
- **Polestar 导航**：路线和图钉由 Polestar 自行绘制和控制显示。若只有小地图显示路线，请检查 Polestar 的「地图图钉」和「路线线条」中是否都已勾选「在地图上」。
- 中间一列用 **右摇杆上下** 或 **十字键 ↑ / ↓** 逐行选择任务。选中分区时隐藏右侧详情，按 A 切换分区名称右侧的展开或收起图标。左菜单键搜索任务名或区域，B 清除搜索。X 切换聚焦；Y 打开当前任务或分区的选项，↑↓ 选择，A 确定，B 或 Y 关闭。放弃任务仍需游戏确认。任务左侧金色标记代表已聚焦，右侧勾号代表已追踪。原生箭头指向当前选中行，操作提示随手柄图标设置切换。
- **记住分区折叠状态**：每个角色分别保存手动收起的分区，`/reload` 或重新登录后仍然有效。搜索和从追踪栏打开任务只临时展开相关分区，不会覆盖手动设置。
- **任务等级标记**：精英任务在等级后显示 `+`（如 `[42+]`）。地下城和团本任务分别显示地图上的蓝色和绿色入口图标，精英标记可与入口图标同时显示。
- **看边框判断当前操作列**：原生焦点边框（默认金色）和按键提示随操作切换。三列边框的上下沿与地图窗口外框对齐，地图左上角沿书本图标外侧绕过，详情右边框沿地图窗口外沿包住滚动条。进入详情后，列表保留选中行底色，箭头收起；用 ↑↓ 查看物品奖励时，箭头指向物品。在列表中按 ← 切到地图，按 → 返回列表。切换操作列时播放原生提示音，平移和缩放地图时不响。
- **详情中按 Y**，在右列打开当前任务的选项。按 B 或 Y 关闭菜单，继续阅读或查看原先选中的奖励。
- **列表中按 Y**，菜单底部的三项操作针对整个任务追踪栏：「等级排序追踪」按等级从低到高排列已追踪任务，同级保持原顺序；「取消所有追踪」清空任务追踪；「追踪所有」保留已有追踪，按任务日志顺序添加到游戏上限。搜索和分区折叠不会限制范围，地图列表仍按区域分组。只操作当前区域请用菜单上方的本区选项。
- 普通开图时以人物当前位置为中心。任务栏自动选中、恢复焦点或刷新列表时，不移动地图。从任务追踪器主动打开任务详情仍定位到该任务。
- **移动时地图透明度**：在 **选项 → 插件 → MapCat** 中调整内置手柄地图的透明度（0%–90%，每档 5%，默认 50%）。数值越高，越容易看清地图后方的路；0% 关闭淡化。步行、跑步、自动跑和骑马时生效，停步或乘坐飞行路线时地图始终不透明。不影响键鼠地图。
- 用十字键或右摇杆选中有地图点的任务，停留约 0.2 秒后地图平滑移到目标。不额外绘制光晕或任务坐标框，原来的任务图标保留。只预览，不修改超级追踪或路标。无精确点时不拿区域中心冒充任务目标。
- 右侧详情用 **右摇杆** 滚动正文，**十字键 ↑ / ↓** 浏览物品。正文和奖励分别显示在羊皮纸与奖励框内。可滚动时，滑块上的右摇杆图标指示当前滚动位置。可选奖励和固定奖励分组展示，经验和金币使用独立图标，不占焦点。名称过长时优先保留物品名。选中可试穿装备后，按 **→** 在原生试衣间预览，不选择或领取物品。
- 按 **←** 从任务列表进入地图。无缝地图不显示「Y 更多」，按 Y 不会打开区域下拉框。任务列表和任务详情的 Y 选项不受影响。左摇杆移动原生光标，靠边平移；右摇杆上下缩放。坐标条只显示区域名和 X/Y 百分比。等级保留在地图上方的区域名和副本图标处。即使光标静止，缩放和拖动也会重新换算。悬停在可识别的飞行点、副本入口、船只或飞艇上可显示额外提示。
- 内置世界地图上，对准副本或团队副本入口按 **A** 不执行任何操作，地图位置和缩放保持不变。仍可用鼠标左键点击入口查看详情。
- **→** 返回任务列表；全屏时先按 **↑** 恢复窗口。X、B、按下左摇杆等操作仍由原生界面和当前地图引擎处理。坐标条不会自己落针。

- **按下右摇杆 R3** 在地图导航时将玩家移到视图中央，保持当前缩放，不改变路标或任务追踪。提示位于原生底部操作栏内。内置地图在战斗中也能回中；角色位置不可读时保持原视图。在任务栏、菜单和副本楼层不接管 R3。也可输入 `/mapcat center`。
- 未定位到具体区域时不显示光标坐标，不用艾泽拉斯或大陆百分比代替。即使关掉坐标提示，R3 仍可定位。
- 飞行点沿用 OpenMap 0.8.19.2.1 的原版判断。绿色表示已学，灰色表示未学。和飞行管理员交谈，打开航线图就会更新本角色的记录；手柄和鼠标使用同一个 `TAXIMAP_OPENED` 事件，不需要实际起飞。世界地图打开后，`/mapcat status` 可查看已学和未学数量。
- 从 0.3.8 或更早版本升级时，需要重新同步飞行记录。有已学记录后以本角色的航线图记录为准，没有记录时才使用原版的地图查询结果。建议分别在两个大陆打开一次航线图；尚未同步的点也可能显示为灰色。

**检查全局地图**：开图后按 ← 进入地图焦点，右摇杆向下推到底，或输入 `/mapcat world`，应能看到全球视图。`/mapcat status` 应显示「MapCat 内置全局」、倍率及各图层生成的图标总数（不是屏幕内可见数量）。`/mapcat diag` 可查看拼接、任务图层和最近的异常。飞行点按角色阵营显示；若尚未记住已学航线，先与飞行管理员交谈一次。

## 配置与退出

`/mapcat` 或 `/mcat` 查看帮助。打开地图时输入 `/mapcat status` 查看手柄、地图类型、任务行数、图层和最近的异常。

- `/mapcat shortcut off` 保留原生双肩键操作，`/mapcat shortcut on` 恢复地图快捷键。默认开启，跨登录保存，独立于其他地图功能。
- `/mapcat fade` 查看移动时的透明度，`/mapcat fade 30` 设为 30%，`/mapcat fade 50` 恢复默认值。更改立即生效，跨登录保存。
- `/mapcat stick` 开关任务列表的右摇杆逐行导航。
- `/mapcat preview` 切换任务自动预览。
- `/mapcat coords` 切换光标旁的坐标条，不影响标题栏的玩家坐标。
- `/mapcat off` 暂停本插件；`/mapcat on` 恢复。外部 OpenMap 启用时，也可使用其菜单内的「MapCat · 手柄」开关。
- 卸载只需在游戏关闭时移除 `MapCat` 文件夹。不需修改 OpenMap、Questie 或游戏按键。

## 兼容说明

MapCat 内置手柄专用的地图拼接、分区与等级、飞行点、码头、飞艇、任务、路标和副本入口绘制逻辑。使用右摇杆以光标为中心缩放，保留暴雪原生地图窗口和导航。采用 OpenMap 分级显示：全球视图隐藏副本和交通标识，放大后先出现副本入口，继续放大可见飞行点、港口和飞艇。全局图通过手柄界面启用，键鼠界面不接管地图。

**兼容模式**：无需安装 OpenMap。内置地图提供 `OpenMapAPI` 的坐标转换与手柄视图接口，不提供原版菜单或键鼠拼接功能。若同时启用原版 OpenMap，MapCat 让出绘图控制权，不覆盖它的接口。Questie 和 Polestar 均为可选插件。

战斗中，内置地图保留缩放、平移、R3 回中、可定位任务的预览、光标坐标与图层提示。战斗中使用预先设置的 A、B 和十字键 ↑↓ 操作右栏，不改动原生导航目标。支持战斗中双肩键开图。试穿仍限非战斗使用。战斗中更改快捷键设置在脱战后生效。独立副本楼层图和入口选择框打开时，暂时隐藏世界地图坐标，避免显示底图位置。

MapCat 使用自己的 `MapCatDB`、`MapCatAtlasDB` 和 `MapCatAtlasCharDB`，运行时不修改原 OpenMap 的存档。内置飞行点模块不读取其他插件的存档，也不需要角色名或服务器名。飞行点按原版方式以节点名称记录在 `MapCatAtlasCharDB.worldmap.padFlightsKnown` 中。内置地图使用 OpenMap contributors 的 MIT 代码和数据（见 `Atlas/LICENSE.txt`，本机版本汉化：夜月），移植时隔离了命名空间与存档，单独启动手柄渲染，未集成外部启动器、分享或设置窗口。

## English

In details, Y opens a menu in the right pane for the current quest only. In the list, the last three Y menu actions sort watched quests by level (lowest first), untrack all, or track all eligible quests up to the game limit. They ignore search and collapsed zones. Zone actions above the divider affect only that zone.

In combat, MapCat draws one quest pane beside the map. Press A on a quest to replace the list with its details. Press B to return to the same row and scroll position, then B again to close the map. Combat hides search and the navigation arrow but keeps the row highlight. X (focus) and Y (options) are disabled in both quest views during combat. After combat, the window automatically returns to three columns: map, quest list and details. MapCat draws both quest panes using the client's artwork. On a quest row, A or D-pad right opens details. The preview shows D-pad right. In details, the footer changes from Left: Map to Left: List. Press left to return to the same row or B to close the map. Zone headers hide the detail pane. Each character keeps their collapsed zones across reloads and logins. Searches and tracker links reveal matching quests temporarily. Y opens options for the selected quest or group; B or Y closes them. Full screen remains map-only.

MapCat is a standalone gamepad world map and quest log for WoW Forever 1.60.1 (Interface 16001). Extract the packaged `MapCat` folder to `_forever_/Interface/AddOns/` and restart the client. Enable MapCat and the native gamepad interface. No OpenMap installation is needed. If both add-ons are enabled, OpenMap renders the map to avoid double drawing. Questie is optional. Controls, prompts and help follow the client's text locale (Chinese or English; English fallback).

- Hold both bumpers and press the left face button to open the map (including combat). Disable **Open the map with LB + RB + X** under **Options → AddOns → MapCat** or use `/mapcat shortcut off` to keep the native action. Use `/mapcat shortcut on` to restore it.
- In battlegrounds the built-in renderer yields to the native map. The quest panes stay available in windowed mode, but selecting a quest does not pan the map. Leaving restores the seamless map and your preview preference.
- If M is bound to the world map, the shortcut follows temporary button overrides such as DungeonNav's in dungeons. Otherwise it opens the world map. Changes during combat apply afterward. Check the current target with `/mapcat status`.
- Adjust **Map transparency while moving** under **Options → AddOns → MapCat** (0–90% in steps of 5%, default 50%). Higher values reveal more of the world. Use `/mapcat fade` to check the value or `/mapcat fade 0` to disable fading. Changes apply immediately and persist across logins. The built-in gamepad map stays opaque while stopped or on a flight path. Keyboard and mouse map settings are unchanged.
- Move through quests with D-pad up/down or the right stick. A `+` after the level marks an elite quest. Blue and green portal icons mark dungeon and raid quests respectively. The gold quest icon indicates focus; the checkmark indicates a watched quest. The native focus border and prompts follow the active pane. While reading details, the quest stays highlighted and the arrow reappears when you select an item reward. Pause to preview a quest without changing your waypoint. In details, the right stick scrolls the parchment. Choice rewards and fixed rewards are grouped separately, and XP and money use non-selectable icon cells. The D-pad up/down inspects item rewards and right tries on compatible gear.
- The built-in map shows Questie icons from 2.5× zoom, with Questie's own filters. For versions using a shared layer (such as 12.22.1), open the map and type `/mapcat diag` to check the connection.
- Polestar controls its own routes and pins. If routes appear only on the minimap, check **On the world map** under both **Map pins** and **Route lines** in Polestar.
- Both windowed and full-screen maps hide the stock heading and keep player coordinates on the left, even without Questie. `/mapcat coords` toggles only the cursor readout. D-pad left from the list focuses the map. All three focus outlines align with the top and bottom of the map window. The map outline wraps around the book portrait, and the details outline includes the scrollbar and follows the right edge of the window. The seamless map omits the Y area dropdown and its prompt; both quest panes keep their Y menus. Pan with the left stick, zoom with the right stick, and press R3 to recenter. D-pad right returns to quests. Zoom in for entrances, flight points, ports and zeppelins. Open a flight master's map on each continent to refresh the current character's learned routes; no flight is required.
- On the built-in world map, pressing A over a dungeon or raid entrance does nothing. Left-click the entrance with the mouse to open its details.
- Type `/mapcat` for help, `/mapcat status` for layer counts, `/mapcat diag` for troubleshooting. In combat the built-in map keeps zoom, pan, R3 recentering, quest previews, coordinates and pins. Previews require a known location. Changes to the shortcut setting, the dressing room and protected navigation changes wait until out of combat. The add-on never ships player records.

## 项目与鸣谢

[MapCat 源码](https://github.com/Cat-Forever/MapCat-Forever) · [问题反馈](https://github.com/Cat-Forever/MapCat-Forever/issues) · [OpenMap](https://www.curseforge.com/wow/addons/openmap)

橘猫图标改绘自 Cat-Forever 的 [ChatCat](https://github.com/Cat-Forever/ChatCat-Forever) 系列图标。MapCat 原创部分保留所有权利；OpenMap 代码和数据按随附的 MIT 许可证分发。

手绘副本地图、外围海图和地形补画 / Dungeon maps, ocean chart and terrain fills: [Santiago Reyes](https://sreyesmaps.com/post/proyecto-atlas-de-azeroth-forever). Game artwork: Blizzard Entertainment. Artwork is not covered by the code license. See [texture credits and build contents / 素材来源与本版说明](Media/NOTICE.md).

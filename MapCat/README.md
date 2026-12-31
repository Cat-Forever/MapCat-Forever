# MapCat 0.4.3 · 魔兽世界：无限

适用于 1.60.1（Interface 16001）的原生手柄模式。保留原生世界地图窗口、任务栏、搜索框、任务详情和按键提示。

## 安装与使用

将压缩包内的 MapCat 文件夹放到 `_forever_\Interface\AddOns`，确保 `MapCat\MapCat.toc` 只套一层目录。完全退出并重启游戏，启用 MapCat 和原生手柄界面。独立包使用自己的 `MapCat/Media/`，无需安装 OpenMap。中文客户端使用中文提示，英文客户端使用英文提示。其他语言默认使用英文，地名和物品名优先采用游戏客户端提供的文本。

- **双肩键 + 左侧面键**：在原生双肩快捷栏中（含战斗），用地图替换收拔武器。Xbox / Steam Deck 为 LB + RB + X，PS 为 L1 + R1 + □，任天堂布局为 L + R + Y。不会改变单按 X 的操作或永久键位。在 **选项 → 插件 → MapCat** 取消勾选「使用 LB + RB + X 打开地图」，即可保留原操作。
- **跟随 M 键**：如果 M 原本绑定世界地图，而 DungeonNav 在副本内临时将它绑定到自己的按钮，组合键也会开关 DungeonNav。离开副本或关闭 DungeonNav 的地图键接管后，组合键恢复打开世界地图。战斗中沿用战前绑定，脱战后更新。输入 `/mapcat status` 查看当前目标。
- 地图标题栏只保留 Questie 的 `Player:` 坐标，隐藏 `Cursor:` 和分隔线。光标旁的实时坐标提示仍可使用。
- **Questie 图标**：内置手柄地图放大到 2.5 倍起显示，全球视图和独立副本楼层不显示。任务筛选仍由 Questie 控制。使用共享图层的版本（如 12.22.1）可在开图后输入 `/mapcat diag` 查看接入状态。
- 打开地图，在右侧任务栏推 **右摇杆上下** 或按 **十字键 ↑ / ↓**，按屏幕顺序逐行移动。轻推一次走一行，持续推住会连移，到首尾停止。无需滚动条，短列表同样可用。进入任务详情后，右摇杆仍按原生方式滚动正文。搜索框、可折叠分区和任务各占一个焦点，复选框、任务目标说明和图标不会成为独立行。金色条标出所选任务或分区。
- 普通开图时以人物当前位置为中心。任务栏自动选中、恢复焦点或刷新列表时，不移动地图。从任务追踪器主动打开任务详情仍定位到该任务。
- **移动时地图透明度**：在 **选项 → 插件 → MapCat** 中调整内置手柄地图的透明度（0%–90%，每档 5%，默认 50%）。数值越高，越容易看清地图后方的路；0% 关闭淡化。步行、跑步、自动跑和骑马时生效，停步或乘坐飞行路线时地图始终不透明。不影响键鼠地图。
- 用十字键或右摇杆选中有地图点的任务，停留约 0.2 秒后地图平滑移到目标。不额外绘制光晕或任务坐标框，原来的任务图标保留。只预览，不修改超级追踪或路标。无精确点时不拿区域中心冒充任务目标。
- 地图任务详情保留原生分组与提示，物品单列左对齐，占满奖励栏，名称使用原生左边距。右侧小字显示装备部位和类型（如「双手 剑」「腰带 布甲」）。名称过长时优先保留物品名，非装备不显示类型。用 **十字键 ↑ / ↓** 查看物品，到首尾停止。经验和金币在下方并排展示，不占用焦点。长列表会在选中最后一件物品时一并显示数值。无需左右键，不改动与 NPC 对话时的奖励选择。
- 在地图任务详情选中可试穿的装备时，原生底栏显示 **→ 试穿**。非战斗时按十字键右，在原生试衣间预览当前装备；不选择或领取奖励。普通物品、经验和金币不接管右键。
- 在任务详情按 **B**，按任务 ID 恢复刚才查看的那一行及滚动位置，不触发第二次地图预览。
- 按 **←** 从任务栏或详情进入地图。左摇杆移动原生光标，靠边平移；右摇杆上下缩放。坐标条只显示区域名和 X/Y 百分比。等级保留在地图上方的区域名和副本图标处。即使光标静止，缩放和拖动也会重新换算。悬停在可识别的飞行点、副本入口、船只或飞艇上可显示额外提示。
- 内置世界地图上，对准副本或团队副本入口按 **A** 不执行任何操作，地图位置和缩放保持不变。仍可用鼠标左键点击入口查看详情。
- **→** 返回原生任务栏；全屏时先按 **↑** 恢复窗口。X、B、按下左摇杆等操作仍由原生界面和当前地图引擎处理。坐标条不会自己落针。

- **按下右摇杆 R3** 在地图导航时将玩家移到视图中央，保持当前缩放，不改变路标或任务追踪。提示位于原生底部操作栏内。内置地图在战斗中也能回中；角色位置不可读时保持原视图。在任务栏、菜单和副本楼层不接管 R3。也可输入 `/mapcat center`。
- 未定位到具体区域时不显示光标坐标，不用艾泽拉斯或大陆百分比代替。即使关掉坐标提示，R3 仍可定位。
- 飞行点沿用 OpenMap 0.8.19.2.1 的原版判断。绿色表示已学，灰色表示未学。和飞行管理员交谈，打开航线图就会更新本角色的记录；手柄和鼠标使用同一个 `TAXIMAP_OPENED` 事件，不需要实际起飞。世界地图打开后，`/mapcat status` 可查看已学和未学数量。
- 从 0.3.8 或更早版本升级时，需要重新同步飞行记录。有已学记录后以本角色的航线图记录为准，没有记录时才使用原版的地图查询结果。建议分别在两个大陆打开一次航线图；尚未同步的点也可能显示为灰色。

**检查全局地图**：开图后按 ← 进入地图焦点，右摇杆向下推到底，或输入 `/mapcat world`，应能看到全球视图。`/mapcat status` 应显示「MapCat 内置全局」、倍率及各图层生成的图标总数（不是屏幕内可见数量）。`/mapcat diag` 可查看拼接、任务图层和最近的异常。飞行点按角色阵营显示；若尚未记住已学航线，先与飞行管理员交谈一次。

## 配置与退出

`/mapcat` 或 `/mcat` 查看帮助。打开地图时输入 `/mapcat status` 查看手柄、地图类型、任务行数、图层和最近的异常。

- `/mapcat shortcut off` 保留原生双肩键操作，`/mapcat shortcut on` 恢复地图快捷键。默认开启，跨登录保存，独立于其他地图功能。
- `/mapcat fade` 查看移动时的透明度，`/mapcat fade 30` 设为 30%，`/mapcat fade 50` 恢复默认值。更改立即生效，跨登录保存。
- `/mapcat stick` 切换右摇杆逐行导航和原生滚动。战斗限制期间暂停逐行模拟。
- `/mapcat preview` 切换任务自动预览。
- `/mapcat coords` 切换坐标条。
- `/mapcat off` 暂停本插件；`/mapcat on` 恢复。外部 OpenMap 启用时，也可使用其菜单内的「MapCat · 手柄」开关。
- 卸载只需在游戏关闭时移除 `MapCat` 文件夹。不需修改 OpenMap、Questie 或游戏按键。

## 兼容说明

0.4.3 内置手柄专用的地图拼接、分区与等级、飞行点、码头、飞艇、任务、路标和副本入口绘制逻辑。使用右摇杆以光标为中心缩放，保留暴雪原生地图窗口和导航。采用 OpenMap 分级显示：全球视图隐藏副本和交通标识，放大后先出现副本入口，继续放大可见飞行点、港口和飞艇。全局图通过手柄界面启用，键鼠界面不接管地图。

**兼容模式**：OpenMap 只是可选加载顺序，不是运行依赖。若同时启用，MapCat 让出绘图控制权，避免地图重复渲染。要使用内置地图，只启用 MapCat 即可；Questie 可选。

战斗中，内置地图保留缩放、平移、R3 回中、可定位任务的预览、光标坐标与图层提示。列表高亮及非受保护控件的奖励排版继续更新。战斗期间不改写原生焦点、跳转和滚动目标，选中任务后再由地图跟随；脱战后恢复导航增强。支持战斗中双肩键开图。试穿仍限非战斗使用。战斗中更改快捷键设置在脱战后生效。独立副本楼层图和入口选择框打开时，暂时隐藏世界地图坐标，避免显示底图位置。

MapCat 使用自己的 `MapCatDB`、`MapCatAtlasDB` 和 `MapCatAtlasCharDB`，运行时不修改原 OpenMap 的存档。内置飞行点模块不读取其他插件的存档，也不需要角色名或服务器名。飞行点按原版方式以节点名称记录在 `MapCatAtlasCharDB.worldmap.padFlightsKnown` 中。内置地图使用 OpenMap contributors 的 MIT 代码和数据（见 `Atlas/LICENSE.txt`，本机版本汉化：夜月），移植时隔离了命名空间与存档，单独启动手柄渲染，未集成外部启动器、分享或设置窗口。

## English

MapCat 0.4.3 is a standalone gamepad world map and quest log for WoW Forever 1.60.1 (Interface 16001). Extract the packaged `MapCat` folder to `_forever_/Interface/AddOns/` and restart the client. Enable MapCat and the native gamepad interface. No OpenMap installation is needed. If both add-ons are enabled, OpenMap renders the map to avoid double drawing. Questie is optional. Controls, prompts and help follow the client's text locale (Chinese or English; English fallback).

- Hold both bumpers and press the left face button to open the map (including combat). Disable **Open the map with LB + RB + X** under **Options → AddOns → MapCat** or use `/mapcat shortcut off` to keep the native action. Use `/mapcat shortcut on` to restore it.
- If M is bound to the world map, the shortcut follows temporary button overrides such as DungeonNav's in dungeons. Otherwise it opens the world map. Changes during combat apply afterward. Check the current target with `/mapcat status`.
- Adjust **Map transparency while moving** under **Options → AddOns → MapCat** (0–90% in steps of 5%, default 50%). Higher values reveal more of the world. Use `/mapcat fade` to check the value or `/mapcat fade 0` to disable fading. Changes apply immediately and persist across logins. The built-in gamepad map stays opaque while stopped or on a flight path. Keyboard and mouse map settings are unchanged.
- Move through quests with D-pad up/down or the right stick. Pause to preview a quest without changing your waypoint. B returns to the same row. In details, the right stick scrolls the text; D-pad up/down inspects item rewards and right tries on compatible gear.
- The built-in map shows Questie icons from 2.5× zoom, with Questie's own filters. For versions using a shared layer (such as 12.22.1), open the map and type `/mapcat diag` to check the connection.
- D-pad left focuses the map. Pan with the left stick, zoom with the right stick, and press R3 to recenter. D-pad right returns to quests. Zoom in for entrances, flight points, ports and zeppelins. Open a flight master's map on each continent to refresh the current character's learned routes; no flight is required.
- On the built-in world map, pressing A over a dungeon or raid entrance does nothing. Left-click the entrance with the mouse to open its details.
- Type `/mapcat` for help, `/mapcat status` for layer counts, `/mapcat diag` for troubleshooting. In combat the built-in map keeps zoom, pan, R3 recentering, quest previews, coordinates, pins, highlights and unprotected reward layout. Previews require a known location. Changes to the shortcut setting, the dressing room and protected navigation changes wait until out of combat. The add-on never ships player records.

## 项目与鸣谢

[MapCat 源码](https://github.com/Cat-Forever/MapCat-Forever) · [问题反馈](https://github.com/Cat-Forever/MapCat-Forever/issues) · [OpenMap](https://www.curseforge.com/wow/addons/openmap)

橘猫图标改绘自 Cat-Forever 的 [ChatCat](https://github.com/Cat-Forever/ChatCat-Forever) 系列图标。MapCat 原创部分保留所有权利；OpenMap 代码和数据按随附的 MIT 许可证分发。

手绘副本地图、外围海图和地形补画 / Dungeon maps, ocean chart and terrain fills: [Santiago Reyes](https://sreyesmaps.com/post/proyecto-atlas-de-azeroth-forever). Game artwork: Blizzard Entertainment. Artwork is not covered by the code license. See [texture credits and build contents / 素材来源与本版说明](Media/NOTICE.md).

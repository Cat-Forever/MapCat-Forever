# MapCat 更新日志 / Changelog

[中文](#中文) · [English](#english)

## 中文

### 0.5.4 · 战斗中开图修复 · 2027-01-02

- 修复使用手柄在战斗中打开地图时可能出现的「插件导致界面行为失效」提示。任务栏会提前加载控件，战斗中新增的地图图层和任务行不再触发原生手柄导航刷新。
- 修复原生任务列表与 MapCat 任务栏文字重叠的问题。战斗中在详情按 **B** 返回列表，再按 **B** 直接关闭地图。

### 0.5.3 · 战斗中任务栏修复 · 2027-01-01

- 修复战斗中三列地图的布局和手柄操作问题。战斗中改为**地图｜MapCat 任务栏**两列，任务列表和详情共用右栏。脱战后自动恢复三列，不用重新开图。
- **战斗中**，在任务行按 **A** 查看详情，按 **B** 回到原任务行和滚动位置，在列表再按 **B** 关闭地图。隐藏搜索框和乱跳的导航箭头，保留选中行底色；列表和详情均停用 **X** 聚焦和 **Y** 选项。
- **非战斗时**，按 **→** 或 **A** 进入详情，按 **←** 返回列表，按 **B** 直接关闭地图。同步更新按键提示，详情焦点边框包住滚动条，并增加列表底部按键提示条的上下内边距。

### 0.5.2 · Polestar 导航 · 2027-01-01

- 修复 Polestar 路线只在小地图显示的问题。内置手柄地图提供 `OpenMapAPI` 坐标和视图接口，无需安装 OpenMap；已有接口不会被覆盖。

### 0.5.1 · 战场地图 · 2027-01-01

- 修复内置无缝地图遮住原生战场地图的问题。窗口模式保留任务列表和详情，地图焦点下的 **R3** 和 **Y** 交回游戏处理。
- 战场内选中任务仍可查看详情，但不会移动地图。离开战场后自动恢复无缝地图和原有的任务预览设置。

### 0.5.0 · 三列地图与任务日志 · 2026-12-31

- 窗口模式并排显示**世界地图、任务列表和任务详情**。选中任务即可预览目标、进度和奖励，选中分区标题时隐藏详情。全屏模式仍只显示地图。
- **按键变化：** 在任务行按 **A** 或 **十字键 →** 进入详情，按 **B / ←** 回到原来的任务和滚动位置。原来的排序功能移到列表的 **Y → 等级排序追踪**，只改变追踪栏顺序。
- 列表的 **Y** 菜单还可取消所有追踪或追踪所有符合条件的任务，受游戏追踪上限限制。详情的 **Y** 菜单只操作当前任务。按角色保存折叠的分区，搜索和从追踪栏打开任务只会临时展开对应分区。
- 列表和详情采用游戏原生风格，焦点边框、手柄图标和提示音标明当前操作列。精英任务等级后带 `+`，地下城和团本任务分别用蓝色和绿色入口图标标记。
- 详情中用右摇杆滚动正文，按 **↑↓** 选择物品奖励，按 **→** 试穿可预览的装备。经验和金币单独显示，不占用选择位置。
- 窗口和全屏地图都隐藏原生标题文字，玩家坐标显示在标题栏左侧，不依赖 Questie。无缝地图移除 **Y 更多**，按 **→** 仍可从地图返回列表。

### 0.4.3 · 移动透明度与追踪任务排序 · 2026-12-31

**2026-12-30 · 移动时看路与副本入口**

- 步行、跑步、自动跑或骑马时，内置手柄地图会变透明，方便边走边看路。停步或乘坐飞行路线时恢复不透明，键鼠地图不受影响。
- 在「选项 → 插件 → MapCat」调整移动时的透明度（默认 50%，范围 0%–90%，每档 5%）。输入 `/mapcat fade` 查看当前值，`/mapcat fade 0` 关闭淡化。设置立即生效并跨登录保存。
- 在内置世界地图上，对准副本或团队副本入口按 **A** 不再打开详情或缩放地图，光标也会留在原处。仍可用鼠标左键查看入口详情。

**2026-12-29 · 追踪任务排序**

- 非战斗时，在手柄任务列表按 **十字键 →**，可将追踪栏中的任务按等级从低到高排列。同等级任务保持原有顺序，地图任务列表的分区不变。从地图按 **→** 返回列表不会触发排序。

**2026-12-28 · 插件兼容与操作修复**

- 内置手柄地图支持 Questie 共享图层。放大到 2.5 倍起显示任务图标，沿用 Questie 的筛选设置。开图后可用 `/mapcat diag` 检查图层状态。
- 当 **M** 原本绑定世界地图时，双肩组合键会跟随 DungeonNav 等插件对 **M** 的临时接管。战斗中沿用战前绑定，脱战后更新。可用 `/mapcat status` 查看当前目标。
- 修复按 **R3** 回到人物位置时同时触发原生地图标记的问题。
- 修复选中任务行时可能出现的受限控件访问错误，以及任务和分区菜单被挤成一条线的问题。

### 0.4.2 · 战斗中快捷开图 · 2026-12-27

- 战斗内外都能用双肩键加左侧面键（如 **LB + RB + X**）打开地图。组合键使用原生快捷栏，不改动永久键位。
- 战斗中修改快捷键开关，脱战后自动生效。`/mapcat status` 可查看快捷键是否可用、已绑定或受限。

### 0.4.1 · Beta · 2026-12-27

- 战斗中仍可在内置手柄地图上平移、缩放、按 **R3** 回中、预览任务、查看光标坐标和图标详情。无法获取准确位置时，地图保持原位。
- 战斗中保留任务高亮和非受保护控件上的单列奖励布局，跟随原生任务选择，不改写导航目标。脱战后恢复导航增强。
- 此版的双肩组合键开图和试穿仍限非战斗使用。

### 0.4.0 · Beta · 2026-12-27

- 安装包改为独立运行，无需另装 OpenMap。完整版包含 Santiago Reyes 绘制的 15 张副本地图（覆盖 8 个副本）、外围海图和 11 处区域补图。
- 可在「选项 → 插件 → MapCat」或通过 `/mapcat shortcut on`、`/mapcat shortcut off` 切换开图快捷键。关闭后恢复原生双肩键操作，不影响地图导航。
- 手柄提示、设置、地图标注、副本和首领的备用名称、帮助及状态信息随中英文客户端切换。飞行点仍按角色记录。

### 0.3.10 · 2026-12-27

- 在插件列表和地图菜单中加入橘猫抱地图的图标。
- 问题反馈改为指向 MapCat 项目，补充当时所需的 OpenMap 素材说明，并加入可重复生成相同 ZIP 的打包脚本。飞行点记录和手柄操作与 0.3.9 相同。

### 0.3.9 · 飞行点记录

- 手柄和鼠标统一使用 OpenMap 的飞行点判断方式。MapCat 为每个角色单独保存已学航线。
- **从 0.3.8 或更早版本升级**：请在两个大陆各找一位飞行管理员，打开一次航线图即可同步，无需实际起飞。

### 0.3.0–0.3.8 · 早期版本

早期日志将这些版本合并记录，未区分每项功能首次出现的小版本。

- 加入手柄快捷开图和 **R3** 回中。普通开图时先看人物位置，不再自动跳到第一条任务。
- 支持用右摇杆逐行选择任务，从详情返回时恢复之前选中的任务。
- 物品奖励改为单列显示，标注装备类型，并支持在试衣间预览装备。
- 插件安装包与角色存档分离，不随包分发角色数据。

## English

### 0.5.4 · Opening the map in combat · 2027-01-02

- Fixed an “Interface action failed because of an AddOn” warning that could appear when opening the gamepad map in combat. MapCat prepares the quest pane before combat and avoids triggering native navigation refreshes when adding map layers and quest rows.
- Fixed overlapping text from the native quest log and the MapCat pane. In combat, press **B** to return from details to the list, then **B** again to close the map directly.

### 0.5.3 · Combat quest log fixes · 2027-01-01

- Fixed layout and gamepad navigation issues in combat. The window now shows the map and a single MapCat quest pane that switches between the list and details. Three columns return automatically after combat.
- **In combat**, press **A** on a quest for details, **B** to return to the same row and scroll position, and **B** again to close the map. The row highlight remains, but search and the jumping navigation arrow are hidden. **X** (focus) and **Y** (options) are disabled in both quest views.
- **Out of combat**, press **Right** or **A** for details, **Left** to return to the list, or **B** to close the map directly. Updated the prompts, extended the detail outline around the scrollbar, and added vertical padding inside the list footer.

### 0.5.2 · Polestar navigation · 2027-01-01

- Fixed Polestar routes appearing only on the minimap. The built-in gamepad map provides `OpenMapAPI` position and view queries without requiring OpenMap or replacing an existing API.

### 0.5.1 · Battleground maps · 2027-01-01

- Fixed the built-in seamless map covering the native battleground map. Both quest panes remain available in windowed mode. With the map focused, the game handles **R3** and **Y**.
- Selecting a quest in a battleground updates its details without moving the map. Leaving restores the seamless map and your previous quest preview setting.

### 0.5.0 · Three-column map and quest log · 2026-12-31

- Windowed mode shows the **world map, quest list and quest details** side by side. Select a quest to preview objectives, progress and rewards. Zone headers hide the details pane. Full screen remains map-only.
- **Control change:** On a quest row, press **A** or **D-pad right** to enter details. **B / Left** returns to the same row and scroll position. Sorting has moved to **Y → Sort tracker by level** in the list and only changes the tracker order.
- The list’s **Y** menu also lets you untrack all or track all eligible quests up to the game limit. In details, **Y** acts on the current quest only. Collapsed zones are saved per character. Searches and tracker links reveal matching quests temporarily.
- The redesigned quest panes use the game’s artwork, controller icons, focus outlines and sounds. A `+` after the level marks elite quests. Blue and green entrance icons identify dungeon and raid quests, respectively.
- In details, scroll with the right stick, select item rewards with **Up/Down** and press **Right** to try on compatible gear. XP and money appear separately and do not take focus.
- Both windowed and full-screen maps hide the stock heading and show player coordinates on the left of the title bar, even without Questie. The seamless map no longer offers the **Y** area menu. **Right** still returns to the list from the map.

### 0.4.3 · Map transparency and quest sorting · 2026-12-31

**2026-12-30 · Map transparency and dungeon entrances**

- The built-in gamepad map fades while walking, running, auto-running or riding. It stays opaque when stopped or on a flight path. The keyboard and mouse map is unchanged.
- Adjust **Map transparency while moving** under **Options → AddOns → MapCat** (0–90% in 5% steps, default 50%). Check the setting with `/mapcat fade` or disable fading with `/mapcat fade 0`. Changes take effect immediately and persist across logins.
- Pressing **A** over a dungeon or raid entrance on the built-in world map leaves the cursor, map position and zoom unchanged. Left-click with the mouse to open entrance details.

**2026-12-29 · Watched quest sorting**

- Out of combat, press **D-pad right** in the gamepad quest list to sort the tracker by level, lowest first. Ties keep their original order. Map categories stay unchanged, and returning from the map with **D-pad right** does not trigger a sort.

**2026-12-28 · Compatibility and fixes**

- The built-in gamepad map shows Questie shared-layer icons from 2.5× zoom and respects Questie's filters. Open the map and run `/mapcat diag` to check the layer.
- If **M** is bound to the world map, the gamepad shortcut follows temporary overrides such as DungeonNav's. Binding changes during combat apply afterward. Check the current target with `/mapcat status`.
- Fixed a native map ping that could fire when pressing **R3** to recenter.
- Fixed a restricted UI access error when focusing quest rows and a layout conflict that collapsed quest and category menus.

### 0.4.2 · Open the map in combat · 2026-12-27

- Open the map with both bumpers and the left face button in or out of combat. The shortcut follows the native shortcut bar and does not change permanent bindings.
- Changes to the shortcut option made during combat apply after combat ends. `/mapcat status` reports binding availability and blocked actions.

### 0.4.1 · Beta · 2026-12-27

- Keep R3 recentering, map movement, quest previews, cursor readouts and pin details active in the built-in gamepad map during combat. Ignore unavailable position data instead of guessing.
- Observe native quest movement without changing navigation targets in combat. Keep quest highlights and single-column reward visuals on unprotected frames; restore navigation after combat.
- The double-bumper shortcut and dressing room remain out of combat only.

### 0.4.0 · Beta · 2026-12-27

- Standalone packaged builds now use MapCat's own textures and live client zone layers. No OpenMap installation required. The full build includes 15 hand-painted maps for eight dungeons, the ocean chart and eleven terrain fills by Santiago Reyes.
- New gamepad shortcut option under Options → AddOns → MapCat and `/mapcat shortcut on|off`. Opting out restores the native double-bumper action without switching off map navigation.
- Chinese and English controller hints, settings, map labels, fallback dungeon and boss names, help and status follow the client locale.
- Flight learning remains per character and unchanged from 0.3.10.

### 0.3.10 · 2026-12-27

- Added the orange tabby and folded map icon to the AddOns list and map menu.
- Pointed issue reports to MapCat, documented the OpenMap media requirement and added a reproducible ZIP builder.
- Flight learning and controls are unchanged from 0.3.9.

### 0.3.9 · Flight records

- Restored OpenMap’s flight master logic for both mouse and controller. Flight records use a separate per-character key in MapCat. After upgrading from 0.3.8 or earlier, open a flight map on each continent. No flight is required.

### 0.3.0–0.3.8 · Early builds

The original notes group these builds together without assigning individual changes to specific versions.

- Added the controller map shortcut and R3 recentering. Opening the map no longer previews the first quest automatically.
- Added sequential stick navigation, return-to-quest focus, a single column for item rewards, equipment type labels and dressing-room previews.
- Separated add-on distribution from character-specific state.

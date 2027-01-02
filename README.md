<img src="MapCat.png" width="132" align="right" alt="抱着折叠地图的橘猫" />

# MapCat

用手柄在《魔兽世界：无限》的原生地图里看路线、翻任务、试装备。开图先看自己，选中任务再看目标，按 **←** 回到刚才那一行，按 **B** 关闭地图。

**v0.5.4** · WoW Forever `1.60.1` · Interface `16001` · 中文 / English · [English](#english) · [完整说明](MapCat/README.md) · [更新日志](CHANGELOG.md)

## 安装

**独立运行，无需安装 OpenMap。** 本仓库包含完整的地图贴图，包括 8 个副本的 15 张手绘地图、外围海图和 11 处区域补图。

1. 完全退出游戏，从 [最新发布页](https://github.com/Cat-Forever/MapCat-Forever/releases/latest) 下载 `MapCat-版本号-Forever.zip`，将压缩包里的 **`MapCat`** 文件夹解压到 `_forever_/Interface/AddOns/`。
2. 确认 `AddOns/MapCat/MapCat.toc` 与 `AddOns/MapCat/Media/Textures/` 都存在。
3. 重启游戏，启用 MapCat 和原生手柄界面。Questie 和 Polestar 均可选。如果同时启用了 OpenMap，MapCat 会让它负责绘图，避免重复渲染。

内置地图提供 `OpenMapAPI` 坐标和手柄视图接口。Polestar 自行绘制路线和图钉，并控制何时显示。

在「选项 → 插件 → MapCat」取消勾选「使用 LB + RB + X 打开地图」，或输入 `/mapcat shortcut off`，即可保留原生操作。`/mapcat shortcut on` 恢复。界面自动跟随中英文客户端。

内置手柄地图可在同一页调整「移动时地图透明度」（0%–90%，默认 50%）。输入 `/mapcat fade 0` 可关闭淡化。停步或乘坐飞行路线时地图始终不透明。

## 拿起手柄

非战斗时，手柄窗口为 **世界地图｜任务列表｜任务详情** 三列。MapCat 用游戏内的任务日志美术绘制中、右两列。选择任务立即预览详情。原生焦点边框（默认金色）标出当前操作列，切换地图、列表和详情时有提示音。进入详情后，任务行保留底色，箭头在选择物品奖励时再出现。全屏模式仍只显示地图。

**战斗中**，窗口切换为 **地图｜MapCat 任务栏** 两列。右栏先显示列表，选中任务按 **A** 查看详情，按 **B** 回到原任务行，在列表再按 **B** 关闭地图。战斗中隐藏搜索框和导航箭头，列表和详情均停用 X 聚焦和 Y 选项。脱战后自动恢复三列。

**战场内**，左栏显示原生战场地图，任务栏仍可用。选中任务不会移动战场地图。离开战场后自动恢复无缝地图和原有预览设置。

任务列表的等级标记：`[42+]` 表示 42 级精英任务，蓝色入口图标表示地下城，绿色表示团本。

| 在哪里 | 操作 | 效果 |
| --- | --- | --- |
| 游戏中 | LB + RB + X / L1 + R1 + □ / L + R + Y | 战斗内外均可打开地图；不改永久键位 |
| 任务列表 | 十字键 ↑↓ 或右摇杆上下 | 按屏幕顺序逐行选择；停留片刻预览有精确位置的任务 |
| 战斗中任务栏 | A / B | 查看详情 / 返回列表（列表中按 B 关图） |
| 非战斗任务行 | A 或十字键 → | 进入任务详情，右栏提示「→ 查看详情」 |
| 分区标题 | A | 展开或收起，按角色记住折叠状态 |
| 非战斗任务列表或分区 | Y | 打开选项；末尾为「等级排序追踪」「取消所有追踪」「追踪所有」 |
| 非战斗任务详情 | Y | 在右列打开当前任务的选项，不含追踪栏的批量操作 |
| 任务详情 | 右摇杆上下 / 十字键 ↑↓ | 分别滚动正文、查看奖励；经验和金币不占焦点 |
| 装备奖励 | 十字键 → | 显示「试穿」时打开原生试衣间，不领取物品 |
| 非战斗任务详情 | 十字键 ← | 返回查看前的任务及滚动位置 |
| 非战斗任务详情 | B | 直接关闭地图 |
| 任务列表 | 十字键 ← | 切到地图，左摇杆移动光标，右摇杆上下缩放；无缝地图不再使用「Y 更多」 |
| 地图 | R3 / 十字键 → | 保持倍率回到人物位置 / 返回任务栏 |

全局视图隐藏密集的交通标记，放大后逐步显示副本、飞行点、港口和飞艇。地图标题栏左侧显示玩家在当前区域的坐标，光标旁则显示光标所在区域的坐标。飞行点按角色记忆；首次使用建议在两个大陆分别打开一次飞行管理员的航线图，不必起飞。

`/mapcat` 查看帮助；`/mapcat stick`、`/mapcat preview`、`/mapcat coords` 分别切换摇杆逐行选择、任务预览、光标坐标提示。战斗中保留内置地图缩放、平移、R3、任务预览、坐标和标识。双肩键开图支持战斗，战斗中更改快捷键设置会在脱战后生效。试穿和受保护的导航修改仍限非战斗使用。

## English

MapCat is a gamepad map and quest log add-on for **WoW Forever 1.60.1**. It keeps Blizzard’s map frame and adds a continuous zoomable map, one-row-at-a-time quest selection, reward browsing and gear previews. Controls and help follow the client language (Chinese or English).

The full build includes hand-drawn dungeon floors, ocean chart textures and terrain fills. Download the `MapCat-<version>-Forever.zip` asset from the [latest release](https://github.com/Cat-Forever/MapCat-Forever/releases/latest) and extract the `MapCat` folder into `_forever_/Interface/AddOns/`. Restart the client, enable MapCat and select the native gamepad UI. OpenMap is not required. Questie is optional. Turn off **Open the map with LB + RB + X** under Options → AddOns → MapCat or use `/mapcat shortcut off` to retain the native action. Use `/mapcat shortcut on` to restore it.

Open the map in or out of combat with both bumpers and the left face button. In combat, MapCat shows the map and one quest pane. Press A for details, B to return to the list, and B again to close the map. Search and the navigation arrow are hidden in combat, and X (focus) and Y (options) are disabled in both quest views. Out of combat, the map automatically returns to three columns: map, quest list and details. Move through quests with D-pad up/down or the right stick. Press A or D-pad right on a quest for details, then D-pad left to return to the same row or B to close the map. Your character’s coordinates stay on the left of the title bar, independently of the cursor. The native focus border follows the active pane, with a sound when switching between map, list and details. Collapsed zones are saved per character. In the list, press Y to sort the tracker by level, untrack all, or track all eligible quests up to the game limit. In details, Y opens options for the current quest only. From the list, press left for the map, use the right stick to zoom, and click R3 to recenter. On a quest detail page, the right stick scrolls text, up/down selects rewards, and right previews dressable gear. The built-in map, R3, quest previews and visual overlays stay active in combat when location data is available. Protected navigation changes and try-on remain out of combat only. Visit a flight master on each continent to populate that character’s flight list.

The built-in map provides `OpenMapAPI` position and gamepad view queries. Polestar draws its own routes and pins and controls when they appear.

In battlegrounds, the built-in renderer leaves the native map visible alongside the quest log. Selecting a quest does not move the map. Leaving restores the seamless map and your preview preference.

Adjust **Map transparency while moving** under Options → AddOns → MapCat (0–90%, default 50%). Use `/mapcat fade 0` to disable fading. The built-in gamepad map stays opaque when stopped or on a flight path.

## Packaging and credits

Run `python tools/package.py` (Python 3.9+) for the full `dist/MapCat-0.5.4-Forever.zip`. The optional `--review` variant omits the hand-drawn layers for comparison. The builder verifies the texture manifest and only reads the checkout, never game installations or saved variables. No Python is needed to play.

**地图美术 / Artwork:** 手绘副本地图、海图和区域补图作者为 [Santiago Reyes](https://sreyesmaps.com/post/proyecto-atlas-de-azeroth-forever)。请保留原始水印、游戏内署名及来源声明。Hand-drawn dungeon maps, chart and terrain fills by Santiago Reyes. Game artwork by Blizzard Entertainment. Neither is covered by the code's MIT license. See [asset credits](MapCat/Media/NOTICE.md) and the [upstream texture notice](MapCat/Media/Textures/Forever/NOTICE.md).

- [OpenMap](https://github.com/openmap-world/openmap) by jigrobbulus and the OpenMap contributors: adapted map renderer and data in `MapCat/Atlas/`, distributed under the [original MIT license](MapCat/Atlas/LICENSE.txt). Chinese adaptation: 夜月. MapCat adds its own gamepad navigation and stores its own settings. This is not an official OpenMap release.
- The orange tabby icon adapts the [ChatCat](https://github.com/Cat-Forever/ChatCat-Forever) mascot from the Cat-Forever series. Rights to MapCat-original material are reserved; third-party terms remain unchanged.
- [Report a problem](https://github.com/Cat-Forever/MapCat-Forever/issues). Include the game build, your controller and steps to reproduce. Please redact character names and do not submit saved-variable files.

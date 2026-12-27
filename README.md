<img src="MapCat.png" width="132" align="right" alt="抱着折叠地图的橘猫" />

# MapCat

用手柄在《魔兽世界：无限》的原生地图里看路线、翻任务、试装备。开图先看自己，选中任务再看目标，按 **B** 回到刚才那一行。

**v0.3.10** · WoW Forever `1.60.1` · Interface `16001` · 简体中文 · [English](#english) · [完整说明](MapCat/README.md)

## 安装

> **需安装 [OpenMap 的 Forever 版](https://www.curseforge.com/wow/addons/openmap)，请保留其 `Media` 目录。** MapCat 不包含地图美术素材。游戏内启用 MapCat、停用 OpenMap，使用游戏自带的手柄界面。Questie 可选。

1. 退出游戏。在 `_forever_/Interface/AddOns/` 中保留 `OpenMap/Media/`。
2. 下载 [MapCat 源码 ZIP](https://github.com/Cat-Forever/MapCat-Forever/archive/refs/heads/main.zip)，解压后只复制里面的 **`MapCat`** 文件夹，不要复制外层 `MapCat-Forever-main`。如果使用打包版，直接解压到 `AddOns`。
3. 确认 `AddOns/MapCat/MapCat.toc` 存在。进游戏后开图，输入 `/mapcat status`，应显示「MapCat 内置全局」。

OpenMap 只需提供贴图。如果同时启用了它，MapCat 会让它负责地图绘制，手柄地图的表现取决于 OpenMap 自身设置。适配基线是 OpenMap 0.8.19.2.1 汉化精简版，其他版本的贴图目录可能不同。

## 拿起手柄

| 在哪里 | 操作 | 效果 |
| --- | --- | --- |
| 游戏中 | LB + RB + X / L1 + R1 + □ / L + R + Y | 非战斗时打开地图；不改永久键位 |
| 任务列表 | 十字键 ↑↓ 或右摇杆上下 | 按屏幕顺序逐行选择；停留片刻预览有精确位置的任务 |
| 任务详情 | 右摇杆上下 / 十字键 ↑↓ | 分别滚动正文、查看奖励；经验和金币不占焦点 |
| 装备奖励 | 十字键 → | 显示「试穿」时打开原生试衣间，不领取物品 |
| 任务详情 | B | 返回查看前的任务及滚动位置 |
| 列表或详情 | 十字键 ← | 切到地图，左摇杆移动光标，右摇杆上下缩放 |
| 地图 | R3 / 十字键 → | 保持倍率回到人物位置 / 返回任务栏 |

全局视图隐藏密集的交通标记，放大后逐步显示副本、飞行点、港口和飞艇。光标旁只显示可识别区域的本地坐标。飞行点按角色记忆；首次使用建议在两个大陆分别打开一次飞行管理员的航线图，不必起飞。

`/mapcat` 查看帮助；`/mapcat stick`、`/mapcat preview`、`/mapcat coords` 分别切换摇杆逐行选择、任务预览、坐标提示。战斗期间部分手柄增强会暂停。

## English

MapCat is a gamepad map and quest log add-on for **WoW Forever 1.60.1**. It keeps Blizzard’s map frame and adds a continuous zoomable map, one-row-at-a-time quest selection, reward browsing and gear previews. The controls and messages target the Simplified Chinese client.

Install **OpenMap for Forever** for its map textures, leave `OpenMap/Media/` in place, and disable OpenMap in the in-game AddOns list. Copy the inner `MapCat/` folder to `_forever_/Interface/AddOns/`, enable MapCat and select the native gamepad UI. Questie is optional.

Outside combat, open the map with both bumpers and the left face button. Move through quests with D-pad up/down or the right stick. Press left for the map, use the right stick to zoom, and click R3 to recenter. On a quest detail page, the right stick scrolls text, up/down selects rewards, and right previews dressable gear. B restores the original quest row. Visit a flight master on each continent to populate that character’s flight list.

## Packaging and credits

Run `python tools/package.py` with Python 3.9+ to build `dist/MapCat-0.3.10-Forever.zip`. The builder reads the add-on manifest in this checkout, never a game installation. No Python is required to play.

- [OpenMap](https://github.com/openmap-world/openmap) by jigrobbulus and the OpenMap contributors: adapted map renderer and data in `MapCat/Atlas/`, distributed under the [original MIT license](MapCat/Atlas/LICENSE.txt). Chinese adaptation: 夜月. MapCat adds its own gamepad navigation and stores its own settings. This is not an official OpenMap release.
- The orange tabby icon adapts the [ChatCat](https://github.com/Cat-Forever/ChatCat-Forever) mascot from the Cat-Forever series. Rights to MapCat-original material are reserved; third-party terms remain unchanged.
- [Report a problem](https://github.com/Cat-Forever/MapCat-Forever/issues). Include the game build, your controller and steps to reproduce. Please redact character names and do not submit saved-variable files.

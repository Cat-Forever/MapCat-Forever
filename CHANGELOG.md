# Changelog

## 0.4.2

- Open the map with both bumpers and the left face button in or out of combat. The shortcut follows the native shortcut bar and does not change permanent bindings.
- Changes to the shortcut option made during combat apply after combat ends. `/mapcat status` reports binding availability and blocked actions.

## 0.4.1 · Beta

- Keep R3 recentering, map movement, quest previews, cursor readouts and pin details active in the built-in gamepad map during combat. Ignore unavailable position data instead of guessing.
- Observe native quest movement without changing navigation targets in combat. Keep quest highlights and single-column reward visuals on unprotected frames; restore navigation after combat.
- The double-bumper shortcut and dressing room remain out of combat only.

## 0.4.0 · Beta

- Standalone packaged builds now use MapCat's own textures and live client zone layers. No OpenMap installation required. The default full build includes hand-painted maps for eight dungeons, the ocean chart and eleven terrain fills by Santiago Reyes.
- New gamepad shortcut option under Options → AddOns → MapCat and `/mapcat shortcut on|off`. Opting out restores the native double-bumper action without switching off map navigation.
- Chinese and English controller hints, settings, map labels, fallback dungeon and boss names, help and status follow the client locale.
- Flight learning remains per character and unchanged from 0.3.10.

## 0.3.10

- Added the orange tabby and folded map icon to the AddOns list and map menu.
- Pointed issue reports to MapCat, documented the OpenMap media requirement and added a reproducible ZIP builder.
- Flight learning and controls are unchanged from 0.3.9.

## 0.3.9

- Restored OpenMap’s flight master logic for both mouse and controller. Flight records use a separate per-character key in MapCat. Open a flight map on each continent after upgrading from 0.3.8 or earlier.

## 0.3.0–0.3.8

- Added the controller map shortcut and R3 recentering. Opening the map no longer previews the first quest automatically.
- Added sequential stick navigation, return-to-quest focus, a single column for item rewards, equipment type labels and dressing-room previews.
- Separated add-on distribution from character-specific state.

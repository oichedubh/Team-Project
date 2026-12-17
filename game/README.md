# Game code (Godot 4.8)

The game is built with [Godot](https://godotengine.org), a free game engine, using its own language, GDScript.

## Try it

1. Download Godot 4.8 (the standard version, not ".NET") from https://godotengine.org/download and unzip it. No installer needed.
2. Open Godot. In the Project Manager, click **Import**, pick this `game` folder (the one with `project.godot` in it), then **Import & Edit**.
3. Press **F5** (or the ▶ Play button, top right) to run the game.

On first launch, pick a class (Knight, Ranger or Alchemist). The hero then fights by themselves. Click the upgrade buttons to spend coins, click the enemy for a small "cheer" hit, press **Class** to switch class (it happens when the current wave ends), and press **Esc** to pause. Progress saves every 10 seconds and when you close the window. From wave 5 you can unlock special powers in the panel; their rings fill up until they fire. When you come back after closing the game, a pop-up gives you the coins your hero earned while you were away. Monsters sometimes drop gear (bosses always do). Press **Gear** to open the equipment screen: the hero's 15 slots, bags, and the inventory grid. Hover over an item to see its stats and attributes, click it to equip it, right-click for more options. Green and red arrows show whether an item beats what's worn. Buy more bags with coins in the empty bag slots.

## Where things are

| Path | What it is |
|------|------------|
| `scripts/game_settings.gd` | **Every number in the game** (stats, costs, timings) and the on-screen theme words. Tune the game here. |
| `scripts/game_state.gd` | The player's progress (coins, wave, best wave, class, upgrade levels) and saving/loading it. Loaded automatically as `Game`, so any script can use it. |
| `data/classes/*.tres` + `scripts/hero_class.gd` | One data file per hero class with its starting stats. Open one in Godot to edit it in the Inspector. |
| `scripts/class_picker.gd` | The "Choose your hero" screen. |
| `scenes/fighter.tscn` + `scripts/fighter.gd` | One fighter (box, name, health bar, attack timer). Used for both the hero and the enemy. |
| `scripts/battle.gd` | The arena: fights, waves, bosses, losing and dropping back, special power timers, cheer clicks, floating numbers. |
| `scripts/hud.gd` | The top bar. |
| `scripts/upgrade_panel.gd` | The upgrade buttons and special power slots with cooldown rings (made from the lists in `game_settings.gd`). |
| `scripts/pause_menu.gd` | The Esc menu. |
| `scripts/away_popup.gd` | The "While you were away" pop-up. |
| `scripts/equipment_menu.gd` + `scripts/item_cell.gd` | The equipment and inventory screen (Gear button), and the item squares with their tooltips. Gear numbers are in `game_settings.gd`; equipping, drops, bags and selling are in `game_state.gd`. |
| `scenes/main.tscn` | The screen layout: top bar, arena on the left, upgrade panel on the right, pause menu. |
| `scripts/sound.gd` | Sound effects and music. Loaded automatically as `Sound`, so any script can call `Sound.play("coin_clink")`. |
| `ui/theme.tres` | The wooden button look, used by every button in the game. |
| `assets/` | Steve's pictures and sounds. `docs/ASSETS.md` lists them all. |
| `tests/run_tests.gd` | Automatic checks of the rules (see below). |

The code says "hero" and "enemy" rather than naming a theme, so a re-theme mostly means changing the names, pictures and sounds listed in `game_settings.gd` and `data/classes/`.

## Where the save file is

`user://save.json`. On Windows that's `%APPDATA%\Godot\app_userdata\Gatewarden\save.json`; on a Mac, `~/Library/Application Support/Godot/app_userdata/Gatewarden/save.json`. Delete it to start a brand-new game.

## Automatic checks

From the repository's top folder, with Godot on your command line as `godot`:

```
godot --headless --path game --fixed-fps 60 -s res://tests/run_tests.gd
```

"Headless" means without a window. It plays the game at top speed and prints `PASS` or `FAIL` for each rule.

Files ending in `.uid` and `.import` are made by Godot. Commit them, but don't edit them. The `.godot/` folder is a cache and is ignored by git.

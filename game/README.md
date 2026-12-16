# Game code (Godot 4.8)

The game is built with [Godot](https://godotengine.org), a free game engine, using its own language, GDScript.

## Try it

1. Download Godot 4.8 (the standard version, not ".NET") from https://godotengine.org/download and unzip it. No installer needed.
2. Open Godot. In the Project Manager, click **Import**, pick this `game` folder (the one with `project.godot` in it), then **Import & Edit**.
3. Press **F5** (or the ▶ Play button, top right) to run the game.

The hero fights by themselves. Click the upgrade buttons to spend coins, click the enemy for a small "cheer" hit, and press **Esc** to pause.

## Where things are

| Path | What it is |
|------|------------|
| `scripts/game_settings.gd` | **Every number in the game** (stats, costs, timings) and the on-screen theme words. Tune the game here. |
| `scripts/game_state.gd` | The player's progress: coins, wave, best wave, upgrade levels. Loaded automatically as `Game`, so any script can use it. |
| `scenes/fighter.tscn` + `scripts/fighter.gd` | One fighter (box, name, health bar, attack timer). Used for both the hero and the enemy. |
| `scripts/battle.gd` | The arena: fights, waves, bosses, losing and dropping back, cheer clicks, floating damage numbers. |
| `scripts/hud.gd` | The top bar. |
| `scripts/upgrade_panel.gd` | The upgrade buttons (made from the list in `game_settings.gd`) and locked special power slots. |
| `scripts/pause_menu.gd` | The Esc menu. |
| `scenes/main.tscn` | The screen layout: top bar, arena on the left, upgrade panel on the right, pause menu. |
| `tests/run_tests.gd` | Automatic checks of the rules (see below). |

The code says "hero" and "enemy" rather than naming a theme, so a re-theme mostly means changing words and colours in `game_settings.gd`.

## Automatic checks

From the repository's top folder, with Godot on your command line as `godot`:

```
godot --headless --path game --fixed-fps 60 -s res://tests/run_tests.gd
```

"Headless" means without a window. It plays the game at top speed and prints `PASS` or `FAIL` for each rule.

Files ending in `.uid` and `.import` are made by Godot. Commit them, but don't edit them. The `.godot/` folder is a cache and is ignored by git.

# Game code (Godot 4.8)

The game is built with [Godot](https://godotengine.org), a free game engine, using its own language, GDScript.

## Try it

1. Download Godot 4.8 (the standard version, not ".NET") from https://godotengine.org/download and unzip it. No installer needed.
2. Open Godot. In the Project Manager, click **Import**, pick this `game` folder (the one with `project.godot` in it), then **Import & Edit**.
3. Press **F5** (or the ▶ Play button, top right) to run the game.
4. Arrow keys or WASD move the yellow square. P pauses.

## What's in here

| Path | What it is |
|------|------------|
| `project.godot` | Project settings: window size, starting scene, and the input actions (`move_left`, `pause`, ...) that map keys to names. |
| `scenes/main.tscn` | The main scene: background, player and a "Paused" label. Open it in the editor to see the node tree. |
| `scripts/main.gd` | Game-wide logic, for now just pause. |
| `scripts/player.gd` | Player movement. Its `speed` shows in the Inspector, so you can tune it without code. |
| `icon.svg` | Placeholder project icon. |

Files ending in `.uid` and `.import` are made by Godot. Commit them, but don't edit them. The `.godot/` folder is a cache and is ignored by git.

This is a starter skeleton. The real gameplay will follow Paul's design in `docs/GAME_DESIGN.md`.

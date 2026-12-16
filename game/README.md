# Game code (Godot 4.8)

The game is built with [Godot](https://godotengine.org), a free game engine, using its own language, GDScript.

## Try it

1. Download Godot 4.8 (the standard version, not ".NET") from https://godotengine.org/download and unzip it. No installer needed.
2. Open Godot. In the Project Manager, click **Import**, pick this `game` folder (the one with `project.godot` in it), then **Import & Edit**.
3. Press **F5** (or the ▶ Play button, top right) to run the game.
4. For now you'll see a "Cape Camp" title. Esc pauses.

## What's in here

| Path | What it is |
|------|------------|
| `project.godot` | Project settings: window size, starting scene, and the input actions (for now just `pause` on Esc) that map keys to names. |
| `scenes/main.tscn` | The main scene: background, title and a "Paused" label. Open it in the editor to see the node tree. |
| `scripts/main.gd` | Game-wide logic, for now just pause. |
| `icon.svg` | Placeholder project icon. |

Files ending in `.uid` and `.import` are made by Godot. Commit them, but don't edit them. The `.godot/` folder is a cache and is ignored by git.

This is a starter skeleton. The real gameplay will follow Paul's design for **Cape Camp** in `docs/GAME_DESIGN.md`. The window is still 800×450 until the screen size is decided.

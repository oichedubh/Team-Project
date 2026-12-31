# Game code (Godot 4.8)

The game is built with [Godot](https://godotengine.org), a free game engine, using its own language, GDScript.

## Try it

1. Download Godot 4.8 (the standard version, not ".NET") from https://godotengine.org/download and unzip it. No installer needed.
2. Open Godot. In the Project Manager, click **Import**, pick this `game` folder (the one with `project.godot` in it), then **Import & Edit**.
3. Press **F5** (or the ▶ Play button, top right) to run the game.

The game opens on a **start menu** of 9 game boxes: box 1 is Gatewarden, box 2 is Snake, box 3 is Brick Smash, box 4 is Runestack (a falling-block puzzle), box 5 is The Tower (idle tower defence), box 6 is Polyglow (a match-3 puzzle), box 7 is Lanternmoor (a top-down RPG) and the rest are locked for future games. Clicking Gatewarden opens Gatewarden's title screen: **Continue** (shown when there's a save), **New game** and **Load game** (3 save slots; starting over in a used slot asks first), **Settings** (music, sound effect and voice volumes; window size and full screen; keyboard and controller bindings) and **All games**. Settings and **Main menu** are also in the Esc menu. On a new game, pick a class (Knight, Ranger or Alchemist). The hero then fights by themselves. Click the upgrade buttons to spend coins, click the enemy for a small "cheer" hit, use the menu down the left side to open screens, and press **Esc** to pause. **Class** switches class (it happens when the current wave ends); **Character** shows your hero's stats, level, XP and skills; **Settings** opens the pause menu. Locked buttons (Missions, Blacksmith and so on) are coming later. Beating monsters gives XP, and each class levels up separately (levels don't change stats yet). Progress saves every 10 seconds and when you close the window. From wave 5 you can unlock special powers in the panel; their rings fill up until they fire. When you come back after closing the game, a pop-up gives you the coins your hero earned while you were away. Monsters sometimes drop gear (bosses always do). Press **Equipment** in the side menu to open the equipment screen (its green number is how many items are in the bag): the hero's 15 slots, bags, and the inventory grid. Hover over an item to see its stats and attributes, click it to equip it, right-click for more options. Green and red arrows show whether an item beats what's worn. Buy more bags with coins in the empty bag slots. Armour pieces (helm, shoulders, chest, bracers, gloves, pants, boots) drop as **light** (a little Armour plus an Energy shield), **medium** (some Armour plus Evasion) or **heavy** (lots of Armour). Armour cuts each monster hit, Evasion gives a chance to dodge a hit, and the Energy shield (the blue bar under the hero's health) soaks up damage first, is full at the start of each fight and refills after 2 s without a hit. The Character screen shows your totals and what they do against the current wave. Uncommon and better gear rolls random **mods** (attributes, like "[4/10] +6% Damage") from a list of 23: damage, attack speed, melee / ranged / magic damage, elemental, fire, cold and lightning damage, damage over time, critical chance and damage, accuracy, life steal, health, health regen, evasion, energy shield, thorns, Strength, Dexterity, Intelligence and Skill level. Each class fights in one style (Knight melee, Ranger ranged, Alchemist magic), and only that style's damage mods help it. Hover a stat on the Character screen to see what it does; `GEAR_ATTRIBUTES` in `game_settings.gd` has the numbers.

## Where things are

| Path | What it is |
|------|------------|
| `scripts/game_settings.gd` | **Every number in the game** (stats, costs, timings) and the on-screen theme words. Tune the game here. |
| `scripts/game_state.gd` | The player's progress (coins, wave, best wave, class, upgrade levels) and saving/loading it. Loaded automatically as `Game`, so any script can use it. |
| `data/classes/*.tres` + `scripts/hero_class.gd` | One data file per hero class with its starting stats. Open one in Godot to edit it in the Inspector. |
| `scenes/start_menu.tscn` + `scripts/start_menu.gd` | The start menu: 9 game boxes, made from `START_MENU_GAMES` in `game_settings.gd`. This is the scene the game opens on. |
| `scenes/snake_menu.tscn` + `scripts/snake_menu.gd` | Game 2, Snake's own menu (box 2 on the start menu): Normal game, Level select, Maze, Options, Back. The choice is passed on in `scripts/snake_mode.gd`, which also keeps Snake's options and level progress. |
| `scenes/snake.tscn` + `scripts/snake_game.gd` | Snake's game screen: timing, pause, game over and level complete boxes. Rules are in `scripts/snake_rules.gd`, drawing in `scripts/snake_board.gd`, levels and the maze in `scripts/snake_levels.gd`, numbers in `game_settings.gd`. Design: `docs/SNAKE_DESIGN.md`. |
| `scenes/bricks.tscn` + `scripts/bricks_game.gd` | Game 3, Brick Smash (box 3 on the start menu): the screen, controls, pause, level cleared and game over boxes. Rules and ball physics are in `scripts/bricks_rules.gd`, drawing in `scripts/bricks_board.gd`, numbers and level layouts in `game_settings.gd`. Design: `docs/BRICKS_DESIGN.md`. |
| `scenes/runestack.tscn` + `scripts/runestack_game.gd` | Game 4, Runestack (box 4 on the start menu), a falling-block puzzle: the screen, timing, controls, pause and game over boxes. Rules are in `scripts/runestack_rules.gd`, drawing in `scripts/runestack_board.gd` and `scripts/runestack_preview.gd`, numbers in `game_settings.gd`. Design: `docs/RUNESTACK_DESIGN.md`. |
| `scenes/tower.tscn` + `scripts/tower_game.gd` | Game 5, The Tower (box 5 on the start menu), idle tower defence: the screen (its main menu, with difficulty tiers and Milestones, is `scripts/tower_menu.gd`, its Lab `scripts/tower_lab.gd`, its Cards `scripts/tower_cards.gd`, its Perks screen `scripts/tower_perk_plan.gd`, its Modules screen `scripts/tower_module_screen.gd`, its Daily missions `scripts/tower_missions.gd` and its Store `scripts/tower_store.gd`), upgrade panel, Workshop, controls, pause and end boxes. Rules are in `scripts/tower_rules.gd` (ultimate weapons in `scripts/tower_weapons.gd`, perks in `scripts/tower_perks.gd`, modules in `scripts/tower_modules.gd`), what the player keeps (coins, gems, stones, research, cards, a saved run) in `scripts/tower_progress.gd`, drawing in `scripts/tower_board.gd`, the shared look (colours, sizes, neon buttons) in `scripts/tower_ui.gd` and `scripts/tower_neon.gd`, the Wave information box in `scripts/tower_wave_info.gd`, the box that says what things do in `scripts/tower_tip_box.gd`, numbers in `game_settings.gd`. Design: `docs/TOWER_DESIGN.md`. |
| `scenes/polyglow.tscn` + `scripts/polyglow_game.gd` | Game 6, Polyglow (box 6 on the start menu), a match-3 puzzle: the playing screen, the turn by turn timing, keys and controller, pause and end boxes. Its own menu (Campaign, Endless, Daily challenge, Options, Quit) is `scripts/polyglow_menu.gd`. Rules are in `scripts/polyglow_rules.gd`, the levels, the Daily challenge maker and saved results in `scripts/polyglow_levels.gd`, the event pages in `scripts/polyglow_events.gd` (what they count and pay is in `scripts/polyglow_race.gd`, `scripts/polyglow_dial.gd`, `scripts/polyglow_pins.gd` and `scripts/polyglow_lights.gd`), drawing, mouse and touch in `scripts/polyglow_board.gd`, the star bar in `scripts/polyglow_bar.gd`, numbers in `game_settings.gd`. The neon look is shared with The Tower (`tower_ui.gd`). Design: `docs/POLYGLOW_DESIGN.md`. |
| `scenes/rpg.tscn` + `scripts/rpg_game.gd` | Game 7, Lanternmoor (box 7 on the start menu), a top-down RPG: joins the parts together. Walking and the map are in `scripts/rpg_world.gd`, the map layouts in `scripts/rpg_maps.gd`, what people say in `scripts/rpg_story.gd` and the talking box in `scripts/rpg_talk.gd`, the hero and saving in `scripts/rpg_hero.gd`, battle rules in `scripts/rpg_battle.gd` and the battle screen in `scripts/rpg_battle_screen.gd`, the bars in `scripts/rpg_hud.gd`, the shared look in `scripts/rpg_ui.gd`, numbers in `game_settings.gd`. Design: `docs/RPG_DESIGN.md`. |
| `scenes/title_screen.tscn` + `scripts/title_screen.gd` | Gatewarden's title screen: Continue, New game, Load game (save slots), Settings, All games. |
| `scripts/settings_panel.gd` + `scripts/prefs.gd` | The Settings window (Audio, Display, Controls) and the player settings behind it, saved in `user://settings.cfg` and loaded automatically as `Prefs`. |
| `scripts/class_picker.gd` | The "Choose your hero" screen. |
| `scenes/fighter.tscn` + `scripts/fighter.gd` | One fighter (box, name, health bar, attack timer). Used for both the hero and the enemy. |
| `scripts/battle.gd` | The arena: fights, waves, bosses, losing and dropping back, special power timers, cheer clicks, floating numbers. |
| `scripts/hud.gd` | The top bar (coins, waves, class level and XP bar). |
| `scripts/side_menu.gd` | The menu down the left side. Its buttons are listed in `MENU_ITEMS` in `game_settings.gd`. |
| `scripts/character_screen.gd` | The Character screen: stats and skills. |
| `scripts/upgrade_panel.gd` | The upgrade buttons and special power slots with cooldown rings (made from the lists in `game_settings.gd`). |
| `scripts/pause_menu.gd` | The Esc menu. |
| `scripts/away_popup.gd` | The "While you were away" pop-up. |
| `scripts/equipment_menu.gd` + `scripts/item_cell.gd` | The equipment and inventory screen (Equipment in the side menu), and the item squares with their tooltips. Gear numbers are in `game_settings.gd`; equipping, drops, bags and selling are in `game_state.gd`. |
| `scenes/main.tscn` | The screen layout: top bar, side menu on the left, arena, upgrade panel on the right, pause menu. |
| `scripts/sound.gd` | Sound effects and music. Loaded automatically as `Sound`, so any script can call `Sound.play("coin_clink")`. |
| `ui/theme.tres` | The wooden button look, used by every button in the game. |
| `assets/` | Steve's pictures and sounds. `docs/ASSETS.md` lists them all. |
| `tests/run_tests.gd` | Automatic checks of the rules (see below). |

The code says "hero" and "enemy" rather than naming a theme, so a re-theme mostly means changing the names, pictures and sounds listed in `game_settings.gd` and `data/classes/`.

## Where the save file is

`user://save.json` (save slot 1; slots 2 and 3 are `save_2.json` and `save_3.json`, and settings are in `settings.cfg`). On Windows that's `%APPDATA%\Godot\app_userdata\Gatewarden\save.json`; on a Mac, `~/Library/Application Support/Godot/app_userdata/Gatewarden/save.json`. Delete it to start a brand-new game.

## Automatic checks

From the repository's top folder, with Godot on your command line as `godot`:

```
godot --headless --path game --fixed-fps 60 -s res://tests/run_tests.gd
```

"Headless" means without a window. It plays the game at top speed and prints `PASS` or `FAIL` for each rule.

Snake has its own checks (rules, bonus fruit, levels, key presses, its menu and its start menu box):

```
godot --headless --path game --fixed-fps 60 -s res://tests/snake_tests.gd
```

So does Brick Smash (rules, ball physics, key presses and its start menu box):

```
godot --headless --path game --fixed-fps 60 -s res://tests/bricks_tests.gd
```

Runestack has its own checks too:

```
godot --headless --path game --fixed-fps 60 -s res://tests/runestack_tests.gd
```

So does The Tower:

```
godot --headless --path game --fixed-fps 60 -s res://tests/tower_tests.gd
```

And Polyglow:

```
godot --headless --path game --fixed-fps 60 -s res://tests/polyglow_tests.gd
```

And Lanternmoor:

```
godot --headless --path game --fixed-fps 60 -s res://tests/rpg_tests.gd
```

Files ending in `.uid` and `.import` are made by Godot. Commit them, but don't edit them. The `.godot/` folder is a cache and is ignored by git.

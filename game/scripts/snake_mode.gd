class_name SnakeMode
## Which kind of Snake game to play next, chosen on the Snake menu and read by
## the game screen, plus the saved options and progress. Everything is kept in
## settings.cfg through Prefs.

## "normal", "level" or "maze".
static var mode := "normal"
## For mode "level": which level, from 1.
static var level := 1

const WRAP_KEY := "snake_wrap"
const SPEED_KEY := "snake_speed"
const BONUS_KEY := "snake_bonus"
const UNLOCKED_KEY := "snake_levels_unlocked"
const MAZE_BEST_KEY := "snake_best_maze"


## The level, maze or empty garden being played: {name, goal, speed, map}.
static func layout() -> Dictionary:
	match mode:
		"level":
			return SnakeLevels.LEVELS[level - 1]
		"maze":
			return SnakeLevels.MAZE
	return SnakeLevels.NORMAL


## What the top bar calls this game.
static func title() -> String:
	match mode:
		"level":
			return "Level %d: %s" % [level, layout()["name"]]
		"maze":
			return "Maze"
	return "Snake"


## Where this mode's best score is saved ("" for levels, which use the goal).
static func best_key() -> String:
	match mode:
		"maze":
			return MAZE_BEST_KEY
		"level":
			return ""
	return GameSettings.SNAKE_BEST_KEY


static func has_next_level() -> bool:
	return mode == "level" and level < SnakeLevels.LEVELS.size()


# --- Options ---

static func prefs() -> Node:
	return Engine.get_main_loop().root.get_node("Prefs")


static func wrap_walls() -> bool:
	return bool(prefs().get_value(WRAP_KEY, GameSettings.SNAKE_WRAP_WALLS))


static func speed() -> String:
	var value := String(prefs().get_value(SPEED_KEY, "normal"))
	return value if GameSettings.SNAKE_SPEEDS.has(value) else "normal"


static func bonus_fruit() -> bool:
	return bool(prefs().get_value(BONUS_KEY, true))


## How many levels can be picked (level 1 always can).
static func levels_unlocked() -> int:
	return clampi(int(prefs().get_value(UNLOCKED_KEY, 1)), 1, SnakeLevels.LEVELS.size())


## Call when a level is cleared: opens the next one.
static func unlock_after(cleared_level: int) -> void:
	var next := mini(cleared_level + 1, SnakeLevels.LEVELS.size())
	if next > levels_unlocked():
		prefs().set_value(UNLOCKED_KEY, next)

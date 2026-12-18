extends SceneTree
## Checks for game 2, Snake: the rules square by square, then the real screen
## with key presses, and its box on the start menu.
## Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/snake_tests.gd
## Prints PASS/FAIL lines and exits with code 1 on any failure.

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, what: String) -> void:
	if condition:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func wait_seconds(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await process_frame


# Presses and lets go of a key.
func press(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


func _run() -> void:
	var prefs: Node = root.get_node("Prefs")
	prefs.path = "user://test_settings.cfg"
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()

	_rules_checks()
	_bonus_checks()
	_level_checks()
	SnakeMode.mode = "normal"
	await _screen_checks()
	await _level_screen_checks()
	await _menu_checks()
	await _start_menu_checks()

	DirAccess.remove_absolute(prefs.path)
	print("\n", "ALL PASSED: " if failures == 0 else "SOME FAILED: ", failures, " failed")
	quit(1 if failures > 0 else 0)


# --- The rules, one square at a time ---

func _rules_checks() -> void:
	var rules := SnakeRules.new(30, 18)
	check(rules.length() == 3 and rules.head() == Vector2i(10, 9) and rules.direction == Vector2i.RIGHT, "a new snake is 3 long, mid-left, facing right")
	check(rules.apple.x >= 0 and not rules.body.has(rules.apple), "the apple starts on an empty square")

	rules.apple = Vector2i(0, 0) # out of the way
	check(rules.step() == SnakeRules.Result.MOVED and rules.head() == Vector2i(11, 9) and rules.length() == 3, "a step moves the head one square and the tail follows")
	check(not rules.turn(Vector2i.LEFT), "turning straight back into your neck is ignored")
	check(not rules.turn(Vector2i.RIGHT), "pressing the way you're already going is ignored")
	check(rules.turn(Vector2i.UP) and rules.turn(Vector2i.LEFT), "two quick turns are both remembered")
	check(not rules.turn(Vector2i.DOWN), "a third quick turn is dropped (buffer holds 2)")
	rules.step()
	rules.step()
	check(rules.head() == Vector2i(10, 8) and rules.direction == Vector2i.LEFT, "the remembered turns play out one per step (up, then left)")

	rules.reset()
	rules.apple = rules.head() + Vector2i.RIGHT
	check(rules.step() == SnakeRules.Result.ATE and rules.length() == 4 and rules.apples_eaten == 1, "eating an apple counts 1 and grows the snake by 1")
	check(rules.score == 1, "an apple is worth 1 point")
	check(rules.apple.x >= 0 and not rules.body.has(rules.apple), "a new apple appears on an empty square")
	check(rules.step_time() < GameSettings.SNAKE_START_STEP, "the snake speeds up after an apple")
	rules.apples_eaten = 1000
	check(is_equal_approx(rules.step_time(), GameSettings.SNAKE_MIN_STEP), "speed tops out at the minimum step time")

	rules.reset()
	rules.apple = Vector2i(0, 0)
	rules.wrap_walls = true
	for i in 20:
		rules.step()
	check(rules.alive and rules.head() == Vector2i(0, 9), "with wrapping walls, going off the right edge comes back in on the left")
	rules.turn(Vector2i.UP)
	for i in 10:
		rules.step()
	check(rules.alive and rules.head() == Vector2i(0, 17), "going off the top edge comes back in at the bottom")
	check(GameSettings.SNAKE_WRAP_WALLS, "walls wrap round by default")

	rules.reset()
	rules.wrap_walls = false
	rules.apple = Vector2i(0, 0)
	var result := SnakeRules.Result.MOVED
	var steps := 0
	while result == SnakeRules.Result.MOVED and steps < 100:
		result = rules.step()
		steps += 1
	check(result == SnakeRules.Result.CRASHED and steps == 20 and not rules.alive, "with solid walls, driving right from square 10 hits the wall on step 20")

	# A loop: a 5-long snake turning down, left, up runs into its own body.
	rules.reset()
	rules.apple = Vector2i(0, 0)
	rules.body = [Vector2i(10, 9), Vector2i(9, 9), Vector2i(8, 9), Vector2i(7, 9), Vector2i(6, 9)]
	rules.turn(Vector2i.DOWN)
	rules.step()
	rules.turn(Vector2i.LEFT)
	rules.step()
	rules.turn(Vector2i.UP)
	check(rules.step() == SnakeRules.Result.CRASHED, "running into your own body ends the run")

	# Following right behind your own tail is fine, because it moves away.
	rules.reset()
	rules.apple = Vector2i(0, 0)
	rules.body = [Vector2i(10, 9), Vector2i(11, 9), Vector2i(11, 10), Vector2i(10, 10)]
	rules.direction = Vector2i.LEFT
	rules.turn(Vector2i.DOWN)
	check(rules.step() == SnakeRules.Result.MOVED, "the head may move into the square the tail is leaving")

	var tiny := SnakeRules.new(3, 1)
	tiny.body = [Vector2i(1, 0), Vector2i(0, 0)]
	tiny.direction = Vector2i.RIGHT
	tiny.apple = Vector2i(2, 0)
	check(tiny.step() == SnakeRules.Result.FILLED_BOARD and tiny.apple.x < 0, "filling the whole board ends the run as a win")


# --- Bonus fruit ---

func _bonus_checks() -> void:
	var rules := SnakeRules.new(30, 18)
	rules.apple = Vector2i(0, 0)
	rules.bonus = rules.head() + Vector2i.RIGHT
	rules.bonus_time_left = GameSettings.SNAKE_BONUS_TIME
	check(rules.step() == SnakeRules.Result.ATE_BONUS and rules.score == 3 and rules.length() == 4 and not rules.has_bonus(), "a bonus fruit is worth 3 points, grows the snake by 1 and is used up")

	rules.place_bonus()
	check(rules.has_bonus() and rules.bonus != rules.apple and not rules.body.has(rules.bonus), "a bonus fruit appears on an empty square")
	check(not rules.advance(GameSettings.SNAKE_BONUS_TIME - 0.5) and rules.has_bonus(), "the bonus fruit is still there just before its time runs out")
	check(rules.advance(0.6) and not rules.has_bonus(), "the bonus fruit vanishes when its time runs out")

	# Over many apples, bonus fruit turns up sometimes, and never when switched off.
	var appeared := 0
	for enabled in [true, false]:
		rules.bonus_enabled = enabled
		rules.wrap_walls = true
		appeared = 0
		for i in 200:
			rules.reset()
			rules.apple = rules.head() + Vector2i.RIGHT
			rules.step()
			if rules.has_bonus():
				appeared += 1
		if enabled:
			check(appeared > 20 and appeared < 100, "a bonus fruit follows about 1 apple in 4 (%d of 200)" % appeared)
		else:
			check(appeared == 0, "no bonus fruit when it's switched off in Options")


# --- Levels and the maze ---

func _level_checks() -> void:
	var start_row := GameSettings.SNAKE_ROWS / 2
	var all_ok := true
	for layout in SnakeLevels.LEVELS + [SnakeLevels.MAZE]:
		var map: Array = layout["map"]
		var sizes_ok := map.size() == GameSettings.SNAKE_ROWS and map.all(func(row: String) -> bool: return row.length() == GameSettings.SNAKE_COLUMNS)
		var start_clear := true
		if not map.is_empty():
			for x in range(7, 17):
				start_clear = start_clear and String(map[start_row])[x] == "."
		if not sizes_ok or not start_clear:
			all_ok = false
			print("      problem with ", layout["name"])
	check(all_ok, "every level and the maze is 30 x 18 with a clear starting row")
	check(SnakeLevels.LEVELS.size() == 9, "there are 9 levels")

	var rules := SnakeRules.new(30, 18)
	rules.use_layout(SnakeLevels.LEVELS[1]) # Hedges: walls on rows 5 and 14
	check(rules.walls.size() == 40 and rules.goal == 12, "level 2 has its hedges (40 wall squares) and a goal of 12")
	var on_wall := false
	for i in 300:
		rules.place_apple()
		on_wall = on_wall or rules.walls.has(rules.apple)
	check(not on_wall, "apples never appear on a wall")
	rules.reset()
	rules.apple = Vector2i(0, 0)
	rules.bonus_enabled = false
	rules.turn(Vector2i.UP)
	var result := SnakeRules.Result.MOVED
	while result == SnakeRules.Result.MOVED:
		result = rules.step()
	check(result == SnakeRules.Result.CRASHED and rules.head() == Vector2i(10, 5), "running into a stone wall ends the run")

	rules.reset()
	rules.score = rules.goal - 1
	rules.apple = rules.head() + Vector2i.RIGHT
	check(rules.step() == SnakeRules.Result.CLEARED, "reaching the level's goal clears it")
	rules.use_layout(SnakeLevels.MAZE)
	check(rules.goal == 0 and not rules.walls.is_empty(), "the maze has walls and no goal (it's endless)")

	SnakeMode.mode = "level"
	SnakeMode.level = 3
	check(SnakeMode.title() == "Level 3: Pillars" and SnakeMode.best_key() == "", "level titles read \"Level 3: Pillars\"")
	check(SnakeMode.levels_unlocked() == 1, "only level 1 is open at first")
	SnakeMode.unlock_after(1)
	check(SnakeMode.levels_unlocked() == 2, "clearing level 1 opens level 2")
	SnakeMode.unlock_after(1)
	check(SnakeMode.levels_unlocked() == 2, "clearing level 1 again doesn't open more")
	check(SnakeMode.wrap_walls() and SnakeMode.speed() == "normal" and SnakeMode.bonus_fruit(), "options start as: walls wrap, normal speed, bonus fruit on")


# --- The real screen, played with key presses ---

func _screen_checks() -> void:
	var pad: Node = root.get_node("Pad")
	var game: Control = load("res://scenes/snake.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.state == game.State.READY and game.ready_box.visible, "the game opens on a Ready box, waiting for a press")
	check(not pad.enabled, "the controller menu frame is off while steering")

	await press(KEY_RIGHT)
	check(game.state == game.State.PLAYING and not game.ready_box.visible, "pressing a direction starts the run")
	game.rules.apple = Vector2i(0, 0) # keep the apple out of the way
	var start_x: int = game.rules.head().x
	await wait_seconds(1.0)
	var moved: int = game.rules.head().x - start_x
	check(moved >= 6 and moved <= 7, "the snake moves about 6.7 squares a second at the start (moved %d)" % moved)

	await press(KEY_S)
	await wait_seconds(0.2)
	check(game.rules.direction == Vector2i.DOWN, "S (WASD) steers down")

	await press(KEY_ESCAPE)
	check(game.state == game.State.PAUSED and game.pause_box.visible and pad.enabled, "Esc pauses, shows the pause box and turns the menu frame back on")
	var head: Vector2i = game.rules.head()
	await wait_seconds(0.5)
	check(game.rules.head() == head, "the snake stays still while paused")
	await press(KEY_ESCAPE)
	check(game.state == game.State.PLAYING and not game.pause_box.visible, "Esc again carries on")

	# Score 2, then run down into your own body.
	game.rules.score = 2
	game.rules.body.assign([Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6)])
	game.rules.direction = Vector2i.DOWN
	await wait_seconds(1.0)
	check(game.state == game.State.OVER and game.board.crashed, "running into your own body ends the run")
	check(game.over_box.visible, "the game over box shows after a short pause")
	check(game.best == 2 and int(root.get_node("Prefs").get_value(GameSettings.SNAKE_BEST_KEY, 0)) == 2, "a new best score is saved")
	check(game.over_note.text == "New best score!", "the game over box says it's a new best")

	game.over_box.get_node("%PlayAgain").pressed.emit()
	check(game.state == game.State.READY and game.rules.length() == 3 and game.rules.score == 0, "Play again starts a fresh snake")
	check(game.best_label.text == "Best  2", "the best score stays on screen")
	game.queue_free()
	await process_frame
	check(pad.enabled, "leaving the game turns the controller menu frame back on")


# --- A level on the real screen ---

func _level_screen_checks() -> void:
	SnakeMode.mode = "level"
	SnakeMode.level = 2
	var game: Control = load("res://scenes/snake.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.title_label.text == "Level 2: Hedges" and game.rules.walls.size() == 40, "a level shows its name and its walls")
	check(game.score_label.text == "Score  0 / 12", "the top bar shows the score out of the goal")
	await press(KEY_RIGHT)
	game.rules.score = 11
	game.rules.apple = game.rules.head() + Vector2i.RIGHT
	await wait_seconds(0.4)
	check(game.state == game.State.CLEARED and game.clear_box.visible, "reaching the goal shows Level complete")
	check(SnakeMode.levels_unlocked() == 3, "clearing level 2 opens level 3")
	check(game.clear_box.get_node("%NextLevel").visible, "Level complete has a Next level button")
	game.queue_free()
	await process_frame
	SnakeMode.mode = "normal"


# --- The Snake menu ---

func _menu_checks() -> void:
	var menu: Control = load("res://scenes/snake_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var names: Array = menu.buttons.get_children().map(func(b: Button) -> String: return b.text)
	check(names == ["Normal game", "Level select", "Maze", "Options", "Back"], "the Snake menu has Normal game, Level select, Maze, Options and Back")

	menu.buttons.get_node("LevelSelect").pressed.emit()
	await process_frame
	var level_buttons: Array = menu.popup_box.find_children("Level*", "Button", true, false)
	check(menu.popup.visible and level_buttons.size() == 9, "Level select shows 9 levels")
	var open: int = level_buttons.filter(func(b: Button) -> bool: return not b.disabled).size()
	check(open == 3, "levels 1 to 3 can be picked, the rest are locked (%d open)" % open)
	menu.pad_back()
	check(not menu.popup.visible, "B (or Esc) closes Level select")

	menu.buttons.get_node("Options").pressed.emit()
	await process_frame
	var walls: Button = menu.popup_box.get_node("Walls")
	check(walls.text == "Walls:  Wrap round", "Options shows the walls setting")
	walls.pressed.emit()
	check(walls.text == "Walls:  Solid" and not SnakeMode.wrap_walls(), "pressing Walls switches to solid walls and saves it")
	walls.pressed.emit()
	var speed: Button = menu.popup_box.get_node("Speed")
	speed.pressed.emit()
	check(SnakeMode.speed() == "fast" and speed.text == "Speed:  Fast", "pressing Speed steps to the next speed")
	speed.pressed.emit()
	speed.pressed.emit()
	check(SnakeMode.speed() == "normal", "and round again to Normal")
	menu.pad_back()
	menu.queue_free()
	await process_frame


# --- Box 2 on the start menu ---

func _start_menu_checks() -> void:
	var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var grid: GridContainer = menu.get_node("Grid")
	var box_2: Button = grid.get_child(1)
	var box_5: Button = grid.get_child(4)
	check(not box_2.disabled and box_2.tooltip_text == "Play Snake", "box 2 on the start menu is Snake, and unlocked")
	check(GameSettings.START_MENU_GAMES[1]["scene"] == "res://scenes/snake_menu.tscn", "box 2 opens the Snake menu")
	check(box_5.disabled, "box 5 is still locked")
	menu.queue_free()
	await process_frame

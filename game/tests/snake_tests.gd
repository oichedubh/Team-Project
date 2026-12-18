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
	await _screen_checks()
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
	check(rules.step() == SnakeRules.Result.ATE and rules.length() == 4 and rules.apples_eaten == 1, "eating an apple scores 1 and grows the snake by 1")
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
	game.rules.apples_eaten = 2
	game.rules.body.assign([Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6)])
	game.rules.direction = Vector2i.DOWN
	await wait_seconds(1.0)
	check(game.state == game.State.OVER and game.board.crashed, "running into your own body ends the run")
	check(game.over_box.visible, "the game over box shows after a short pause")
	check(game.best == 2 and int(root.get_node("Prefs").get_value(GameSettings.SNAKE_BEST_KEY, 0)) == 2, "a new best score is saved")
	check(game.over_note.text == "New best score!", "the game over box says it's a new best")

	game.over_box.get_node("%PlayAgain").pressed.emit()
	check(game.state == game.State.READY and game.rules.length() == 3 and game.rules.apples_eaten == 0, "Play again starts a fresh snake")
	check(game.best_label.text == "Best  2", "the best score stays on screen")
	game.queue_free()
	await process_frame
	check(pad.enabled, "leaving the game turns the controller menu frame back on")


# --- Box 2 on the start menu ---

func _start_menu_checks() -> void:
	var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var grid: GridContainer = menu.get_node("Grid")
	var box_2: Button = grid.get_child(1)
	var box_5: Button = grid.get_child(4)
	check(not box_2.disabled and box_2.tooltip_text == "Play Snake", "box 2 on the start menu is Snake, and unlocked")
	check(box_5.disabled, "box 5 is still locked")
	menu.queue_free()
	await process_frame

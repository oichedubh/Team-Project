extends SceneTree
## Checks for game 4, Runestack: the rules move by move, then the real screen
## with key presses, and its box on the start menu.
## Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/runestack_tests.gd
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


# Presses (and, unless told not to, lets go of) a key.
func press(key: Key, let_go := true) -> void:
	for pressed in ([true, false] if let_go else [true]):
		Input.parse_input_event(_key(key, pressed))
		Input.flush_buffered_events()
		await process_frame


func release(key: Key) -> void:
	Input.parse_input_event(_key(key, false))
	Input.flush_buffered_events()
	await process_frame


func _key(key: Key, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	return event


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


## Fills row y of the well with stones except for the columns in `gaps`.
func fill_row(rules: RunestackRules, y: int, gaps: Array = []) -> void:
	for x in rules.columns:
		rules.grid[y][x] = -1 if gaps.has(x) else 6


## A fresh set of rules with the given stone falling.
func with_stone(kind: int) -> RunestackRules:
	var rules := RunestackRules.new(10, 22)
	rules.spawn(kind)
	return rules


# --- The rules, move by move ---

func _rules_checks() -> void:
	var rules := RunestackRules.new(10, 22)
	check(rules.alive and rules.score == 0 and rules.level == 1 and rules.held == -1, "a new run starts at level 1 with no score and nothing held")
	check(rules.next.size() == GameSettings.RUNESTACK_PREVIEW, "the Next box shows 2 stones")
	check(RunestackRules.SHAPES.all(func(s: Dictionary) -> bool: return s["cells"].size() == 4), "every stone is made of 4 squares")

	# The bag: every 7 stones in a row hold one of each kind.
	var bag_rules := RunestackRules.new(10, 22)
	var seen := [bag_rules.kind]
	for i in 6:
		bag_rules.spawn()
		seen.append(bag_rules.kind)
	seen.sort()
	check(seen == [0, 1, 2, 3, 4, 5, 6], "the first 7 stones are one of each kind")

	# Spawning: centred, bottom row in the top visible row.
	rules = with_stone(0)
	var squares := rules.piece_squares()
	check(squares.all(func(p: Vector2i) -> bool: return p.y == 2) and squares[0].x == 3, "the Pillar appears flat and centred in the top visible row")

	# Sliding stops at the walls.
	rules = with_stone(1)
	var slides := 0
	while rules.shift(-1):
		slides += 1
	check(slides == 4 and rules.piece_squares().any(func(p: Vector2i) -> bool: return p.x == 0), "sliding left stops at the wall")

	# Falling and landing.
	rules = with_stone(1)
	var falls := 0
	while rules.fall():
		falls += 1
	check(falls == 19 and rules.landed(), "a Block falls 19 rows to the floor of an empty well")

	# Turning: four quarter turns come back to the start; both ways undo each other.
	rules = with_stone(2)
	var start_cells := rules.cells.duplicate()
	for i in 4:
		rules.turn(1)
	check(rules.cells == start_cells, "four turns bring a stone back round")
	rules.turn(1)
	rules.turn(-1)
	check(rules.cells == start_cells, "turning left undoes turning right")
	rules = with_stone(1)
	check(not rules.turn(1), "the Block doesn't turn")

	# Turning against a wall nudges the stone back inside.
	rules = with_stone(0)
	rules.turn(1) # upright
	while rules.shift(1):
		pass
	check(rules.turn(1) and rules.piece_squares().all(func(p: Vector2i) -> bool: return p.x >= 0 and p.x < 10), "turning against the wall nudges the stone back into the well")

	# Hard drop: lands at the bottom, scores 2 a row, the next stone appears.
	rules = with_stone(1)
	var next_kind: int = rules.next[0]
	check(rules.drop_position().y == rules.position.y + 19, "the ghost sits on the floor")
	check(rules.hard_drop() == RunestackRules.Result.LOCKED, "a hard drop settles the stone")
	check(rules.score == 19 * GameSettings.RUNESTACK_HARD_DROP_POINTS, "a hard drop scores 2 points a row")
	check(rules.grid[21][4] == 1 and rules.grid[20][5] == 1, "the stone is fixed into the bottom of the well")
	check(rules.kind == next_kind, "the next stone comes in")

	# Clearing one row.
	rules = with_stone(1)
	fill_row(rules, 21, [4, 5])
	var result := rules.hard_drop()
	check(result == RunestackRules.Result.CLEARED and rules.full_rows == [21], "filling a row marks it to clear")
	rules.score = 0
	check(rules.clear_full_rows() == 1 and rules.lines == 1 and rules.score == 100, "clearing 1 row scores 100 at level 1")
	check(rules.grid[21][4] == 1 and rules.grid[21][0] == -1, "the stones above drop down a row")

	# Clearing four rows at once with an upright Pillar.
	rules = with_stone(0)
	for y in range(18, 22):
		fill_row(rules, y, [9])
	rules.turn(1)
	while rules.shift(1):
		pass
	rules.hard_drop()
	rules.score = 0
	check(rules.full_rows.size() == 4 and rules.clear_full_rows() == 4 and rules.score == 1000, "four rows at once scores 1000 at level 1")
	check(rules.grid.all(func(row: Array) -> bool: return not row.has(6)), "all four rows are gone")

	# Levels and speed.
	rules.lines = GameSettings.RUNESTACK_LINES_PER_LEVEL - 1
	fill_row(rules, 21, [0])
	rules.grid[21][0] = 0
	rules.full_rows.assign([21])
	rules.clear_full_rows()
	check(rules.lines == GameSettings.RUNESTACK_LINES_PER_LEVEL and rules.level == 2, "every 8 rows is a new level")
	check(rules.fall_time() < GameSettings.RUNESTACK_START_FALL, "stones fall faster at level 2")
	rules.level = 1
	rules.score = 0
	fill_row(rules, 21)
	rules.full_rows.assign([21])
	rules.level = 3
	rules.clear_full_rows()
	check(rules.score == 300, "row points are multiplied by the level")
	check(is_equal_approx(GameSettings.runestack_fall_time(100), GameSettings.RUNESTACK_MIN_FALL), "speed tops out at the minimum fall time")

	# Hold: once per stone, swapping in the next (first time) or the held one.
	rules = with_stone(3)
	var coming: int = rules.next[0]
	check(rules.hold() and rules.held == 3 and rules.kind == coming, "Hold puts the stone aside and brings in the next")
	check(not rules.hold(), "Hold works only once per stone")
	rules.hard_drop()
	var now: int = rules.kind
	check(rules.hold() and rules.kind == 3 and rules.held == now, "Hold on the next stone swaps the held one back in")

	# Rubble: every 10 stones at level 1, a grey row with one gap pushes up.
	rules = with_stone(1)
	check(rules.stones_until_rubble == 10, "the first rubble row comes after 10 stones")
	for i in 9:
		rules.spawn(1)
		rules.hard_drop()
		for row: Array in rules.grid:
			row.fill(-1)
	check(rules.grid[21].count(RunestackRules.RUBBLE) == 0, "no rubble before the 10th stone")
	rules.spawn(1)
	rules.hard_drop()
	check(rules.grid[21].count(RunestackRules.RUBBLE) == 9 and rules.grid[21].count(-1) == 1, "the 10th stone brings a rubble row with one gap")
	check(rules.grid[20][4] == 1 and rules.grid[19][4] == 1, "the stones above are pushed up a row")
	check(rules.stones_until_rubble == 10 and rules.rubble_rose, "the countdown starts again")
	check(GameSettings.runestack_rubble_every(3) == 8 and GameSettings.runestack_rubble_every(50) == GameSettings.RUNESTACK_RUBBLE_MIN, "rubble comes more often at higher levels, down to every 4 stones")
	# Clearing a rubble row scores a bonus.
	var gap: int = rules.grid[21].find(-1)
	for row: Array in rules.grid.slice(0, 21):
		row.fill(-1)
	rules.grid[21][gap] = 6
	rules.full_rows.assign([21])
	rules.score = 0
	rules.clear_full_rows()
	check(rules.score == 100 + GameSettings.RUNESTACK_RUBBLE_POINTS, "clearing a rubble row scores 50 extra")
	# Rubble pushing stones out of the top ends the run.
	rules = with_stone(1)
	rules.grid[0][0] = 6
	check(not rules.add_rubble_row() and not rules.alive, "rubble pushing stones out of the top ends the run")

	# Topping out: no room for a new stone ends the run.
	rules = with_stone(1)
	for y in range(2, 22):
		fill_row(rules, y, [0])
	check(not rules.spawn(1) and not rules.alive, "no room at the top for a new stone ends the run")


# --- The real screen, played with key presses ---

func _screen_checks() -> void:
	var pad: Node = root.get_node("Pad")
	var game: Control = load("res://scenes/runestack.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.state == game.State.READY and game.ready_box.visible, "the game opens on a Ready box, waiting for a press")
	check(not pad.enabled, "the controller menu frame is off while playing")
	check(root.get_node("Sound")._music_track == "runestack", "Runestack plays its own music")

	var start_y: int = game.rules.position.y
	await press(KEY_SPACE)
	check(game.state == game.State.PLAYING and not game.ready_box.visible, "pressing a game key starts the run")
	check(game.rules.position.y == start_y and game.rules.score == 0, "the starting press doesn't drop the stone")

	# Use a Block so turns and slides are easy to count.
	game.rules.spawn(1)
	game._refresh()
	var x0: int = game.rules.position.x
	await press(KEY_LEFT)
	check(game.rules.position.x == x0 - 1, "Left slides the stone one square")
	await press(KEY_D)
	check(game.rules.position.x == x0, "D (WASD) slides it right")
	await press(KEY_RIGHT, false)
	await wait_seconds(0.5)
	await release(KEY_RIGHT)
	check(game.rules.position.x == 8, "holding Right keeps sliding to the wall")

	# Falling on its own: about 1.25 rows a second at level 1.
	var y0: int = game.rules.position.y
	await wait_seconds(1.0)
	var fell: int = game.rules.position.y - y0
	check(fell >= 1 and fell <= 2, "stones fall about one row every 0.55 s at level 1 (fell %d)" % fell)
	await press(KEY_DOWN, false)
	y0 = game.rules.position.y
	await wait_seconds(0.3)
	await release(KEY_DOWN)
	check(game.rules.position.y - y0 >= 6 and game.rules.score > 0, "holding Down falls faster and scores")

	# Turning with Up on an Arch.
	game.rules.spawn(2)
	var cells: Array = game.rules.cells.duplicate()
	await press(KEY_UP)
	check(game.rules.cells != cells, "Up turns the stone")
	await press(KEY_Z)
	check(game.rules.cells == cells, "Z turns it back")

	# Hold with C.
	var kind: int = game.rules.kind
	await press(KEY_C)
	check(game.rules.held == kind and game.hold_box.kinds == [kind], "C holds the stone and shows it in the Hold box")

	# Hard drop with Space, then the lock settles the next one by itself.
	var score_before: int = game.rules.score
	var dropping: int = game.rules.kind
	var land_at: Array[Vector2i] = game.rules.piece_squares(game.rules.drop_position())
	await press(KEY_SPACE)
	check(game.rules.score > score_before and land_at.all(func(p: Vector2i) -> bool: return game.rules.grid[p.y][p.x] == dropping), "Space drops the stone where its ghost was")

	# Clearing a row: it glows, then goes.
	for row: Array in game.rules.grid:
		row.fill(-1)
	game.rules.spawn(1)
	for x in 10:
		game.rules.grid[21][x] = -1 if x == 4 or x == 5 else 6
	await press(KEY_SPACE)
	check(game.rules.full_rows == [21] and game._clear_timer > 0.0, "a full row glows before it clears")
	await wait_seconds(0.5)
	check(game.rules.lines == 1 and game.lines_label.text == "1", "then it clears and the Rows count goes up")

	await press(KEY_ESCAPE)
	check(game.state == game.State.PAUSED and game.pause_box.visible and pad.enabled, "Esc pauses, shows the pause box and turns the menu frame back on")
	var pos: Vector2i = game.rules.position
	await wait_seconds(1.5)
	check(game.rules.position == pos, "the stone stays still while paused")
	await press(KEY_ESCAPE)
	check(game.state == game.State.PLAYING and not game.pause_box.visible, "Esc again carries on")

	# Fill the well so the next stone has no room.
	game.rules.score = 500
	for y in range(2, 22):
		for x in 10:
			game.rules.grid[y][x] = -1 if x == 0 else 6
	await press(KEY_SPACE)
	check(game.state == game.State.OVER and game.board.topped_out, "no room for the next stone ends the run")
	await wait_seconds(1.3)
	check(game.over_box.visible, "the game over box shows after a short pause")
	check(game.best >= 500 and int(root.get_node("Prefs").get_value(GameSettings.RUNESTACK_BEST_KEY, 0)) == game.best, "a new best score is saved")
	check(game.over_note.text == "New best score!", "the game over box says it's a new best")

	game.over_box.get_node("%PlayAgain").pressed.emit()
	check(game.state == game.State.READY and game.rules.score == 0 and game.rules.lines == 0, "Play again starts an empty well")
	check(game.best_label.text == str(game.best), "the best score stays on screen")
	game.queue_free()
	await process_frame
	check(pad.enabled, "leaving the game turns the controller menu frame back on")


# --- Box 4 on the start menu ---

func _start_menu_checks() -> void:
	var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var grid: GridContainer = menu.get_node("Grid")
	var box_4: Button = grid.get_child(3)
	check(grid.get_child_count() == 9, "the start menu still has 9 boxes")
	check(not box_4.disabled and box_4.tooltip_text == "Play Runestack", "box 4 on the start menu is Runestack, and unlocked")
	check(range(7, 9).all(func(i: int) -> bool: return grid.get_child(i).disabled), "boxes 8 and 9 are still locked")
	menu.queue_free()
	await process_frame

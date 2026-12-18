extends SceneTree
## Checks for game 3, Brick Smash: the rules frame by frame, then the real
## screen with key presses, and its box on the start menu.
## Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/bricks_tests.gd
## Prints PASS/FAIL lines and exits with code 1 on any failure.

const FRAME := 1.0 / 60.0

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


# Holds a key down for a while, then lets go.
func hold(key: Key, seconds: float) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await wait_seconds(seconds)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame


# Runs the rules on their own until one of these events happens (or time is up).
func run_until(rules: BricksRules, wanted: Array, seconds := 10.0) -> Array:
	var seen: Array = []
	for i in roundi(seconds * 60):
		var events := rules.step(FRAME)
		seen.append_array(events)
		for event in events:
			if wanted.has(event):
				return seen
	return seen


func _run() -> void:
	var prefs: Node = root.get_node("Prefs")
	prefs.path = "user://test_settings.cfg"
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()

	_level_checks()
	_rules_checks()
	_power_checks()
	await _screen_checks()
	await _start_menu_checks()

	DirAccess.remove_absolute(prefs.path)
	print("\n", "ALL PASSED: " if failures == 0 else "SOME FAILED: ", failures, " failed")
	quit(1 if failures > 0 else 0)


# --- The level layouts ---

func _level_checks() -> void:
	var rules := BricksRules.new()
	check(rules.level == 1 and rules.level_name == "Warm-up" and rules.bricks.size() == 60, "level 1 is Warm-up with 5 rows of 12 bricks")
	check(rules.lives == GameSettings.BRICKS_LIVES and rules.score == 0, "a new game has 3 balls and no score")
	var inside := true
	var overlap := false
	for level in GameSettings.BRICKS_LEVELS.size():
		rules.start_level(level + 1)
		for i in rules.bricks.size():
			var rect: Rect2 = rules.bricks[i]["rect"]
			inside = inside and Rect2(Vector2.ZERO, rules.field).encloses(rect) and rect.end.y < GameSettings.BRICKS_PADDLE_Y - 150
			for j in range(i + 1, rules.bricks.size()):
				overlap = overlap or rect.intersects(rules.bricks[j]["rect"])
	check(inside, "every level's bricks sit inside the walls, well above the paddle")
	check(not overlap, "no two bricks overlap in any level")
	rules.start_level(2)
	check(rules.bricks.filter(func(b: Dictionary) -> bool: return b["tough"]).size() == 24, "level 2 (Stripes) has 24 tough bricks")
	rules.start_level(GameSettings.BRICKS_LEVELS.size() + 1)
	check(rules.level_name == "Warm-up" and rules.speed() > GameSettings.BRICKS_BALL_SPEED, "after the last level the layouts repeat, with a faster ball")


# --- The rules, frame by frame ---

func _rules_checks() -> void:
	var rules := BricksRules.new()
	rules.power_chance = 0.0 # no capsules here; _power_checks tests them
	check(rules.ball_on_paddle and is_equal_approx(rules.ball.x, rules.paddle_x), "the ball starts sitting on the paddle")
	check(rules.step(FRAME).is_empty(), "the ball doesn't move until it's launched")
	rules.move_paddle(-1.0, 0.5)
	check(is_equal_approx(rules.paddle_x, rules.field.x / 2.0 - GameSettings.BRICKS_PADDLE_SPEED * 0.5) and is_equal_approx(rules.ball.x, rules.paddle_x), "moving the paddle carries the ball with it")
	rules.move_paddle(-1.0, 10.0)
	check(is_equal_approx(rules.paddle_rect().position.x, 0.0), "the paddle stops at the left wall")
	rules.set_paddle_x(99999)
	check(is_equal_approx(rules.paddle_rect().end.x, rules.field.x), "the paddle stops at the right wall")

	rules.set_paddle_x(rules.field.x / 2.0)
	check(rules.launch() and not rules.ball_on_paddle and rules.velocity.y < 0.0, "launching sends the ball upwards")
	check(is_equal_approx(rules.velocity.length(), GameSettings.BRICKS_BALL_SPEED), "the ball starts at 420 pixels a second")
	check(not rules.launch(), "a flying ball can't be launched again")
	var bricks_before := rules.bricks.size()
	var seen := run_until(rules, [BricksRules.Event.BRICK_BROKEN])
	check(seen.has(BricksRules.Event.BRICK_BROKEN) and rules.bricks.size() == bricks_before - 1, "the ball breaks the first brick it reaches")
	check(rules.score == 10 and rules.velocity.y > 0.0, "a bottom-row brick scores 10 and the ball bounces back down")

	# Paddle aim: the middle sends it straight up, the edges at an angle.
	rules.paddle_x = 400.0
	rules.ball = Vector2(400.0, GameSettings.BRICKS_PADDLE_Y - 40.0)
	rules.velocity = Vector2(0, 300)
	run_until(rules, [BricksRules.Event.PADDLE], 1.0)
	check(absf(rules.velocity.x) < 1.0 and rules.velocity.y < 0.0, "hitting the paddle's middle sends the ball straight up")
	check(rules.paddle_hits == 1 and rules.velocity.length() > GameSettings.BRICKS_BALL_SPEED, "each paddle hit speeds the ball up a little")
	rules.ball = Vector2(400.0 + 60.0, GameSettings.BRICKS_PADDLE_Y - 40.0)
	rules.velocity = Vector2(0, 300)
	run_until(rules, [BricksRules.Event.PADDLE], 1.0)
	var angle := rad_to_deg(atan2(rules.velocity.x, -rules.velocity.y))
	check(angle > 45.0 and angle <= GameSettings.BRICKS_MAX_BOUNCE_ANGLE, "hitting near the right edge sends it off to the right (%.0f degrees)" % angle)

	# Walls: the side wall flips it across, the top wall flips it down.
	rules.bricks.clear()
	rules.bricks.append({"rect": Rect2(0, 0, 1, 1), "row": 0, "rows": 1, "hits": 1, "tough": false}) # keep the level going
	rules.ball = Vector2(500, 300)
	rules.velocity = Vector2(-400, 0.001)
	seen = run_until(rules, [BricksRules.Event.WALL], 2.0)
	check(seen.has(BricksRules.Event.WALL) and rules.velocity.x > 0.0, "the ball bounces off the left wall")
	rules.ball = Vector2(500, 300)
	rules.velocity = Vector2(0.001, -400)
	seen = run_until(rules, [BricksRules.Event.WALL], 2.0)
	check(seen.has(BricksRules.Event.WALL) and rules.velocity.y > 0.0, "the ball bounces off the top wall")

	# Tough bricks take two hits.
	rules.start_level(2)
	var tough: Dictionary = rules.bricks[0]
	var rect: Rect2 = tough["rect"]
	rules.bricks.assign([tough, rules.bricks[rules.bricks.size() - 1]]) # the bricks below are out of the way
	rules.ball_on_paddle = false
	rules.ball = Vector2(rect.get_center().x, rect.end.y + 40)
	rules.velocity = Vector2(0, -400)
	seen = run_until(rules, [BricksRules.Event.BRICK_HIT, BricksRules.Event.BRICK_BROKEN], 1.0)
	check(seen.has(BricksRules.Event.BRICK_HIT) and rules.bricks.has(tough) and tough["hits"] == 1, "a tough brick survives its first hit")
	rules.ball = Vector2(rect.get_center().x, rect.end.y + 40)
	rules.velocity = Vector2(0, -400)
	var score_before := rules.score
	seen = run_until(rules, [BricksRules.Event.BRICK_HIT, BricksRules.Event.BRICK_BROKEN], 1.0)
	check(seen.has(BricksRules.Event.BRICK_BROKEN) and not rules.bricks.has(tough), "a tough brick breaks on its second hit")
	check(rules.score - score_before == 120, "a tough brick in the top row of 6 scores 120 (6 rows x 10, doubled)")

	# A fast ball can't skip through a brick.
	rules.start_level(1)
	rules.ball_on_paddle = false
	var target: Dictionary = rules.bricks[rules.bricks.size() - 1]
	rules.ball = Vector2((target["rect"] as Rect2).get_center().x, (target["rect"] as Rect2).end.y + 30)
	rules.velocity = Vector2(0, -3000)
	rules.step(FRAME)
	check(not rules.bricks.has(target), "even a very fast ball hits the brick in its way")

	# Losing balls.
	rules.new_game()
	rules.launch()
	rules.ball = Vector2(100, GameSettings.BRICKS_PADDLE_Y + 30)
	rules.velocity = Vector2(0, 400)
	rules.paddle_x = 800
	seen = run_until(rules, [BricksRules.Event.BALL_LOST], 2.0)
	check(seen.has(BricksRules.Event.BALL_LOST) and rules.lives == 2 and rules.ball_on_paddle, "missing the ball loses one and puts a new one on the paddle")
	for i in 2:
		rules.launch()
		rules.ball = Vector2(100, GameSettings.BRICKS_PADDLE_Y + 30)
		rules.velocity = Vector2(0, 400)
		rules.paddle_x = 800
		seen = run_until(rules, [BricksRules.Event.GAME_OVER], 2.0)
	check(seen.has(BricksRules.Event.GAME_OVER) and rules.over and rules.lives == 0, "losing the third ball ends the game")
	check(not rules.launch() and rules.step(FRAME).is_empty(), "nothing moves after game over")

	# Clearing a level.
	rules.new_game()
	rules.bricks.assign([rules.bricks[0]])
	rules.bricks[0]["hits"] = 1
	var last: Rect2 = rules.bricks[0]["rect"]
	rules.ball_on_paddle = false
	rules.ball = Vector2(last.get_center().x, last.end.y + 30)
	rules.velocity = Vector2(0, -400)
	score_before = rules.score
	seen = run_until(rules, [BricksRules.Event.LEVEL_CLEARED], 1.0)
	check(seen.has(BricksRules.Event.LEVEL_CLEARED), "breaking the last brick clears the level")
	check(rules.score - score_before == 50 + GameSettings.BRICKS_LEVEL_BONUS, "clearing level 1 gives a 100 point bonus")

	# A long game left to bounce with the paddle following the ball never
	# loses the ball, gets stuck or escapes the walls.
	rules.new_game()
	rules.launch()
	var escaped := false
	var broken := 0
	for i in 60 * 120:
		rules.set_paddle_x(rules.ball.x + 20.0)
		var events := rules.step(FRAME)
		broken += events.count(BricksRules.Event.BRICK_BROKEN)
		escaped = escaped or rules.ball.x < 0 or rules.ball.x > rules.field.x or rules.ball.y < 0
		if events.has(BricksRules.Event.LEVEL_CLEARED) or events.has(BricksRules.Event.BALL_LOST):
			break
	check(not escaped and rules.lives == 3, "two minutes of play: the ball stays inside and the following paddle never misses")
	check(broken >= 30, "two minutes of play breaks plenty of bricks (%d)" % broken)


# --- Power-ups ---

# A rules object with one brick right above the first ball, which is flying up at it.
func _ball_under_brick(rules: BricksRules) -> Dictionary:
	rules.new_game()
	var brick: Dictionary = rules.bricks[rules.bricks.size() - 1]
	rules.bricks.assign([brick, rules.bricks[0]])
	rules.ball_on_paddle = false
	rules.ball = Vector2((brick["rect"] as Rect2).get_center().x, (brick["rect"] as Rect2).end.y + 30)
	rules.velocity = Vector2(0, -400)
	return brick


func _power_checks() -> void:
	var rules := BricksRules.new()
	rules.power_chance = 1.0
	var brick := _ball_under_brick(rules)
	var seen := run_until(rules, [BricksRules.Event.BRICK_BROKEN], 1.0)
	check(seen.has(BricksRules.Event.POWER_DROPPED) and rules.drops.size() == 1, "a broken brick can drop a capsule")
	check(rules.drops[0]["pos"] == (brick["rect"] as Rect2).get_center(), "the capsule starts where the brick was")
	rules.power_chance = 0.0
	var y: float = rules.drops[0]["pos"].y
	rules.step(0.5)
	check(is_equal_approx(rules.drops[0]["pos"].y - y, GameSettings.BRICKS_POWER_FALL_SPEED * 0.5), "capsules fall at 170 pixels a second")

	# Missed capsules vanish; caught ones count.
	rules.paddle_x = 60
	rules.drops[0]["pos"].x = 800
	rules.ball = Vector2(500, 100)
	rules.velocity = Vector2(0, 0.001)
	run_until(rules, [BricksRules.Event.POWER_CAUGHT], 4.0)
	check(rules.drops.is_empty() and rules.power_time.is_empty(), "a capsule the paddle misses falls away with no effect")
	var score := rules.score
	rules.drops.append({"pos": Vector2(rules.paddle_x, 300), "kind": "wide"})
	seen = run_until(rules, [BricksRules.Event.POWER_CAUGHT], 3.0)
	check(seen.has(BricksRules.Event.POWER_CAUGHT) and rules.just_caught == ["wide"], "the paddle catches a capsule that lands on it")
	check(rules.score - score == GameSettings.BRICKS_POWER_POINTS, "catching a capsule scores 50")

	# Wide paddle.
	check(is_equal_approx(rules.paddle_size.x, GameSettings.BRICKS_PADDLE_SIZE.x * GameSettings.BRICKS_WIDE_SCALE) and rules.has_power("wide"), "Wide paddle makes the paddle 1.6 times as wide")
	check(rules.paddle_rect().position.x >= 0.0, "the wider paddle stays inside the walls")
	rules.step(GameSettings.BRICKS_POWERS["wide"]["seconds"] + 0.1)
	check(is_equal_approx(rules.paddle_size.x, GameSettings.BRICKS_PADDLE_SIZE.x) and not rules.has_power("wide"), "Wide paddle wears off after 15 seconds")

	# Slow ball.
	_ball_under_brick(rules)
	rules.power_chance = 0.0
	rules.ball = Vector2(500, 300)
	rules.velocity = Vector2(0, -400)
	rules.apply_power("slow")
	rules.step(0.5)
	check(is_equal_approx(rules.ball.y, 300 - 400 * 0.5 * GameSettings.BRICKS_SLOW_SCALE), "Slow ball moves the ball at 60% speed")
	rules.power_time.clear()
	rules.step(0.1)
	check(is_equal_approx(rules.ball.y, 300 - 400 * 0.5 * GameSettings.BRICKS_SLOW_SCALE - 40), "and full speed again once it wears off")

	# Three balls.
	_ball_under_brick(rules)
	rules.power_chance = 0.0
	rules.ball = Vector2(500, 300)
	rules.apply_power("multi")
	check(rules.balls.size() == 3, "Three balls adds two more balls")
	check(rules.balls.all(func(b: Dictionary) -> bool: return b["vel"].y < 0.0) and rules.balls[1]["vel"] != rules.balls[2]["vel"], "the new balls fly upwards, at different angles")
	# Two fall out of the bottom: no ball is lost while one is still in play.
	for i in [1, 2]:
		rules.balls[i]["pos"] = Vector2(100 * i, GameSettings.BRICKS_PADDLE_Y + 30)
		rules.balls[i]["vel"] = Vector2(0, 400)
	rules.paddle_x = 800
	seen = run_until(rules, [BricksRules.Event.BALL_LOST], 0.5)
	check(rules.balls.size() == 1 and rules.lives == 3 and not seen.has(BricksRules.Event.BALL_LOST), "losing extra balls doesn't cost a life while one is left")
	rules.apply_power("multi")
	rules.balls[0]["pos"] = Vector2(100, GameSettings.BRICKS_PADDLE_Y + 30)
	rules.balls[0]["vel"] = Vector2(0, 400)
	rules.step(0.3)
	check(rules.balls.size() == 2 and not rules.ball_on_paddle and rules.lives == 3, "if the first ball falls, the others play on")

	# Catch.
	_ball_under_brick(rules)
	rules.power_chance = 0.0
	rules.apply_power("catch")
	rules.paddle_x = 400
	rules.ball = Vector2(430, GameSettings.BRICKS_PADDLE_Y - 40)
	rules.velocity = Vector2(0, 300)
	seen = run_until(rules, [BricksRules.Event.CAUGHT_BALL], 1.0)
	check(seen.has(BricksRules.Event.CAUGHT_BALL) and rules.ball_on_paddle, "Catch holds the ball on the paddle")
	rules.move_paddle(1.0, 0.1)
	check(is_equal_approx(rules.ball.x - rules.paddle_x, 30.0), "the caught ball moves with the paddle, where it landed")
	rules.launch()
	check(rules.velocity.x > 0.0 and rules.velocity.y < 0.0, "launching a caught ball aims it by where it sat")
	rules.ball = Vector2(rules.paddle_x, GameSettings.BRICKS_PADDLE_Y - 40)
	rules.velocity = Vector2(0, 300)
	run_until(rules, [BricksRules.Event.CAUGHT_BALL], 1.0)
	rules.step(GameSettings.BRICKS_POWERS["catch"]["seconds"])
	check(not rules.has_power("catch") and not rules.ball_on_paddle, "when Catch wears off, a held ball launches by itself")

	# Extra ball.
	rules.new_game()
	rules.apply_power("life")
	check(rules.lives == 4, "Extra ball gives one more ball")
	for i in 5:
		rules.apply_power("life")
	check(rules.lives == GameSettings.BRICKS_MAX_LIVES, "but never more than 5")

	# Losing a ball clears powers and capsules.
	rules.new_game()
	rules.apply_power("wide")
	rules.apply_power("multi")
	rules.drops.append({"pos": Vector2(800, 100), "kind": "slow"})
	rules.paddle_x = 800
	for b in rules.balls:
		b["pos"] = Vector2(100, GameSettings.BRICKS_PADDLE_Y + 30)
		b["vel"] = Vector2(0, 400)
	seen = run_until(rules, [BricksRules.Event.BALL_LOST], 1.0)
	check(seen.has(BricksRules.Event.BALL_LOST) and rules.lives == 2, "losing every ball costs one life")
	check(rules.power_time.is_empty() and rules.drops.is_empty() and rules.balls.size() == 1 and is_equal_approx(rules.paddle_size.x, GameSettings.BRICKS_PADDLE_SIZE.x), "a lost ball clears powers and capsules")

	# Over many drops, every kind turns up.
	var kinds := {}
	for i in 300:
		kinds[rules.pick_power()] = true
	check(kinds.size() == GameSettings.BRICKS_POWERS.size(), "all 5 kinds of power-up can drop")


# --- The real screen, played with key presses ---

func _screen_checks() -> void:
	var pad: Node = root.get_node("Pad")
	var game: Control = load("res://scenes/bricks.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.rules.power_chance = 0.0
	check(game.state == game.State.PLAYING and game.rules.ball_on_paddle, "the game opens with the ball waiting on the paddle")
	check(not pad.enabled, "the controller menu frame is off while playing")
	check(game.level_label.text == "Level 1: Warm-up" and game.lives_label.text == "Balls  3", "the top bar shows the level and balls left")

	var x: float = game.rules.paddle_x
	await hold(KEY_LEFT, 0.25)
	check(game.rules.paddle_x < x - 100.0, "the left arrow moves the paddle left")
	x = game.rules.paddle_x
	await hold(KEY_D, 0.25)
	check(game.rules.paddle_x > x + 100.0, "D moves the paddle right")

	await press(KEY_SPACE)
	check(not game.rules.ball_on_paddle, "Space launches the ball")

	await press(KEY_ESCAPE)
	check(game.state == game.State.PAUSED and game.pause_box.visible and pad.enabled, "Esc pauses, shows the pause box and turns the menu frame back on")
	var ball: Vector2 = game.rules.ball
	await wait_seconds(0.5)
	check(game.rules.ball == ball, "the ball stays still while paused")
	await press(KEY_ESCAPE)
	check(game.state == game.State.PLAYING and not game.pause_box.visible, "Esc again carries on")

	# Clear the level: leave just one brick, right in the ball's way.
	game.rules.bricks.assign([game.rules.bricks[0]])
	var last: Rect2 = game.rules.bricks[0]["rect"]
	game.rules.ball = Vector2(last.get_center().x, last.end.y + 40)
	game.rules.velocity = Vector2(0, -400)
	await wait_seconds(0.3)
	check(game.state == game.State.CLEARED, "breaking the last brick clears the level")
	await wait_seconds(1.0)
	check(game.cleared_box.visible and pad.enabled, "the level cleared box shows after a short pause")
	game.cleared_box.get_node("%NextLevel").pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.level == 2 and game.level_label.text == "Level 2: Stripes", "Next level lays out level 2")

	# Lose all three balls.
	for i in 3:
		game.rules.launch()
		game.rules.ball = Vector2(60, GameSettings.BRICKS_PADDLE_Y + 30)
		game.rules.velocity = Vector2(0, 400)
		game.rules.paddle_x = 800
		await wait_seconds(0.3)
	check(game.state == game.State.OVER and game.lives_label.text == "Balls  0", "losing the third ball ends the game")
	await wait_seconds(1.0)
	check(game.over_box.visible, "the game over box shows after a short pause")
	var saved := int(root.get_node("Prefs").get_value(GameSettings.BRICKS_BEST_KEY, 0))
	check(game.best > 0 and saved == game.best, "a new best score is saved (%d)" % saved)
	check(game.over_note.text == "New best score!", "the game over box says it's a new best")

	game.over_box.get_node("%PlayAgain").pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.level == 1 and game.rules.score == 0 and game.rules.lives == 3, "Play again starts a fresh game at level 1")
	check(game.best_label.text == "Best  %d" % saved, "the best score stays on screen")
	game.queue_free()
	await process_frame
	check(pad.enabled, "leaving the game turns the controller menu frame back on")


# --- Box 3 on the start menu ---

func _start_menu_checks() -> void:
	var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var grid: GridContainer = menu.get_node("Grid")
	var box_3: Button = grid.get_child(2)
	var box_5: Button = grid.get_child(4)
	check(not box_3.disabled and box_3.tooltip_text == "Play Brick Smash", "box 3 on the start menu is Brick Smash, and unlocked")
	check(box_5.disabled, "box 5 is still locked")
	menu.queue_free()
	await process_frame

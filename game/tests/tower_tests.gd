extends SceneTree
## Checks for game 5, The Tower: the rules step by step, then the real screen
## with key presses, saving, and its box on the start menu.
## Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/tower_tests.gd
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


func send(event: InputEvent) -> void:
	for pressed in [true, false]:
		var copy := event.duplicate()
		copy.pressed = pressed
		Input.parse_input_event(copy)
		Input.flush_buffered_events()
		await process_frame


func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	await send(event)


func press_pad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	await send(event)


func _run() -> void:
	var prefs: Node = root.get_node("Prefs")
	prefs.path = "user://test_tower_settings.cfg"
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()

	_upgrade_checks()
	_wave_checks()
	_fight_checks()
	_full_run_checks()
	await _screen_checks()
	await _start_menu_checks()

	DirAccess.remove_absolute(prefs.path)
	print("\n", "ALL PASSED: " if failures == 0 else "SOME FAILED: ", failures, " failed")
	quit(1 if failures > 0 else 0)


## A game with nothing on the field and no more enemies coming this wave.
func quiet_rules() -> TowerRules:
	var rules := TowerRules.new(1)
	rules._to_spawn.clear()
	return rules


func run_for(rules: TowerRules, seconds: float) -> Array:
	var seen: Array = []
	for i in roundi(seconds * 60):
		seen.append_array(rules.step(FRAME))
	return seen


# --- Upgrades ---

func _upgrade_checks() -> void:
	for tab in GameSettings.TOWER_TABS:
		var count := GameSettings.TOWER_UPGRADES.values().filter(func(u: Dictionary) -> bool: return u["tab"] == tab).size()
		check(count == 6, "the %s tab has 6 upgrades" % tab)

	var rules := quiet_rules()
	check(rules.cash == GameSettings.TOWER_START_CASH and rules.wave == 1 and rules.health == rules.value("health"), "a run starts on wave 1 with full health and some cash")
	var price := rules.cost("damage")
	var damage := rules.value("damage")
	check(rules.buy("damage") and rules.cash == GameSettings.TOWER_START_CASH - price, "buying an upgrade takes its price")
	check(rules.value("damage") > damage and rules.cost("damage") > price, "the upgrade gets better and the next one costs more")
	rules.cash = 0
	check(not rules.buy("damage") and rules.cash == 0, "you can't buy without enough cash")
	rules.cash = 1e6
	rules.health = 10
	var full := rules.value("health")
	rules.buy("health")
	check(is_equal_approx(rules.health, 10 + rules.value("health") - full), "a Health upgrade also adds that much health now")
	rules.bought["range"] = GameSettings.TOWER_UPGRADES["range"]["max"]
	check(rules.is_maxed("range") and not rules.buy("range"), "a maxed upgrade can't be bought")

	rules.workshop = {"damage": 3}
	rules.new_run()
	check(rules.level("damage") == 3 and rules.level("health") == 0, "a new run keeps Workshop levels and drops the run's own")
	check(rules.cost("damage") == GameSettings.tower_cash_cost("damage", 0), "Workshop levels don't make cash prices higher")

	var safe := true
	for id in GameSettings.TOWER_UPGRADES:
		var top := GameSettings.tower_value(id, GameSettings.TOWER_UPGRADES[id]["max"])
		if GameSettings.TOWER_UPGRADES[id]["format"] == "percent":
			safe = safe and top <= 1.0
	check(safe and GameSettings.tower_value("defence", GameSettings.TOWER_UPGRADES["defence"]["max"]) < 1.0, "no chance goes past 100%, and Defence can't block everything")
	check(GameSettings.tower_value_text("crit_chance", 0) == "5%" and GameSettings.tower_value_text("crit_factor", 0) == "×1.50" and GameSettings.tower_value_text("wave_cash", 0) == "$5", "values are written as %, × and $")


# --- Waves ---

func _wave_checks() -> void:
	var rules := TowerRules.new(2)
	rules.workshop = {"health": 200, "damage": 100}
	rules.new_run()
	var coins := rules.coins_earned
	var wave_length := GameSettings.TOWER_WAVE_TIME + GameSettings.TOWER_BREAK_TIME
	var events := run_for(rules, wave_length + 0.1)
	check(rules.wave == 2 and events.has(TowerRules.Event.WAVE_SURVIVED) and events.has(TowerRules.Event.WAVE_STARTED), "surviving wave 1 starts wave 2")
	check(rules.coins_earned >= coins + 1, "a survived wave pays coins")
	check(rules.kills > 0, "the tower shoots enemies by itself (%d beaten)" % rules.kills)
	check(GameSettings.tower_enemy_health(10) > GameSettings.tower_enemy_health(1) and GameSettings.tower_enemy_damage(10) > GameSettings.tower_enemy_damage(1) and GameSettings.tower_wave_enemies(10) > GameSettings.tower_wave_enemies(1), "later waves have more, tougher enemies")
	check(TowerRules.is_boss_wave(10) and not TowerRules.is_boss_wave(9), "every 10th wave has a boss")
	rules._begin_wave(10)
	events = run_for(rules, 0.1)
	check(events.has(TowerRules.Event.BOSS_ARRIVED) and rules.enemies.any(func(e: Dictionary) -> bool: return e["kind"] == "boss"), "the boss leads wave 10")
	# Ciaran's targets: wave, then Drifter health, damage and speed, Dart speed,
	# chances of Drifter, Dart, Brute and Spitter, and enemies in the wave.
	for row in [[50, 477.46, 81.33, 1.03, 2.16, 82, 8, 7, 3, 17], [114, 6190.0, 543.8, 1.08, 2.63, 74, 10, 10, 6, 22],
			[226, 84290.0, 3360.0, 1.17, 3.2, 69, 11, 13, 7, 26], [250, 142350.0, 4610.0, 1.21, 3.31, 67, 12, 14, 7, 28]]:
		var number: int = row[0]
		var unit := GameSettings.TOWER_SPEED_UNIT
		var got := [GameSettings.tower_enemy_health(number), GameSettings.tower_enemy_damage(number),
			GameSettings.tower_enemy_speed("drifter", number) / unit, GameSettings.tower_enemy_speed("dart", number) / unit,
			GameSettings.tower_enemy_chance("drifter", number), GameSettings.tower_enemy_chance("dart", number),
			GameSettings.tower_enemy_chance("brute", number), GameSettings.tower_enemy_chance("spitter", number),
			GameSettings.tower_wave_enemies(number)]
		var matches := true
		for i in got.size():
			matches = matches and is_equal_approx(got[i], row[i + 1])
		check(matches, "wave %d matches its balance targets" % number)
	var rising := true
	for number in range(1, 400):
		rising = rising and GameSettings.tower_enemy_health(number + 1) > GameSettings.tower_enemy_health(number) \
			and GameSettings.tower_enemy_damage(number + 1) > GameSettings.tower_enemy_damage(number)
	check(rising, "health and damage rise every wave, past 250 too")
	check(GameSettings.tower_wave_enemies(1000) == 28 and is_equal_approx(GameSettings.tower_enemy_chance("drifter", 1000), 67), "the mix and number of enemies stay put after wave 250")
	var early := {}
	for i in 300:
		early[rules._pick_kind(1)] = true
	check(early.keys() == ["drifter"], "wave 1 only has Drifters")

	rules = quiet_rules()
	rules.cash = 100
	rules.bought["interest"] = 10
	rules.wave_time = wave_length - 0.01
	rules.step(FRAME)
	check(is_equal_approx(rules.cash, 100 + 5 + 10), "a wave pays its cash plus 10%% interest on 100 (%.1f)" % rules.cash)


# --- Fighting ---

func _fight_checks() -> void:
	var middle := GameSettings.TOWER_FIELD / 2.0
	var rules := quiet_rules()
	var outside := true
	for i in 200:
		var pos: Vector2 = rules.spawn("drifter")["pos"]
		outside = outside and not Rect2(Vector2.ZERO, GameSettings.TOWER_FIELD).has_point(pos)
	check(outside, "enemies arrive from outside the play area")

	rules = quiet_rules()
	rules.spawn("drifter", middle + Vector2(rules.value("range") + 60, 0))
	run_for(rules, 0.2)
	check(rules.bolts.is_empty(), "the tower doesn't shoot past its range")
	rules.enemies[0]["pos"] = middle + Vector2(100, 0)
	var cash := rules.cash
	var events := run_for(rules, 3.0)
	check(events.has(TowerRules.Event.KILLED) and rules.enemies.is_empty() and rules.cash > cash, "an enemy in range is shot, and pays cash")

	rules = quiet_rules()
	rules.spawn("drifter", middle + Vector2(130, 0))
	var near := rules.spawn("drifter", middle + Vector2(-80, 0))
	rules.step(FRAME)
	check(rules.bolts.size() == 1 and is_same(rules.bolts[0]["target"], near), "it shoots the nearest enemy first")

	rules = quiet_rules()
	rules.bought["damage"] = 50
	for i in 4:
		rules.spawn("drifter", middle + Vector2(130, i * 10 - 20))
	rules.bought["multishot"] = 50 # 100%
	rules.step(FRAME)
	check(rules.bolts.size() == GameSettings.TOWER_MULTISHOT, "a multishot fires at 3 enemies")
	var aimed := {}
	for bolt in rules.bolts:
		aimed[bolt["target"]["pos"]] = true
	check(aimed.size() == 3, "each multishot bolt has its own target")

	# Hits on the tower. Damage is set to nearly nothing so the enemy lives.
	rules = quiet_rules()
	var brute := rules.spawn("brute", middle + Vector2(GameSettings.TOWER_RADIUS + 16, 0))
	brute["health"] = 1e6
	brute["max_health"] = 1e6
	var before := rules.health
	events = Array(rules.step(FRAME))
	check(events.has(TowerRules.Event.TOWER_HIT) and rules.health < before, "an enemy touching the tower hurts it")
	events = run_for(rules, 0.9)
	check(not events.has(TowerRules.Event.TOWER_HIT), "it hits once a second, not every frame")

	rules.bought["defence"] = 50
	rules.bought["thorns"] = 20
	rules.bought["regen"] = 0
	brute["hit_timer"] = 0.0
	before = rules.health
	var brute_health: float = brute["health"]
	rules.bolts.clear()
	rules._step_enemies(FRAME, [] as Array[TowerRules.Event])
	check(is_equal_approx(before - rules.health, brute["damage"] * 0.5), "50% Defence halves the hit")
	check(is_equal_approx(brute_health - brute["health"], brute["max_health"] * 0.2), "20% Thorns takes a fifth of the enemy's full health")

	rules = quiet_rules()
	var spitter := rules.spawn("spitter", middle + Vector2(125, 0))
	spitter["health"] = 1e6
	events = run_for(rules, 1.5)
	check(events.has(TowerRules.Event.TOWER_HIT) and spitter["pos"].distance_to(middle) > 100, "a Spitter stops and shoots from a distance")

	rules = quiet_rules()
	rules.bought["knockback"] = 100
	var pushed := rules.spawn("drifter", middle + Vector2(80, 0))
	pushed["health"] = 1e6
	run_for(rules, 0.2)
	check(pushed["pos"].distance_to(middle) > 100, "knockback pushes an enemy away")
	rules = quiet_rules()
	rules.bought["knockback"] = 100
	var heavy := rules.spawn("boss", middle + Vector2(100, 0))
	heavy["speed"] = 0.0
	heavy["health"] = 1e6
	run_for(rules, 0.2)
	var push: float = heavy["pos"].distance_to(middle) - 100
	check(push > 0.0 and push < 10.0, "an Overlord is so heavy it barely moves (%.1f)" % push)

	rules = quiet_rules()
	rules.health = 5
	run_for(rules, 5.0)
	check(is_equal_approx(rules.health, 5 + 5 * rules.value("regen")), "the tower repairs itself")
	run_for(rules, 18.0)
	rules.health = rules.value("health")
	rules.step(FRAME)
	check(rules.health <= rules.value("health"), "health never goes past full")

	rules = quiet_rules()
	rules.spawn("drifter", middle + Vector2(GameSettings.TOWER_RADIUS + 10, 0))
	rules.health = 0.5
	events = Array(rules.step(FRAME))
	check(events.has(TowerRules.Event.GAME_OVER) and rules.over and rules.health == 0.0, "the run ends when health reaches 0")
	check(rules.step(1.0).is_empty() and not rules.can_buy("damage"), "nothing more happens after that")


## Whole runs, at the slowest and fastest speeds.
func _full_run_checks() -> void:
	for game_speed in [1.0, 3.0]:
		var rules := TowerRules.new(7)
		var most := 0
		for i in 60 * 60 * 30:
			rules.step(FRAME * game_speed)
			most = maxi(most, rules.enemies.size())
			for id in ["damage", "health", "attack_speed", "regen"]:
				rules.buy(id)
			if rules.over:
				break
		check(rules.over and rules.wave >= 5 and rules.wave <= 40 and most <= GameSettings.TOWER_ENEMY_LIMIT, "a first run at x%d with sensible buying ends at a fair wave (%d)" % [game_speed, rules.wave])


# --- The real screen ---

func _screen_checks() -> void:
	var prefs: Node = root.get_node("Prefs")
	prefs.set_value(GameSettings.TOWER_COINS_KEY, 12)
	var game: Control = load("res://scenes/tower.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	check(game.state == game.State.WORKSHOP and game.workshop_card.visible and game.coins == 12, "the game opens in the Workshop with your saved coins")
	var price := GameSettings.tower_coin_cost("damage", 0)
	await press(KEY_1)
	check(game.workshop["damage"] == 1 and game.coins == 12 - price, "1 buys Damage in the Workshop with coins")
	check(int(prefs.get_value(GameSettings.TOWER_WORKSHOP_KEY, {}).get("damage", 0)) == 1 and prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == 12 - price, "the Workshop level and coins are saved")
	game.coins = 0
	await press(KEY_1)
	check(game.workshop["damage"] == 1 and game.coins == 0, "you can't buy without enough coins")

	game.start_button.pressed.emit()
	check(game.state == game.State.PLAYING and not game.workshop_card.visible and game.rules.level("damage") == 1, "Start run begins with the Workshop upgrade")
	await press(KEY_1)
	check(game.rules.bought["damage"] == 1 and game.workshop["damage"] == 1, "in a run, 1 buys Damage with cash and leaves the Workshop alone")
	game.rules.cash = 1000.0
	game.upgrade_buttons[1].pressed.emit()
	check(game.rules.bought["attack_speed"] == 1, "clicking an upgrade button buys it")
	await press(KEY_E)
	check(game.tab == "defence" and game.upgrade_buttons[0].get_node("%Name").text == "Health", "E opens the Defence tab")
	await press_pad(JOY_BUTTON_LEFT_SHOULDER)
	check(game.tab == "attack", "LB on a controller goes back a tab")
	game.tab_buttons["utility"].pressed.emit()
	check(game.tab == "utility", "clicking a tab opens it")

	await press(KEY_EQUAL)
	check(game.speed() == 1.5, "+ speeds the game up")
	var time: float = game.rules.wave_time
	await wait_seconds(1.0)
	check(absf(game.rules.wave_time - time - 1.5) < 0.1, "×1.5 speed really is 1.5 times as fast")
	await press(KEY_MINUS)
	await press(KEY_MINUS)
	check(game.speed() == 1.0, "- slows it down, but not below ×1")

	await press(KEY_ESCAPE)
	check(game.state == game.State.PAUSED and game.pause_box.visible, "Esc pauses")
	time = game.rules.wave_time
	await press(KEY_1)
	await wait_seconds(0.3)
	check(game.rules.wave_time == time and game.rules.bought["cash_bonus"] == 0, "nothing moves and nothing is bought while paused")
	await press(KEY_ESCAPE)
	check(game.state == game.State.PLAYING, "Esc again carries on")
	await press_pad(JOY_BUTTON_START)
	await press_pad(JOY_BUTTON_B)
	check(game.state == game.State.PLAYING, "Start pauses and B carries on, on a controller")

	game.rules.coins_earned = 7.6
	game.rules.wave = 6
	game.rules.health = -1.0
	await wait_seconds(0.1)
	check(game.state == game.State.OVER and not game.over_box.visible, "the tower falling ends the run")
	await wait_seconds(1.2)
	check(game.over_box.visible and game.over_note.text == "New best wave!", "the end box shows after a moment, with the new best wave")
	check(game.coins == 7 and prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == 7 and prefs.get_value(GameSettings.TOWER_BEST_KEY, 0) == 6, "the run's coins and best wave are saved")
	game.over_box.get_node("%Workshop").pressed.emit()
	check(game.state == game.State.WORKSHOP and game.coins == 7 and game.rules.enemies.is_empty(), "Workshop goes back to spend them, counted once")

	game.start_button.pressed.emit()
	game.rules.coins_earned = 3.0
	await press(KEY_ESCAPE)
	game.pause_box.get_node("%GiveUp").pressed.emit()
	check(game.state == game.State.WORKSHOP and game.coins == 10, "giving up keeps the run's coins")
	game.start_button.pressed.emit()
	game.rules.coins_earned = 5.0
	current_scene = null
	game.queue_free()
	await process_frame
	await process_frame
	check(prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == 15, "leaving in the middle of a run keeps its coins too")


# --- Box 5 on the start menu ---

func _start_menu_checks() -> void:
	var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var grid: GridContainer = menu.get_node("Grid")
	var box: Button = grid.get_child(4)
	check(not box.disabled and box.tooltip_text == "Play The Tower", "box 5 on the start menu is The Tower, and unlocked")
	check(range(5, 9).all(func(i: int) -> bool: return grid.get_child(i).disabled), "boxes 6 to 9 are still locked")
	menu.queue_free()
	await process_frame

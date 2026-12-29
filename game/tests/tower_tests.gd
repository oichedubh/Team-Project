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
	_card_checks()
	_lab_checks()
	_save_checks()
	_tier_checks()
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
			[226, 84290.0, 3360.0, 1.17, 3.2, 69, 11, 13, 7, 26], [250, 142350.0, 4610.0, 1.21, 3.31, 67, 12, 14, 7, 28],
			[451, 2539500.0, 27620.0, 1.35, 4.33, 62, 13, 16, 9, 32],
			[502, 4563500.0, 39250.0, 1.37, 4.7, 62, 13, 16, 9, 32],
			[525, 5514500.0, 45030.0, 1.38, 4.73, 62, 13, 16, 9, 32]]:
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
	for number in range(1, 700):
		rising = rising and GameSettings.tower_enemy_health(number + 1) > GameSettings.tower_enemy_health(number) \
			and GameSettings.tower_enemy_damage(number + 1) > GameSettings.tower_enemy_damage(number)
	check(rising, "health and damage rise every wave, past 525 too")
	check(GameSettings.tower_wave_enemies(1000) == 32 and is_equal_approx(GameSettings.tower_enemy_chance("drifter", 1000), 62), "the mix and number of enemies stay put after wave 525")
	var dart := GameSettings.tower_enemy_speed("dart", 625) / GameSettings.TOWER_SPEED_UNIT
	check(dart > 4.73 and dart < 5.0 and GameSettings.tower_enemy_speed("drifter", 625) > GameSettings.tower_enemy_speed("drifter", 525), "speeds keep rising gently after wave 525 (a Dart's is %.2f at 625)" % dart)
	var rares := true
	for row in [["leech", 2.0, 1.0, 0.4, 200.0], ["splitter", 2.0, 0.5, 0.6, 200.0], ["lancer", 1.0, 2.0, 0.4, 500.0]]:
		var info: Dictionary = GameSettings.TOWER_ENEMIES[row[0]]
		rares = rares and GameSettings.tower_enemy_chance(row[0], 451) == 0.0 and is_equal_approx(GameSettings.tower_enemy_chance(row[0], 502), 0.33) and is_equal_approx(GameSettings.tower_enemy_chance(row[0], 525), 0.33) \
			and info["health"] == row[1] and info["damage"] == row[2] and info["speed"] == row[3] and info["mass"] == row[4]
	check(rares, "Leeches, Splitters and Lancers match waves 502 and 525, and none come by wave 451")
	var picked := {}
	for i in 20000:
		var kind := rules._pick_kind(502)
		picked[kind] = picked.get(kind, 0) + 1
	check(["leech", "splitter", "lancer"].all(func(k: String) -> bool: return picked.get(k, 0) > 30 and picked[k] < 110) and not picked.has("shard") and not picked.has("boss"), "about 1 in 300 enemies is each rare kind (%s)" % picked)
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
	var leech := rules.spawn("leech", middle + Vector2(GameSettings.TOWER_RADIUS + 15, 0))
	leech["max_health"] = 1000.0
	leech["health"] = 500.0
	rules.step(FRAME)
	check(is_equal_approx(leech["health"], 650.0), "a Leech heals itself by 15% when it hits the tower")

	rules = quiet_rules()
	var splitter := rules.spawn("splitter", middle + Vector2(100, 0))
	rules._damage_enemy(splitter, 1e9, false, [] as Array[TowerRules.Event])
	check(rules.enemies.size() == 3 and rules.enemies.all(func(e: Dictionary) -> bool: return e["kind"] == "shard"), "a Splitter breaks into 3 Shards")
	rules._damage_enemy(rules.enemies[0], 1e9, false, [] as Array[TowerRules.Event])
	check(rules.enemies.size() == 2, "and a Shard doesn't split again")

	rules = quiet_rules()
	var lancer := rules.spawn("lancer", middle + Vector2(141, 0))
	lancer["health"] = 1e6
	events = run_for(rules, 2.0)
	check(not events.has(TowerRules.Event.TOWER_HIT), "a Lancer charges up first")
	rules.health = rules.value("health")
	events = run_for(rules, 1.0)
	check(events.count(TowerRules.Event.TOWER_HIT) == 1 and lancer["pos"].distance_to(middle) > 139, "then fires a beam from a distance")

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


# --- Cards ---

func _card_checks() -> void:
	check(range(6).map(func(i: int) -> int: return GameSettings.tower_card_level([0, 1, 2, 3, 14, 15][i])) == [0, 1, 1, 2, 4, 5], "1, 3, 6, 10 and 15 copies make levels 1 to 5")
	var progress := TowerProgress.new()
	check(not progress.toggle_card("keen_edge"), "a card you haven't found can't be equipped")
	var found := progress.add_card("keen_edge")
	check(found["new_level"] and found["level"] == 1 and progress.toggle_card("keen_edge"), "a found card can be equipped")
	progress.add_card("thick_walls")
	progress.add_card("spyglass")
	progress.toggle_card("thick_walls")
	check(not progress.toggle_card("spyglass") and progress.equipped.size() == 2, "only 2 fit in the first 2 slots")
	progress.coins = progress.card_slot_cost()
	check(progress.buy_card_slot() and progress.coins == 0 and progress.toggle_card("spyglass"), "buying a slot makes room for a third")
	check(progress.toggle_card("spyglass") and progress.equipped.size() == 2, "pressing an equipped card takes it off")
	for i in 14:
		progress.add_card("keen_edge")
	found = progress.add_card("keen_edge")
	check(progress.card_level("keen_edge") == 5 and found["coins"] == GameSettings.TOWER_CARD_SPARE_COINS and progress.coins == found["coins"], "a spare copy of a top level card pays coins")
	var counts := {"common": 0, "rare": 0, "epic": 0}
	for i in 2000:
		counts[GameSettings.TOWER_CARDS[progress.find_card()["id"]]["rarity"]] += 1
	check(counts["common"] > counts["rare"] and counts["rare"] > counts["epic"] and counts["epic"] > 50, "rarer cards turn up less often (%s)" % counts)

	var rules := quiet_rules()
	var damage := rules.value("damage")
	var critical := rules.value("crit_chance")
	rules.cards = {"keen_edge": 2, "weak_spots": 1}
	check(is_equal_approx(rules.value("damage"), damage * 1.3) and is_equal_approx(rules.value("crit_chance"), critical + 0.05), "cards change their upgrades")
	var highest: float = GameSettings.tower_value("crit_chance", GameSettings.TOWER_UPGRADES["crit_chance"]["max"]) + GameSettings.tower_card_value("weak_spots", 5)
	check(highest <= 1.0 and GameSettings.tower_card_value("cold_ring", 5) < 1.0 and GameSettings.tower_card_value("second_wind", 5) <= 1.0, "top level cards stay within sensible limits")

	var middle := GameSettings.TOWER_FIELD / 2.0
	rules = quiet_rules()
	rules.cards = {"second_wind": 1}
	var enemy := rules.spawn("drifter", middle + Vector2(GameSettings.TOWER_RADIUS + 10, 0))
	enemy["health"] = 1e6
	rules.health = 0.1
	var events := Array(rules.step(FRAME))
	check(events.has(TowerRules.Event.SECOND_WIND) and not rules.over and rules.health > rules.value("health") * 0.29 and enemy["pos"].distance_to(middle) > 140, "Second wind saves the tower and pushes enemies back")
	rules.health = -1.0
	rules.step(FRAME)
	check(rules.over, "but only once a run")

	var moved := []
	for cards in [{}, {"cold_ring": 1}]:
		rules = quiet_rules()
		rules.cards = cards
		enemy = rules.spawn("drifter", middle + Vector2(120, 0))
		enemy["health"] = 1e6
		run_for(rules, 1.0)
		moved.append(120.0 - (enemy["pos"].x - middle.x))
	check(absf(moved[1] - moved[0] * 0.88) < 0.05, "Cold ring slows enemies in range by 12%% (%.2f, not %.2f)" % [moved[1], moved[0]])


# --- The Lab ---

func _lab_checks() -> void:
	var now := [1000.0]
	var progress := TowerProgress.new()
	progress.reach_wave(1, 30) # the Lab is open
	progress.clock = func() -> float: return now[0]
	check(not progress.start_research("damage"), "research needs coins")
	progress.coins = 1000
	check(progress.start_research("damage") and progress.coins == 1000 - GameSettings.tower_lab_cost("damage", 0), "starting research takes its coins")
	check(not progress.start_research("damage") and not progress.start_research("health"), "one slot runs one piece of research")
	now[0] += GameSettings.TOWER_LAB_TIME - 1
	check(progress.finish_research().is_empty() and progress.labs["damage"] == 0 and is_equal_approx(progress.time_left("damage"), 1.0), "it isn't done early")
	now[0] += 1
	check(progress.finish_research() == ["damage"] and progress.labs["damage"] == 1 and progress.research.is_empty(), "it's done when the time is up")
	check(progress.buy_lab_slot() and progress.start_research("health") and progress.start_research("lab_speed"), "a second slot runs two at once")
	check(GameSettings.tower_lab_time(0, 10) < GameSettings.tower_lab_time(0, 0) and GameSettings.tower_lab_time(29, 0) <= GameSettings.TOWER_LAB_TIME_MAX, "Lab speed shortens research, and none takes over a day")
	check(GameSettings.tower_time_text(245) == "4:05" and GameSettings.tower_time_text(4800) == "1h 20m", "times are written as 4:05 and 1h 20m")

	var rules := quiet_rules()
	var damage := rules.value("damage")
	rules.labs = {"damage": 5, "start_cash": 2}
	check(is_equal_approx(rules.value("damage"), damage * 1.1), "5 levels of Damage research add 10%")
	rules.new_run()
	check(rules.cash == GameSettings.TOWER_START_CASH + 40, "Starting cash research adds to every run")


# --- Saving ---

func _save_checks() -> void:
	var prefs: Node = root.get_node("Prefs")
	var rules := TowerRules.new(11)
	rules.workshop = {"damage": 8, "health": 8}
	rules.cards = {"keen_edge": 1}
	rules.new_run()
	rules._begin_wave(12)
	run_for(rules, 14.0)
	rules.buy("damage")

	var progress := TowerProgress.new(prefs)
	progress.reach_wave(1, 30) # the Lab is open
	progress.coins = 500
	progress.add_card("cold_ring")
	progress.toggle_card("cold_ring")
	progress.start_research("cash_bonus")
	progress.saved_run = rules.save_run()
	progress.save()
	prefs.load_settings() # read the file again, as when the game is reopened
	var again := TowerProgress.new(prefs)
	check(again.coins == progress.coins and again.equipped == ["cold_ring"] and again.is_researching("cash_bonus"), "coins, cards and research come back from the file")
	check(not again.saved_run.is_empty(), "so does the run in progress")

	var loaded := TowerRules.new()
	loaded.workshop = rules.workshop
	loaded.load_run(again.saved_run)
	check(loaded.wave == 12 and is_equal_approx(loaded.wave_time, rules.wave_time) and is_equal_approx(loaded.health, rules.health) and is_equal_approx(loaded.cash, rules.cash) and loaded.kills == rules.kills, "a run carries on at the same wave, health and cash")
	check(loaded.bought == rules.bought and loaded.cards == rules.cards, "with the same upgrades and cards")
	check(loaded.enemies.size() == rules.enemies.size() and rules.enemies.size() > 0 and loaded.enemies[0]["pos"].is_equal_approx(rules.enemies[0]["pos"]) and loaded._to_spawn == rules._to_spawn, "and the same enemies (%d), with the rest still to come" % loaded.enemies.size())
	run_for(loaded, 40.0)
	check(loaded.over or loaded.wave > 12, "and it plays on normally")

	var broken: Dictionary = rules.save_run()
	broken["enemies"] = [{"kind": "dragon"}]
	check(not TowerRules.is_good_save(broken) and not TowerRules.is_good_save({}) and not TowerRules.is_good_save({"wave": 3}), "a damaged save is spotted")
	prefs.set_value(GameSettings.TOWER_RUN_KEY, broken)
	prefs.set_value(GameSettings.TOWER_CARDS_KEY, {"copies": {"keen_edge": 99}, "equipped": ["dragon", "keen_edge"], "slots": 50})
	again = TowerProgress.new(prefs)
	check(again.saved_run.is_empty() and again.equipped == ["keen_edge"] and again.card_slots == GameSettings.TOWER_CARD_SLOTS.size(), "and ignored, without losing the rest")

	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()


## Whole runs, at the slowest and fastest speeds.
func _full_run_checks() -> void:
	for game_speed in [1.0, 5.0]:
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


# --- Tiers and milestones ---

func _tier_checks() -> void:
	var rules := TowerRules.new(1)
	rules.tier = 3
	rules.new_run()
	var enemy := rules.spawn("drifter")
	check(is_equal_approx(enemy["health"], GameSettings.tower_enemy_health(1) * 12.0) and is_equal_approx(enemy["damage"], GameSettings.tower_enemy_damage(1) * 7.0), "tier 3 enemies are 12 times as tough and hit 7 times as hard")
	rules._survived_wave([] as Array[TowerRules.Event])
	check(is_equal_approx(rules.coins_earned, 2.0), "and coins are doubled")
	var saved := rules.save_run()
	var other := TowerRules.new(1)
	other.load_run(saved)
	check(TowerRules.is_good_save(saved) and other.tier == 3, "a saved run remembers its tier")
	saved.erase("tier")
	other.load_run(saved)
	check(TowerRules.is_good_save(saved) and other.tier == 1, "a run saved before tiers carries on as tier 1")
	saved["tier"] = 99
	check(not TowerRules.is_good_save(saved), "a run on a tier that doesn't exist is spotted")

	var prefs: Node = root.get_node("Prefs")
	prefs.set_values({GameSettings.TOWER_BEST_KEY: 540, GameSettings.TOWER_TIERS_KEY: {}, GameSettings.TOWER_MILESTONES_KEY: []})
	var progress := TowerProgress.new(prefs)
	check(progress.best(1) == 540 and progress.tiers_open() == 2, "a best wave from before tiers counts for tier 1")
	check(progress.milestones_ready().size() == 16, "and its milestones can be claimed")
	var won := progress.claim_milestones()
	check(won["coins"] == 40 + 50 + 150 + 300 + 300 + 400 + 600 + 1500 + 8000 + 2500 + 10000 + 30000 + 25000 + 100000 and won["cards"].size() == 18 and progress.labs["lab_speed"] == 3, "claiming pays the coins, 18 cards and 3 Lab speed levels")
	check(progress.claim_milestones()["coins"] == 0, "but only once")
	progress.choose_tier(5)
	var again := TowerProgress.new(prefs)
	check(again.tier == 2 and again.best(1) == 540 and again.milestones_ready().is_empty(), "the tier, best waves and claims are saved")
	again.reach_wave(2, 10)
	check(again.claim_milestones()["coins"] == 135, "tier 2 milestones pay half as much again")

	var new_player := TowerProgress.new()
	new_player.coins = 1000
	check(not new_player.start_research("damage") and not new_player.buy_lab_slot() and new_player.coins == 1000, "a new player's Lab is shut")
	new_player.labs["health"] = 1
	check(new_player.lab_open(), "anyone who has already used the Lab keeps it")
	prefs.set_values({GameSettings.TOWER_BEST_KEY: 0, GameSettings.TOWER_TIERS_KEY: {}, GameSettings.TOWER_MILESTONES_KEY: [], GameSettings.TOWER_LAB_KEY: {}, GameSettings.TOWER_CARDS_KEY: {}, GameSettings.TOWER_COINS_KEY: 0})


# --- The real screen ---

## The main menu of a new player; ends in the Workshop.
func _menu_checks(game: Control) -> void:
	var menu: Control = game.menu
	check(game.state == game.State.MENU and menu.visible and not game.board.visible and menu.coins_label.text == "12", "the game opens on its main menu, with your saved coins")
	check(menu.battle_button.text == "Start battle" and not menu.new_run_button.visible and menu.highest_label.text == "Highest wave: none yet", "a new player sees Start battle")
	await press(KEY_E)
	check(game.progress.tier == 1, "a tier that isn't open can't be picked")
	game.progress.reach_wave(1, 100)
	await press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.progress.tier == 2 and menu.tier_label.text == "Tier 2" and menu.bonus_label.text == "×1.50", "reaching wave 100 opens tier 2, and RB picks it")

	menu.milestones_button.pressed.emit()
	await process_frame
	check(menu.milestone_box.visible and menu.claim_button.text == "Claim all (10)", "Milestones shows how many you can claim")
	menu.claim_button.pressed.emit()
	await process_frame
	check(game.progress.coins == 12 + 11340 and not menu.claim_button.visible and menu.milestones_button.text == "Milestones", "Claim all pays both columns")
	await press(KEY_ESCAPE)
	check(not menu.milestone_box.visible and game.state == game.State.MENU, "Esc closes Milestones")
	menu.settings_button.pressed.emit()
	await process_frame
	await press(KEY_E)
	await press(KEY_ESCAPE)
	await process_frame
	check(not menu.settings_open() and game.state == game.State.MENU and current_scene == game, "Settings opens on top, and Esc closes only that")

	menu.battle_button.pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.tier == 2 and not menu.visible and game.wave_label.text == "Tier 2  ·  Wave 1", "Start battle plays the tier you picked")
	await press(KEY_ESCAPE)
	game.pause_box.get_node("%MainMenu").pressed.emit()
	await press(KEY_Q)
	check(game.state == game.State.MENU and menu.battle_button.text == "Resume battle\nTier 2, wave 1" and menu.new_run_button.text == "New run on tier 1", "Main menu saves the run, and a new run can use another tier")
	menu.new_run_button.pressed.emit()
	check(game.new_run_box.visible, "a new run asks before ending the saved one")
	await press(KEY_ESCAPE)
	menu.battle_button.pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.tier == 2 and game.progress.tier == 2, "Resume battle carries on with the run's own tier")
	game.rules._begin_wave(99)
	game.rules.wave_time = GameSettings.TOWER_WAVE_TIME + GameSettings.TOWER_BREAK_TIME - 0.05
	await wait_seconds(0.2)
	check(game.rules.wave == 100 and game.progress.tiers_open() == 3, "wave 100 on tier 2 opens tier 3")
	game.rules.health = 1e9
	await wait_seconds(2.6)
	check(game.banner.text.begins_with("Tier 3 is open"), "and says so, after the Overlord's warning")
	game._give_up()
	await press(KEY_ESCAPE)
	check(game.state == game.State.MENU and menu.battle_button.text == "Start battle", "Esc in the Workshop goes to the main menu")

	# Back to a new player for the checks after this.
	game.progress.coins = 12
	game.progress.tier = 1
	game.progress.bests.fill(0)
	game.progress.claimed.fill(0)
	for id in game.progress.copies:
		game.progress.copies[id] = 0
	menu.find_child("Workshop", true, false).pressed.emit()


func _screen_checks() -> void:
	var prefs: Node = root.get_node("Prefs")
	prefs.set_value(GameSettings.TOWER_COINS_KEY, 12)
	var game: Control = load("res://scenes/tower.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await _menu_checks(game)
	check(game.state == game.State.WORKSHOP and game.workshop_card.visible and not game.menu.visible and game.progress.coins == 12, "the Workshop tab opens the Workshop with your saved coins")
	var price := GameSettings.tower_coin_cost("damage", 0)
	await press(KEY_1)
	check(game.progress.workshop["damage"] == 1 and game.progress.coins == 12 - price, "1 buys Damage in the Workshop with coins")
	check(int(prefs.get_value(GameSettings.TOWER_WORKSHOP_KEY, {}).get("damage", 0)) == 1 and prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == 12 - price, "the Workshop level and coins are saved")
	game.progress.coins = 0
	await press(KEY_1)
	check(game.progress.workshop["damage"] == 1 and game.progress.coins == 0, "you can't buy without enough coins")

	game.start_button.pressed.emit()
	check(game.state == game.State.PLAYING and not game.workshop_card.visible and game.rules.level("damage") == 1, "Start run begins with the Workshop upgrade")
	await press(KEY_1)
	check(game.rules.bought["damage"] == 1 and game.progress.workshop["damage"] == 1, "in a run, 1 buys Damage with cash and leaves the Workshop alone")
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
	for i in 8:
		await press(KEY_EQUAL)
	time = game.rules.wave_time
	await wait_seconds(1.0)
	check(game.speed() == 5.0 and absf(game.rules.wave_time - time - 5.0) < 0.2, "speed goes up to ×5, and no further")
	game._change_speed(-8)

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
	check(game.progress.coins == 7 and prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == 7 and prefs.get_value(GameSettings.TOWER_BEST_KEY, 0) == 6, "the run's coins and best wave are saved")
	game.over_box.get_node("%Workshop").pressed.emit()
	check(game.state == game.State.WORKSHOP and game.progress.coins == 7 and game.rules.enemies.is_empty(), "Workshop goes back to spend them, counted once")

	game.start_button.pressed.emit()
	game.rules.coins_earned = 3.0
	await press(KEY_ESCAPE)
	game.pause_box.get_node("%GiveUp").pressed.emit()
	check(game.state == game.State.WORKSHOP and game.progress.coins == 10, "giving up keeps the run's coins")
	check(not game.continue_button.visible and game.progress.saved_run.is_empty(), "and leaves no run to continue")

	# Lab and Cards tabs.
	game.progress.coins = 100
	game.tab_buttons["lab"].pressed.emit()
	await press(KEY_1)
	check(game.progress.research.is_empty() and game.slot_label.text.begins_with("Reach wave 30"), "the Lab stays shut until you reach wave 30")
	game.progress.reach_wave(1, 30)
	game._refresh()
	check(game.upgrade_buttons[7].visible and not game.upgrade_buttons[8].visible and game.slot_row.visible, "the Lab tab lists 8 kinds of research")
	await press(KEY_1)
	check(game.progress.is_researching("damage") and game.upgrade_buttons[0].get_node("%Price").text.ends_with("left"), "1 starts research, and the button counts down")
	game.progress.research[0]["finish"] = 0.0
	await process_frame
	await process_frame
	check(game.progress.labs["damage"] == 1 and game.banner.text == "Research done: Damage", "finished research is announced")
	game.tab_buttons["cards"].pressed.emit()
	game.progress.add_card("spyglass")
	game.upgrade_buttons[5].pressed.emit()
	check(game.upgrade_buttons[9].visible and game.progress.equipped == ["spyglass"] and game.rules.cards.has("spyglass"), "the Cards tab lists 10 cards, and clicking one equips it")

	# Leaving a run and carrying it on.
	game.start_button.pressed.emit()
	game.tab_buttons["cards"].pressed.emit()
	game.upgrade_buttons[5].pressed.emit()
	check(game.progress.equipped == ["spyglass"], "cards can't be changed during a run")
	game.rules.wave = 10
	var boss: Dictionary = game.rules.spawn("boss", game.rules.centre() + Vector2(60, 0))
	boss["health"] = 0.1
	var cards_before := 0
	for id in game.progress.copies:
		cards_before += game.progress.copies[id]
	await wait_seconds(0.5)
	var cards_after := 0
	for id in game.progress.copies:
		cards_after += game.progress.copies[id]
	check(cards_after == cards_before + 1, "beating an Overlord drops a card")
	game.rules._begin_wave(23)
	game.rules.cash = 777.0
	var coins_now: int = game.progress.coins + floori(game.rules.coins_earned) - game._banked
	await press(KEY_ESCAPE)
	game.pause_box.get_node("%Workshop").pressed.emit()
	check(game.state == game.State.WORKSHOP and game.continue_button.visible and game.continue_button.text == "Continue run (wave 23)", "Workshop on the pause box saves the run")
	game.start_button.pressed.emit()
	check(game.new_run_box.visible and game.state == game.State.WORKSHOP, "New run asks before ending a saved run")
	await press(KEY_ESCAPE)
	check(not game.new_run_box.visible and game.state == game.State.WORKSHOP and not game.progress.saved_run.is_empty(), "Esc keeps the saved run")
	game.continue_button.pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.wave == 23 and floori(game.rules.cash) == 777, "Continue run carries on")
	check(game.progress.coins == coins_now, "and its coins aren't counted twice")

	# Closing the game in the middle of a run, then opening it again.
	game.rules.coins_earned += 5.0
	current_scene = null
	game.queue_free()
	await process_frame
	await process_frame
	prefs.load_settings()
	check(prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == coins_now + 5, "leaving in the middle of a run keeps its coins")
	game = load("res://scenes/tower.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	check(game.continue_button.visible and game.progress.saved_run["wave"] == 23, "and the run is there when the game opens again")
	game.start_button.pressed.emit()
	game.new_run_box.get_node("%StartNewRun").pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.wave == 1 and game.progress.saved_run["wave"] == 1, "Start new run replaces it")
	current_scene = null
	game.queue_free()
	await process_frame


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

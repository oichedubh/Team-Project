extends SceneTree
## Quick automatic checks for the game rules. Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/run_tests.gd
## --fixed-fps 60 makes each frame count as 1/60 s, so game time runs as fast
## as the computer can go. Prints PASS/FAIL lines and exits with code 1 on any failure.

var failures := 0
var main: Node
var battle: Node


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


func _run() -> void:
	var game: Node = root.get_node("Game")

	# --- Formulas (design section 5) ---
	check(GameSettings.enemy_health(1) == 20, "wave 1 enemy has 20 health")
	check(GameSettings.enemy_damage(1) == 4, "wave 1 enemy hits for 4")
	check(GameSettings.enemy_coins(1) == 5, "wave 1 enemy drops 5 coins")
	check(GameSettings.is_boss_wave(10) and not GameSettings.is_boss_wave(9), "wave 10 is a boss, 9 is not")
	check(GameSettings.enemy_health(10) == 887, "wave 10 boss has 887 health")
	check(GameSettings.enemy_damage(10) == 16, "wave 10 boss hits for 16")
	check(GameSettings.enemy_coins(10) == 176, "wave 10 boss drops 176 coins")
	check(GameSettings.upgrade_cost("power", 0) == 10 and GameSettings.upgrade_cost("power", 1) == 12, "power costs 10 then 12")
	check(GameSettings.format_number(999999) == "999,999" and GameSettings.format_number(1234567) == "1.2M" and GameSettings.format_number(3.4e9) == "3.4B", "big numbers: 999,999 / 1.2M / 3.4B")
	check(GameSettings.format_number(999950000) == "1.0B" and GameSettings.format_number(999949999) == "999.9M" and GameSettings.format_number(999.96e9) == "1.0T", "B-003: just under a billion shows 1.0B, not 1000.0M")
	check(game.hero_max_health() == 130 and game.hero_power() == 9, "Knight starts with 130 health and 9 power")

	# --- Playing the real main scene ---
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	battle = main.get_node("Arena")
	var enemy: Fighter = battle.get_node("Enemy")
	await process_frame

	# Cheer hit: 10% of 9 power rounds to 1. A second click straight away is ignored.
	var before := enemy.health
	enemy.clicked.emit()
	enemy.clicked.emit()
	check(enemy.health == before - 1, "clicking the enemy does a 1 damage cheer hit, max 5 per second")

	# Tie: both would be knocked out at once, so the hero wins on 1 health.
	var hero: Fighter = battle.get_node("Hero")
	hero.set_health(3)
	enemy.set_health(hero.power)
	hero.attack_timer.start(0.001)
	var coins_before: int = game.coins
	enemy.attacked.emit(10)
	check(hero.health == 1 and not enemy.is_alive() and game.coins > coins_before, "a tie goes to the hero, left on 1 health")
	battle.start_wave(1) # fresh start for the next checks

	await wait_seconds(20)
	check(game.wave > 1, "after 20 s the hero has reached wave %d" % game.wave)
	check(game.coins > 0, "coins earned: %d" % game.coins)

	# Buying an upgrade.
	game.coins = 100
	check(game.try_buy_upgrade("power") and game.coins == 90 and game.hero_power() == 12, "buying Power costs 10 and adds 3")
	check(battle.get_node("Hero").power == 12, "the hero in the arena gets the new power at once")
	game.coins = 5
	check(not game.try_buy_upgrade("power") and game.coins == 5, "can't buy without enough coins")

	# B-001: Speed stops at the 0.3 s floor. Knight level 23 = 0.307 s, level 24 hits the floor.
	game.upgrade_levels["speed"] = 23
	check(not game.is_upgrade_maxed("speed"), "B-001: Speed level 23 can still be bought")
	game.coins = 1000000
	check(game.try_buy_upgrade("speed") and is_equal_approx(game.hero_attack_time(), 0.3), "B-001: level 24 reaches 0.3 s")
	var coins_now: int = game.coins
	check(game.is_upgrade_maxed("speed") and not game.try_buy_upgrade("speed") and game.coins == coins_now, "B-001: Speed is maxed after that and costs nothing")
	game.upgrade_levels["speed"] = 0
	game.upgrades_changed.emit()

	# B-002: buying Toughness doesn't revive a knocked-out hero.
	var knocked_out: Fighter = battle.get_node("Hero")
	knocked_out.set_health(0)
	game.coins = 1000
	game.try_buy_upgrade("toughness")
	check(knocked_out.health == 0, "B-002: knocked-out hero stays on 0 health after buying Toughness")
	battle.start_wave(game.wave)

	# Losing to the wave 10 boss: farm wave 9, then try again.
	battle.start_wave(10)
	await wait_seconds(GameSettings.BOSS_TIME_LIMIT + 2)
	check(game.farming and game.wave == 9, "losing to the boss drops to wave 9 and farms it (wave %d)" % game.wave)
	check(battle.get_node("TryBossButton").visible, "'Try boss again' button shows")
	await wait_seconds(20)
	check(game.wave <= 9, "still farming, not moving on by itself (wave %d)" % game.wave)
	battle.get_node("TryBossButton").pressed.emit()
	await process_frame
	check(game.wave == 10 and not game.farming, "'Try boss again' goes back to the boss")

	# Losing a normal wave drops back one.
	game.farming = false
	battle.start_wave(30) # far too strong for this hero
	await wait_seconds(30)
	check(game.wave < 30, "losing wave 30 drops back (now wave %d)" % game.wave)
	battle.start_wave(1)
	game.farming = false
	battle.get_node("Hero").set_health(1)
	await wait_seconds(2.2)
	check(game.wave == 1 and battle.get_node("Hero").health == game.hero_max_health(), "losing on wave 1 stays on wave 1, healed")
	check(game.best_wave == 30, "best wave remembers 30")

	# Esc pauses and unpauses.
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	Input.parse_input_event(esc)
	await process_frame
	check(paused and main.get_node("PauseMenu").visible, "Esc pauses and shows the menu")
	game.coins = 1000
	check(not game.try_buy_upgrade("power"), "can't buy upgrades while paused")
	Input.parse_input_event(esc)
	await process_frame
	check(not paused, "Esc again resumes")

	print("\n%s: %d failed" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures else 0)

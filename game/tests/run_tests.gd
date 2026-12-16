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
	# Use a separate save file so tests never touch a real save, and start fresh.
	game.save_path = "user://test_save.json"
	DirAccess.remove_absolute(game.save_path)
	game.reset_progress()

	# --- Formulas (design section 5) ---
	check(GameSettings.enemy_health(1) == 30, "wave 1 enemy has 30 health")
	check(GameSettings.enemy_damage(1) == 4, "wave 1 enemy hits for 4")
	check(GameSettings.enemy_coins(1) == 3, "wave 1 enemy drops 3 coins")
	check(GameSettings.enemy_coins(1, 1.2) == 4, "Alchemist (+20%) gets 3.6, rounded to 4, from a wave 1 enemy")
	check(GameSettings.is_boss_wave(10) and not GameSettings.is_boss_wave(9), "wave 10 is a boss, 9 is not")
	check(GameSettings.enemy_health(10) == 1331, "wave 10 boss has 1,331 health")
	check(GameSettings.enemy_damage(10) == 14, "wave 10 boss hits for 14")
	check(GameSettings.enemy_coins(10) == 106, "wave 10 boss drops 106 coins")
	check(GameSettings.upgrade_cost("power", 0) == 10 and GameSettings.upgrade_cost("power", 1) == 12, "power costs 10 then 12")
	check(GameSettings.format_number(999999) == "999,999" and GameSettings.format_number(1234567) == "1.2M" and GameSettings.format_number(3.4e9) == "3.4B", "big numbers: 999,999 / 1.2M / 3.4B")
	check(GameSettings.format_number(999950000) == "1.0B" and GameSettings.format_number(999949999) == "999.9M" and GameSettings.format_number(999.96e9) == "1.0T", "B-003: just under a billion shows 1.0B, not 1000.0M")
	check(GameSettings.enemy_type(10)["boss_name"] == "Goblin Chief" and GameSettings.enemy_type(11)["name"] == "Wolf" and GameSettings.enemy_type(41)["name"] == "Goblin", "enemy types change every 10 waves and repeat after 40")
	check(GameSettings.enemy_tint(40) == Color.WHITE and GameSettings.enemy_tint(41) != Color.WHITE, "enemies are darker the second time round")
	check(game.hero_class_data("ranger").sprite_sheet != null and game.hero_class_data("knight").hit_sound != null, "classes have their picture and hit sound")
	check(game.hero_max_health() == 130 and game.hero_power() == 9, "Knight starts with 130 health and 9 power")
	var ranger: HeroClass = game.hero_class_data("ranger")
	check(ranger.max_health == 90 and ranger.power == 5 and is_equal_approx(ranger.attack_time, 0.8), "Ranger's stats come from its data file (90 / 5 / 0.8 s)")
	game.upgrade_levels["power"] = 10
	check(game.hero_power() == 48, "Power level 10: (9 + 30) × 1.02^10 = 47.54, rounds to 48")
	game.upgrade_levels["power"] = 0

	# --- First launch: the class picker shows and nothing fights until a class is picked ---
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	battle = main.get_node("Arena")
	var enemy: Fighter = battle.get_node("Enemy")
	var picker: Control = main.get_node("ClassPicker")
	await wait_seconds(3)
	check(picker.visible and not picker.get_node("CancelButton").visible, "first launch shows the class picker, with no Cancel")
	check(enemy.attack_timer.is_stopped() and game.coins == 0 and not enemy.visible, "no fighting (and no enemy shown) before a class is picked")
	picker._on_class_chosen("knight")
	await process_frame
	check(not picker.visible and game.has_chosen_class and not enemy.attack_timer.is_stopped(), "picking the Knight closes the picker and starts the fight")
	check(enemy.visible and enemy.sprite.visible and enemy.name_label.text == "Goblin", "a goblin picture appears for wave 1")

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

	await wait_seconds(30)
	check(game.wave > 1, "after 30 s the hero has reached wave %d" % game.wave)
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

	# B-004: a save made just after losing to a boss, then beating the boss.
	game.farming = true
	game.boss_wave_to_retry = 10
	game.set_wave(10) # what the save holds in the half-second after losing
	game.save_game()
	game.load_game()
	check(game.wave == 9 and game.farming, "B-004: loading that save practises wave 9, not the boss")
	game.set_wave(10)
	battle.start_wave(10)
	battle.get_node("Enemy").set_health(1)
	battle.get_node("Enemy").take_damage(5) # beat the boss
	await wait_seconds(1)
	check(not game.farming and game.wave == 11, "B-004: beating a boss ends practising and moves on to wave 11")
	game.farming = false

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

	# --- Switching class mid-wave waits for the wave to end ---
	game.farming = false
	battle.start_wave(3)
	game.coins = 0
	game.upgrade_levels["toughness"] = 2
	game.choose_class("alchemist")
	await process_frame
	check(game.hero_class == "knight" and game.pending_class == "alchemist", "picking Alchemist mid-wave waits")
	check(main.get_node("HUD/SwitchingLabel").visible, "top bar says 'Switching to Alchemist after this wave'")
	battle.start_wave(4) # what happens when a wave ends
	check(game.hero_class == "alchemist" and battle.get_node("Hero").name_label.text == "Alchemist", "the switch happens when the next wave starts")
	check(game.upgrade_levels["toughness"] == 2 and game.hero_max_health() == roundi((100 + 40) * pow(1.02, 2)), "upgrades are kept after switching")
	await wait_seconds(8)
	check(game.coins > 0 and game.coins % 1 == 0, "Alchemist earns coins (%d)" % game.coins)

	# --- Saving and loading ---
	game.coins = 1234
	game.best_wave = 17
	game.set_wave(12)
	game.upgrade_levels = {"power": 5, "toughness": 3, "speed": 1}
	game.save_game()
	game.reset_progress()
	check(game.coins == 0 and not game.has_chosen_class, "reset clears progress")
	check(game.load_game(), "the save file loads")
	check(game.coins == 1234 and game.wave == 12 and game.best_wave == 17 and game.hero_class == "alchemist" and game.has_chosen_class, "coins, wave, best wave and class come back")
	check(game.upgrade_levels["power"] == 5 and game.upgrade_levels["toughness"] == 3 and game.upgrade_levels["speed"] == 1, "upgrade levels come back")
	game.choose_class("ranger")
	game.save_game()
	game.reset_progress()
	game.load_game()
	check(game.hero_class == "ranger", "a pending class switch is saved as the class")
	var file := FileAccess.open(game.save_path, FileAccess.WRITE)
	file.store_string("this is not a save file {")
	file.close()
	game.reset_progress()
	check(not game.load_game() and game.coins == 0, "a broken save file is ignored (fresh start)")
	game.has_chosen_class = true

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

	DirAccess.remove_absolute(game.save_path)
	print("\n%s: %d failed" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures else 0)

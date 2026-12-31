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


# Starts wave 3 against a monster that can't be beaten or hurt the hero, and
# returns how much damage it took in that many seconds.
func _damage_over(seconds: float) -> int:
	battle.start_wave(3)
	var target: Fighter = battle.get_node("Enemy")
	target.setup("Dummy", Color.GRAY, 1000000, 0, 1.5)
	target.start_fighting()
	var start := target.health
	await wait_seconds(seconds)
	return start - target.health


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
	check(GameSettings.enemy_damage(10) == 15, "wave 10 boss hits for 15")
	check(GameSettings.enemy_coins(10) == 106, "wave 10 boss drops 106 coins")
	check(GameSettings.upgrade_cost("power", 0) == 10 and GameSettings.upgrade_cost("power", 1) == 12, "power costs 10 then 12")
	check(GameSettings.format_number(999999) == "999,999" and GameSettings.format_number(1234567) == "1.2M" and GameSettings.format_number(3.4e9) == "3.4B", "big numbers: 999,999 / 1.2M / 3.4B")
	check(GameSettings.format_number(999950000) == "1.0B" and GameSettings.format_number(999949999) == "999.9M" and GameSettings.format_number(999.96e9) == "1.0T", "B-003: just under a billion shows 1.0B, not 1000.0M")
	check(GameSettings.enemy_type(10)["boss_name"] == "Goblin Chief" and GameSettings.enemy_type(11)["name"] == "Wolf" and GameSettings.enemy_type(41)["name"] == "Goblin", "enemy types change every 10 waves and repeat after 40")
	check(GameSettings.enemy_tint(40) == Color.WHITE and GameSettings.enemy_tint(41) != Color.WHITE, "enemies are darker the second time round")
	check(game.hero_class_data("ranger").sprite_sheet != null and game.hero_class_data("knight").hit_sound != null, "classes have their picture and hit sound")
	check(game.hero_max_health() == 130 and game.hero_power() == 33, "Knight starts with 130 health and 33 power")
	var ranger: HeroClass = game.hero_class_data("ranger")
	check(ranger.max_health == 90 and ranger.power == 18 and is_equal_approx(ranger.attack_time, 2.4), "Ranger's stats come from its data file (90 / 18 / 2.4 s)")
	# Skills: every hero starts with Default attack (100% damage, 90% speed).
	check(game.hero_skill() == "default_attack" and GameSettings.SKILLS["default_attack"]["name"] == "Default attack", "the hero starts with the Default attack skill")
	check(game.hero_hit_damage() == 33, "Default attack hits for 100% of Power (33)")
	check(is_equal_approx(game.hero_attack_time(), 3.0 / 0.9), "Default attack: 90% of 1 hit per 3 s = a hit every 3.33 s")
	check(is_equal_approx(GameSettings.skill_attack_time(2.4, "default_attack"), 2.4 / 0.9), "Ranger's Default attack: every 2.67 s")
	game.upgrade_levels["power"] = 10
	check(game.hero_power() == 174, "Power level 10: (33 + 110) × 1.02^10 = 174.31, rounds to 174")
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

	# Cheer hit: 3% of 33 power rounds to 1. A second click straight away is ignored.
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
	var gear_health_before: int = game.gear_total("health")
	enemy.attacked.emit(10)
	# (If the beaten goblin drops armour, its health is added on top.)
	check(hero.health == 1 + game.gear_total("health") - gear_health_before and not enemy.is_alive() and game.coins > coins_before, "a tie goes to the hero, left on 1 health")
	battle.start_wave(1) # fresh start for the next checks

	await wait_seconds(30)
	check(game.wave > 1, "after 30 s the hero has reached wave %d" % game.wave)
	check(game.coins > 0, "coins earned: %d" % game.coins)

	# Buying an upgrade. (Take off any gear the fights dropped, so the
	# numbers are just class + upgrades.)
	game._reset_gear()
	game.gear_changed.emit()
	game.coins = 100
	check(game.try_buy_upgrade("power") and game.coins == 90 and game.hero_power() == 45, "buying Power costs 10 and adds 11: (33 + 11) × 1.02 = 44.88, rounds to 45")
	check(battle.get_node("Hero").power == 45, "the hero in the arena gets the new power at once")
	game.coins = 5
	check(not game.try_buy_upgrade("power") and game.coins == 5, "can't buy without enough coins")

	# B-001: Speed stops at the 0.3 s floor. Knight 3 s × 0.95^44 = 0.315 s, level 45 hits the floor.
	# Default attack then swings every 0.3 / 0.9 = 0.33 s.
	game.upgrade_levels["speed"] = 44
	check(not game.is_upgrade_maxed("speed"), "B-001: Speed level 44 can still be bought")
	game.coins = 100000000000
	check(game.try_buy_upgrade("speed") and is_equal_approx(game.hero_attack_time(), 0.3 / 0.9), "B-001: level 45 reaches the floor (Default attack every 0.33 s)")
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

	# B-007: a knocked-out hero gets back up (pose and colour) at the next wave.
	knocked_out.take_damage(knocked_out.health)
	check(knocked_out.is_knocked_out_look(), "B-007: hero shows the knocked-out pose when beaten")
	battle.start_wave(game.wave)
	await wait_seconds(0.5)
	check(knocked_out.is_alive() and not knocked_out.is_knocked_out_look() and knocked_out.modulate == Color.WHITE,
		"B-007: hero stands back up at the next wave, not stuck looking knocked out")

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
	game._reset_gear() # gear dropped while fighting would change the numbers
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

	# --- Special powers ---
	check(GameSettings.power_amount("mighty_swing", 1) == 5.0 and GameSettings.power_amount("mighty_swing", 2) == 6.0, "Mighty Swing: 5 × Power, +1 per level")
	check(GameSettings.power_cost("mighty_swing", 0) == 100 and GameSettings.power_cost("mighty_swing", 1) == 160, "signature power costs 100, then 160")
	game.hero_class = "knight"
	game.class_changed.emit()
	game.upgrade_levels = {"power": 0, "toughness": 0, "speed": 0}
	game._reset_gear()
	game.upgrades_changed.emit()
	game.best_wave = 4
	game.coins = 1000
	check(not game.try_buy_power("mighty_swing") and game.coins == 1000, "can't unlock Mighty Swing before reaching wave 5")
	game.best_wave = 5
	check(game.try_buy_power("mighty_swing") and game.power_level("mighty_swing") == 1 and game.coins == 900, "unlocking Mighty Swing at wave 5 costs 100")
	check(game.power_in_slot("signature") == "mighty_swing", "the Knight's signature slot holds Mighty Swing")

	# Mighty Swing adds an extra 5 × 33 = 165 damage after 8 s of fighting.
	var lost_with := await _damage_over(8.2)
	game.power_levels["mighty_swing"] = 0
	var lost_without := await _damage_over(8.2)
	check(lost_with - lost_without == 165, "Mighty Swing hits for 165 after 8 s (extra damage %d)" % (lost_with - lost_without))
	game.power_levels["mighty_swing"] = 1
	battle.start_wave(3)
	await wait_seconds(4)
	var ring: float = battle.power_progress("mighty_swing")
	check(ring > 0.4 and ring < 0.6, "cooldown ring is about half full after 4 s (%.2f)" % ring)
	battle.start_wave(3)
	check(battle.power_progress("mighty_swing") == 0.0, "power timers restart at the start of a wave")

	# Stone Ward blocks all damage while it's up.
	game.best_wave = 15
	game.coins = 1000
	check(game.try_buy_power("stone_ward"), "Stone Ward unlocks at wave 15 for 1,000")
	battle.start_wave(3)
	battle.power_charge["stone_ward"] = 14.99
	await wait_seconds(0.1)
	var warded_health: int = battle.get_node("Hero").health
	battle.get_node("Enemy").attacked.emit(10)
	check(battle.is_ward_up() and battle.get_node("Hero").health == warded_health, "Stone Ward is up and blocks a hit")

	# Hunter's Focus halves the attack time, down to 0.15 s at the least.
	game.power_levels["hunters_focus"] = 1
	game.upgrade_levels["speed"] = 60 # Speed at the 0.3 s floor: Default attack every 0.33 s
	game.upgrades_changed.emit()
	battle._fire_power("hunters_focus")
	check(is_equal_approx(battle.get_node("Hero").attack_time, 0.3 / 0.9 / 2.0), "Hunter's Focus halves 0.33 s to 0.17 s")
	game.upgrade_levels["speed"] = 0
	game.upgrades_changed.emit()
	battle.start_wave(3)
	check(is_equal_approx(battle.get_node("Hero").attack_time, game.hero_attack_time()), "Hunter's Focus ends when the wave restarts")

	# Lucky Charm adds to the Alchemist's bonus: 1 + 0.2 + 0.5 = 1.7.
	game.hero_class = "alchemist"
	game.power_levels["lucky_charm"] = 1
	check(is_equal_approx(game.coin_multiplier(), 1.7), "Alchemist + Lucky Charm = ×1.7 coins")
	game.power_levels["lucky_charm"] = 2
	check(is_equal_approx(game.coin_multiplier(), 1.95), "Lucky Charm level 2 adds another 25%")
	game.hero_class = "knight"
	game.class_changed.emit()

	# --- While you were away ---
	await wait_seconds(1)
	game.add_coins(30) # earned during play, so coins per second is above 0
	game.save_game()
	game.reset_progress()
	game.load_game()
	check(game.power_level("mighty_swing") == 1 and game.power_level("stone_ward") == 1 and game.power_level("lucky_charm") == 2, "power levels are saved and loaded")
	var cps: float = game._saved_coins_per_second
	check(cps > 0.0, "coins per second is saved (%.2f)" % cps)
	game.work_out_offline_coins(game._saved_at + 100)
	check(game.offline_coins == roundi(100 * cps * 0.5), "100 s away earns 100 × coins per second × 0.5 (%d)" % game.offline_coins)
	game.work_out_offline_coins(game._saved_at + 20 * 3600)
	check(game.offline_coins == roundi(8 * 3600 * cps * 0.5), "time away is capped at 8 hours")
	game.work_out_offline_coins(game._saved_at - 500)
	check(game.offline_coins == 0, "a clock set backwards earns nothing")
	game.work_out_offline_coins(game._saved_at + 100)
	var popup: Control = main.get_node("AwayPopup")
	popup.open()
	var coins_before_collect: int = game.coins
	var offline: int = game.offline_coins
	popup.get_node("Card/CollectButton").pressed.emit()
	check(game.coins == coins_before_collect + offline and game.offline_coins == 0 and not popup.visible, "Collect adds the coins and closes the pop-up")
	# B-005: open, collect, close within seconds keeps the earning rate.
	game.save_game()
	game.load_game() # a new session with no play yet
	check(is_equal_approx(game.coins_per_second(), cps), "B-005: a new session uses the saved rate (%.2f)" % game.coins_per_second())
	await wait_seconds(3)
	game.save_game()
	game.load_game()
	check(is_equal_approx(game._saved_coins_per_second, cps), "B-005: closing after 3 s with nothing earned keeps the rate")
	game.add_coins(5000) # a boss kill in a short session
	check(is_equal_approx(game.coins_per_second(), cps), "B-005: one big drop in a short session doesn't blow up the rate")

	# B-006: closing without clicking Collect keeps the coins for next time.
	game.work_out_offline_coins(game._saved_at + 100)
	var waiting: int = game.offline_coins
	game.save_game()
	game.load_game()
	game.work_out_offline_coins(game._saved_at + 100)
	check(waiting > 0 and game.offline_coins == waiting * 2, "B-006: uncollected coins are added to the next pop-up (%d)" % game.offline_coins)
	game.collect_offline_coins()
	game.save_game()
	game.load_game()
	game.work_out_offline_coins(game._saved_at)
	check(game.offline_coins == 0, "B-006: once collected, they aren't paid again")

	game.reset_progress()
	game.has_chosen_class = true
	game.coins = 0
	check(game.coins_per_second() == 0.0, "nothing earned yet means 0 coins per second")

	# --- Equipment ---
	check(GameSettings.GEAR_SLOTS.size() == 15, "there are 15 gear slots")
	check(GameSettings.gear_amount("main_weapon", 0, 1) == 11 and GameSettings.gear_amount("helm", 0, 1) == 6 and GameSettings.gear_amount("ring", 2, 1) == 6, "wave 1 gear: weapon +11 Power, helm +6 Health, rare ring +6 Power")
	check(GameSettings.gear_amount("chest", 3, 11) == roundi(6 * 2 * 2.25 * pow(1.1, 10)), "gear grows with the wave and rarity")
	game.rng.seed = 12345
	game.hero_class = "knight"
	game.class_changed.emit()
	game.upgrade_levels = {"power": 0, "toughness": 0, "speed": 0}
	game.upgrades_changed.emit()
	var sword := {"type": "main_weapon", "name": "Sword", "rarity": 0, "wave": 1, "stat": "power", "amount": 3, "attributes": []}
	check(game.pick_up(sword)["result"] == "equipped" and game.equipped["main_weapon"] == sword, "a drop goes straight on when its slot is empty")
	check(game.hero_power() == 36 and battle.get_node("Hero").power == 36, "the weapon's +3 Power reaches the hero in the arena (33 + 3)")
	var better := {"type": "main_weapon", "name": "Axe", "rarity": 1, "wave": 5, "stat": "power", "amount": 7, "attributes": []}
	check(game.pick_up(better)["result"] == "bag" and game.inventory.size() == 1, "a second weapon goes in the bag")
	check(game.equip_from_bag(0) and game.equipped["main_weapon"]["name"] == "Axe" and game.inventory[0]["name"] == "Sword" and game.hero_power() == 40, "equipping from the bag swaps the old weapon into the bag")
	var band := {"type": "ring", "name": "Band", "rarity": 0, "wave": 1, "stat": "power", "amount": 1, "attributes": []}
	game.pick_up(band)
	game.pick_up(band.duplicate())
	check(not game.equipped["ring1"].is_empty() and not game.equipped["ring2"].is_empty(), "rings fill both ring slots")
	var helm := {"type": "helm", "name": "Iron helm", "rarity": 0, "wave": 1, "stat": "health", "amount": 6, "attributes": [], "weight": "heavy", "defences": {"armour": 3}}
	game.pick_up(helm)
	check(game.hero_max_health() == 136, "a helm adds +6 Health (130 + 6)")
	check(game.unequip("helm") and game.equipped["helm"].is_empty() and game.hero_max_health() == 130, "taking the helm off puts it in the bag")
	check(battle.get_node("Hero").health <= battle.get_node("Hero").max_health, "taking gear off never leaves health above max")
	var coins_before_sell: int = game.coins
	var price: int = game.sell_price(game.inventory[0])
	check(price > 0 and game.sell_from_bag(0) and game.coins == coins_before_sell + price, "selling from the bag gives coins (%d)" % price)
	var drop: Dictionary = game.roll_gear_drop(10, true)
	check(not drop.is_empty() and drop["item"]["rarity"] >= 2 and drop["item"]["wave"] == 10, "a boss always drops gear, at least Rare")
	var saved_worn: Dictionary = game.equipped.duplicate(true)
	var saved_bag: Array = game.inventory.duplicate(true)
	var drops := 0
	for i in 1000:
		if not game.roll_gear_drop(1, false).is_empty():
			drops += 1
	check(drops > 100 and drops < 200, "about 15%% of monsters drop gear (%d of 1,000)" % drops)
	game.equipped = saved_worn
	game.inventory = saved_bag
	game.gear_changed.emit()
	while game.inventory.size() < game.inventory_size():
		game.inventory.append(sword.duplicate())
	coins_before_sell = game.coins
	var full_drop: Dictionary = game.pick_up(better.duplicate())
	check(full_drop["result"] == "sold" and game.coins > coins_before_sell and game.inventory.size() == game.inventory_size(), "with a full bag, a drop is sold at once")
	check(not game.unequip("main_weapon"), "can't take gear off into a full bag")
	game.inventory.resize(2)
	game.gear_changed.emit()
	# The menu shows all 15 slots and the bag.
	var menu: Control = main.get_node("EquipmentMenu")
	var side_menu: Control = main.get_node("SideMenu")
	side_menu.get_node("List/equipment").pressed.emit()
	check(menu.visible and menu.get_node("Card/GearGrid").get_child_count() == 15, "the side menu's Equipment button opens the menu with 15 slots")
	await process_frame
	var grid: GridContainer = menu.get_node("Card/InventoryScroll/InventoryGrid")
	check(grid.get_child_count() == game.inventory_size() and grid.get_child(0).item == game.inventory[0] and grid.get_child(2).item.is_empty(), "the inventory grid has a square per slot, with the 2 items first")
	check(side_menu._gear_badge.text == "2" and menu.get_node("Card/BagGrid").get_child_count() == 10, "the Equipment button shows 2 and there are 10 bag slots")
	check(side_menu.get_node("List/equipment").button_pressed and not side_menu.get_node("List/combat").button_pressed, "the Equipment button is lit up while its screen is open")
	menu.get_node("Card/GearGrid").get_child(0).get_child(0).pressed.emit() # take the main weapon off
	check(game.equipped["main_weapon"].is_empty() and game.inventory.size() == 3, "clicking a worn item in the menu takes it off")
	menu.get_node("Card/CloseButton").pressed.emit()
	check(not menu.visible, "Close hides the menu")
	# Saving and loading gear, and ignoring broken gear in the save.
	var worn_before: Dictionary = game.equipped.duplicate(true)
	var bag_before: Array = game.inventory.duplicate(true)
	game.save_game()
	game.reset_progress()
	check(game.inventory.is_empty() and game.equipped["ring1"].is_empty(), "reset clears gear")
	game.load_game()
	check(game.equipped == worn_before and game.inventory == bag_before, "worn gear and the bag are saved and loaded")
	var raw = JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
	raw["equipped"]["helm"] = {"type": "ring", "amount": 99} # a ring can't go on your head
	raw["inventory"].append("not an item")
	raw["inventory"].append({"type": "made_up"})
	var broken := FileAccess.open(game.save_path, FileAccess.WRITE)
	broken.store_string(JSON.stringify(raw))
	broken.close()
	game.load_game()
	check(game.equipped["helm"].is_empty() and game.inventory == bag_before, "broken gear in a save is ignored")
	# A save from before Uncommon and Mythical: its Rare (1), Epic (2) and
	# Legendary (3) move up one, and "Commons and Rares" auto-sell stays that.
	var old_save = JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
	old_save["version"] = 2
	old_save["auto_sell_below"] = 2
	old_save["inventory"] = [
		{"type": "ring", "name": "Band", "rarity": 0, "wave": 1, "amount": 4, "attributes": []},
		{"type": "ring", "name": "Band", "rarity": 1, "wave": 1, "amount": 4, "attributes": []},
		{"type": "ring", "name": "Band", "rarity": 2, "wave": 1, "amount": 4, "attributes": []},
		{"type": "ring", "name": "Band", "rarity": 3, "wave": 1, "amount": 4, "attributes": []}]
	var old_file := FileAccess.open(game.save_path, FileAccess.WRITE)
	old_file.store_string(JSON.stringify(old_save))
	old_file.close()
	game.load_game()
	check(game.inventory.map(func(x): return x["rarity"]) == [0, 2, 3, 4] and game.auto_sell_below == 3, "an old save keeps its Rares, Epics and Legendaries")
	game.save_game()
	game.load_game()
	check(game.inventory.map(func(x): return x["rarity"]) == [0, 2, 3, 4], "a new save doesn't move rarities again")
	# Attributes: % bonuses, attack speed, crit, coins.
	game.reset_progress()
	game.has_chosen_class = true
	game.hero_class = "knight"
	var charm := {"type": "trinket", "name": "Charm", "rarity": 3, "wave": 1, "stat": "power", "amount": 1, "attributes": [
		{"id": "power_pct", "tier": 10, "value": 10.0}, {"id": "health_pct", "tier": 10, "value": 15.0},
		{"id": "crit_chance", "tier": 10, "value": 5.0}]}
	game.pick_up(charm)
	check(game.hero_power() == roundi((33 + 1) * 1.1) and game.hero_max_health() == roundi(130 * 1.15), "% attributes multiply Power and Health (37, 150)")
	check(is_equal_approx(game.crit_chance(), 0.05), "crit chance adds up from gear (5%)")
	var cape := {"type": "cape", "name": "Cape", "rarity": 2, "wave": 1, "stat": "health", "amount": 6, "attributes": [
		{"id": "attack_speed", "tier": 10, "value": 5.0}, {"id": "coin_pct", "tier": 10, "value": 10.0}]}
	game.pick_up(cape)
	check(is_equal_approx(game.hero_attack_time(), game.hero_class_data().attack_time / 1.05 / 0.9) and is_equal_approx(game.coin_multiplier(), 1.1), "attack speed and coin attributes work")
	var rolled: Dictionary = game.make_item(20, 4)
	check(rolled["rarity"] == 4 and rolled["attributes"].size() == 4 and rolled["attributes"].all(func(x): return x["tier"] >= 1 and x["tier"] <= 10), "a Legendary rolls 4 attributes with tiers from 1 to 10")
	var mythical: Dictionary = game.make_item(20, 5)
	check(GameSettings.GEAR_RARITIES[mythical["rarity"]]["name"] == "Mythical" and mythical["attributes"].size() == 5, "a Mythical rolls 5 attributes")
	var names := GameSettings.GEAR_RARITIES.map(func(r): return r["name"])
	var total_chance: float = GameSettings.GEAR_RARITIES.reduce(func(sum, r): return sum + r["chance"], 0.0)
	check(names == ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical"] and is_equal_approx(total_chance, 1.0), "six rarities, Common to Mythical, chances add up to 1")
	check(GameSettings.attribute_value("power_pct", 4, 50) == 4.0 and GameSettings.attribute_value("health", 4, 1) == 10.0, "attribute values: 4/10 = +4% Power; flat ones grow with the wave")
	check(ItemCell.describe(charm).contains("10/10") and ItemCell.describe(charm).contains("Critical chance"), "the tooltip lists attributes with their tiers")
	# Comparing, equip best, sorting, selling, auto-sell.
	var weak := {"type": "trinket", "name": "Idol", "rarity": 0, "wave": 1, "stat": "power", "amount": 1, "attributes": []}
	var strong := {"type": "cape", "name": "Cloak", "rarity": 3, "wave": 30, "stat": "health", "amount": 500, "attributes": []}
	game.pick_up(weak)
	game.pick_up(strong)
	check(not game.is_upgrade(weak) and game.is_upgrade(strong), "a better item is marked as an upgrade, a worse one isn't")
	check(game.equip_best() == 1 and game.equipped["cape"]["name"] == "Cloak" and game.inventory.size() == 2, "Equip best puts on the upgrade only")
	game.sort_inventory()
	check(game.inventory[0]["type"] == "cape" and game.inventory[1]["type"] == "trinket", "sort orders items by slot")
	var coins_now2: int = game.coins
	check(game.sell_all_below(1) > 0 and game.inventory.size() == 1 and game.coins > coins_now2, "Sell all Commons sells only Commons")
	game.set_auto_sell(1)
	check(game.pick_up(weak.duplicate())["result"] == "sold", "with auto-sell on Commons, a Common drop is sold at once")
	game.set_auto_sell(0)
	# Bags.
	check(game.inventory_size() == 20 and game.next_bag_cost() == 500, "start with one 20-slot bag; the next costs 500")
	game.coins = 499
	check(not game.try_buy_bag(1), "can't buy a bag without the coins")
	game.coins = 2000
	check(game.try_buy_bag(1) and game.inventory_size() == 30 and game.coins == 1500 and game.next_bag_cost() == 1500, "buying a bag adds 10 slots; the next costs 1,500")
	check(not game.try_buy_bag(1), "can't buy a bag where there already is one")
	game.save_game()
	game.reset_progress()
	game.load_game()
	check(game.inventory_size() == 30 and game.equipped["cape"]["name"] == "Cloak" and game.equipped["cape"]["attributes"].is_empty() and game.equipped["trinket"]["attributes"].size() == 3, "bags and attributes are saved and loaded")
	game.reset_progress()
	game.has_chosen_class = true
	game.coins = 0

	# Armour weights: light, medium and heavy.
	check(GameSettings.armour_defences("chest", "heavy", 0, 1) == {"armour": 6}, "a wave 1 common heavy chest gives +6 Armour")
	check(GameSettings.armour_defences("chest", "medium", 0, 1) == {"armour": 4, "evasion": 4}, "a medium chest gives some Armour and Evasion")
	check(GameSettings.armour_defences("chest", "light", 0, 1) == {"armour": 2, "energy_shield": 9}, "a light chest gives a little Armour and Energy shield")
	var weights_seen := {}
	var all_armour_ok := true
	for i in 300:
		var piece: Dictionary = game.make_item(5)
		if GameSettings.is_armour(piece["type"]):
			weights_seen[piece["weight"]] = true
			all_armour_ok = all_armour_ok and piece["defences"] == GameSettings.armour_defences(piece["type"], piece["weight"], piece["rarity"], 5) \
				and piece["name"] in GameSettings.ARMOUR_NAMES[piece["type"]][piece["weight"]]
		elif piece.has("weight"):
			all_armour_ok = false
	check(weights_seen.size() == 3 and all_armour_ok, "armour drops as light, medium or heavy with matching defences and names; other gear has no weight")
	check(is_equal_approx(GameSettings.armour_reduction(40, 4), 0.5) and GameSettings.armour_reduction(10000, 4) == GameSettings.MAX_ARMOUR_REDUCTION, "40 Armour halves a hit of 4; the cut is capped at 75%")
	check(is_equal_approx(GameSettings.evade_chance(80, 4), 0.5) and GameSettings.evade_chance(20, 4) < GameSettings.evade_chance(20, 1), "Evasion gives a dodge chance, smaller against bigger hits")
	var plate := {"type": "chest", "name": "Breastplate", "rarity": 0, "wave": 1, "stat": "health", "amount": 12, "attributes": [], "weight": "heavy", "defences": {"armour": 40}}
	var robe := {"type": "helm", "name": "Hood", "rarity": 0, "wave": 1, "stat": "health", "amount": 6, "attributes": [], "weight": "light", "defences": {"armour": 1, "energy_shield": 25}}
	game.pick_up(plate)
	game.pick_up(robe)
	check(game.hero_armour() == 41 and game.hero_energy_shield() == 25 and game.hero_evasion() == 0, "worn armour adds up Armour and Energy shield")
	check(ItemCell.describe(plate).contains("Chest - Heavy") and ItemCell.describe(plate).contains("+40 Armour") and ItemCell.describe(robe).contains("+25 Energy shield"), "the tooltip shows the weight and defences")
	battle.start_wave(1)
	var shield_hero: Fighter = battle.get_node("Hero")
	check(shield_hero.max_shield == 25 and shield_hero.shield == 25.0, "the hero starts each fight with a full energy shield")
	var hp_before := shield_hero.health
	battle._on_enemy_attacked(40) # 41 armour vs a hit of 40: cut by 41 / 441, so 36 gets through
	check(shield_hero.shield == 0.0 and shield_hero.health == hp_before - 11, "armour cuts the hit, then the shield soaks up the first 25")
	shield_hero.stop_fighting()
	battle.get_node("Enemy").stop_fighting()
	await wait_seconds(GameSettings.SHIELD_RECHARGE_DELAY + 1.0)
	check(shield_hero.shield > 0.0 and shield_hero.shield < 25.0, "the shield starts refilling after %d s without a hit" % GameSettings.SHIELD_RECHARGE_DELAY)
	game.save_game()
	game.reset_progress()
	game.load_game()
	check(game.equipped["chest"]["weight"] == "heavy" and game.hero_armour() == 41 and game.hero_energy_shield() == 25, "armour weights and defences are saved and loaded")
	var old_armour: Dictionary = game._clean_item({"type": "helm", "name": "Helm", "rarity": 1, "wave": 3, "amount": 9, "attributes": []})
	check(old_armour["weight"] == "heavy" and old_armour["defences"] == GameSettings.armour_defences("helm", "heavy", 1, 3), "armour from older saves counts as heavy")
	var dodger := {"type": "boots", "name": "Boots", "rarity": 0, "wave": 1, "stat": "health", "amount": 6, "attributes": [], "weight": "medium", "defences": {"armour": 1, "evasion": 1000}}
	game.pick_up(dodger)
	battle.start_wave(1)
	var dodge_hp := shield_hero.health_and_shield()
	for i in 20:
		battle._on_enemy_attacked(4) # 42 Armour cuts each hit of 4 to 2
	var lost := dodge_hp - shield_hero.health_and_shield()
	check(game.evade_chance(4) == GameSettings.MAX_EVADE_CHANCE and lost > 0 and lost < 40, "with lots of Evasion some hits are dodged (lost %d of 40)" % lost)
	var light_boots := dodger.duplicate(true)
	light_boots["defences"] = {"armour": 1}
	check(game.strength_ratio(light_boots, "boots") < 1.0, "losing Evasion counts as weaker when comparing gear")
	game.reset_progress()
	game.has_chosen_class = true
	game.coins = 0
	battle.start_wave(1)

	# Gear mods: the full list.
	var wanted := ["damage", "attack_speed", "melee_damage", "ranged_damage", "magic_damage", "elemental_damage",
		"fire_damage", "cold_damage", "lightning_damage", "damage_over_time", "crit_chance", "crit_damage",
		"thorns", "health", "evasion", "energy_shield", "hp_regen", "life_steal", "strength", "dexterity",
		"intelligence", "skill_level", "accuracy"]
	var droppable := GameSettings.droppable_attributes()
	check(wanted.size() == 23 and droppable.size() == 23 and wanted.all(func(id): return droppable.has(id)), "all 23 mods can drop, and only those")
	var seen_mods := {}
	for i in 300:
		for attribute in game.make_item(10, 5)["attributes"]:
			seen_mods[attribute["id"]] = true
	check(seen_mods.size() == 23 and not seen_mods.has("power_pct"), "rolled items show all 23 mods and none of the old ones (saw %d)" % seen_mods.size())
	var mod := func(id: String, value: float) -> Dictionary:
		return {"id": id, "tier": 10, "value": value}
	game._reset_gear()
	game.hero_class = "knight"
	var base_hit: int = game.hero_hit_damage()
	game.pick_up({"type": "ring", "name": "Band", "rarity": 5, "wave": 1, "stat": "power", "amount": 1, "attributes": [
		mod.call("damage", 10.0), mod.call("melee_damage", 20.0), mod.call("ranged_damage", 25.0), mod.call("strength", 20.0)]})
	check(is_equal_approx(game.damage_multiplier(), 1.4), "Knight: Damage 10% + Melee 20% + 20 Strength (10%) = +40%; Ranged does nothing")
	check(game.hero_hit_damage() == roundi((base_hit + 1) * 1.4), "the damage mods multiply each hit (%d)" % game.hero_hit_damage())
	game.hero_class = "ranger"
	check(is_equal_approx(game.damage_multiplier(), 1.35), "Ranger: Damage 10% + Ranged 25% = +35%; Melee and Strength damage do nothing")
	game.hero_class = "knight"
	check(game.hero_max_health() == roundi((130 + 0) * 1.1), "20 Strength gives +10% Health")
	game._reset_gear()
	game.pick_up({"type": "amulet", "name": "Pendant", "rarity": 5, "wave": 1, "stat": "power", "amount": 1, "attributes": [
		mod.call("fire_damage", 5.0), mod.call("cold_damage", 5.0), mod.call("lightning_damage", 5.0), mod.call("elemental_damage", 20.0),
		mod.call("crit_damage", 50.0)]})
	check(is_equal_approx(game.elemental_damage(), 18.0) and game.hero_hit_damage() == base_hit + 1 + 18, "Fire, Cold and Lightning add to each hit, raised by Elemental damage (+18)")
	check(is_equal_approx(game.crit_multiplier(), 2.5), "Critical damage +50% makes crits 250%")
	check(ItemCell.describe(game.equipped["amulet"]).contains("Adds 5 Fire damage"), "the tooltip shows 'Adds 5 Fire damage'")
	game._reset_gear()
	game.pick_up({"type": "trinket", "name": "Idol", "rarity": 5, "wave": 1, "stat": "power", "amount": 1, "attributes": [
		mod.call("dexterity", 20.0), mod.call("intelligence", 20.0), mod.call("evasion", 10.0), mod.call("energy_shield", 20.0)]})
	check(game.hero_evasion() == 11 and game.hero_energy_shield() == 22, "Evasion and Energy shield mods add up; Dexterity and Intelligence raise them by 10%")
	game.set_wave(3)
	check(is_equal_approx(game.miss_chance(), GameSettings.MONSTER_DODGE_CHANCE), "monsters dodge 5% of hits with no Accuracy")
	game._reset_gear()
	game.pick_up({"type": "trinket", "name": "Idol", "rarity": 5, "wave": 1, "stat": "power", "amount": 1, "attributes": [mod.call("accuracy", 50.0)]})
	check(is_equal_approx(game.miss_chance(), 0.025), "50 Accuracy halves misses")
	game.set_wave(10)
	check(is_equal_approx(game.miss_chance(), 0.05), "bosses dodge more (10%, halved to 5%)")
	game.set_wave(1)
	check(GameSettings.attribute_value("skill_level", 3, 20) == 1.0 and GameSettings.attribute_value("skill_level", 10, 1) == 2.0, "Skill level is +1 (+2 at tier 10)")
	game._reset_gear()
	game.pick_up({"type": "trinket", "name": "Idol", "rarity": 5, "wave": 1, "stat": "power", "amount": 1, "attributes": [mod.call("skill_level", 1.0)]})
	game.power_levels["mighty_swing"] = 2
	check(game.power_effective_level("mighty_swing") == 3 and game.power_effective_level("stone_ward") == 0 and game.power_cost("mighty_swing") == GameSettings.power_cost("mighty_swing", 2), "Skill level raises unlocked powers only; costs go by the bought level")
	game.power_levels["mighty_swing"] = 0
	# In a fight: life steal, thorns, regen, damage over time.
	game._reset_gear()
	game.pick_up({"type": "trinket", "name": "Idol", "rarity": 5, "wave": 1, "stat": "power", "amount": 1, "attributes": [
		mod.call("accuracy", 100.0), mod.call("life_steal", 10.0), mod.call("thorns", 7.0), mod.call("hp_regen", 4.0), mod.call("damage_over_time", 30.0)]})
	battle.start_wave(1)
	var mod_hero: Fighter = battle.get_node("Hero")
	var mod_enemy: Fighter = battle.get_node("Enemy")
	mod_enemy.setup("Dummy", Color.GRAY, 1000000, 0, 100.0) # never hits back during the test
	mod_hero.stop_fighting()
	mod_enemy.stop_fighting()
	mod_hero.set_health(50)
	var enemy_hp := mod_enemy.health
	battle._on_hero_attacked(100)
	check(mod_hero.health == 60 and mod_enemy.health == enemy_hp - 100, "a hit of 100 with 10% Life steal heals 10")
	mod_enemy.start_fighting() # damage over time only ticks during a fight
	await wait_seconds(GameSettings.DOT_DURATION + 0.2)
	mod_enemy.stop_fighting()
	check(enemy_hp - 100 - mod_enemy.health == 30, "30%% Damage over time deals 30 more over %d s" % GameSettings.DOT_DURATION)
	check(mod_hero.health > 60, "Health regen heals during the fight (%d)" % mod_hero.health)
	var before_thorns := mod_enemy.health
	battle._on_enemy_attacked(1)
	check(mod_enemy.health == before_thorns - 7, "a monster hit that lands takes 7 Thorns back")
	game._reset_gear()
	game.reset_progress()
	game.has_chosen_class = true
	game.coins = 0
	battle.start_wave(1)

	# Hero levels and XP.
	check(GameSettings.xp_to_next_level(1) == 20 and GameSettings.xp_to_next_level(2) == 22, "level 1 needs 20 XP, level 2 needs 22")
	check(GameSettings.enemy_xp(3) == 3 and GameSettings.enemy_xp(10) == 100, "a monster gives its wave in XP, a boss 10 times that")
	check(game.hero_level() == 1 and game.hero_xp() == 0, "a new hero is level 1 with no XP")
	check(game.add_xp(45) == 2 and game.hero_level() == 3 and game.hero_xp() == 3, "45 XP: level 1 -> 2 (20) -> 3 (22), 3 left over")
	check(game.hero_level("ranger") == 1, "each class has its own level")
	game.save_game()
	game.reset_progress()
	check(game.hero_level() == 1, "reset puts the level back to 1")
	game.load_game()
	check(game.hero_level() == 3 and game.hero_xp() == 3, "levels and XP are saved and loaded")
	game.hero_class = "knight"
	game.has_chosen_class = true

	# Side menu and character screen.
	var sidebar: Control = main.get_node("SideMenu")
	var character: Control = main.get_node("CharacterScreen")
	check(sidebar.get_node("List").get_child_count() == GameSettings.MENU_ITEMS.size() and sidebar.get_node("List/mission").disabled and not sidebar.get_node("List/character").disabled, "the side menu has every item; unfinished ones are locked")
	sidebar.get_node("List/equipment").pressed.emit()
	sidebar.get_node("List/character").pressed.emit()
	check(character.visible and not menu.visible and sidebar.get_node("List/character").button_pressed, "Character opens its screen and closes Equipment")
	check(character.get_node("Card/ClassTitle").text == "Knight  ·  Level 3", "the character screen shows class and level")
	check(character.get_node("Card/Attacks").get_child_count() == 4 and character.get_node("Card/Powers").get_child_count() == 3, "4 attack slots (Default attack + 3 locked) and 3 power slots")
	check(character.get_node("Card/StatsScroll/StatsList").get_child_count() > 10, "the stats list is filled in")
	check(is_equal_approx(game.damage_per_second(), game.average_hit() / game.hero_attack_time()), "damage per second = average hit / seconds per attack")
	sidebar.get_node("List/combat").pressed.emit()
	check(not character.visible and not menu.visible and sidebar.get_node("List/combat").button_pressed, "Combat closes the screens")
	var levels_before: int = game.hero_level()
	game.add_xp(1000)
	check(game.hero_level() > levels_before and main.get_node("HUD/LevelLabel").text == "Knight · Level %d" % game.hero_level(), "the top bar shows the new level")
	game.reset_progress()
	game.has_chosen_class = true
	game.coins = 0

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

	# Music: the game plays the village tune; switching crossfades to the menu waltz.
	var sound: Node = root.get_node("Sound")
	check(sound._music_track == "village" and sound._music.playing, "the fight plays the village music")
	sound.play_music("menu")
	check(sound._music.stream == sound.MUSIC_TRACKS["menu"]["stream"] and sound._music_old.playing, "menu music starts while the village music fades out")
	await wait_seconds(sound.MUSIC_FADE_TIME + 0.2)
	check(not sound._music_old.playing and is_equal_approx(sound._music.volume_db, sound.MUSIC_TRACKS["menu"]["volume_db"]), "after the crossfade only the menu music plays, at full volume")
	var menu_player: AudioStreamPlayer = sound._music
	sound.play_music("menu")
	check(sound._music == menu_player and sound._music.playing, "asking for the same track again doesn't restart it")
	sound.play_music("village", 0.0)
	check(sound._music_track == "village" and not sound._music_old.playing, "a zero fade switches at once")
	check(sound._music.bus == "Music" and sound._music_old.bus == "Music", "music plays on the Music bus, so the Music volume slider controls it")

	# --- Start menu: 9 game boxes, box 1 is this game, the rest locked ---
	check(main.get_node("PauseMenu/Box/MainMenuButton") != null, "the pause menu has a Main menu button")
	check(game.in_game, "the game counts as being played while the arena is on screen")
	var start_menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(start_menu)
	await process_frame
	var boxes: Array = start_menu.get_node("Grid").get_children()
	check(sound._music_track == "menu", "the start menu plays the menu music")
	check(boxes.size() == 9 and start_menu.get_node("Grid").columns == 3, "the start menu shows 9 boxes in a 3 by 3 grid")
	check(not boxes[0].disabled and boxes[0].tooltip_text == "Play Gatewarden", "box 1 is Gatewarden and can be clicked")
	check(not boxes[1].disabled and boxes[1].tooltip_text == "Play Snake", "box 2 is Snake and can be clicked")
	check(not boxes[2].disabled and boxes[2].tooltip_text == "Play Brick Smash", "box 3 is Brick Smash and can be clicked")
	check(not boxes[3].disabled and boxes[3].tooltip_text == "Play Runestack", "box 4 is Runestack and can be clicked")
	check(not boxes[4].disabled and boxes[4].tooltip_text == "Play The Tower", "box 5 is The Tower and can be clicked")
	check(not boxes[5].disabled and boxes[5].tooltip_text == "Play Polyglow", "box 6 is Polyglow and can be clicked")
	check(not boxes[6].disabled and boxes[6].tooltip_text == "Play Lanternmoor", "box 7 is Lanternmoor and can be clicked")
	check(boxes.slice(7).all(func(b: Button) -> bool: return b.disabled), "boxes 8 and 9 are locked")
	check(not game.in_game, "on the start menu the game isn't being played (no play time or autosaves)")
	var play_time_before: float = game._play_time
	await wait_seconds(1)
	check(game._play_time == play_time_before, "play time doesn't go up on the start menu")
	start_menu.queue_free()
	game.in_game = true

	# --- Gatewarden title screen: save slots, Continue, New game, Load game ---
	game.slot_file_start = "user://test_slot"
	var prefs: Node = root.get_node("Prefs")
	prefs.path = "user://test_settings.cfg"
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()
	for slot in [1, 2, 3]:
		DirAccess.remove_absolute(game.slot_path(slot))
	game.new_game(2)
	check(game.save_slot == 2 and game.save_path == "user://test_slot_2.json" and not game.has_chosen_class, "New game in slot 2 starts fresh there")
	game.has_chosen_class = true
	game.set_wave(7)
	game.save_game()
	check(game.slot_summary(2).get("wave") == 7 and game.slot_summary(2).get("class") == "Knight", "slot 2's summary shows Knight, wave 7")
	check(game.slot_summary(3).is_empty(), "slot 3 is empty")
	check(not game.load_slot(3) and game.wave == 1, "loading an empty slot gives a fresh game")
	check(game.load_slot(2) and game.wave == 7 and game.has_chosen_class, "Load game brings slot 2 back")
	var title_screen: Control = load("res://scenes/title_screen.tscn").instantiate()
	root.add_child(title_screen)
	await process_frame
	check(sound._music_track == "menu", "the title screen plays the menu music")
	var continue_button: Button = title_screen.get_node("Card/Buttons/ContinueButton")
	check(continue_button.visible and continue_button.text.contains("wave 7"), "Continue shows, with the saved wave")
	title_screen._open_slots(false)
	var slot_buttons: Array = title_screen.popup_box.get_children().filter(func(c: Node) -> bool: return c is Button)
	check(slot_buttons.size() == 4 and slot_buttons[0].disabled and not slot_buttons[1].disabled and slot_buttons[2].disabled, "Load game: empty slots 1 and 3 can't be picked, slot 2 can")
	title_screen._on_new_game_slot(2, game.slot_summary(2))
	check(title_screen.popup_box.get_child(0).text == "Erase slot 2?", "New game on a used slot asks before erasing it")
	game.new_game(2)
	title_screen._close_popup()
	check(not continue_button.visible, "after erasing, there's nothing to Continue")
	title_screen.queue_free()
	for slot in [1, 2, 3]:
		DirAccess.remove_absolute(game.slot_path(slot))

	# --- Settings: volumes, window size, key bindings ---
	prefs.set_volume("music", 40)
	check(prefs.volume("music") == 40 and is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.4)), "Music volume 40% turns the Music bus down")
	prefs.set_volume("voice", 0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Voice")), "Voices at 0% mutes the Voice bus")
	check(AudioServer.get_bus_index("Effects") >= 0, "there is an Effects bus for sound effects")
	prefs.set_resolution(Vector2i(1920, 1080))
	check(prefs.resolution() == Vector2i(1920, 1080), "window size 1920 × 1080 is remembered")
	check(prefs.event_name(prefs.binding("pause", "keyboard")) == "Escape", "Pause is Escape by default")
	var p_key := InputEventKey.new()
	p_key.physical_keycode = KEY_P
	prefs.rebind("pause", "keyboard", p_key)
	check(prefs.event_name(prefs.binding("pause", "keyboard")) == "P" and InputMap.action_get_events("pause").size() >= 1, "Pause can be rebound to P")
	prefs.load_settings()
	check(prefs.event_name(prefs.binding("pause", "keyboard")) == "P", "the new key is saved and loads again")
	var start_button := InputEventJoypadButton.new()
	start_button.button_index = JOY_BUTTON_START
	prefs.rebind("pause", "controller", start_button)
	check(prefs.event_name(prefs.binding("pause", "controller")) == "Start", "Pause can be put on the controller's Start button")
	prefs.reset_keybinds()
	check(prefs.event_name(prefs.binding("pause", "keyboard")) == "Escape", "Reset puts Pause back on Escape")
	var settings_panel: Node = load("res://scripts/settings_panel.gd").open_on(root)
	await process_frame
	check(settings_panel._tabs.get_tab_count() == 3 and settings_panel._controls_list.get_child_count() == 3 * (1 + prefs.rebindable_actions().size()), "Settings has Audio, Display and Controls tabs, with a row per action")
	settings_panel.close()
	DirAccess.remove_absolute(prefs.path)
	prefs.path = GameSettings.SETTINGS_PATH
	prefs.load_settings()
	game.save_path = "user://test_save.json"

	DirAccess.remove_absolute(game.save_path)
	print("\n%s: %d failed" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures else 0)

extends SceneTree
## Plays The Tower by itself to see how hard it is. Not a pass/fail test.
## A simple player buys upgrades in a run, dies, spends its coins in the
## Workshop and the Lab, equips the cards it found and goes again. Prints how far each run got.
## It takes a few minutes. Add a number to play a different random game:
##   godot --headless --path game -s res://tests/tower_balance.gd -- 2
## Add "store" after the number to claim everything in the Store as well.

const RUNS := 20
const LONGEST_RUN := 4.6 * 3600.0 # seconds at x1, about wave 474; then it moves on
# How much the player likes each upgrade: it buys the one with the lowest
# cost divided by this.
const LIKES := {"damage": 3.0, "attack_speed": 2.5, "health": 2.0, "regen": 1.0, "crit_chance": 1.2, "crit_factor": 1.0,
	"range": 0.7, "damage_metre": 1.0, "multishot": 1.2, "multishot_targets": 1.0, "rapid_chance": 1.2, "rapid_time": 1.0, "bounce_chance": 1.2, "bounce_targets": 1.0, "bounce_range": 0.5, "super_chance": 1.0, "super_factor": 1.0, "rend_chance": 1.0, "rend_factor": 1.0, "defence": 1.2, "defence_flat": 1.8, "thorns": 0.8, "life_steal": 0.8, "knockback": 0.6, "knockback_force": 0.5, "orb_speed": 1.0, "orbs": 1.5, "shock_size": 0.4, "shock_time": 0.4, "mine_chance": 0.8, "mine_damage": 0.8, "mine_radius": 0.5, "defy": 0.6, "wall_health": 0.6, "wall_rebuild": 0.3,
	"cash_bonus": 1.2, "wave_cash": 1.2, "interest": 0.1, "coin_bonus": 0.8, "wave_coins": 0.8,
	"free_attack": 0.6, "free_defence": 0.6, "free_utility": 0.4, "package_chance": 0.5, "recovery": 0.5, "max_recovery": 0.3, "skip_attack": 0.8, "skip_health": 0.8}


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var game := int(arguments[0]) if arguments.size() > 0 else 1
	var rules := TowerRules.new(game)
	var progress := TowerProgress.new()
	progress._rng.seed = game
	rules.workshop = progress.workshop
	rules.labs = progress.labs
	rules.unlocks = progress.unlocks
	rules.ultimates = progress.ultimates
	rules.packs = progress.packs
	progress.zone = func() -> float: return 0.0
	# Research runs on the player's clock, which ticks once for every 3 seconds
	# of game time (playing at x3, with no breaks between runs).
	var clock := [0.0]
	progress.clock = func() -> float: return clock[0]
	var total_minutes := 0.0
	var shopping := arguments.has("store")
	if shopping:
		for id: String in GameSettings.TOWER_STORE:
			while progress.claim_pack(id):
				pass
		progress.claim_gems()
		_spend_coins(rules, progress)
	progress.coins += GameSettings.TOWER_WELCOME_COINS # for opening the Workshop
	print("Game ", game, ", with the Store" if shopping else "")
	for run in RUNS:
		rules.cards = progress.equipped_levels()
		rules.best_wave = progress.best(1)
		rules.new_run()
		var time := 0.0
		var next_buy := 0.0
		while not rules.over and time < LONGEST_RUN:
			rules.step(1.0 / 30.0)
			for kill in rules.just_killed:
				if kill["kind"] == "boss":
					progress.gems += GameSettings.TOWER_BOSS_GEMS
					progress.stones += kill["stones"]
			time += 1.0 / 30.0
			if time >= next_buy:
				next_buy = time + 1.0
				clock[0] += 1.0 / 3.0
				progress.finish_research()
				while rules.buy(_favourite(rules, false)):
					pass
		total_minutes += time / 60.0
		var earned := floori(rules.coins_earned)
		progress.coins += earned
		progress.reach_wave(1, rules.wave)
		progress.claim_milestones()
		if shopping:
			progress.claim_gems()
		_spend_coins(rules, progress)
		print("  run %2d  wave %3d  %5.1f min at x1  %6d coins   (total %.0f min)" % [run + 1, rules.wave, time / 60.0, earned, total_minutes])
	quit()


## Research first, then room for cards, then the Workshop.
func _spend_coins(rules: TowerRules, progress: TowerProgress) -> void:
	for id in ["damage", "health", "attack_speed", "coin_bonus", "defence_flat", "wave_coins", "crit_factor", "cash_bonus", "regen", "damage_metre"]:
		if progress.research_cost(id) < progress.coins / 4:
			progress.start_research(id)
	if progress.gems >= progress.lab_slot_cost() and progress.lab_slots < 2:
		progress.buy_lab_slot()
	if progress.card_slot_cost() > 0 and progress.gems >= progress.card_slot_cost():
		progress.buy_card_slot()
	while not progress.buy_cards(1).is_empty():
		pass
	while progress.weapon_cost() >= 0 and progress.stones >= progress.weapon_cost():
		progress.buy_weapon(progress.offer_weapons()[0])
	for id: String in progress.ultimates:
		for part: String in progress.ultimates[id]:
			while progress.weapon_cost() > 150 and progress.buy_part(id, part): # saves up for the first few weapons
				pass
	for tab in ["attack", "defence", "utility"]:
		if progress.next_unlock(tab) != "" and GameSettings.TOWER_UNLOCKS[progress.next_unlock(tab)]["coins"] * 2 < progress.coins:
			progress.buy_unlock(tab)
	progress.equipped.clear() # the best cards go on first
	for id in ["keen_edge", "extra_orb", "super_tower", "thick_walls", "quick_hands", "treasure_map", "second_wind", "deep_pockets", "enemy_balance", "fortress", "plasma_cannon", "cold_ring", "critical_coin", "death_ray", "energy_shield", "extra_defence", "fresh_mortar", "weak_spots", "spyglass"]:
		if not progress.equipped.has(id):
			progress.toggle_card(id)
	while progress.buy_upgrade(_favourite(rules, true)):
		pass


func _favourite(rules: TowerRules, in_workshop: bool) -> String:
	var best := "damage"
	var best_score := INF
	for id in LIKES:
		if not rules.is_open(id) or (rules.workshop.get(id, 0) if in_workshop else rules.level(id)) >= GameSettings.TOWER_UPGRADES[id]["max"]:
			continue
		var price := GameSettings.tower_coin_cost(id, rules.workshop.get(id, 0)) if in_workshop else rules.cost(id)
		if price / LIKES[id] < best_score:
			best_score = price / LIKES[id]
			best = id
	return best

extends SceneTree
## Plays The Tower by itself to see how hard it is. Not a pass/fail test.
## A simple player buys upgrades in a run, dies, spends its coins in the
## Workshop and the Lab, equips the cards it found and goes again. Prints how far each run got.
## It takes a few minutes. Add a number to play a different random game:
##   godot --headless --path game -s res://tests/tower_balance.gd -- 2

const RUNS := 20
const LONGEST_RUN := 4.6 * 3600.0 # seconds at x1, about wave 474; then it moves on
# How much the player likes each upgrade: it buys the one with the lowest
# cost divided by this.
const LIKES := {"damage": 3.0, "attack_speed": 2.5, "health": 2.0, "regen": 1.5, "crit_chance": 1.0, "crit_factor": 1.0,
	"range": 0.7, "multishot": 1.2, "defence": 1.5, "thorns": 0.8, "life_steal": 0.8, "knockback": 0.6,
	"cash_bonus": 1.2, "wave_cash": 1.2, "interest": 0.8, "coin_bonus": 0.6, "wave_coins": 0.5, "free_upgrade": 0.6}


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var game := int(arguments[0]) if arguments.size() > 0 else 1
	var rules := TowerRules.new(game)
	var progress := TowerProgress.new()
	progress._rng.seed = game
	rules.workshop = progress.workshop
	rules.labs = progress.labs
	# Research runs on the player's clock, which ticks once for every 3 seconds
	# of game time (playing at x3, with no breaks between runs).
	var clock := [0.0]
	progress.clock = func() -> float: return clock[0]
	var total_minutes := 0.0
	print("Game ", game)
	for run in RUNS:
		rules.cards = progress.equipped_levels()
		rules.new_run()
		var time := 0.0
		var next_buy := 0.0
		while not rules.over and time < LONGEST_RUN:
			rules.step(1.0 / 30.0)
			for kill in rules.just_killed:
				if kill["kind"] == "boss":
					progress.find_card()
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
		_spend_coins(rules, progress)
		print("  run %2d  wave %3d  %5.1f min at x1  %5d coins   (total %.0f min)" % [run + 1, rules.wave, time / 60.0, earned, total_minutes])
	quit()


## Research first, then room for cards, then the Workshop.
func _spend_coins(rules: TowerRules, progress: TowerProgress) -> void:
	for id in ["damage", "health", "attack_speed", "coin_bonus", "cash_bonus", "regen"]:
		if GameSettings.tower_lab_cost(id, progress.labs[id]) < progress.coins / 4:
			progress.start_research(id)
	if progress.lab_slot_cost() * 3 < progress.coins:
		progress.buy_lab_slot()
	if progress.card_slot_cost() * 3 < progress.coins:
		progress.buy_card_slot()
	for id in ["keen_edge", "thick_walls", "quick_hands", "second_wind", "deep_pockets", "fresh_mortar", "cold_ring", "weak_spots", "treasure_map", "spyglass"]:
		if not progress.equipped.has(id):
			progress.toggle_card(id)
	while progress.buy_upgrade(_favourite(rules, true)):
		pass


func _favourite(rules: TowerRules, in_workshop: bool) -> String:
	var best := "damage"
	var best_score := INF
	for id in LIKES:
		if (rules.workshop.get(id, 0) if in_workshop else rules.level(id)) >= GameSettings.TOWER_UPGRADES[id]["max"]:
			continue
		var price := GameSettings.tower_coin_cost(id, rules.workshop.get(id, 0)) if in_workshop else rules.cost(id)
		if price / LIKES[id] < best_score:
			best_score = price / LIKES[id]
			best = id
	return best

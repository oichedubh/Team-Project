class_name TowerProgress
extends RefCounted
## What the player keeps between runs of The Tower: coins, the best wave
## on each tier, milestones claimed, Workshop levels, Lab research, cards, and a saved run in progress.
## `store` is the Prefs autoload, which writes settings.cfg; the tests and the
## practice player can leave it out and nothing is saved.

const PLAN_LABS := {"first": "first_perk", "banned": "ban_perks", "ranking": "perk_ranking"} # the research that makes room in each list

var coins := 0
var gems := 0 # for cards and card slots
var stones := 0 # for ultimate weapons
var unlocks: Array[String] = [] # groups of TOWER_UNLOCKS opened
var weapon_choices: Array[String] = [] # the ultimate weapons on offer, until one is bought
var pluses := {} # weapon id -> level of its "plus"
var ultimates := {} # weapon id -> {part id: level}, for the ones owned
var tier := 1 # picked on the main menu, for the next run
var bests: Array[int] = [] # best wave on each tier
var claimed: Array[int] = [] # the last milestone wave claimed on each tier
var workshop := {} # upgrade id -> level
var labs := {} # research id -> level
var lab_choice := {} # research id -> a lower level to use, for ones with "adjust"
var research: Array[Dictionary] = [] # running now: id, lab (which slot, from 0), finish (clock time), time (seconds it takes)
var lab_slots := 1
var copies := {} # card id -> how many found
var equipped: Array[String] = []
var masteries: Array[String] = [] # cards that have been mastered
var kept_out: Array[String] = [] # upgrades kept out of the free ones, with Hands off
var card_gift := false # whether the Cards screen has given its gems
var card_slots := 1
var presets: Array = [] # sets of equipped cards
var preset_names: Array[String] = []
var preset := 0
var modules := TowerModules.new()
var auto_buy: Array[String] = [] # upgrades that buy themselves in a run
var lab_auto := {} # which lab, from 0 -> the research it carries on with, level after level
var hide_maxed := false # leaves out upgrades and research at their top level
var perk_plan := {"first": [], "banned": [], "ranking": [], "auto": true} # perk choices made between runs, and whether Auto pick is on
var history: Array = [] # the last runs, newest first: tier, wave, coins, kills, time
var missions: Array[Dictionary] = [] # held now: id, have (how much is done)
var mission_runs := 0 # runs started on tier 1 before missions opened
var mission_slot := -1 # which 8 hours missions last arrived in, or -1 before the first
var week := -1 # which week week_done is for
var week_done := 0 # missions claimed this week
var missions_finished: Array[String] = [] # texts to announce
var packs := {} # claimed in the Store: id -> times
var gem_day := -1 # the last day the free gems were claimed
var gift := {"ready": 0, "time": 0.0, "day": -1, "today": 0} # gem gifts waiting, seconds towards the next, and how many came today
var block_time := 0.0 # when a floating gem was last pressed
var medals := 0
var events := TowerEvents.new()
var bots := TowerBots.new()
var relics := TowerRelics.new()
var enhance := {} # Enhancement -> level; only ones with a level are in it
var enhance_spent := {"attack": 0.0, "defence": 0.0, "utility": 0.0} # coins in each tab's, before any discount
var cells := 0
var boosts: Array[Dictionary] = [] # for each lab: times (how fast), until (clock time)
var trades := {} # trade -> how many since the prices last started again...
var trade_turn := -1 # ...which was at the start of this fortnight
var welcomed := false # whether the Workshop has given its first coins
var respec_used := false # the Vault's one free respec
var vault_sections: Array[String] = [] # opened with keys; the ones that cost none are always open
var vault := {} # Vault upgrade id -> level, for ones bought
var power := {} # the same for its Power tab, by Workshop upgrade
var vault_choice := {} # Vault upgrade id -> the number of its choice, for ones bought; 1 for ones without choices
var rescues: Array[String] = [] # what saves the tower, in order
var box_keys := 0 # keys from missions and their weekly boxes
var loadouts: Array = [] # each {} or {"cards", "modules", "perks"}: which set
var perk_sets: Array = [] # the choices of perk_plan, for each set
var perk_set := 0
var saved_run := {} # from TowerRules.save_run(), plus "banked"; empty when there isn't one

## Gives the time now in seconds. The tests swap in their own clock.
var clock := func() -> float: return Time.get_unix_time_from_system()
## Seconds the player's clock is ahead of Greenwich.
var zone := func() -> float: return Time.get_time_zone_from_system()["bias"] * 60.0
var store: Node
var _rng := RandomNumberGenerator.new()


func _init(from_store: Node = null) -> void:
	store = from_store
	bests.resize(GameSettings.TOWER_TIERS.size())
	claimed.resize(GameSettings.TOWER_TIERS.size())
	for id in GameSettings.TOWER_UPGRADES:
		workshop[id] = 0
	for id in GameSettings.TOWER_LABS:
		labs[id] = 0
	for id in GameSettings.TOWER_CARDS:
		copies[id] = 0
	for id in GameSettings.TOWER_STORE:
		packs[id] = 0
	modules.labs = labs
	modules.vault = vault_choice
	rescues.assign(GameSettings.TOWER_RESCUES.keys())
	for lab in GameSettings.TOWER_LAB_SLOTS.size():
		boosts.append({"times": 1.0, "until": 0.0})
	for i in GameSettings.TOWER_LOADOUTS:
		loadouts.append({})
	for i in GameSettings.TOWER_PRESETS:
		presets.append([])
		preset_names.append("Set %d" % (i + 1))
	if store:
		_load()


# --- Saving. Everything is checked on the way in, so a damaged or older
# file can't break the game. ---

func save() -> void:
	if store == null:
		return
	store.set_values({
		GameSettings.TOWER_COINS_KEY: coins,
		GameSettings.TOWER_GEMS_KEY: gems,
		GameSettings.TOWER_STONES_KEY: stones,
		GameSettings.TOWER_UNLOCKS_KEY: {"open": unlocks, "version": 4},
		GameSettings.TOWER_ULTIMATES_KEY: ultimates.merged({"version": 2, "choices": weapon_choices, "plus": pluses}),
		GameSettings.TOWER_BEST_KEY: bests[0],
		GameSettings.TOWER_TIERS_KEY: {"tier": tier, "bests": bests},
		GameSettings.TOWER_MILESTONES_KEY: claimed,
		GameSettings.TOWER_WORKSHOP_KEY: workshop.merged({"version": TowerRules.LEVELS_VERSION}),
		GameSettings.TOWER_LAB_KEY: {"levels": labs, "research": research, "slots": lab_slots, "version": 3, "choice": lab_choice, "auto": lab_auto},
		GameSettings.TOWER_CARDS_KEY: {"copies": copies, "equipped": equipped, "slots": card_slots, "stars": true, "presets": presets, "preset": preset, "names": preset_names, "gift": card_gift, "mastered": masteries, "kept_out": kept_out},
		GameSettings.TOWER_HISTORY_KEY: history,
		GameSettings.TOWER_PERKS_KEY: perk_plan.merged({"sets": perk_sets, "set": perk_set}),
		GameSettings.TOWER_VAULT_KEY: {"sections": vault_sections, "levels": vault, "power": power, "choices": vault_choice, "rescues": rescues, "keys": box_keys, "loadouts": loadouts, "respec": respec_used},
		GameSettings.TOWER_HIDE_MAXED_KEY: hide_maxed,
		GameSettings.TOWER_AUTO_BUY_KEY: auto_buy,
		GameSettings.TOWER_MODULES_KEY: modules.save(),
		GameSettings.TOWER_MISSIONS_KEY: {"held": missions, "slot": mission_slot, "week": week, "done": week_done, "runs": mission_runs},
		GameSettings.TOWER_STORE_KEY: {"packs": packs, "gem_day": gem_day},
		GameSettings.TOWER_GEMS_EXTRA_KEY: gift.merged({"block": block_time}),
		GameSettings.TOWER_EVENT_KEY: events.save(),
		GameSettings.TOWER_BOTS_KEY: bots.save(),
		GameSettings.TOWER_RELICS_KEY: relics.save(),
		GameSettings.TOWER_ENHANCE_KEY: enhance,
		GameSettings.TOWER_CELLS_KEY: {"cells": cells, "boosts": boosts},
		GameSettings.TOWER_MEDALS_KEY: {"medals": medals, "trades": trades, "turn": trade_turn},
		GameSettings.TOWER_WELCOME_KEY: welcomed,
		GameSettings.TOWER_RUN_KEY: saved_run,
	})


func _load() -> void:
	coins = maxi(0, int(store.get_value(GameSettings.TOWER_COINS_KEY, 0)))
	var tiers := _dictionary(GameSettings.TOWER_TIERS_KEY)
	_load_numbers(bests, tiers.get("bests"))
	# Saves from before tiers only have this one.
	bests[0] = maxi(bests[0], int(store.get_value(GameSettings.TOWER_BEST_KEY, 0)))
	tier = clampi(int(tiers.get("tier", 1)), 1, tiers_open())
	_load_numbers(claimed, store.get_value(GameSettings.TOWER_MILESTONES_KEY, []))
	_load_vault(_dictionary(GameSettings.TOWER_VAULT_KEY))
	_load_levels(workshop, TowerRules.carry_over(_dictionary(GameSettings.TOWER_WORKSHOP_KEY)), func(id: String) -> int: return GameSettings.TOWER_UPGRADES[id]["max"])

	gems = maxi(0, int(store.get_value(GameSettings.TOWER_GEMS_KEY, 0)))
	stones = maxi(0, int(store.get_value(GameSettings.TOWER_STONES_KEY, 0)))
	var opened: Variant = store.get_value(GameSettings.TOWER_UNLOCKS_KEY, [])
	# What was open from the start stays open for anyone who had played by then.
	var from_before := []
	if bests.max() > 0:
		if opened is Array:
			from_before = ["defence", "thorns", "cash", "coins", "free", "interest"]
		elif int(opened.get("version", 0)) < 3:
			from_before = ["cash", "coins", "free", "interest"]
		elif int(opened.get("version", 0)) < 4:
			from_before = ["coins", "free", "interest"]
	if opened is Dictionary:
		opened = opened.get("open", [])
	for group: String in GameSettings.TOWER_UNLOCKS:
		if opened is Array and opened.has(group) or from_before.has(group) or group_ids(group).any(func(id: String) -> bool: return workshop[id] > 0):
			unlocks.append(group)
	var weapons := _dictionary(GameSettings.TOWER_ULTIMATES_KEY)
	for id: String in GameSettings.TOWER_ULTIMATES:
		if weapons.get(id) is Dictionary:
			ultimates[id] = _new_weapon(id)
			_load_levels(ultimates[id], weapons[id], func(part: String) -> int: return GameSettings.tower_ultimate_max(id, part))
	for id: String in GameSettings.TOWER_ULTIMATES:
		if GameSettings.TOWER_ULTIMATES[id].has("plus") and weapons.get("plus") is Dictionary and weapons["plus"].has(id):
			pluses[id] = clampi(int(weapons["plus"][id]), 0, GameSettings.tower_ultimate_max(id, "plus"))
	if ultimates.has("aegis") and not weapons.has("version"):
		# From when it started at 31% Block, with 2% a level. Never less than before.
		var block: float = 0.31 + 0.02 * int(weapons["aegis"].get("block", 0))
		while GameSettings.tower_ultimate_value("aegis", "block", ultimates["aegis"]["block"]) < block - 0.001:
			ultimates["aegis"]["block"] += 1
	var offered: Variant = weapons.get("choices")
	if offered is Array:
		weapon_choices.assign(offered.filter(func(id: Variant) -> bool: return GameSettings.TOWER_ULTIMATES.has(id) and not ultimates.has(id)))

	var lab := _dictionary(GameSettings.TOWER_LAB_KEY)
	var levels: Dictionary = lab.get("levels", {}).duplicate()
	if not lab.has("version"):
		# From before the Lab was rebuilt. Levels of these two are smaller now,
		# so there are more of them.
		levels["start_cash"] = int(levels.get("start_cash", 0)) * 4
		levels["lab_speed"] = ceili(int(levels.get("lab_speed", 0)) * 2.5)
	if int(lab.get("version", 1)) < 3: # Orb speed had 99 small levels and has 20 now
		levels["orb_speed"] = ceili(int(levels.get("orb_speed", 0)) / 5.0)
	_load_levels(labs, levels, func(id: String) -> int: return GameSettings.TOWER_LABS[id]["max"])
	var chosen: Variant = lab.get("choice", {})
	for id: String in labs:
		if chosen is Dictionary and chosen.has(id) and GameSettings.TOWER_LABS[id].has("adjust"):
			choose_level(id, int(chosen[id]))
	lab_slots = clampi(int(lab.get("slots", 1)), 1, GameSettings.TOWER_LAB_SLOTS.size())
	events.load_from(_dictionary(GameSettings.TOWER_EVENT_KEY))
	bots.load_from(_dictionary(GameSettings.TOWER_BOTS_KEY))
	relics.load_from(_dictionary(GameSettings.TOWER_RELICS_KEY))
	relics.earn(self) # for medals from before there were relics
	relics.refresh(self)
	var enhanced := _dictionary(GameSettings.TOWER_ENHANCE_KEY)
	for id: String in GameSettings.TOWER_ENHANCE:
		for level in clampi(int(enhanced.get(id, 0)), 0, GameSettings.TOWER_ENHANCE[id]["max"]):
			_enhance(id)
	var jar := _dictionary(GameSettings.TOWER_CELLS_KEY)
	cells = maxi(0, int(jar.get("cells", 0)))
	if jar.get("boosts") is Array:
		for i in mini(jar["boosts"].size(), boosts.size()):
			var boost: Variant = jar["boosts"][i]
			if boost is Dictionary:
				# In case the computer's clock went back.
				boosts[i] = {"times": clampf(float(boost.get("times", 1.0)), 1.0, 8.0), "until": minf(float(boost.get("until", 0.0)), clock.call() + GameSettings.TOWER_BOOST_MOST * 3600.0)}
	for job: Dictionary in lab.get("research", []):
		if labs.has(job.get("id")) and research.size() < lab_slots:
			var time := float(job.get("time", 0.0))
			# If the computer's clock went back, don't wait longer than the whole job.
			var at := clampi(int(job.get("lab", 0)), 0, lab_slots - 1)
			research.append({"id": job["id"], "lab": _free_lab() if _lab_busy(at) else at, "time": time, "finish": minf(float(job.get("finish", 0.0)), clock.call() + time)})

	var cards := _dictionary(GameSettings.TOWER_CARDS_KEY)
	_load_levels(copies, cards.get("copies", {}), func(_id: String) -> int: return GameSettings.TOWER_CARD_COPIES.back())
	if not cards.has("stars"): # from when levels took fewer copies: keep the levels
		for id in copies:
			var level: int = GameSettings.TOWER_CARD_OLD_COPIES.filter(func(needed: int) -> bool: return copies[id] >= needed).size()
			if level > 0:
				copies[id] = mini(GameSettings.TOWER_CARD_COPIES[level - 1] + copies[id] - GameSettings.TOWER_CARD_OLD_COPIES[level - 1], GameSettings.TOWER_CARD_COPIES.back())
	card_gift = cards.get("gift") == true
	if cards.get("mastered") is Array:
		masteries.assign(cards["mastered"].filter(func(id: Variant) -> bool: return GameSettings.TOWER_MASTERY.has(id) and card_level(id) == GameSettings.TOWER_CARD_COPIES.size()))
	if cards.get("kept_out") is Array:
		kept_out.assign(cards["kept_out"].filter(func(id: Variant) -> bool: return GameSettings.TOWER_UPGRADES.has(id)))
	card_slots = clampi(int(cards.get("slots", 1)), 1, GameSettings.TOWER_CARD_SLOTS.size())
	for id in cards.get("equipped", []):
		if copies.get(id, 0) > 0 and equipped.size() < card_room() and not equipped.has(id):
			equipped.append(id)

	var sets: Variant = cards.get("presets")
	if sets is Array:
		for i in mini(sets.size(), presets.size()):
			if sets[i] is Array:
				presets[i] = sets[i].filter(func(id: Variant) -> bool: return copies.get(id, 0) > 0)
	var set_names: Variant = cards.get("names")
	if set_names is Array:
		for i in mini(set_names.size(), preset_names.size()):
			if set_names[i] is String:
				rename_preset(i, set_names[i])
	preset = clampi(int(cards.get("preset", 0)), 0, presets.size() - 1)
	var runs: Variant = store.get_value(GameSettings.TOWER_HISTORY_KEY, [])
	if runs is Array:
		history = runs.filter(func(run: Variant) -> bool: return run is Dictionary and run.has_all(["tier", "wave", "coins", "kills", "time"]))

	var bought_alone: Variant = store.get_value(GameSettings.TOWER_AUTO_BUY_KEY, [])
	if bought_alone is Array:
		auto_buy.assign(GameSettings.TOWER_UPGRADES.keys().filter(func(id: String) -> bool: return bought_alone.has(id)))
	var carried: Variant = lab.get("auto")
	if carried is Dictionary:
		for slot in GameSettings.TOWER_LAB_SLOTS.size():
			if labs.has(carried.get(slot)):
				lab_auto[slot] = carried[slot]
	hide_maxed = str(store.get_value(GameSettings.TOWER_HIDE_MAXED_KEY, false)) == "true"
	var plan := _dictionary(GameSettings.TOWER_PERKS_KEY)
	for list: String in PLAN_LABS:
		if plan.get(list) is Array:
			perk_plan[list] = plan[list].filter(func(id: Variant) -> bool: return GameSettings.TOWER_PERKS.has(id)).slice(0, plan_size(list))
	perk_plan["auto"] = plan.get("auto") != false
	if plan.get("sets") is Array:
		for i in mini(perk_sets.size(), plan["sets"].size()):
			for list: String in PLAN_LABS:
				if plan["sets"][i] is Dictionary and plan["sets"][i].get(list) is Array:
					perk_sets[i][list] = plan["sets"][i][list].filter(func(id: Variant) -> bool: return GameSettings.TOWER_PERKS.has(id))
	perk_set = clampi(int(plan.get("set", 0)), 0, maxi(0, perk_sets.size() - 1))
	modules.load_from(_dictionary(GameSettings.TOWER_MODULES_KEY))
	open_modules() # for saves that got far enough before there were any
	var shop := _dictionary(GameSettings.TOWER_STORE_KEY)
	gem_day = int(shop.get("gem_day", -1))
	var extras := _dictionary(GameSettings.TOWER_GEMS_EXTRA_KEY)
	gift = {"ready": clampi(int(extras.get("ready", 0)), 0, 5), "time": clampf(float(extras.get("time", 0.0)), 0.0, GameSettings.TOWER_GIFT_TIME), "day": int(extras.get("day", -1)), "today": maxi(0, int(extras.get("today", 0)))}
	block_time = minf(float(extras.get("block", 0.0)), clock.call()) # in case the computer's clock went back
	var purse := _dictionary(GameSettings.TOWER_MEDALS_KEY)
	medals = maxi(0, int(purse.get("medals", 0)))
	trade_turn = int(purse.get("turn", -1))
	if purse.get("trades") is Dictionary:
		for id: String in GameSettings.TOWER_TRADES:
			trades[id] = maxi(0, int(purse["trades"].get(id, 0)))
	# Anyone who has played before has been to the Workshop.
	welcomed = str(store.get_value(GameSettings.TOWER_WELCOME_KEY, false)) == "true" or bests.max() > 0
	if shop.get("packs") is Dictionary:
		_load_levels(packs, shop["packs"], func(id: String) -> int: return GameSettings.TOWER_STORE[id]["limit"])
	var daily := _dictionary(GameSettings.TOWER_MISSIONS_KEY)
	mission_slot = int(daily.get("slot", -1))
	week = int(daily.get("week", -1))
	week_done = maxi(0, int(daily.get("done", 0)))
	mission_runs = maxi(0, int(daily.get("runs", 0)))
	var held: Variant = daily.get("held")
	if held is Array:
		for mission: Variant in held:
			if mission is Dictionary and GameSettings.TOWER_MISSIONS.has(mission.get("id")) and missions.size() < GameSettings.TOWER_MISSION_LIMIT and not _holds(mission["id"]):
				var goals: Array = GameSettings.TOWER_MISSIONS[mission["id"]]["goals"]
				var target := maxi(1, int(mission.get("target", GameSettings.TOWER_MISSIONS[mission["id"]].get("old", goals.max() if not goals.is_empty() else 1))))
				missions.append({"id": mission["id"], "target": target, "have": clampi(int(mission.get("have", 0)), 0, target)})

	saved_run = _dictionary(GameSettings.TOWER_RUN_KEY)
	if not TowerRules.is_good_save(saved_run):
		saved_run = {}
	else: # the cards in use are the run's
		equipped.assign(saved_run["cards"].keys().filter(func(id: String) -> bool: return copies[id] > 0).slice(0, card_room()))


func _dictionary(key: String) -> Dictionary:
	var saved: Variant = store.get_value(key, {})
	return saved if saved is Dictionary else {}


func _load_numbers(numbers: Array[int], saved: Variant) -> void:
	if saved is Array:
		for i in mini(numbers.size(), saved.size()):
			numbers[i] = maxi(0, int(saved[i]))


func _load_levels(levels: Dictionary, saved: Dictionary, highest: Callable) -> void:
	for id in levels:
		levels[id] = clampi(int(saved.get(id, 0)), 0, highest.call(id))


func _spend(price: int) -> bool:
	if coins < price:
		return false
	coins -= price
	return true


# --- Tiers and milestones ---

func best(on_tier: int) -> int:
	return bests[on_tier - 1]


## Notes a wave reached. True if it's a new best for that tier.
func reach_wave(on_tier: int, wave: int) -> bool:
	if wave <= best(on_tier):
		return false
	bests[on_tier - 1] = wave
	open_modules()
	return true


# --- Modules. What they are and do is in tower_modules.gd; this pays for them. ---

## Opens them once tier 2 has been far enough, with the free tickets. True the first time.
func open_modules() -> bool:
	if modules.opened or best(2) < GameSettings.TOWER_MODULE_WAVE:
		return false
	modules.opened = true
	modules.tickets += GameSettings.TOWER_MODULE_TICKETS
	return true


## Why modules can't be swapped just now, or "".
func modules_stuck() -> String:
	return "" if saved_run.is_empty() else "Modules can't be swapped until your run ends."


func draw_modules(count: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not modules.opened or modules.is_full(count) or gems < modules.draw_cost(count):
		return found
	gems -= modules.draw_cost(count)
	found = modules.draw(count)
	count_missions({"module": found.size()})
	modules.shatter_new(found)
	save()
	return found


## Assist slots open far up. Then each costs stones, and so does making it better.
func assists_open() -> bool:
	return modules.opened and best(GameSettings.TOWER_ASSIST_TIER) >= GameSettings.TOWER_ASSIST_WAVE


func buy_assist(kind: String, part: String) -> bool:
	var price := modules.assist_cost(kind, part)
	if not assists_open() or price < 0 or stones < price or (part != "open" and modules.assists[kind]["open"] == 0):
		return false
	stones -= price
	modules.assists[kind][part] += 1
	save()
	return true


func can_level_slot(slot: String) -> bool:
	var cost := modules.level_cost(slot)
	return modules.opened and not cost.is_empty() and modules.shards[TowerModules.kind_in(slot)] >= cost[0] and coins >= cost[1] \
		and (not TowerModules.is_assist(slot) or modules.assists[TowerModules.kind_in(slot)]["open"] == 1)


func level_slot(slot: String) -> bool:
	if not can_level_slot(slot):
		return false
	coins -= int(modules.level_cost(slot)[1])
	modules.level_up(slot)
	save()
	return true


## Levels a slot as far as the next sub-effect, or as far as you can pay for.
## Returns how many levels.
func level_slot_far(slot: String) -> int:
	var goal := 300
	for level: int in GameSettings.TOWER_SUB_LEVELS:
		if level > modules.levels[slot]:
			goal = level
			break
	var before: int = modules.levels[slot]
	while modules.levels[slot] < goal and can_level_slot(slot):
		coins -= int(modules.level_cost(slot)[1])
		modules.level_up(slot)
	save()
	return modules.levels[slot] - before


func restore_slot(slot: String) -> void:
	var back := int(modules.restore(slot))
	coins = coins + back if coins < int(GameSettings.TOWER_LEVEL_COINS) - back else int(GameSettings.TOWER_LEVEL_COINS)
	save()


func unmerge(item: Dictionary) -> bool:
	if not modules.can_unmerge(item) or gems < GameSettings.TOWER_UNMERGE_GEMS or modules.is_full(GameSettings.TOWER_UNMERGES[item["rarity"]].get("copies", 0)):
		return false
	gems -= GameSettings.TOWER_UNMERGE_GEMS
	modules.unmerge(item)
	save()
	return true


## How many tiers can be played: one more for each that reached the wave it takes.
func tiers_open() -> int:
	var open := 1
	while open < bests.size() and best(open) >= GameSettings.tower_unlock_wave(open + 1):
		open += 1
	return open


func choose_tier(new_tier: int) -> void:
	tier = clampi(new_tier, 1, tiers_open())
	save()


## Milestones reached but not claimed yet, on every tier: [tier, milestone].
func milestones_ready() -> Array:
	var ready := []
	for on_tier in range(1, bests.size() + 1):
		for milestone: Dictionary in GameSettings.TOWER_MILESTONES:
			if milestone["wave"] > claimed[on_tier - 1] and milestone["wave"] <= best(on_tier):
				ready.append([on_tier, milestone])
	return ready


# --- The Vault ---

## Everything is checked on the way in, like the rest.
func _load_vault(saved: Dictionary) -> void:
	box_keys = maxi(0, int(saved.get("keys", 0)))
	respec_used = saved.get("respec") == true
	for section: String in GameSettings.TOWER_VAULT_SECTIONS:
		if saved.get("sections") is Array and saved["sections"].has(section):
			vault_sections.append(section)
	if saved.get("levels") is Dictionary:
		for id: String in GameSettings.TOWER_VAULT:
			var level := clampi(int(saved["levels"].get(id, 0)), 0, GameSettings.TOWER_VAULT[id]["keys"].size())
			if level > 0:
				_own(id, level)
				if saved.get("choices") is Dictionary and saved["choices"].has(id):
					choose_in_vault(id, int(saved["choices"][id]))
	if saved.get("power") is Dictionary:
		for id: String in GameSettings.tower_power_ids():
			var level := clampi(int(saved["power"].get(id, 0)), 0, GameSettings.tower_vault_keys(id).size())
			if level > 0:
				power[id] = level
	if saved.get("rescues") is Array:
		var order: Array = saved["rescues"]
		if order.size() == rescues.size() and rescues.all(func(id: String) -> bool: return order.has(id)):
			rescues.assign(order)
	if saved.get("loadouts") is Array:
		for i in mini(loadouts.size(), saved["loadouts"].size()):
			var loadout: Variant = saved["loadouts"][i]
			if loadout is Dictionary and loadout.has_all(["cards", "modules", "perks"]):
				loadouts[i] = {"cards": int(loadout["cards"]), "modules": int(loadout["modules"]), "perks": int(loadout["perks"])}


func vault_open() -> bool:
	return claimed[GameSettings.TOWER_VAULT_MILESTONE[0] - 1] >= GameSettings.TOWER_VAULT_MILESTONE[1]


## Keys to spend. They're counted from the milestones claimed, so ones claimed
## before there was a Vault pay as well.
func keys() -> int:
	var found := box_keys
	for on_tier in range(1, claimed.size() + 1):
		for wave: int in GameSettings.TOWER_KEYS:
			if claimed[on_tier - 1] >= wave:
				found += GameSettings.tower_milestone_keys(wave, on_tier)
	for section in vault_sections:
		found -= GameSettings.TOWER_VAULT_SECTIONS[section]["keys"]
	for id: String in vault:
		for level in vault[id]:
			found -= GameSettings.TOWER_VAULT[id]["keys"][level]
	for id: String in power:
		for level in power[id]:
			found -= GameSettings.tower_vault_keys(id)[level]
	return maxi(0, found)


func section_open(section: String) -> bool:
	return GameSettings.TOWER_VAULT_SECTIONS[section]["keys"] == 0 or vault_sections.has(section)


func open_section(section: String) -> bool:
	if not vault_open() or section_open(section) or keys() < GameSettings.TOWER_VAULT_SECTIONS[section]["keys"]:
		return false
	vault_sections.append(section)
	save()
	return true


func _vault_info(id: String) -> Dictionary:
	return GameSettings.tower_power_info(id) if GameSettings.tower_is_power(id) else GameSettings.TOWER_VAULT[id]


func vault_level(id: String) -> int:
	return power.get(id, 0) if GameSettings.tower_is_power(id) else vault.get(id, 0)


## Keys for the next level of a Harmony or Power upgrade, or -1 at the top.
func vault_cost(id: String) -> int:
	var prices := GameSettings.tower_vault_keys(id)
	return prices[vault_level(id)] if vault_level(id) < prices.size() else -1


func buy_vault(id: String) -> bool:
	var price := vault_cost(id)
	if not vault_open() or not section_open(_vault_info(id)["section"]) or price < 0 or keys() < price:
		return false
	if GameSettings.tower_is_power(id):
		power[id] = vault_level(id) + 1
	else:
		_own(id, vault_level(id) + 1)
	save()
	return true


## Sets a Harmony upgrade's level, and what comes with it.
func _own(id: String, level: int) -> void:
	var first := not vault.has(id)
	vault[id] = level
	var info: Dictionary = GameSettings.TOWER_VAULT[id]
	if not info.has("choices"):
		vault_choice[id] = level
	elif first:
		vault_choice[id] = info.get("start", info["choices"][0][1])
	if first and id == "perk_sets":
		for i in GameSettings.TOWER_PERK_SETS + 1:
			perk_sets.append({"first": [], "banned": [], "ranking": []})
	if first and id == "module_sets":
		for i in GameSettings.TOWER_MORE_MODULE_SETS:
			modules.sets.append({})


## Picks one of an upgrade's choices. False if its level doesn't have it.
func choose_in_vault(id: String, number: int) -> bool:
	for choice: Array in GameSettings.TOWER_VAULT[id].get("choices", []):
		if choice[1] == number and vault_level(id) >= (choice[2] if choice.size() > 2 else 1):
			vault_choice[id] = number
			return true
	return false


## Whether the free respec can be used now. Not in a run, which its upgrades are part of.
func can_respec() -> bool:
	return vault_open() and not respec_used and saved_run.is_empty() and not (vault.is_empty() and power.is_empty() and vault_sections.is_empty())


## Gives back every key spent in the Vault, once: all its upgrades go, and its
## sections close.
func respec_vault() -> bool:
	if not can_respec():
		return false
	respec_used = true
	use_perk_set(0)
	if modules.set_now >= GameSettings.TOWER_MODULE_SETS:
		modules.use_set(0)
	modules.sets.resize(mini(modules.sets.size(), GameSettings.TOWER_MODULE_SETS))
	perk_sets.clear()
	for loadout in loadouts:
		loadout.clear()
	vault.clear()
	vault_choice.clear()
	power.clear()
	vault_sections.clear()
	rescues.assign(GameSettings.TOWER_RESCUES.keys())
	bots.lose_vault(self)
	while equipped.size() > card_room():
		equipped.pop_back()
	save()
	return true


## Order of rescues: this one gets the first try.
func rescue_first(id: String) -> void:
	if vault.has("save_order"):
		rescues.erase(id)
		rescues.push_front(id)
		save()


## Cards that can be equipped: the slots from gems, and the Vault's.
func card_room() -> int:
	return card_slots + int(vault.get("card_room", 0))


## Switches the Perks screen to another set of choices. Not during a run.
func use_perk_set(number: int) -> bool:
	if number == perk_set:
		return true
	if number < 0 or number >= perk_sets.size() or not saved_run.is_empty():
		return false
	for list: String in PLAN_LABS:
		perk_sets[perk_set][list] = perk_plan[list].duplicate()
		perk_plan[list] = perk_sets[number][list].slice(0, plan_size(list))
	perk_set = number
	save()
	return true


func save_loadout(number: int) -> void:
	loadouts[number] = {"cards": preset, "modules": modules.set_now, "perks": perk_set}
	save()


## Switches cards, modules and perks at once. Returns why it can't, or "".
func use_loadout(number: int) -> String:
	var loadout: Dictionary = loadouts[number]
	if loadout.is_empty():
		return "Nothing is saved here yet."
	if not saved_run.is_empty():
		return "Loadouts can't change until your run ends."
	if labs["presets"] > 0:
		use_preset(clampi(loadout["cards"], 0, presets.size() - 1))
	modules.use_set(clampi(loadout["modules"], 0, modules.sets.size() - 1))
	if not perk_sets.is_empty():
		use_perk_set(clampi(loadout["perks"], 0, perk_sets.size() - 1))
	save()
	return ""


## Pays out every milestone that's ready, both columns. Returns what it paid.
func claim_milestones() -> Dictionary:
	var paid := 0
	var paid_stones := 0
	var paid_gems := 0
	var before := keys()
	var relics_before := relics.count(self)
	for entry in milestones_ready():
		claimed[entry[0] - 1] = entry[1]["wave"]
		for column in ["free", "bonus"]:
			var reward := GameSettings.tower_milestone_reward(entry[1], column, entry[0])
			paid += reward.get("coins", 0)
			paid_stones += reward.get("stones", 0)
			paid_gems += reward.get("gems", 0)
	coins += paid
	stones += paid_stones
	gems += paid_gems
	relics.refresh(self)
	save()
	return {"coins": paid, "gems": paid_gems, "stones": paid_stones, "keys": keys() - before, "relics": relics.count(self) - relics_before}


# --- Daily missions ---

func _holds(id: String) -> bool:
	return missions.any(func(mission: Dictionary) -> bool: return mission["id"] == id)


func mission_done(mission: Dictionary) -> bool:
	return mission["have"] >= mission["target"]


func missions_ready() -> int:
	return missions.filter(mission_done).size()


## Seconds until new missions, and until the weekly challenge starts again.
func next_missions_in() -> float:
	var length := GameSettings.TOWER_MISSION_HOURS * 3600.0
	return length - fposmod(_local_time(), length)


func week_ends_in() -> float:
	return 604800.0 - fposmod(_local_time() - 345600.0, 604800.0) # 5 January 1970 was a Monday


## Missions start after a few runs on tier 1. Anyone who had them already keeps them.
func missions_open() -> bool:
	return mission_slot >= 0 or mission_runs >= GameSettings.TOWER_MISSION_RUNS or history.size() >= GameSettings.TOWER_MISSION_RUNS or tiers_open() > 1


## Counts a new run towards missions.
func start_run(on_tier: int) -> void:
	if on_tier == 1 and not missions_open():
		mission_runs += 1
	count_missions({"run": 1})


## Brings in missions that are due, and starts a new week on Monday.
func update_missions() -> void:
	if not missions_open():
		return
	var slot := floori(_local_time() / (GameSettings.TOWER_MISSION_HOURS * 3600.0))
	var this_week := floori((_local_time() - 345600.0) / 604800.0)
	if slot == mission_slot and this_week == week:
		return
	if this_week != week:
		week = this_week
		week_done = 0
	# If the computer's clock went back, nothing arrives until the next time.
	var due := 1 if mission_slot < 0 else clampi(slot - mission_slot, 0, GameSettings.TOWER_MISSION_LIMIT)
	mission_slot = slot
	for i in due * GameSettings.TOWER_MISSION_BATCH:
		var choices := GameSettings.TOWER_MISSIONS.keys().filter(_mission_open)
		if missions.size() < GameSettings.TOWER_MISSION_LIMIT and not choices.is_empty():
			missions.append(_new_mission(choices))
	save()


## Whether this kind can arrive: you can do it, and don't already have one.
func _mission_open(id: String) -> bool:
	var info: Dictionary = GameSettings.TOWER_MISSIONS[id]
	if _holds(id) or info["goals"].is_empty() or tiers_open() < info.get("needs_tier", 1):
		return false
	if info.has("needs_card") and copies[info["needs_card"]] == 0 or info.has("needs_weapon") and not ultimates.has(info["needs_weapon"]) \
			or info.has("needs_unlock") and not unlocks.has(info["needs_unlock"]):
		return false
	match info.get("needs_left", ""):
		"cards":
			return _top_cards() < copies.size()
		"workshop":
			return workshop.keys().any(func(upgrade: String) -> bool: return workshop[upgrade] < GameSettings.TOWER_UPGRADES[upgrade]["max"])
	return true


func _new_mission(choices: Array) -> Dictionary:
	var id: String = choices[_rng.randi_range(0, choices.size() - 1)]
	var goals: Array = GameSettings.TOWER_MISSIONS[id]["goals"]
	return {"id": id, "target": goals[_rng.randi_range(0, goals.size() - 1)], "have": 0}


## Adds what just happened to the missions it counts for: {"dart": 3, ...}.
func count_missions(happened: Dictionary) -> void:
	events.count(happened)
	for mission in missions:
		var info: Dictionary = GameSettings.TOWER_MISSIONS[mission["id"]]
		if not happened.has(info["count"]) or mission_done(mission):
			continue
		mission["have"] = mini(mission["have"] + int(happened[info["count"]]), mission["target"])
		if mission_done(mission):
			missions_finished.append(GameSettings.tower_mission_text(mission["id"], mission["target"]))


## Pays for a finished mission, and opens a box if it's the 5th, 10th and so
## on this week. Returns the money, and "boxes" opened.
func claim_mission(id: String) -> Dictionary:
	var won := {"coins": 0, "gems": 0, "stones": 0, "medals": 0, "boxes": 0, "keys": 0, "shards": 0, "kind": ""}
	for mission in missions:
		if mission["id"] != id or not mission_done(mission):
			continue
		missions.erase(mission)
		won["coins"] = mission_coins()
		won["gems"] = GameSettings.TOWER_MISSION_GEMS
		if modules.opened:
			won["shards"] = GameSettings.TOWER_REROLL_DROPS[tiers_open() - 1] + int(labs["mission_shards"])
			won["kind"] = modules.find_shards(won["shards"], int(vault_choice.get("shard_kind", 0)))
		won["keys"] = GameSettings.TOWER_MISSION_KEYS if vault_open() else 0
		week_done += 1
		for box: Dictionary in GameSettings.TOWER_BOXES:
			if box["missions"] == week_done:
				won["coins"] += box["coins"] * mission_coins()
				won["gems"] += box["gems"]
				won["stones"] += box["stones"]
				won["medals"] += box["medals"]
				won["boxes"] += 1
				won["keys"] += GameSettings.TOWER_BOX_KEYS if vault_open() else 0
		coins += won["coins"]
		gems += won["gems"]
		stones += won["stones"]
		medals += won["medals"]
		box_keys += won["keys"]
		save()
		break
	return won


## Gems to swap a mission: none with Swap missions from the Vault.
func swap_cost() -> int:
	return 0 if vault.has("swap_missions") else GameSettings.TOWER_SWAP_COST


## Whether missions can be swapped: with research, or Swap missions from the Vault.
func can_swap() -> bool:
	return vault.has("swap_missions") or labs["mission_swap"] > 0


## Swaps an unfinished mission for one you don't have. False if it can't.
func swap_mission(id: String) -> bool:
	var choices := GameSettings.TOWER_MISSIONS.keys().filter(_mission_open)
	if not can_swap() or gems < swap_cost() or choices.is_empty():
		return false
	for mission in missions:
		if mission["id"] == id and not mission_done(mission):
			mission.merge(_new_mission(choices), true)
			gems -= swap_cost()
			save()
			return true
	return false


func mission_coins() -> int:
	return GameSettings.TOWER_MISSION_COINS[tiers_open() - 1]


# --- The Store ---

## Seconds since 1970 on the player's own clock, which every reset goes by.
func _local_time() -> float:
	return clock.call() + zone.call()


## Which day it is there, counting from 1970.
func _today() -> int:
	return floori(_local_time() / 86400.0)


func gems_ready() -> bool:
	return gem_day != _today()


func next_gems_in() -> float:
	return 86400.0 - fposmod(_local_time(), 86400.0)


func claim_gems() -> bool:
	if not gems_ready():
		return false
	gems += GameSettings.TOWER_DAILY_GEMS
	gem_day = _today()
	count_missions({"daily_gems": 1})
	save()
	return true


# --- Gems during a run ---

## Counts time played towards the next gem gift. Real seconds, at any game speed.
func play_time(seconds: float) -> void:
	if gift["day"] != _today():
		gift["day"] = _today()
		gift["today"] = 0
	if gift["ready"] > int(vault.get("gem_stack", 0)) or gift["today"] >= GameSettings.TOWER_GIFT_LIMIT:
		return
	gift["time"] += seconds
	if gift["time"] >= GameSettings.TOWER_GIFT_TIME:
		gift["time"] = 0.0
		gift["ready"] += 1
		gift["today"] += 1


func claim_gift() -> bool:
	if gift["ready"] == 0:
		return false
	gift["ready"] -= 1
	gems += GameSettings.TOWER_GIFT_GEMS
	save()
	return true


## Whether a floating gem is due: `pressed` so far this run, the last at `last_wave`.
func block_due(wave: int, pressed: int, last_wave: int) -> bool:
	if pressed >= GameSettings.TOWER_BLOCK_LIMIT:
		return false
	var waited: float = clock.call() - block_time
	if pressed == 0:
		return wave >= GameSettings.TOWER_BLOCK_FIRST[0] and waited >= GameSettings.TOWER_BLOCK_FIRST[1]
	return wave - last_wave >= GameSettings.TOWER_BLOCK_NEXT[0] and waited >= GameSettings.TOWER_BLOCK_NEXT[1]


func press_block() -> void:
	block_time = clock.call()
	gems += GameSettings.TOWER_BLOCK_GEMS


# --- Events and their shop ---

## Which week it is, for relics on offer. Weeks start on Mondays.
func week_number() -> int:
	return floori((_local_time() - 345600.0) / 604800.0)


func _event_length() -> float:
	return 604800.0 * GameSettings.TOWER_EVENT_WEEKS


## Seconds until the next event, when prices start again too.
func event_ends_in() -> float:
	return _event_length() - event_time()


## Seconds since this event began.
func event_time() -> float:
	return fposmod(_local_time() - 345600.0, _event_length())


## Which two weeks it is.
func event_number() -> int:
	return floori((_local_time() - 345600.0) / _event_length())


func trades_made(id: String) -> int:
	return trades.get(id, 0) if trade_turn == event_number() else 0


func trade_price(id: String) -> int:
	return GameSettings.TOWER_TRADE_PRICES[mini(trades_made(id), GameSettings.TOWER_TRADE_PRICES.size() - 1)]


## Swaps medals for gems, stones or shards of one kind. False if it can't.
func trade(id: String, kind := "") -> bool:
	var price := trade_price(id)
	if medals < price or id == "shards" and not (modules.opened and modules.shards.has(kind)):
		return false
	var turn := event_number()
	if turn != trade_turn:
		trade_turn = turn
		trades.clear()
	medals -= price
	trades[id] = trades.get(id, 0) + 1
	var amount: int = GameSettings.TOWER_TRADES[id]["amount"]
	match id:
		"gems":
			gems += amount
		"stones":
			stones += amount
		"shards":
			modules.shards[kind] += amount
	save()
	return true


## The first visit to the Workshop pays a few coins. Returns whether it did.
func claim_welcome() -> bool:
	if welcomed:
		return false
	welcomed = true
	coins += GameSettings.TOWER_WELCOME_COINS
	save()
	return true


func claim_pack(id: String) -> bool:
	var pack: Dictionary = GameSettings.TOWER_STORE[id]
	if packs[id] >= pack["limit"]:
		return false
	packs[id] += 1
	gems += pack.get("gems", 0)
	stones += pack.get("stones", 0)
	modules.tickets += pack.get("tickets", 0)
	save()
	return true


# --- Workshop ---

## The upgrades a group opens.
func group_ids(group: String) -> Array:
	return GameSettings.TOWER_UPGRADES.keys().filter(func(id: String) -> bool: return GameSettings.TOWER_UPGRADES[id].get("unlock", "") == group)


func is_open(id: String) -> bool:
	var group: String = GameSettings.TOWER_UPGRADES[id].get("unlock", "")
	return group == "" or unlocks.has(group)


## The next group of upgrades a tab can open, or "" when they're all open.
func next_unlock(tab: String) -> String:
	for group: String in GameSettings.TOWER_UNLOCKS:
		if GameSettings.TOWER_UNLOCKS[group]["tab"] == tab and not unlocks.has(group):
			return group
	return ""


func buy_unlock(tab: String) -> bool:
	var group := next_unlock(tab)
	if group == "" or not _spend(GameSettings.TOWER_UNLOCKS[group]["coins"]):
		return false
	unlocks.append(group)
	save()
	return true


## Coins for the next level, less any Workshop discount from the Lab.
func upgrade_cost(id: String) -> int:
	var discount: String = GameSettings.TOWER_UPGRADES[id]["tab"] + "_discount"
	return maxi(1, roundi(GameSettings.tower_coin_cost(id, workshop[id]) * (1.0 - GameSettings.TOWER_LABS[discount]["step"] * labs[discount])))


func buy_upgrade(id: String) -> bool:
	if not is_open(id) or workshop[id] >= GameSettings.TOWER_UPGRADES[id]["max"] or not _spend(upgrade_cost(id)):
		return false
	workshop[id] += 1
	count_missions({"workshop": 1})
	save()
	return true


# --- Enhancements ---

func enhance_open() -> bool:
	return labs["enhance"] > 0


## Coins still to spend on its tab before this one opens, or 0.
func enhance_wait(id: String) -> float:
	return maxf(0.0, GameSettings.TOWER_ENHANCE[id]["opens"] - enhance_spent[GameSettings.TOWER_ENHANCE[id]["tab"]])


## Coins for the next level, or -1 at the top.
func enhance_cost(id: String) -> int:
	var level: int = enhance.get(id, 0)
	if level >= GameSettings.TOWER_ENHANCE[id]["max"]:
		return -1
	return roundi(GameSettings.tower_enhance_cost(id, level) * (1.0 - GameSettings.TOWER_VAULT["enhance_discount"]["step"] * vault.get("enhance_discount", 0)))


func buy_enhance(id: String) -> bool:
	if not enhance_open() or enhance_wait(id) > 0.0 or enhance_cost(id) < 0 or not _spend(enhance_cost(id)):
		return false
	_enhance(id)
	count_missions({"workshop": 1})
	save()
	return true


func _enhance(id: String) -> void:
	enhance_spent[GameSettings.TOWER_ENHANCE[id]["tab"]] += float(GameSettings.tower_enhance_cost(id, enhance.get(id, 0)))
	enhance[id] = enhance.get(id, 0) + 1


# --- Ultimate weapons ---

func _new_weapon(id: String) -> Dictionary:
	var levels := {}
	for part: String in GameSettings.TOWER_ULTIMATES[id]["parts"]:
		levels[part] = 0
	return levels


## Stones for the next weapon, or -1 when you have them all.
func weapon_cost() -> int:
	return GameSettings.TOWER_WEAPON_PRICES[ultimates.size()] if ultimates.size() < GameSettings.TOWER_ULTIMATES.size() else -1


## The weapons you can pick from. They stay the same until you buy one.
func offer_weapons() -> Array[String]:
	if weapon_choices.is_empty():
		var left := GameSettings.TOWER_ULTIMATES.keys().filter(func(id: String) -> bool: return not ultimates.has(id))
		while weapon_choices.size() < GameSettings.TOWER_WEAPON_CHOICES and not left.is_empty():
			weapon_choices.append(left.pop_at(_rng.randi_range(0, left.size() - 1)))
		save()
	return weapon_choices


func buy_weapon(id: String) -> bool:
	if not offer_weapons().has(id) or stones < weapon_cost():
		return false
	stones -= weapon_cost()
	ultimates[id] = _new_weapon(id)
	weapon_choices.clear()
	save()
	return true


## Every weapon's "plus" opens once you own them all.
func plus_open() -> bool:
	return ultimates.size() == GameSettings.TOWER_ULTIMATES.size()


func part_level(id: String, part: String) -> int:
	return pluses.get(id, 0) if part == "plus" else ultimates[id][part]


func buy_part(id: String, part: String) -> bool:
	if not ultimates.has(id) or part == "plus" and not plus_open() or part_level(id, part) >= GameSettings.tower_ultimate_max(id, part):
		return false
	var price := GameSettings.tower_ultimate_cost(id, part, part_level(id, part))
	if stones < price:
		return false
	stones -= price
	if part == "plus":
		pluses[id] = part_level(id, part) + 1
	else:
		ultimates[id][part] += 1
	save()
	return true


# --- Lab ---

## The Lab opens at a milestone. Anyone who used it before that rule keeps it.
func lab_open() -> bool:
	return best(1) >= GameSettings.TOWER_LAB_WAVE or lab_slots > 1 or not research.is_empty() \
		or labs.values().any(func(level: int) -> bool: return level > 0)


func _lab_busy(lab: int) -> bool:
	return not job_in(lab).is_empty()


func _free_lab() -> int:
	for lab in lab_slots:
		if not _lab_busy(lab):
			return lab
	return -1


## The research running in a lab, or {}.
func job_in(lab: int) -> Dictionary:
	for job in research:
		if job["lab"] == lab:
			return job
	return {}


## Some research opens at a milestone. Levels from before that rule count.
func research_open(id: String) -> bool:
	if labs.get(GameSettings.TOWER_LABS[id].get("needs_lab", ""), 1) == 0 and labs[id] == 0:
		return false
	if GameSettings.TOWER_LABS[id].has("needs_plus") and not plus_open() or GameSettings.TOWER_LABS[id].has("needs_mastery") and not masteries.has(GameSettings.TOWER_LABS[id]["needs_mastery"]):
		return false
	if GameSettings.TOWER_LABS[id]["group"] == "modules" and not modules.opened:
		return false
	return lab_open() and (best(GameSettings.TOWER_LABS[id].get("needs_tier", 1)) >= GameSettings.TOWER_LABS[id].get("needs_wave", 0) or labs[id] > 0)


## The level of research a run uses: the one it has reached, or a lower one
## that the player has set.
func used_level(id: String) -> int:
	return mini(labs[id], lab_choice.get(id, labs[id]))


## Sets the level to use. The one it has reached means "always the highest".
func choose_level(id: String, level: int) -> void:
	if level >= labs[id]:
		lab_choice.erase(id)
	else:
		lab_choice[id] = maxi(0, level)


func research_cost(id: String) -> int:
	return GameSettings.tower_lab_cost(id, labs[id], labs["lab_discount"])


## Finishes research now, for gems.
func rush(id: String) -> bool:
	var price := GameSettings.tower_rush_cost(time_left(id))
	if not is_researching(id) or gems < price:
		return false
	gems -= price
	for job in research:
		if job["id"] == id:
			job["finish"] = clock.call()
	save()
	return true


func is_researching(id: String) -> bool:
	return research.any(func(job: Dictionary) -> bool: return job["id"] == id)


func research_time(id: String) -> float:
	return GameSettings.tower_lab_time(id, labs[id], labs["lab_speed"]) / (1.0 + relics.bonus("lab_speed"))


func time_left(id: String) -> float:
	for job in research:
		if job["id"] == id:
			return maxf(0.0, job["finish"] - clock.call())
	return 0.0


func can_research(id: String) -> bool:
	return research_open(id) and research.size() < lab_slots and not is_researching(id) and labs[id] < GameSettings.TOWER_LABS[id]["max"] \
		and coins >= research_cost(id)


## Auto in a lab: whether it goes straight on to the next level of what it's
## doing. Pressing it while the lab waits for coins stops that.
func switch_lab_auto(lab: int) -> void:
	if lab_auto.has(lab):
		lab_auto.erase(lab)
	elif not job_in(lab).is_empty():
		lab_auto[lab] = job_in(lab)["id"]
	save()


## Starts the next level in every lab on Auto that's free and can. `from` is
## when, for one that ended while the game was closed.
func _carry_on(from: float) -> bool:
	var started := false
	for lab: int in lab_auto.keys():
		var id: String = lab_auto[lab]
		if not job_in(lab).is_empty():
			if job_in(lab)["id"] != id: # it was given something else
				lab_auto.erase(lab)
		elif labs[id] >= GameSettings.TOWER_LABS[id]["max"] or is_researching(id):
			lab_auto.erase(lab)
		elif start_research(id, lab, from):
			started = true
	return started


func start_research(id: String, lab := -1, from := -1.0) -> bool:
	if not can_research(id):
		return false
	_spend(research_cost(id))
	var time := research_time(id)
	if lab < 0 or lab >= lab_slots or not job_in(lab).is_empty():
		lab = _free_lab()
	if from < 0.0:
		from = clock.call()
	research.append({"id": id, "lab": lab, "time": time, "finish": from + _real_time(lab, time, from)})
	count_missions({"research": 1})
	save()
	return true


## Finishes any research whose time is up, and returns its ids. Labs on Auto
## go on with the next level from that moment, so they work with the game closed.
func finish_research() -> Array[String]:
	var done: Array[String] = []
	while true:
		var first := {}
		for job in research:
			if job["finish"] <= clock.call() and (first.is_empty() or job["finish"] < first["finish"]):
				first = job
		if first.is_empty():
			break
		var id: String = first["id"]
		labs[id] = mini(labs[id] + 1, GameSettings.TOWER_LABS[id]["max"])
		count_missions({"research_time": roundi(first["time"])})
		if not done.has(id):
			done.append(id)
		research.erase(first)
		_carry_on(first["finish"])
	if not done.is_empty():
		save()
	_carry_on(clock.call()) # ones that were waiting for coins
	return done


# --- Lab boosts, for cells ---

## Seconds left of a lab's boost.
func boost_left(lab: int) -> float:
	return maxf(0.0, boosts[lab]["until"] - clock.call())


## How many times as fast a lab works now.
func boost_times(lab: int) -> float:
	return boosts[lab]["times"] if boost_left(lab) > 0.0 else 1.0


## Seconds that a lab needs for this much research, with what's left of its
## boost at the clock time `from`.
func _real_time(lab: int, work: float, from: float = clock.call()) -> float:
	var left := maxf(0.0, boosts[lab]["until"] - from)
	var times: float = boosts[lab]["times"] if left > 0.0 else 1.0
	return work / times if work <= left * times else left + work - left * times


## Seconds of research left in a lab, as it would take without a boost.
func work_left(lab: int) -> float:
	var job := job_in(lab)
	if job.is_empty():
		return 0.0
	var seconds := time_left(job["id"])
	var boosted := minf(seconds, boost_left(lab))
	return boosted * boost_times(lab) + seconds - boosted


## Why a boost can't be bought, or "". The same speed again adds more time; a
## different one has to wait, so that nothing you paid for is lost.
func boost_problem(lab: int, which: int, hours: int) -> String:
	var price: int = GameSettings.TOWER_BOOSTS[which][1] * hours
	if boost_left(lab) > 0.0:
		if not is_equal_approx(boost_times(lab), GameSettings.TOWER_BOOSTS[which][0]):
			return "This lab already has a boost. You can add time to it, or change its speed when it ends."
		if boost_left(lab) + hours * 3600.0 > GameSettings.TOWER_BOOST_MOST * 3600.0:
			return "A boost can add up to %d days." % (GameSettings.TOWER_BOOST_MOST / 24)
	if cells < price:
		return "You need %s more cells." % GameSettings.tower_number(price - cells)
	return ""


func buy_boost(lab: int, which: int, hours: int) -> bool:
	if lab < 0 or lab >= lab_slots or not lab_open() or boost_problem(lab, which, hours) != "":
		return false
	cells -= GameSettings.TOWER_BOOSTS[which][1] * hours
	var work := work_left(lab)
	boosts[lab] = {"times": GameSettings.TOWER_BOOSTS[which][0], "until": clock.call() + boost_left(lab) + hours * 3600.0}
	for job in research:
		if job["lab"] == lab and job["finish"] > clock.call():
			job["finish"] = clock.call() + _real_time(lab, work)
	save()
	return true


## Gems for the next lab, or -1 when you have them all.
func lab_slot_cost() -> int:
	return GameSettings.TOWER_LAB_SLOTS[lab_slots] if lab_slots < GameSettings.TOWER_LAB_SLOTS.size() else -1


func buy_lab_slot() -> bool:
	if not lab_open() or lab_slot_cost() < 0 or gems < lab_slot_cost():
		return false
	gems -= lab_slot_cost()
	lab_slots += 1
	save()
	return true


# --- Cards ---

func card_level(id: String) -> int:
	return GameSettings.tower_card_level(copies[id])


## The equipped cards and their levels, as TowerRules wants them.
func equipped_levels() -> Dictionary:
	var levels := {}
	for id in equipped:
		levels[id] = card_level(id)
	return levels


## The Cards screen opens after two runs. Anyone who used it before that rule keeps it.
func cards_open() -> bool:
	return history.size() >= GameSettings.TOWER_CARD_RUNS or best(1) > GameSettings.TOWER_LAB_WAVE or card_slots > 1 or copies.values().max() > 0


## Gems for the first two cards, on the first visit. Returns whether it paid.
func claim_card_gift() -> bool:
	if card_gift or not cards_open():
		return false
	card_gift = true
	var new_here: bool = copies.values().max() == 0
	if new_here:
		gems += GameSettings.TOWER_CARD_GIFT
	save()
	return new_here


## Buys this many random cards with gems. Returns what add_card() says of each,
## or an empty list if there aren't enough gems.
func buy_cards(count: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if gems < count * GameSettings.TOWER_CARD_GEMS:
		return found
	for i in count:
		if card_chances().is_empty():
			break # every card is at its top level
		gems -= GameSettings.TOWER_CARD_GEMS
		found.append(find_card())
	count_missions({"card": found.size()})
	save()
	return found


## The chance of each card in the next draw, in percent. Cards at their top
## level, or not open yet, are left out. When that empties a rarity, its share
## goes to the next one up (or down, if there is none).
func card_chances() -> Dictionary:
	var pools := {}
	for id: String in GameSettings.TOWER_CARDS:
		var info: Dictionary = GameSettings.TOWER_CARDS[id]
		var needed: Array = info.get("needs_milestone", [1, 0])
		if copies[id] < GameSettings.TOWER_CARD_COPIES.back() and (claimed[needed[0] - 1] >= needed[1] or copies[id] > 0):
			pools.get_or_add(info["rarity"], []).append(id)
	var chances := {}
	var spare := 0.0
	var last := ""
	for rarity: String in GameSettings.TOWER_CARD_RARITIES:
		var share: float = GameSettings.TOWER_CARD_RARITIES[rarity]["weight"] + spare
		spare = 0.0 if pools.has(rarity) else share
		if pools.has(rarity):
			last = rarity
			for id: String in pools[rarity]:
				chances[id] = share / pools[rarity].size()
	if last != "":
		for id: String in pools[last]:
			chances[id] += spare / pools[last].size()
	return chances


## A random card. Returns its id and the level it's now at.
func find_card() -> Dictionary:
	if copies.values().max() == 0:
		return add_card(GameSettings.TOWER_FIRST_CARDS[_rng.randi_range(0, 1)])
	var chances := card_chances()
	var roll := _rng.randf() * 100.0
	for id: String in chances:
		roll -= chances[id]
		if roll < 0.0:
			return add_card(id)
	return add_card(chances.keys().back())


func add_card(id: String) -> Dictionary:
	var before := card_level(id)
	copies[id] = mini(copies[id] + 1, GameSettings.TOWER_CARD_COPIES.back())
	save()
	return {"id": id, "level": card_level(id), "new_level": card_level(id) > before}


## Why cards can't be changed at all just now, or "".
func cards_stuck() -> String:
	for enemy: Dictionary in saved_run.get("enemies", []):
		if GameSettings.TOWER_ENEMIES[enemy["kind"]]["group"] in ["boss", "fleet"]:
			return "Cards can't change while an Overlord or a fleet is on the field."
	return ""


## Padlocked cards stay as they are until a run ends.
func is_locked(id: String) -> bool:
	return not saved_run.is_empty() and GameSettings.TOWER_CARDS[id].has("locked")


func _locked_in(ids: Array) -> Array:
	var locked := ids.filter(is_locked)
	locked.sort()
	return locked


## Switches to another set of equipped cards, once Presets is researched.
## In a run it has to have the same padlocked cards.
func use_preset(number: int) -> bool:
	if number == preset:
		return true
	var wanted: Array = presets[number].slice(0, card_room())
	if cards_stuck() != "" or _locked_in(wanted) != _locked_in(equipped):
		return false
	presets[preset] = equipped.duplicate()
	preset = number
	equipped.assign(wanted)
	_change_run_cards()
	save()
	return true


func rename_preset(number: int, new_name: String) -> void:
	new_name = new_name.strip_edges().left(GameSettings.TOWER_PRESET_NAME)
	if new_name != "":
		preset_names[number] = new_name


## A run in progress uses the new cards when it carries on.
func _change_run_cards() -> void:
	if saved_run.is_empty():
		return
	var before: Dictionary = saved_run["cards"]
	saved_run["cards"] = {}
	for id in equipped:
		saved_run["cards"][id] = before[id] if before.has(id) else card_level(id)


# --- Perks ---

## How many perks fit in one of the perk_plan lists.
func plan_size(list: String) -> int:
	return labs[PLAN_LABS[list]]


## Puts a perk in a list, or takes it out. Returns why it can't, or "".
func plan_perk(list: String, id: String) -> String:
	var chosen: Array = perk_plan[list]
	var info: Dictionary = GameSettings.TOWER_PERKS[id]
	if not saved_run.is_empty():
		return "Perk choices can't change until your run ends."
	if list == "first" and info["kind"] != "standard":
		return "Only standard perks can come first."
	if list == "first" and chosen.size() < plan_size(list) and chosen.count(id) < info["most"]:
		chosen.append(id) # the same one can come more than once
	elif chosen.has(id):
		chosen.erase(id)
	elif chosen.size() >= plan_size(list):
		return "No room for more. %s research makes room." % GameSettings.TOWER_LABS[PLAN_LABS[list]]["name"]
	elif list == "banned" and info.has("weapon") and not ultimates.has(info["weapon"]):
		return "You can only ban perks for weapons you own."
	else:
		chosen.append(id)
	save()
	return ""


func clear_plan(list: String) -> void:
	if saved_run.is_empty():
		perk_plan[list].clear()
		save()


func add_history(run: Dictionary) -> void:
	history.push_front(run)
	history.resize(mini(history.size(), GameSettings.TOWER_HISTORY_LENGTH))


# --- Card mastery ---

func mastery_open() -> bool:
	return claimed[GameSettings.TOWER_MASTERY_MILESTONE[0] - 1] >= GameSettings.TOWER_MASTERY_MILESTONE[1] and _top_cards() >= GameSettings.TOWER_MASTERY_CARDS


func _top_cards() -> int:
	return copies.keys().filter(func(id: String) -> bool: return card_level(id) == GameSettings.TOWER_CARD_COPIES.size()).size()


## Why this card can't be mastered now, or "".
func mastery_problem(id: String) -> String:
	if not mastery_open():
		return "Mastery opens once you've claimed tier %d's wave %d milestone and have %d cards at the top level (%d so far)." % (GameSettings.TOWER_MASTERY_MILESTONE + [GameSettings.TOWER_MASTERY_CARDS, _top_cards()])
	if not saved_run.is_empty():
		return "Finish your run first."
	if stones < GameSettings.TOWER_MASTERY[id]:
		return "You need %d more stones." % (GameSettings.TOWER_MASTERY[id] - stones)
	return ""


func master(id: String) -> bool:
	if masteries.has(id) or card_level(id) < GameSettings.TOWER_CARD_COPIES.size() or mastery_problem(id) != "":
		return false
	stones -= GameSettings.TOWER_MASTERY[id]
	masteries.append(id)
	save()
	return true


## How many upgrades Hands off can keep out of the free ones.
func room_kept_out() -> int:
	return int(GameSettings.tower_lab_amount("m_free_upgrades", labs["m_free_upgrades"])) if masteries.has("free_upgrades") else 0


## Keeps an upgrade out of the free ones, or lets it back in. False if there's no room.
func keep_out(id: String) -> bool:
	if kept_out.has(id):
		kept_out.erase(id)
	elif kept_out.size() < room_kept_out():
		kept_out.append(id)
	else:
		return false
	save()
	return true


## Equips a card, or takes it off if it's on. False if it can't (not found, or no room).
func toggle_card(id: String) -> bool:
	if is_locked(id) or cards_stuck() != "":
		return false
	if equipped.has(id):
		equipped.erase(id)
	elif copies[id] > 0 and equipped.size() < card_room():
		equipped.append(id)
	else:
		return false
	_change_run_cards()
	save()
	return true


## Gems for the next slot, or -1 when you have them all.
func card_slot_cost() -> int:
	return GameSettings.TOWER_CARD_SLOTS[card_slots] if card_slots < GameSettings.TOWER_CARD_SLOTS.size() else -1


func buy_card_slot() -> bool:
	if card_slot_cost() < 0 or gems < card_slot_cost():
		return false
	gems -= card_slot_cost()
	card_slots += 1
	save()
	return true

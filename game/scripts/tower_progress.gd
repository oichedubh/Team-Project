class_name TowerProgress
extends RefCounted
## What the player keeps between runs of The Tower: coins, the best wave
## on each tier, milestones claimed, Workshop levels, Lab research, cards, and a saved run in progress.
## `store` is the Prefs autoload, which writes settings.cfg; the tests and the
## practice player can leave it out and nothing is saved.

var coins := 0
var gems := 0 # for cards and card slots
var stones := 0 # for ultimate weapons
var unlocks: Array[String] = [] # groups of TOWER_UNLOCKS opened
var ultimates := {} # weapon id -> {part id: level}, for the ones owned
var tier := 1 # picked on the main menu, for the next run
var bests: Array[int] = [] # best wave on each tier
var claimed: Array[int] = [] # the last milestone wave claimed on each tier
var workshop := {} # upgrade id -> level
var labs := {} # research id -> level
var research: Array[Dictionary] = [] # running now: id, lab (which slot, from 0), finish (clock time), time (seconds it takes)
var lab_slots := 1
var copies := {} # card id -> how many found
var equipped: Array[String] = []
var card_slots := 1
var presets: Array = [[], [], []] # sets of equipped cards
var preset := 0
var history: Array = [] # the last runs, newest first: tier, wave, coins, kills, time
var saved_run := {} # from TowerRules.save_run(), plus "banked"; empty when there isn't one

## Gives the time now in seconds. The tests swap in their own clock.
var clock := func() -> float: return Time.get_unix_time_from_system()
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
		GameSettings.TOWER_UNLOCKS_KEY: unlocks,
		GameSettings.TOWER_ULTIMATES_KEY: ultimates,
		GameSettings.TOWER_BEST_KEY: bests[0],
		GameSettings.TOWER_TIERS_KEY: {"tier": tier, "bests": bests},
		GameSettings.TOWER_MILESTONES_KEY: claimed,
		GameSettings.TOWER_WORKSHOP_KEY: workshop,
		GameSettings.TOWER_LAB_KEY: {"levels": labs, "research": research, "slots": lab_slots, "version": 2},
		GameSettings.TOWER_CARDS_KEY: {"copies": copies, "equipped": equipped, "slots": card_slots, "stars": true, "presets": presets, "preset": preset},
		GameSettings.TOWER_HISTORY_KEY: history,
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
	_load_levels(workshop, TowerRules.carry_over(_dictionary(GameSettings.TOWER_WORKSHOP_KEY)), func(id: String) -> int: return GameSettings.TOWER_UPGRADES[id]["max"])

	gems = maxi(0, int(store.get_value(GameSettings.TOWER_GEMS_KEY, 0)))
	stones = maxi(0, int(store.get_value(GameSettings.TOWER_STONES_KEY, 0)))
	var opened: Variant = store.get_value(GameSettings.TOWER_UNLOCKS_KEY, [])
	for group: String in GameSettings.TOWER_UNLOCKS:
		if opened is Array and opened.has(group) or group_ids(group).any(func(id: String) -> bool: return workshop[id] > 0):
			unlocks.append(group)
	var weapons := _dictionary(GameSettings.TOWER_ULTIMATES_KEY)
	for id: String in GameSettings.TOWER_ULTIMATES:
		if weapons.get(id) is Dictionary:
			ultimates[id] = _new_weapon(id)
			_load_levels(ultimates[id], weapons[id], func(part: String) -> int: return GameSettings.TOWER_ULTIMATES[id]["parts"][part]["max"])

	var lab := _dictionary(GameSettings.TOWER_LAB_KEY)
	var levels: Dictionary = lab.get("levels", {}).duplicate()
	if not lab.has("version"):
		# From before the Lab was rebuilt. Levels of these two are smaller now,
		# so there are more of them.
		levels["start_cash"] = int(levels.get("start_cash", 0)) * 4
		levels["lab_speed"] = ceili(int(levels.get("lab_speed", 0)) * 2.5)
	_load_levels(labs, levels, func(id: String) -> int: return GameSettings.TOWER_LABS[id]["max"])
	lab_slots = clampi(int(lab.get("slots", 1)), 1, GameSettings.TOWER_LAB_SLOTS.size())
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
	card_slots = clampi(int(cards.get("slots", 1)), 1, GameSettings.TOWER_CARD_SLOTS.size())
	for id in cards.get("equipped", []):
		if copies.get(id, 0) > 0 and equipped.size() < card_slots and not equipped.has(id):
			equipped.append(id)

	var sets: Variant = cards.get("presets")
	if sets is Array:
		for i in mini(sets.size(), presets.size()):
			if sets[i] is Array:
				presets[i] = sets[i].filter(func(id: Variant) -> bool: return copies.get(id, 0) > 0)
	preset = clampi(int(cards.get("preset", 0)), 0, presets.size() - 1)
	var runs: Variant = store.get_value(GameSettings.TOWER_HISTORY_KEY, [])
	if runs is Array:
		history = runs.filter(func(run: Variant) -> bool: return run is Dictionary and run.has_all(["tier", "wave", "coins", "kills", "time"]))

	saved_run = _dictionary(GameSettings.TOWER_RUN_KEY)
	if not TowerRules.is_good_save(saved_run):
		saved_run = {}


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
	return true


## How many tiers can be played: one more for each that reached TOWER_TIER_WAVE.
func tiers_open() -> int:
	var open := 1
	while open < bests.size() and best(open) >= GameSettings.TOWER_TIER_WAVE:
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


## Pays out every milestone that's ready, both columns. Returns what it paid.
func claim_milestones() -> Dictionary:
	var paid := 0
	var paid_stones := 0
	var paid_gems := 0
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
	save()
	return {"coins": paid, "gems": paid_gems, "stones": paid_stones}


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


func buy_upgrade(id: String) -> bool:
	if not is_open(id) or workshop[id] >= GameSettings.TOWER_UPGRADES[id]["max"] or not _spend(GameSettings.tower_coin_cost(id, workshop[id])):
		return false
	workshop[id] += 1
	save()
	return true


# --- Ultimate weapons ---

func _new_weapon(id: String) -> Dictionary:
	var levels := {}
	for part: String in GameSettings.TOWER_ULTIMATES[id]["parts"]:
		levels[part] = 0
	return levels


func buy_weapon(id: String) -> bool:
	if ultimates.has(id) or stones < GameSettings.TOWER_ULTIMATES[id]["stones"]:
		return false
	stones -= GameSettings.TOWER_ULTIMATES[id]["stones"]
	ultimates[id] = _new_weapon(id)
	save()
	return true


func buy_part(id: String, part: String) -> bool:
	if not ultimates.has(id) or ultimates[id][part] >= GameSettings.TOWER_ULTIMATES[id]["parts"][part]["max"]:
		return false
	var price := GameSettings.tower_ultimate_cost(id, part, ultimates[id][part])
	if stones < price:
		return false
	stones -= price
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
	return lab_open() and (best(1) >= GameSettings.TOWER_LABS[id].get("needs_wave", 0) or labs[id] > 0)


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
			job["finish"] = 0.0
	save()
	return true


func is_researching(id: String) -> bool:
	return research.any(func(job: Dictionary) -> bool: return job["id"] == id)


func research_time(id: String) -> float:
	return GameSettings.tower_lab_time(id, labs[id], labs["lab_speed"])


func time_left(id: String) -> float:
	for job in research:
		if job["id"] == id:
			return maxf(0.0, job["finish"] - clock.call())
	return 0.0


func can_research(id: String) -> bool:
	return research_open(id) and research.size() < lab_slots and not is_researching(id) and labs[id] < GameSettings.TOWER_LABS[id]["max"] \
		and coins >= research_cost(id)


func start_research(id: String) -> bool:
	if not can_research(id):
		return false
	_spend(research_cost(id))
	var time := research_time(id)
	research.append({"id": id, "lab": _free_lab(), "time": time, "finish": clock.call() + time})
	save()
	return true


## Finishes any research whose time is up, and returns its ids.
func finish_research() -> Array[String]:
	var done: Array[String] = []
	for i in range(research.size() - 1, -1, -1):
		if research[i]["finish"] <= clock.call():
			var id: String = research[i]["id"]
			labs[id] = mini(labs[id] + 1, GameSettings.TOWER_LABS[id]["max"])
			done.append(id)
			research.remove_at(i)
	if not done.is_empty():
		save()
	return done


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
	save()
	return found


## The chance of each card in the next draw, in percent. Cards at their top
## level, or not open yet, are left out. When that empties a rarity, its share
## goes to the next one up (or down, if there is none).
func card_chances() -> Dictionary:
	var pools := {}
	for id: String in GameSettings.TOWER_CARDS:
		var info: Dictionary = GameSettings.TOWER_CARDS[id]
		if copies[id] < GameSettings.TOWER_CARD_COPIES.back() and bests.max() >= info.get("needs_wave", 0) \
				and (not info.has("needs_unlock") or unlocks.has(info["needs_unlock"])):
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


## Switches to another set of equipped cards, once Card presets is researched.
func use_preset(number: int) -> void:
	presets[preset] = equipped.duplicate()
	preset = number
	equipped.assign(presets[number].slice(0, card_slots))
	save()


func add_history(run: Dictionary) -> void:
	history.push_front(run)
	history.resize(mini(history.size(), GameSettings.TOWER_HISTORY_LENGTH))


## Equips a card, or takes it off if it's on. False if it can't (not found, or no room).
func toggle_card(id: String) -> bool:
	if equipped.has(id):
		equipped.erase(id)
	elif copies[id] > 0 and equipped.size() < card_slots:
		equipped.append(id)
	else:
		return false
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

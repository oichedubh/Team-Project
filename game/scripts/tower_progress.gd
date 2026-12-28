class_name TowerProgress
extends RefCounted
## What the player keeps between runs of The Tower: coins, the best wave,
## Workshop levels, Lab research, cards, and a saved run in progress.
## `store` is the Prefs autoload, which writes settings.cfg; the tests and the
## practice player can leave it out and nothing is saved.

var coins := 0
var best := 0
var workshop := {} # upgrade id -> level
var labs := {} # research id -> level
var research: Array[Dictionary] = [] # running now: id, finish (clock time), time (seconds it takes)
var lab_slots := 1
var copies := {} # card id -> how many found
var equipped: Array[String] = []
var card_slots := 2
var saved_run := {} # from TowerRules.save_run(), plus "banked"; empty when there isn't one

## Gives the time now in seconds. The tests swap in their own clock.
var clock := func() -> float: return Time.get_unix_time_from_system()
var store: Node
var _rng := RandomNumberGenerator.new()


func _init(from_store: Node = null) -> void:
	store = from_store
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
		GameSettings.TOWER_BEST_KEY: best,
		GameSettings.TOWER_WORKSHOP_KEY: workshop,
		GameSettings.TOWER_LAB_KEY: {"levels": labs, "research": research, "slots": lab_slots},
		GameSettings.TOWER_CARDS_KEY: {"copies": copies, "equipped": equipped, "slots": card_slots},
		GameSettings.TOWER_RUN_KEY: saved_run,
	})


func _load() -> void:
	coins = maxi(0, int(store.get_value(GameSettings.TOWER_COINS_KEY, 0)))
	best = int(store.get_value(GameSettings.TOWER_BEST_KEY, 0))
	_load_levels(workshop, _dictionary(GameSettings.TOWER_WORKSHOP_KEY), func(id: String) -> int: return GameSettings.TOWER_UPGRADES[id]["max"])

	var lab := _dictionary(GameSettings.TOWER_LAB_KEY)
	_load_levels(labs, lab.get("levels", {}), func(id: String) -> int: return GameSettings.TOWER_LABS[id]["max"])
	lab_slots = clampi(int(lab.get("slots", 1)), 1, GameSettings.TOWER_LAB_SLOTS.size())
	for job: Dictionary in lab.get("research", []):
		if labs.has(job.get("id")) and research.size() < lab_slots:
			var time := float(job.get("time", 0.0))
			# If the computer's clock went back, don't wait longer than the whole job.
			research.append({"id": job["id"], "time": time, "finish": minf(float(job.get("finish", 0.0)), clock.call() + time)})

	var cards := _dictionary(GameSettings.TOWER_CARDS_KEY)
	_load_levels(copies, cards.get("copies", {}), func(_id: String) -> int: return GameSettings.TOWER_CARD_COPIES.back())
	card_slots = clampi(int(cards.get("slots", 2)), 2, GameSettings.TOWER_CARD_SLOTS.size())
	for id in cards.get("equipped", []):
		if copies.get(id, 0) > 0 and equipped.size() < card_slots and not equipped.has(id):
			equipped.append(id)

	saved_run = _dictionary(GameSettings.TOWER_RUN_KEY)
	if not TowerRules.is_good_save(saved_run):
		saved_run = {}


func _dictionary(key: String) -> Dictionary:
	var saved: Variant = store.get_value(key, {})
	return saved if saved is Dictionary else {}


func _load_levels(levels: Dictionary, saved: Dictionary, highest: Callable) -> void:
	for id in levels:
		levels[id] = clampi(int(saved.get(id, 0)), 0, highest.call(id))


func _spend(price: int) -> bool:
	if coins < price:
		return false
	coins -= price
	return true


# --- Workshop ---

func buy_upgrade(id: String) -> bool:
	if workshop[id] >= GameSettings.TOWER_UPGRADES[id]["max"] or not _spend(GameSettings.tower_coin_cost(id, workshop[id])):
		return false
	workshop[id] += 1
	save()
	return true


# --- Lab ---

func is_researching(id: String) -> bool:
	return research.any(func(job: Dictionary) -> bool: return job["id"] == id)


func research_time(id: String) -> float:
	return GameSettings.tower_lab_time(labs[id], labs["lab_speed"])


func time_left(id: String) -> float:
	for job in research:
		if job["id"] == id:
			return maxf(0.0, job["finish"] - clock.call())
	return 0.0


func can_research(id: String) -> bool:
	return research.size() < lab_slots and not is_researching(id) and labs[id] < GameSettings.TOWER_LABS[id]["max"] \
		and coins >= GameSettings.tower_lab_cost(id, labs[id])


func start_research(id: String) -> bool:
	if not can_research(id):
		return false
	_spend(GameSettings.tower_lab_cost(id, labs[id]))
	var time := research_time(id)
	research.append({"id": id, "time": time, "finish": clock.call() + time})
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


## Coins for the next research slot, or -1 when you have them all.
func lab_slot_cost() -> int:
	return GameSettings.TOWER_LAB_SLOTS[lab_slots] if lab_slots < GameSettings.TOWER_LAB_SLOTS.size() else -1


func buy_lab_slot() -> bool:
	if lab_slot_cost() < 0 or not _spend(lab_slot_cost()):
		return false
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


## A random card from an Overlord. A copy that isn't needed turns into coins.
## Returns its id, the level it's now at, and any coins paid instead.
func find_card() -> Dictionary:
	var roll := _rng.randf() * 100.0
	var rarity := "common"
	for id in GameSettings.TOWER_CARD_RARITIES:
		roll -= GameSettings.TOWER_CARD_RARITIES[id]["weight"]
		if roll < 0.0:
			rarity = id
			break
	var choices := GameSettings.TOWER_CARDS.keys().filter(func(id: String) -> bool: return GameSettings.TOWER_CARDS[id]["rarity"] == rarity)
	return add_card(choices[_rng.randi_range(0, choices.size() - 1)])


func add_card(id: String) -> Dictionary:
	var before := card_level(id)
	var paid := 0
	if before >= GameSettings.TOWER_CARD_COPIES.size():
		paid = GameSettings.TOWER_CARD_SPARE_COINS
		coins += paid
	else:
		copies[id] += 1
	save()
	return {"id": id, "level": card_level(id), "new_level": card_level(id) > before, "coins": paid}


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


func card_slot_cost() -> int:
	return GameSettings.TOWER_CARD_SLOTS[card_slots] if card_slots < GameSettings.TOWER_CARD_SLOTS.size() else -1


func buy_card_slot() -> bool:
	if card_slot_cost() < 0 or not _spend(card_slot_cost()):
		return false
	card_slots += 1
	save()
	return true

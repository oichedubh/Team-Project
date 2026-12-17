extends Node
## The player's progress: coins, waves, class and upgrade levels, plus saving
## and loading it.
## This is an "autoload": Godot creates it once at start-up and any script can
## reach it as `Game`.

signal coins_changed
signal wave_changed
signal upgrades_changed
## The hero's class changed (or was chosen for the first time).
signal class_changed
## A class switch was asked for; it happens when the current wave ends.
signal pending_class_changed
## A special power was unlocked or levelled up.
signal powers_changed
## Gear was equipped, taken off, sold or picked up.
signal gear_changed

var coins := 0
var wave := 1
var best_wave := 1
var hero_class := GameSettings.STARTING_CLASS
## False until the player picks a class on first launch.
var has_chosen_class := false
## A class picked mid-wave, waiting for the wave to end. "" means none.
var pending_class := ""
var upgrade_levels := {"power": 0, "toughness": 0, "speed": 0}
## Special power levels; 0 = locked. Each class's signature power has its own.
var power_levels := {}
## Coins waiting in the "While you were away" pop-up (0 = no pop-up).
var offline_coins := 0
## True after losing to a boss: the hero repeats the wave below it.
var farming := false
## The boss wave to go back to when "Try boss again" is clicked.
var boss_wave_to_retry := 0
var sound_on := true
## What the hero wears: slot id -> item, for each slot in GameSettings.GEAR_SLOTS
## ({} = empty). An item is a small Dictionary, see make_item().
var equipped := {}
## Items carried but not worn, oldest first (at most GameSettings.GEAR_BAG_SIZE).
var bag: Array = []
## Dice for gear drops. Tests give it a fixed seed so results repeat.
var rng := RandomNumberGenerator.new()

## Where progress is saved. Tests point this somewhere else.
var save_path := GameSettings.SAVE_PATH

var _autosave_timer := Timer.new()
# For "coins per second": seconds played this session, and recent earnings
# as [time played when earned, amount] pairs.
var _play_time := 0.0
var _recent_earnings: Array = []
# The rate loaded from the last save, used until this session has some play.
var _saved_coins_per_second := 0.0
var _saved_at := 0.0
var _saved_uncollected := 0


func _ready() -> void:
	rng.randomize()
	if power_levels.is_empty():
		_reset_power_levels()
	if equipped.is_empty():
		_reset_gear()
	if load_game():
		work_out_offline_coins()
	_autosave_timer.wait_time = GameSettings.AUTOSAVE_EVERY
	_autosave_timer.timeout.connect(save_game)
	add_child(_autosave_timer)
	_autosave_timer.start()


# Godot sends this when the window's close button is pressed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func set_wave(new_wave: int) -> void:
	wave = maxi(1, new_wave)
	best_wave = maxi(best_wave, wave)
	wave_changed.emit()


func _process(delta: float) -> void:
	# Only count time actually spent playing (not paused, class chosen).
	if has_chosen_class and not get_tree().paused:
		_play_time += delta


func add_coins(amount: int) -> void:
	coins += amount
	_recent_earnings.append([_play_time, amount])
	coins_changed.emit()


## 1.0 plus every coin bonus. Bonuses add together (design Clarification 9):
## Alchemist +20% and Lucky Charm +50% make ×1.7.
func coin_multiplier() -> float:
	return 1.0 + hero_class_data().coin_bonus + GameSettings.power_amount("lucky_charm", power_level("lucky_charm"))


## Average coins earned per second over the last 60 s of play.
## Until this session has a full 60 s of play, the rate saved last time is
## used, so opening the game briefly doesn't wipe it out or blow it up
## (bug B-005). With no saved rate yet, it's the average over the play so
## far, and 0 if nothing has been earned.
func coins_per_second() -> float:
	var window := GameSettings.COINS_PER_SECOND_WINDOW
	if _play_time < window and _saved_coins_per_second > 0.0:
		return _saved_coins_per_second
	if _play_time <= 0.0:
		return 0.0
	var since := _play_time - window
	while not _recent_earnings.is_empty() and _recent_earnings[0][0] < since:
		_recent_earnings.pop_front() # forget earnings older than the window
	var total := 0
	for earning in _recent_earnings:
		total += earning[1]
	return total / minf(_play_time, window)


## Called once at start-up after loading: works out the "while you were
## away" coins from how long the game was closed (design section 5).
func work_out_offline_coins(now := Time.get_unix_time_from_system()) -> void:
	var seconds_away := clampf(now - _saved_at, 0.0, GameSettings.OFFLINE_CAP_HOURS * 3600.0) # a clock set backwards counts as 0
	# Plus any coins from last time that weren't collected (bug B-006).
	offline_coins = _saved_uncollected + roundi(seconds_away * _saved_coins_per_second * GameSettings.OFFLINE_RATE)


## The "Collect" button on the pop-up.
func collect_offline_coins() -> void:
	if offline_coins <= 0:
		return
	coins += offline_coins # not counted in coins per second: that's for play
	offline_coins = 0
	coins_changed.emit()


# --- Classes ---

## The data file for the current class (or any class, by id).
func hero_class_data(id := "") -> HeroClass:
	if id == "":
		id = hero_class
	return load(GameSettings.HERO_CLASS_FILES[id])


## Picks a class. On first launch it applies at once. Later it waits for the
## current wave to end (the Battle calls apply_pending_class then).
func choose_class(id: String) -> void:
	if not has_chosen_class:
		has_chosen_class = true
		hero_class = id
		pending_class = ""
		class_changed.emit()
		save_game()
		return
	pending_class = "" if id == hero_class else id
	pending_class_changed.emit()


## Called at the start of each wave. Returns true if the class changed.
func apply_pending_class() -> bool:
	if pending_class == "":
		return false
	hero_class = pending_class
	pending_class = ""
	pending_class_changed.emit()
	class_changed.emit()
	return true


# --- Special powers ---

func _reset_power_levels() -> void:
	power_levels.clear()
	for id in GameSettings.POWERS:
		power_levels[id] = 0


## The power in a panel slot: "signature" means the current class's own.
func power_in_slot(slot: String) -> String:
	return hero_class_data().signature_power_id if slot == "signature" else slot


func power_level(id: String) -> int:
	return power_levels.get(id, 0)


func power_cost(id: String) -> int:
	return GameSettings.power_cost(id, power_level(id))


## True once the best wave reached is high enough to unlock it.
func is_power_available(id: String) -> bool:
	return best_wave >= GameSettings.POWERS[id]["unlock_wave"]


## Unlocks a power, or buys its next level. Returns false if it can't.
func try_buy_power(id: String) -> bool:
	var cost := power_cost(id)
	if not is_power_available(id) or coins < cost or get_tree().paused:
		return false
	coins -= cost
	power_levels[id] += 1
	coins_changed.emit()
	powers_changed.emit()
	return true


# --- Equipment ---

func _reset_gear() -> void:
	equipped.clear()
	for slot in GameSettings.GEAR_SLOTS:
		equipped[slot] = {}
	bag.clear()


## All the "power" (or "health") that worn gear adds.
func gear_total(stat: String) -> int:
	var total := 0
	for slot in equipped:
		var item: Dictionary = equipped[slot]
		if not item.is_empty() and item["stat"] == stat:
			total += item["amount"]
	return total


## A new random item from this wave. min_rarity 1 = at least Rare.
## An item is a Dictionary like
##   {"type": "ring", "name": "Signet", "rarity": 1, "wave": 12, "stat": "power", "amount": 5}
## Its amount is fixed when it drops, so retuning GameSettings later doesn't
## change gear the player already has.
func make_item(wave: int, min_rarity := 0) -> Dictionary:
	var types := GameSettings.GEAR_TYPES.keys()
	var type: String = types[rng.randi_range(0, types.size() - 1)]
	var info: Dictionary = GameSettings.GEAR_TYPES[type]
	# Roll a rarity: walk the list until the roll falls inside one's chance.
	var roll := rng.randf()
	var rarity := 0
	for i in GameSettings.GEAR_RARITIES.size():
		roll -= GameSettings.GEAR_RARITIES[i]["chance"]
		rarity = i
		if roll < 0.0:
			break
	rarity = maxi(rarity, min_rarity)
	var names: Array = info["names"]
	return {
		"type": type,
		"name": names[rng.randi_range(0, names.size() - 1)],
		"rarity": rarity,
		"wave": wave,
		"stat": info["stat"],
		"amount": GameSettings.gear_amount(type, rarity, wave),
	}


## Called when a monster is beaten. Maybe drops an item (bosses always do).
## Returns what happened, for the floating text: {} for no drop, otherwise
## {"item": item, "result": "equipped" / "bag" / "sold", "coins": coins if sold}.
func roll_gear_drop(wave: int, is_boss: bool) -> Dictionary:
	if not is_boss and rng.randf() >= GameSettings.GEAR_DROP_CHANCE:
		return {}
	var item := make_item(wave, GameSettings.GEAR_BOSS_MIN_RARITY if is_boss else 0)
	return pick_up(item)


## Puts a new item on the hero if its slot is empty, else in the bag. With
## a full bag it's sold at once.
func pick_up(item: Dictionary) -> Dictionary:
	var slot := empty_slot_for(item["type"])
	if slot != "":
		equipped[slot] = item
		gear_changed.emit()
		return {"item": item, "result": "equipped"}
	if bag.size() >= GameSettings.GEAR_BAG_SIZE:
		var coins := sell_price(item)
		add_coins(coins)
		return {"item": item, "result": "sold", "coins": coins}
	bag.append(item)
	gear_changed.emit()
	return {"item": item, "result": "bag"}


## The slots an item type fits (two for rings, one for everything else).
func slots_for(type: String) -> Array:
	var slots := []
	for slot in GameSettings.GEAR_SLOTS:
		if GameSettings.GEAR_SLOTS[slot]["type"] == type:
			slots.append(slot)
	return slots


## The first empty slot this type fits, or "" if they're all full.
func empty_slot_for(type: String) -> String:
	for slot in slots_for(type):
		if equipped[slot].is_empty():
			return slot
	return ""


## Where equipping this item would go: an empty slot if there is one,
## otherwise the slot holding the weakest matching item.
func best_slot_for(item: Dictionary) -> String:
	var slot := empty_slot_for(item["type"])
	if slot != "":
		return slot
	var slots := slots_for(item["type"])
	slot = slots[0]
	for other in slots:
		if equipped[other]["amount"] < equipped[slot]["amount"]:
			slot = other
	return slot


## Wears the item at this place in the bag. What was in its slot goes back
## into the bag in its place.
func equip_from_bag(index: int) -> bool:
	if index < 0 or index >= bag.size():
		return false
	var item: Dictionary = bag[index]
	var slot := best_slot_for(item)
	var old: Dictionary = equipped[slot]
	equipped[slot] = item
	if old.is_empty():
		bag.remove_at(index)
	else:
		bag[index] = old
	gear_changed.emit()
	return true


## Takes an item off and puts it in the bag (not if the bag is full).
func unequip(slot: String) -> bool:
	if not equipped.has(slot) or equipped[slot].is_empty() or bag.size() >= GameSettings.GEAR_BAG_SIZE:
		return false
	bag.append(equipped[slot])
	equipped[slot] = {}
	gear_changed.emit()
	return true


func sell_price(item: Dictionary) -> int:
	return roundi(GameSettings.enemy_coins(item["wave"]) * GameSettings.GEAR_SELL_MULTIPLIER * (item["rarity"] + 1))


func sell_from_bag(index: int) -> bool:
	if index < 0 or index >= bag.size():
		return false
	add_coins(sell_price(bag[index]))
	bag.remove_at(index)
	gear_changed.emit()
	return true


## Checks an item read from the save file. Returns a clean copy, or {} if
## it's broken or doesn't fit (so a hand-edited save can't crash the game).
func _clean_item(data) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var type := str(data.get("type", ""))
	if not GameSettings.GEAR_TYPES.has(type):
		return {}
	return {
		"type": type,
		"name": str(data.get("name", GameSettings.GEAR_TYPES[type]["names"][0])),
		"rarity": clampi(int(data.get("rarity", 0)), 0, GameSettings.GEAR_RARITIES.size() - 1),
		"wave": maxi(1, int(data.get("wave", 1))),
		"stat": GameSettings.GEAR_TYPES[type]["stat"],
		"amount": maxi(1, int(data.get("amount", 1))),
	}


# --- Upgrades ---

func upgrade_cost(kind: String) -> int:
	return GameSettings.upgrade_cost(kind, upgrade_levels[kind])


## True when another level would do nothing (Speed at the attack time floor).
func is_upgrade_maxed(kind: String) -> bool:
	if kind == "speed":
		return _speed_time() <= GameSettings.MIN_ATTACK_TIME
	return false


## Buys one level of an upgrade. Returns false if it can't be bought.
func try_buy_upgrade(kind: String) -> bool:
	var cost := upgrade_cost(kind)
	if coins < cost or is_upgrade_maxed(kind) or get_tree().paused: # no shopping while paused
		return false
	coins -= cost
	upgrade_levels[kind] += 1
	coins_changed.emit()
	upgrades_changed.emit()
	return true


# --- Hero stats = class starting stats + upgrades ---
# Flat amount per level, then ×1.02 per level, rounded once at the end.

func _grown_stat(base: int, kind: String) -> int:
	var level: int = upgrade_levels[kind]
	var amount: float = GameSettings.UPGRADES[kind]["amount"]
	return roundi((base + amount * level) * pow(GameSettings.UPGRADE_COMPOUND, level))


# Gear adds its flat amount after upgrades, so it isn't multiplied by them.
func hero_max_health() -> int:
	return _grown_stat(hero_class_data().max_health, "toughness") + gear_total("health")


func hero_power() -> int:
	return _grown_stat(hero_class_data().power, "power") + gear_total("power")


func _speed_time() -> float:
	return hero_class_data().attack_time * pow(GameSettings.UPGRADES["speed"]["amount"], upgrade_levels["speed"])


func hero_attack_time() -> float:
	return maxf(GameSettings.MIN_ATTACK_TIME, _speed_time())


# --- Saving and loading ---
# The save is a small JSON text file. On Windows it's in
# %APPDATA%\Godot\app_userdata\Gatewarden\save.json.

func save_game() -> void:
	# A fight in progress isn't saved: on reopening, the wave starts again
	# from its first enemy (design Clarification 11). A class picked mid-wave
	# is saved as the class, since the wave will restart anyway.
	var data := {
		"version": GameSettings.SAVE_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"coins": coins,
		"wave": wave,
		"best_wave": best_wave,
		"hero_class": pending_class if pending_class != "" else hero_class,
		"has_chosen_class": has_chosen_class,
		"upgrade_levels": upgrade_levels,
		"power_levels": power_levels,
		"coins_per_second": coins_per_second(),
		"uncollected_coins": offline_coins, # pop-up closed without Collect
		"farming": farming,
		"boss_wave_to_retry": boss_wave_to_retry,
		"sound_on": sound_on,
		"equipped": equipped,
		"bag": bag,
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the game to %s" % save_path)
		return
	file.store_string(JSON.stringify(data, "\t"))


## Loads the save if there is one. A missing or broken save just means a
## fresh start. Returns true if a save was loaded.
func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(save_path))
	var data = json.data
	if error != OK or typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file was unreadable, starting fresh.")
		return false
	# JSON stores every number as a decimal, so turn them back into whole numbers.
	coins = maxi(0, int(data.get("coins", 0)))
	best_wave = maxi(1, int(data.get("best_wave", 1)))
	wave = clampi(int(data.get("wave", 1)), 1, best_wave)
	var saved_class: String = str(data.get("hero_class", GameSettings.STARTING_CLASS))
	hero_class = saved_class if GameSettings.HERO_CLASS_FILES.has(saved_class) else GameSettings.STARTING_CLASS
	has_chosen_class = bool(data.get("has_chosen_class", false))
	pending_class = ""
	var levels = data.get("upgrade_levels", {})
	if typeof(levels) == TYPE_DICTIONARY:
		for kind in upgrade_levels:
			upgrade_levels[kind] = maxi(0, int(levels.get(kind, 0)))
	var powers = data.get("power_levels", {})
	_reset_power_levels()
	if typeof(powers) == TYPE_DICTIONARY:
		for id in power_levels:
			power_levels[id] = maxi(0, int(powers.get(id, 0)))
	_saved_coins_per_second = maxf(0.0, float(data.get("coins_per_second", 0.0)))
	_saved_at = float(data.get("saved_at", Time.get_unix_time_from_system()))
	_saved_uncollected = maxi(0, int(data.get("uncollected_coins", 0)))
	_play_time = 0.0
	_recent_earnings.clear()
	farming = bool(data.get("farming", false))
	boss_wave_to_retry = int(data.get("boss_wave_to_retry", 0))
	# A save made just after losing to a boss still holds the boss wave with
	# practising on. Tidy it up so the hero practises the wave below (B-004).
	if farming and boss_wave_to_retry <= 0:
		farming = false
	if farming and wave >= boss_wave_to_retry:
		wave = maxi(1, boss_wave_to_retry - 1)
	sound_on = bool(data.get("sound_on", true))
	# Gear (saves from before equipment existed have none).
	_reset_gear()
	var saved_gear = data.get("equipped", {})
	if typeof(saved_gear) == TYPE_DICTIONARY:
		for slot in equipped:
			var item := _clean_item(saved_gear.get(slot))
			if not item.is_empty() and GameSettings.GEAR_SLOTS[slot]["type"] == item["type"]:
				equipped[slot] = item
	var saved_bag = data.get("bag", [])
	if typeof(saved_bag) == TYPE_ARRAY:
		for entry in saved_bag:
			var item := _clean_item(entry)
			if not item.is_empty() and bag.size() < GameSettings.GEAR_BAG_SIZE:
				bag.append(item)
	return true


## Back to a brand-new game (used by tests; could become a "New game" button).
func reset_progress() -> void:
	coins = 0
	wave = 1
	best_wave = 1
	hero_class = GameSettings.STARTING_CLASS
	has_chosen_class = false
	pending_class = ""
	for kind in upgrade_levels:
		upgrade_levels[kind] = 0
	_reset_power_levels()
	offline_coins = 0
	_play_time = 0.0
	_recent_earnings.clear()
	_saved_coins_per_second = 0.0
	_saved_uncollected = 0
	farming = false
	boss_wave_to_retry = 0
	sound_on = true
	_reset_gear()

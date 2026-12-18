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
## The hero gained XP (and maybe a level).
signal xp_changed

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
## Each class's hero level and the XP gathered towards the next one:
## class id -> {"level": 1, "xp": 0}.
var class_progress := {}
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
## Items carried but not worn (at most inventory_size()).
var inventory: Array = []
## Bag slots: the size of the bag in each (0 = no bag there yet).
var bags: Array = []
## Auto-sell: new drops below this rarity are sold at once (0 = off).
var auto_sell_below := 0
## Dice for gear drops. Tests give it a fixed seed so results repeat.
var rng := RandomNumberGenerator.new()

## True while the game itself is on screen (not the start menu). Play time
## and autosaves only happen then, so sitting on the start menu doesn't wipe
## out the "coins per second" used for the away pop-up.
var in_game := false

## Where progress is saved. Tests point this somewhere else.
var save_path := GameSettings.SAVE_PATH
## Which save slot is in use (1 to GameSettings.SAVE_SLOTS).
var save_slot := 1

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
	_load_settings()
	if power_levels.is_empty():
		_reset_power_levels()
	if equipped.is_empty():
		_reset_gear()
	if class_progress.is_empty():
		_reset_class_progress()
	if load_game():
		work_out_offline_coins()
	_apply_settings_sound()
	_autosave_timer.wait_time = GameSettings.AUTOSAVE_EVERY
	_autosave_timer.timeout.connect(func() -> void:
		if in_game:
			save_game())
	add_child(_autosave_timer)
	_autosave_timer.start()


# Godot sends this when the window's close button is pressed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and in_game:
		save_game()


func set_wave(new_wave: int) -> void:
	wave = maxi(1, new_wave)
	best_wave = maxi(best_wave, wave)
	wave_changed.emit()


func _process(delta: float) -> void:
	# Only count time actually spent playing (not paused, class chosen).
	if in_game and has_chosen_class and not get_tree().paused:
		_play_time += delta


func add_coins(amount: int) -> void:
	coins += amount
	_recent_earnings.append([_play_time, amount])
	coins_changed.emit()


## 1.0 plus every coin bonus. Bonuses add together (design Clarification 9):
## Alchemist +20% and Lucky Charm +50% make ×1.7.
func coin_multiplier() -> float:
	return 1.0 + hero_class_data().coin_bonus + GameSettings.power_amount("lucky_charm", power_effective_level("lucky_charm")) + gear_stat("coin_pct") / 100.0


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


# --- Hero levels and XP ---

func _reset_class_progress() -> void:
	class_progress.clear()
	for id in GameSettings.HERO_CLASS_FILES:
		class_progress[id] = {"level": 1, "xp": 0}


## The hero level of the current class (or any class, by id).
func hero_level(id := "") -> int:
	return class_progress[id if id != "" else hero_class]["level"]


## XP gathered towards the next level.
func hero_xp(id := "") -> int:
	return class_progress[id if id != "" else hero_class]["xp"]


## XP needed for the next level (0 at the top level).
func hero_xp_needed(id := "") -> int:
	var level := hero_level(id)
	return 0 if level >= GameSettings.MAX_HERO_LEVEL else GameSettings.xp_to_next_level(level)


## Gives the current class XP. Returns how many levels it went up.
func add_xp(amount: int) -> int:
	var progress: Dictionary = class_progress[hero_class]
	var gained := 0
	progress["xp"] += maxi(0, amount)
	while progress["level"] < GameSettings.MAX_HERO_LEVEL and progress["xp"] >= GameSettings.xp_to_next_level(progress["level"]):
		progress["xp"] -= GameSettings.xp_to_next_level(progress["level"])
		progress["level"] += 1
		gained += 1
	if progress["level"] >= GameSettings.MAX_HERO_LEVEL:
		progress["xp"] = 0
	xp_changed.emit()
	return gained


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


# --- Equipment and inventory ---

func _reset_gear() -> void:
	equipped.clear()
	for slot in GameSettings.GEAR_SLOTS:
		equipped[slot] = {}
	inventory.clear()
	bags.clear()
	bags.resize(GameSettings.BAG_SLOTS)
	bags.fill(0)
	bags[0] = GameSettings.STARTING_BAG_SIZE
	auto_sell_below = 0


## How many items the inventory holds: the sizes of all bags added up.
func inventory_size() -> int:
	var total := 0
	for size in bags:
		total += size
	return total


func bags_owned() -> int:
	return bags.size() - bags.count(0)


## What the next bag costs (the first one is free and already owned).
func next_bag_cost() -> int:
	return GameSettings.bag_cost(bags_owned())


## Buys a bag for an empty bag slot. Returns false if it can't.
func try_buy_bag(index: int) -> bool:
	var cost := next_bag_cost()
	if index < 0 or index >= bags.size() or bags[index] > 0 or coins < cost:
		return false
	coins -= cost
	bags[index] = GameSettings.BAG_SIZE
	coins_changed.emit()
	gear_changed.emit()
	return true


## The total of one stat from worn gear: "power", "health" (main stats and
## attributes together), an attribute id such as "crit_chance", or an armour
## defence ("armour", "evasion", "energy_shield").
func gear_stat(stat: String) -> float:
	var total := 0.0
	for slot in equipped:
		var item: Dictionary = equipped[slot]
		if item.is_empty():
			continue
		if item["stat"] == stat:
			total += item["amount"]
		total += item.get("defences", {}).get(stat, 0)
		for attribute in item["attributes"]:
			if attribute["id"] == stat:
				total += attribute["value"]
	return total


## Whole-number version, for Power and Health.
func gear_total(stat: String) -> int:
	return roundi(gear_stat(stat))


func crit_chance() -> float:
	return minf(GameSettings.MAX_CRIT_CHANCE, gear_stat("crit_chance") / 100.0)


## How many times a normal hit a critical hit does: 2.0 + Critical damage.
func crit_multiplier() -> float:
	return GameSettings.CRIT_MULTIPLIER + gear_stat("crit_damage") / 100.0


# --- Mods from gear (see GEAR_ATTRIBUTES in game_settings.gd) ---

## How the current class fights: "melee", "ranged" or "magic".
func hero_style() -> String:
	return GameSettings.CLASS_STYLES.get(hero_class, "melee")


## Strength, Dexterity or Intelligence, from gear.
func main_attribute(id: String) -> int:
	return roundi(gear_stat(id))


## The main attribute that boosts this class's damage (Strength for Knights).
func style_attribute() -> String:
	for id in GameSettings.MAIN_ATTRIBUTES:
		if GameSettings.MAIN_ATTRIBUTES[id]["style"] == hero_style():
			return id
	return ""


## % bonus from a main attribute to the defence it raises (Strength -> Health).
func _main_attribute_bonus(defence: String) -> float:
	for id in GameSettings.MAIN_ATTRIBUTES:
		if GameSettings.MAIN_ATTRIBUTES[id]["defence"] == defence:
			return main_attribute(id) * GameSettings.MAIN_ATTRIBUTE_DEFENCE
	return 0.0


## Everything that multiplies the hero's damage, e.g. 1.25 for +25%:
## Damage, the class style's Damage, and its main attribute.
func damage_multiplier() -> float:
	var percent := gear_stat("damage") + gear_stat(hero_style() + "_damage")
	var attribute := style_attribute()
	if attribute != "":
		percent += main_attribute(attribute) * GameSettings.MAIN_ATTRIBUTE_DAMAGE
	return 1.0 + percent / 100.0


## Fire + Cold + Lightning added to each normal hit, after Elemental damage.
func elemental_damage() -> float:
	var flat := gear_stat("fire_damage") + gear_stat("cold_damage") + gear_stat("lightning_damage")
	return flat * (1.0 + gear_stat("elemental_damage") / 100.0)


## Chance this wave's monsters dodge a normal hit, after Accuracy.
func miss_chance() -> float:
	return GameSettings.monster_dodge_chance(wave, gear_stat("accuracy"))


## Share of each normal hit dealt again over time.
func damage_over_time_share() -> float:
	return gear_stat("damage_over_time") / 100.0


func life_steal() -> float:
	return minf(GameSettings.MAX_LIFE_STEAL, gear_stat("life_steal") / 100.0)


func hp_regen() -> float:
	return gear_stat("hp_regen")


func thorns() -> int:
	return gear_total("thorns")


## Extra special power levels from gear (Skill level).
func skill_level_bonus() -> int:
	return roundi(gear_stat("skill_level"))


## The level a power works at: what was bought, plus Skill level from gear
## (only once it's unlocked). Costs still go by the bought level.
func power_effective_level(id: String) -> int:
	var level := power_level(id)
	return level + skill_level_bonus() if level > 0 else 0


## A new random item from this wave. min_rarity 2 = at least Rare.
## An item is a Dictionary like
##   {"type": "ring", "name": "Signet", "rarity": 1, "wave": 12, "stat": "power",
##    "amount": 5, "attributes": [{"id": "crit_chance", "tier": 4, "value": 2.0}]}
## Armour pieces also have a "weight" ("light", "medium" or "heavy") and
## "defences", e.g. {"armour": 3, "energy_shield": 14}.
## Its numbers are fixed when it drops, so retuning GameSettings later
## doesn't change gear the player already has.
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
	# Pick different attributes at random, each with a tier from 1 to 10.
	# Some mods (like Skill level) are picked less often than others.
	var attributes := []
	var chances := GameSettings.droppable_attributes()
	for i in GameSettings.GEAR_RARITIES[rarity]["attributes"]:
		var id := _pick_weighted(chances)
		chances.erase(id)
		var tier := rng.randi_range(1, GameSettings.GEAR_MAX_TIER)
		attributes.append({"id": id, "tier": tier, "value": GameSettings.attribute_value(id, tier, wave)})
	var names: Array = info["names"]
	var item := {
		"type": type,
		"rarity": rarity,
		"wave": wave,
		"stat": info["stat"],
		"amount": GameSettings.gear_amount(type, rarity, wave),
		"attributes": attributes,
	}
	# Armour also rolls a weight (light, medium or heavy) with its defences.
	if GameSettings.is_armour(type):
		var weights := GameSettings.ARMOUR_WEIGHTS.keys()
		var weight: String = weights[rng.randi_range(0, weights.size() - 1)]
		item["weight"] = weight
		item["defences"] = GameSettings.armour_defences(type, weight, rarity, wave)
		names = GameSettings.ARMOUR_NAMES[type][weight]
	item["name"] = names[rng.randi_range(0, names.size() - 1)]
	return item


## Picks a key at random, each as likely as its value. {"a": 1.0, "b": 0.5}
## picks "a" twice as often as "b".
func _pick_weighted(chances: Dictionary) -> String:
	var total := 0.0
	for id in chances:
		total += chances[id]
	var roll := rng.randf() * total
	for id in chances:
		roll -= chances[id]
		if roll < 0.0:
			return id
	return chances.keys().back()


## Called when a monster is beaten. Maybe drops an item (bosses always do).
## Returns what happened, for the floating text: {} for no drop, otherwise
## {"item": item, "result": "equipped" / "bag" / "sold", "coins": coins if sold}.
func roll_gear_drop(wave: int, is_boss: bool) -> Dictionary:
	if not is_boss and rng.randf() >= GameSettings.GEAR_DROP_CHANCE:
		return {}
	var item := make_item(wave, GameSettings.GEAR_BOSS_MIN_RARITY if is_boss else 0)
	return pick_up(item)


## Puts a new item on the hero if its slot is empty, else in the inventory.
## It's sold at once if the inventory is full, or if auto-sell is set for
## its rarity.
func pick_up(item: Dictionary) -> Dictionary:
	var slot := empty_slot_for(item["type"])
	if slot != "":
		equipped[slot] = item
		gear_changed.emit()
		return {"item": item, "result": "equipped"}
	if inventory.size() >= inventory_size() or item["rarity"] < auto_sell_below:
		var coins := sell_price(item)
		add_coins(coins)
		return {"item": item, "result": "sold", "coins": coins}
	inventory.append(item)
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


## A rough measure of how strong the hero is: damage per second (counting
## critical hits) × effective health. Used to compare gear with mixed attributes.
func strength() -> float:
	# Thorns count as extra damage each time a monster hit lands.
	var hit := GameSettings.enemy_damage(wave)
	var thorns_per_second := thorns() * (1.0 - evade_chance(hit)) / GameSettings.ENEMY_ATTACK_TIME
	# Healing during a fight (regen and life steal) counts as extra health
	# over a typical fight's length.
	var healing := (hp_regen() + damage_per_second() * life_steal()) * GameSettings.EXPECTED_FIGHT_TIME
	var kept := (1.0 - armour_reduction(hit)) * (1.0 - evade_chance(hit))
	return (damage_per_second() + thorns_per_second) * (effective_health() + healing / maxf(0.01, kept))


## Health plus energy shield, stretched by how much armour and evasion cut
## the current wave's monster hits. Roughly "how much raw damage it takes to
## knock the hero out".
func effective_health(hit := 0.0) -> float:
	if hit <= 0.0:
		hit = GameSettings.enemy_damage(wave)
	var kept := (1.0 - armour_reduction(hit)) * (1.0 - evade_chance(hit))
	return (hero_max_health() + hero_energy_shield()) / maxf(0.01, kept)


# --- Defences from armour ---

func hero_armour() -> int:
	return gear_total("armour")


# Dexterity and Intelligence raise these by a share (Strength raises Health).
func hero_evasion() -> int:
	return roundi(gear_stat("evasion") * (1.0 + _main_attribute_bonus("evasion") / 100.0))


func hero_energy_shield() -> int:
	return roundi(gear_stat("energy_shield") * (1.0 + _main_attribute_bonus("energy_shield") / 100.0))


## Share of a monster's hit that armour takes away. With no hit given, for
## the current wave's monsters.
func armour_reduction(hit := 0.0) -> float:
	return GameSettings.armour_reduction(hero_armour(), hit if hit > 0.0 else GameSettings.enemy_damage(wave))


func evade_chance(hit := 0.0) -> float:
	return GameSettings.evade_chance(hero_evasion(), hit if hit > 0.0 else GameSettings.enemy_damage(wave))


## How much stronger (above 1) or weaker (below 1) the hero would be
## wearing this item in this slot. Nothing is changed.
func strength_ratio(item: Dictionary, slot: String) -> float:
	var before := strength()
	var old: Dictionary = equipped[slot]
	equipped[slot] = item
	var after := strength()
	equipped[slot] = old
	return after / before if before > 0.0 else 1.0


## Where equipping this item would go: an empty slot if there is one,
## otherwise the slot where it would make the hero strongest.
func best_slot_for(item: Dictionary) -> String:
	var slot := empty_slot_for(item["type"])
	if slot != "":
		return slot
	var slots := slots_for(item["type"])
	slot = slots[0]
	for other in slots:
		if strength_ratio(item, other) > strength_ratio(item, slot):
			slot = other
	return slot


## True if wearing this item would make the hero stronger (an empty slot
## always counts).
func is_upgrade(item: Dictionary) -> bool:
	var slot := best_slot_for(item)
	return equipped[slot].is_empty() or strength_ratio(item, slot) > 1.0001


## Wears the inventory item at this place. What was in its slot goes back
## into the inventory in its place.
func equip_from_bag(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var item: Dictionary = inventory[index]
	var slot := best_slot_for(item)
	var old: Dictionary = equipped[slot]
	equipped[slot] = item
	if old.is_empty():
		inventory.remove_at(index)
	else:
		inventory[index] = old
	gear_changed.emit()
	return true


## Keeps equipping upgrades from the inventory until none are left.
## Returns how many items were put on.
func equip_best() -> int:
	var count := 0
	var changed := true
	while changed:
		changed = false
		for index in inventory.size():
			if is_upgrade(inventory[index]):
				equip_from_bag(index)
				count += 1
				changed = true
				break
	return count


## Takes an item off and puts it in the inventory (not if it's full).
func unequip(slot: String) -> bool:
	if not equipped.has(slot) or equipped[slot].is_empty() or inventory.size() >= inventory_size():
		return false
	inventory.append(equipped[slot])
	equipped[slot] = {}
	gear_changed.emit()
	return true


func sell_price(item: Dictionary) -> int:
	return GameSettings.sell_price(item)


func sell_from_bag(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	add_coins(sell_price(inventory[index]))
	inventory.remove_at(index)
	gear_changed.emit()
	return true


## Sells every inventory item below this rarity (1 = all Commons).
## Returns the coins earned.
func sell_all_below(rarity: int) -> int:
	var earned := 0
	for index in range(inventory.size() - 1, -1, -1):
		if inventory[index]["rarity"] < rarity:
			earned += sell_price(inventory[index])
			inventory.remove_at(index)
	if earned > 0:
		add_coins(earned)
		gear_changed.emit()
	return earned


## Orders the inventory by slot (as in the equipment screen), then best
## rarity, then newest wave.
func sort_inventory() -> void:
	var order := GameSettings.GEAR_TYPES.keys()
	inventory.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["type"] != b["type"]:
			return order.find(a["type"]) < order.find(b["type"])
		if a["rarity"] != b["rarity"]:
			return a["rarity"] > b["rarity"]
		return a["wave"] > b["wave"])
	gear_changed.emit()


## Auto-sell: new drops below this rarity are sold at once (0 = off,
## 1 = Commons, 2 = Commons and Rares).
func set_auto_sell(below_rarity: int) -> void:
	auto_sell_below = clampi(below_rarity, 0, GameSettings.GEAR_RARITIES.size() - 1)
	gear_changed.emit()


## Checks an item read from the save file. Returns a clean copy, or {} if
## it's broken or doesn't fit (so a hand-edited save can't crash the game).
## old_rarities: the save is from before Uncommon and Mythical (version 2 or older).
func _clean_item(data, old_rarities := false) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var type := str(data.get("type", ""))
	if not GameSettings.GEAR_TYPES.has(type):
		return {}
	var attributes := []
	var saved_attributes = data.get("attributes", [])
	if typeof(saved_attributes) == TYPE_ARRAY:
		for entry in saved_attributes:
			if typeof(entry) == TYPE_DICTIONARY and GameSettings.GEAR_ATTRIBUTES.has(str(entry.get("id", ""))):
				attributes.append({"id": str(entry["id"]),
					"tier": clampi(int(entry.get("tier", 1)), 1, GameSettings.GEAR_MAX_TIER),
					"value": maxf(0.0, float(entry.get("value", 0.0)))})
	var rarity := maxi(0, int(data.get("rarity", 0)))
	if old_rarities:
		rarity = GameSettings.SAVE_RARITY_V2[mini(rarity, GameSettings.SAVE_RARITY_V2.size() - 1)]
	var item := {
		"type": type,
		"name": str(data.get("name", GameSettings.GEAR_TYPES[type]["names"][0])),
		"rarity": mini(rarity, GameSettings.GEAR_RARITIES.size() - 1),
		"wave": maxi(1, int(data.get("wave", 1))),
		"stat": GameSettings.GEAR_TYPES[type]["stat"],
		"amount": maxi(1, int(data.get("amount", 1))),
		"attributes": attributes,
	}
	if GameSettings.is_armour(type):
		# Armour from saves made before weights existed counts as heavy.
		var weight := str(data.get("weight", "heavy"))
		if not GameSettings.ARMOUR_WEIGHTS.has(weight):
			weight = "heavy"
		item["weight"] = weight
		var defences := GameSettings.armour_defences(type, weight, item["rarity"], item["wave"])
		var saved_defences = data.get("defences")
		if typeof(saved_defences) == TYPE_DICTIONARY:
			for defence in defences:
				defences[defence] = maxi(1, int(saved_defences.get(defence, defences[defence])))
		item["defences"] = defences
	return item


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


# Gear adds its flat amount after upgrades (so upgrades don't multiply it),
# then gear's % bonuses multiply the total.
func hero_max_health() -> int:
	var flat := _grown_stat(hero_class_data().max_health, "toughness") + gear_total("health")
	return roundi(flat * (1.0 + (gear_stat("health_pct") + _main_attribute_bonus("health")) / 100.0))


func hero_power() -> int:
	var flat := _grown_stat(hero_class_data().power, "power") + gear_total("power")
	return roundi(flat * (1.0 + gear_stat("power_pct") / 100.0))


func _speed_time() -> float:
	return hero_class_data().attack_time * pow(GameSettings.UPGRADES["speed"]["amount"], upgrade_levels["speed"])


## The hero's attack skill. Only Default attack for now.
func hero_skill() -> String:
	return GameSettings.STARTING_SKILL


## Seconds between the hero's hits: class attack time after Speed upgrades
## and gear's attack speed (never below the 0.3 s floor), then slowed or
## sped up by the skill.
func hero_attack_time() -> float:
	var time := maxf(GameSettings.MIN_ATTACK_TIME, _speed_time() / (1.0 + gear_stat("attack_speed") / 100.0))
	return GameSettings.skill_attack_time(time, hero_skill())


## Damage of one normal hit: (Power × the skill's damage share + Fire, Cold
## and Lightning) × damage mods. (Cheer hits still go by plain Power.)
func hero_hit_damage() -> int:
	var base := GameSettings.skill_damage(hero_power(), hero_skill()) + elemental_damage()
	return maxi(1, roundi(base * damage_multiplier()))


## Average damage of one normal hit, counting misses, critical hits and
## damage over time.
func average_hit() -> float:
	return hero_hit_damage() * (1.0 - miss_chance()) * (1.0 + crit_chance() * (crit_multiplier() - 1.0)) \
		* (1.0 + damage_over_time_share())


## Damage per second from normal hits (not special powers or cheer clicks).
func damage_per_second() -> float:
	return average_hit() / hero_attack_time()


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
		"class_progress": class_progress,
		"coins_per_second": coins_per_second(),
		"uncollected_coins": offline_coins, # pop-up closed without Collect
		"farming": farming,
		"boss_wave_to_retry": boss_wave_to_retry,
		"sound_on": sound_on,
		"equipped": equipped,
		"inventory": inventory,
		"bags": bags,
		"auto_sell_below": auto_sell_below,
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
	# Saves from before Uncommon and Mythical used 0-3 for Common to Legendary.
	var old_rarities := int(data.get("version", 1)) < 3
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
	# Hero levels (saves from before levels existed start every class at 1).
	_reset_class_progress()
	var saved_progress = data.get("class_progress", {})
	if typeof(saved_progress) == TYPE_DICTIONARY:
		for id in class_progress:
			var entry = saved_progress.get(id, {})
			if typeof(entry) == TYPE_DICTIONARY:
				var level := clampi(int(entry.get("level", 1)), 1, GameSettings.MAX_HERO_LEVEL)
				var xp_cap := maxi(0, GameSettings.xp_to_next_level(level) - 1) if level < GameSettings.MAX_HERO_LEVEL else 0
				class_progress[id] = {"level": level, "xp": clampi(int(entry.get("xp", 0)), 0, xp_cap)}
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
			var item := _clean_item(saved_gear.get(slot), old_rarities)
			if not item.is_empty() and GameSettings.GEAR_SLOTS[slot]["type"] == item["type"]:
				equipped[slot] = item
	var saved_bags = data.get("bags", [])
	if typeof(saved_bags) == TYPE_ARRAY:
		for i in mini(saved_bags.size(), bags.size()):
			bags[i] = clampi(int(saved_bags[i]), 0, maxi(GameSettings.STARTING_BAG_SIZE, GameSettings.BAG_SIZE))
	if inventory_size() == 0:
		bags[0] = GameSettings.STARTING_BAG_SIZE # never left with no bag at all
	var saved_inventory = data.get("inventory", [])
	if typeof(saved_inventory) == TYPE_ARRAY:
		for entry in saved_inventory:
			var item := _clean_item(entry, old_rarities)
			if not item.is_empty() and inventory.size() < inventory_size():
				inventory.append(item)
	auto_sell_below = clampi(int(data.get("auto_sell_below", 0)), 0, GameSettings.GEAR_RARITIES.size() - 1)
	if old_rarities:
		auto_sell_below = [0, 1, 3][mini(auto_sell_below, 2)] # Off, Commons, Commons and Rares
	return true


# --- Save slots and player settings (title screen) ---

## Slot 1 is save.json, slot 2 save_2.json... Tests change the start of the name.
var slot_file_start := GameSettings.SAVE_PATH.trim_suffix(".json")


func slot_path(slot: int) -> String:
	return slot_file_start + (".json" if slot == 1 else "_%d.json" % slot)


## What a slot holds, for the Load game list: {} if it's empty, otherwise
## {"class": "Knight", "wave": 12, "best_wave": 15, "coins": 340, "saved_at": unix time}.
func slot_summary(slot: int) -> Dictionary:
	var path := save_path if slot == save_slot else slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var class_id := str(data.get("hero_class", GameSettings.STARTING_CLASS))
	if not GameSettings.HERO_CLASS_FILES.has(class_id):
		class_id = GameSettings.STARTING_CLASS
	return {
		"class": hero_class_data(class_id).display_name if bool(data.get("has_chosen_class", false)) else "No class yet",
		"wave": int(data.get("wave", 1)),
		"best_wave": int(data.get("best_wave", 1)),
		"coins": int(data.get("coins", 0)),
		"saved_at": float(data.get("saved_at", 0)),
	}


## Switches to a slot and loads it (Load game). Returns false if it's empty.
func load_slot(slot: int) -> bool:
	_use_slot(slot)
	reset_progress()
	var loaded := load_game()
	if loaded:
		work_out_offline_coins()
	_apply_settings_sound()
	Sound.set_enabled(sound_on)
	return loaded


## Starts a brand-new game in a slot, wiping whatever was there (New game).
func new_game(slot: int) -> void:
	_use_slot(slot)
	reset_progress()
	_apply_settings_sound()
	Sound.set_enabled(sound_on)
	DirAccess.remove_absolute(save_path)


## Sound on/off (pause menu): mutes everything. A player setting, kept in
## Prefs, so loading or starting a game doesn't flip it.
func set_sound(on: bool) -> void:
	sound_on = on
	Sound.set_enabled(on)
	Prefs.set_value("sound_on", on)


func _use_slot(slot: int) -> void:
	save_slot = clampi(slot, 1, GameSettings.SAVE_SLOTS)
	save_path = slot_path(save_slot)
	Prefs.set_value("last_slot", save_slot)


# Start-up: open the slot played last time.
func _load_settings() -> void:
	save_slot = clampi(int(Prefs.get_value("last_slot", 1)), 1, GameSettings.SAVE_SLOTS)
	save_path = slot_path(save_slot)


func _apply_settings_sound() -> void:
	sound_on = bool(Prefs.get_value("sound_on", sound_on))


## Back to a brand-new game (New game, and tests).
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
	_reset_class_progress()
	offline_coins = 0
	_play_time = 0.0
	_recent_earnings.clear()
	_saved_coins_per_second = 0.0
	_saved_uncollected = 0
	farming = false
	boss_wave_to_retry = 0
	sound_on = true
	_reset_gear()

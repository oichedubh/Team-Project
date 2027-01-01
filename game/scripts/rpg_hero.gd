class_name RpgHero
extends RefCounted
## Game 7, Lanternmoor: everything about the player's hero, with no drawing.
## HP, MP, TP, gear, coins, items, equipment, level and quest, plus saving and
## loading.
## Numbers are in game_settings.gd (RPG_...).

## Where the story is. Each step waits for the player to do one thing.
enum Quest { NONE, HUNT, REPORT, BOSS, BOSS_REPORT, DONE }

var level := 1
var xp := 0
var coins := GameSettings.RPG_START_COINS
var hp := 0
var mp := 0
var tp := 0
var gear := GameSettings.RPG_GEAR_MAX
var items := {}
var owned: Array = [] # ids in RPG_EQUIPMENT, worn or not
var equipped := {} # slot -> id, or "" for nothing
var playtime := 0.0 # seconds
var quest := Quest.NONE
var kills := 0 # monsters beaten for the first notice
var map := "town"
var place := Vector2.ZERO # where she stands; zero means the map's own start


func _init() -> void:
	items = GameSettings.RPG_START_ITEMS.duplicate()
	equipped = GameSettings.RPG_START_EQUIPMENT.duplicate()
	owned = equipped.values().filter(func(id: String) -> bool: return id != "")
	restore()


func _stat(id: String) -> int:
	return GameSettings.RPG_BASE[id] + GameSettings.RPG_PER_LEVEL[id] * (level - 1)


func max_hp() -> int:
	return _stat("hp")


func max_mp() -> int:
	return _stat("mp")


## How well her gear works: 1 when sound, less when worn, least when broken.
func gear_power() -> float:
	if gear <= 0:
		return GameSettings.RPG_BROKEN_POWER
	return GameSettings.RPG_WORN_POWER if gear <= GameSettings.RPG_GEAR_WORN else 1.0


## Every number in RPG_STATS. Give it another set of equipment to see what that
## would do. Worn-out gear only makes attack and defence weaker.
func stats(wearing := equipped) -> Dictionary:
	var all := {}
	for id: String in GameSettings.RPG_STATS:
		var total := float(_stat(id))
		for thing: String in wearing.values():
			if thing != "":
				total += GameSettings.RPG_EQUIPMENT[thing].get(id, 0)
		all[id] = total * gear_power() if id in ["attack", "defence"] else total
	return all


func attack() -> float:
	return stats()["attack"]


func defence() -> float:
	return stats()["defence"]


# --- Equipment ---

## "weapon", "armour" or "charm": what goes in this slot.
static func kind_of(slot: String) -> String:
	return "charm" if slot.begins_with("charm") else slot


## What she owns that could go in this slot, leaving out what's in another one.
func fits(slot: String) -> Array:
	return GameSettings.RPG_EQUIPMENT.keys().filter(func(id: String) -> bool:
		return id in owned and GameSettings.RPG_EQUIPMENT[id]["kind"] == kind_of(slot) and (equipped[slot] == id or not id in equipped.values()))


## The equipment she'd have on after putting `id` ("" for nothing) in the slot.
func wearing_with(slot: String, id: String) -> Dictionary:
	var after := equipped.duplicate()
	after[slot] = id
	return after


func equip(slot: String, id: String) -> bool:
	if id != "" and not id in fits(slot):
		return false
	equipped[slot] = id
	return true


## The best she owns in every slot, going by all its numbers added up.
func best_equipment() -> Dictionary:
	var best := {}
	for slot: String in GameSettings.RPG_SLOTS:
		best[slot] = ""
		var best_worth := 0
		for id: String in owned:
			if GameSettings.RPG_EQUIPMENT[id]["kind"] != kind_of(slot) or id in best.values():
				continue
			var worth := 0
			for stat: String in GameSettings.RPG_STATS:
				worth += int(GameSettings.RPG_EQUIPMENT[id].get(stat, 0))
			if worth > best_worth:
				best[slot] = id
				best_worth = worth
	return best


func buy_equipment(id: String) -> bool:
	if id in owned or not _pay(GameSettings.RPG_EQUIPMENT[id]["cost"]):
		return false
	owned.append(id)
	return true


## "+8 attack, -1 agility"
static func bonus_text(id: String) -> String:
	var parts: Array = []
	for stat: String in GameSettings.RPG_STATS:
		var amount := int(GameSettings.RPG_EQUIPMENT[id].get(stat, 0))
		if amount != 0:
			parts.append("%+d %s" % [amount, GameSettings.RPG_STATS[stat].to_lower()])
	return ", ".join(parts)


func restore() -> void:
	hp = max_hp()
	mp = max_mp()


func heal(amount: int) -> int:
	var before := hp
	hp = clampi(hp + amount, 0, max_hp())
	return hp - before


func add_mp(amount: int) -> void:
	mp = clampi(mp + amount, 0, max_mp())


func add_tp(amount: int) -> void:
	tp = clampi(tp + amount, 0, GameSettings.RPG_TP_MAX)


func wear(amount: int) -> void:
	gear = clampi(gear - amount, 0, GameSettings.RPG_GEAR_MAX)


## Adds XP and returns how many levels that gained. A new level heals fully.
func add_xp(amount: int) -> int:
	xp += amount
	var gained := 0
	while xp >= GameSettings.rpg_xp_needed(level):
		xp -= GameSettings.rpg_xp_needed(level)
		level += 1
		gained += 1
	if gained > 0:
		restore()
	return gained


## Would this item do anything right now?
func can_use(id: String) -> bool:
	var item: Dictionary = GameSettings.RPG_ITEMS[id]
	if int(items.get(id, 0)) <= 0:
		return false
	return (item.has("hp") and hp < max_hp()) or (item.has("mp") and mp < max_mp()) \
		or (item.has("gear") and gear < GameSettings.RPG_GEAR_MAX)


func use(id: String) -> bool:
	if not can_use(id):
		return false
	var item: Dictionary = GameSettings.RPG_ITEMS[id]
	items[id] -= 1
	heal(item.get("hp", 0))
	add_mp(item.get("mp", 0))
	wear(-int(item.get("gear", 0)))
	return true


## Skills that heal also work outside battle.
func can_cast(id: String) -> bool:
	var skill: Dictionary = GameSettings.RPG_SKILLS[id]
	return skill.has("heal") and hp < max_hp() and mp >= int(skill.get("mp", 0))


func cast(id: String) -> bool:
	if not can_cast(id):
		return false
	add_mp(-int(GameSettings.RPG_SKILLS[id].get("mp", 0)))
	heal(roundi(max_hp() * float(GameSettings.RPG_SKILLS[id]["heal"])))
	return true


func buy(id: String) -> bool:
	if not _pay(GameSettings.RPG_ITEMS[id]["cost"]):
		return false
	items[id] = int(items.get(id, 0)) + 1
	return true


func rest() -> bool:
	if not _pay(GameSettings.RPG_INN_COST):
		return false
	restore()
	return true


func repair_cost() -> int:
	return ceili((GameSettings.RPG_GEAR_MAX - gear) * GameSettings.RPG_REPAIR_COST)


func repair() -> bool:
	if gear >= GameSettings.RPG_GEAR_MAX or not _pay(repair_cost()):
		return false
	gear = GameSettings.RPG_GEAR_MAX
	return true


func _pay(cost: int) -> bool:
	if coins < cost:
		return false
	coins -= cost
	return true


## Beaten: she wakes at the church with half her HP and a lighter purse.
## Returns the coins lost.
func knocked_out() -> int:
	var lost := floori(coins * GameSettings.RPG_COINS_LOST)
	coins -= lost
	hp = ceili(max_hp() / 2.0)
	tp = 0
	return lost


## Moves the quest on after a win.
func count_win(monster: String) -> void:
	if quest == Quest.HUNT and monster != "thornhide":
		kills += 1
		if kills >= GameSettings.RPG_QUEST_KILLS:
			quest = Quest.REPORT
	elif quest == Quest.BOSS and monster == "thornhide":
		quest = Quest.BOSS_REPORT


# --- Saving ---

func to_data() -> Dictionary:
	return {"level": level, "xp": xp, "coins": coins, "hp": hp, "mp": mp, "tp": tp, "gear": gear,
		"items": items, "owned": owned, "equipped": equipped, "playtime": int(playtime), "quest": quest, "kills": kills, "map": map, "x": place.x, "y": place.y}


## Anything missing or out of range in the save falls back to a safe value.
static func from_data(data: Dictionary) -> RpgHero:
	var hero := RpgHero.new()
	hero.level = maxi(1, int(data.get("level", 1)))
	hero.xp = maxi(0, int(data.get("xp", 0)))
	hero.coins = maxi(0, int(data.get("coins", 0)))
	hero.hp = clampi(int(data.get("hp", hero.max_hp())), 1, hero.max_hp())
	hero.mp = clampi(int(data.get("mp", hero.max_mp())), 0, hero.max_mp())
	hero.tp = clampi(int(data.get("tp", 0)), 0, GameSettings.RPG_TP_MAX)
	hero.gear = clampi(int(data.get("gear", GameSettings.RPG_GEAR_MAX)), 0, GameSettings.RPG_GEAR_MAX)
	var saved_items = data.get("items", {})
	for id: String in GameSettings.RPG_ITEMS:
		hero.items[id] = maxi(0, int(saved_items.get(id, 0))) if saved_items is Dictionary else 0
	var had = data.get("owned")
	if had is Array: # saves from before there was equipment keep the starting set
		hero.owned = []
		for id in had:
			if id is String and GameSettings.RPG_EQUIPMENT.has(id) and not id in hero.owned:
				hero.owned.append(id)
	var wore = data.get("equipped")
	if wore is Dictionary:
		for slot: String in hero.equipped:
			hero.equipped[slot] = ""
		for slot: String in hero.equipped:
			hero.equip(slot, str(wore.get(slot, "")))
	hero.playtime = maxf(0.0, float(data.get("playtime", 0)))
	hero.quest = clampi(int(data.get("quest", 0)), 0, Quest.DONE) as Quest
	hero.kills = int(data.get("kills", 0))
	var saved_map := str(data.get("map", "town"))
	if RpgMaps.MAPS.has(saved_map):
		hero.map = saved_map
		hero.place = Vector2(float(data.get("x", 0)), float(data.get("y", 0)))
	return hero


func save(path := GameSettings.RPG_SAVE_PATH) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(to_data()))


## The saved hero, or null if there's no save (or it can't be read).
static func load_saved(path := GameSettings.RPG_SAVE_PATH) -> RpgHero:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return null
	return from_data(json.data)

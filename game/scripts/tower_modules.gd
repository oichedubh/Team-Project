class_name TowerModules
extends RefCounted
## The player's modules in The Tower: drawing, levels, merging, rerolls and
## shards, and what the equipped ones add up to. TowerProgress owns one and
## saves it. The numbers are TOWER_MODULES and the rest in game_settings.gd.

const KINDS := ["cannon", "armour", "generator", "core"]
const ASSIST := "_assist" # after a kind, names its second slot

## uid, id (of TOWER_MODULES), rarity (an index of TOWER_MODULE_RARITIES),
## subs ([effect, tier] each), locks (which subs a reroll leaves alone), kept
## (a favourite: never shattered or used up).
var items: Array[Dictionary] = []
var levels := {} # kind -> its slot's level
var spent := {} # kind -> [shards, coins] put into the slot
var equipped := {} # kind -> uid, or 0
var assists := {} # kind -> its assist slot: open (0 or 1), main and sub (percent), unique (0 Epic to 3 Ancestral)
var shards := {} # kind -> how many
var rerolls := 0 # reroll shards
var tickets := 0
var draws := 0
var since_epic := 0
var opened := false
var bans := {} # kind -> effects a reroll never gives
var sets: Array = [] # saved sets of equipped modules
var set_now := 0
var vault := {} # choices made in the Vault, shared with TowerProgress
var labs := {} # the player's research, shared with TowerProgress
var rng := RandomNumberGenerator.new()
# The last waves this run that dropped these, so they rest in between.
var reroll_wave := -100
var common_wave := -100

var _next_uid := 1


func _init() -> void:
	for slot in slots():
		levels[slot] = 0
		spent[slot] = [0, 0.0]
		equipped[slot] = 0
	for kind: String in KINDS:
		assists[kind] = {"open": 0, "main": 1, "sub": 1, "unique": 0}
		shards[kind] = 0
		bans[kind] = []
	for i in GameSettings.TOWER_MODULE_SETS:
		sets.append({})


func save() -> Dictionary:
	return {"items": items, "levels": levels, "spent": spent, "assists": assists, "equipped": equipped, "shards": shards, "rerolls": rerolls, "tickets": tickets,
		"draws": draws, "since_epic": since_epic, "opened": opened, "bans": bans, "sets": sets,
		"set_now": set_now, "waves": [reroll_wave, common_wave]}


## Takes only what looks right from a save.
func load_from(saved: Dictionary) -> void:
	if saved.get("items") is Array:
		for item in saved["items"]:
			if item is Dictionary and item.get("uid") is int and find(item["uid"]).is_empty() and GameSettings.TOWER_MODULES.has(item.get("id")) and item.get("rarity") is int:
				var made := _make(item["id"], clampi(item["rarity"], 0, top_rarity(item["id"])), item["uid"])
				made["kept"] = item.get("kept") == true
				if item.get("subs") is Array:
					for sub in item["subs"]:
						if sub is Array and sub.size() == 2 and GameSettings.TOWER_MODULE_EFFECTS[kind_of(made)].has(sub[0]) and sub[1] is int and sub[1] >= 0 and sub[1] < 6:
							made["subs"].append(sub.duplicate())
				if item.get("locks") is Array:
					made["locks"] = item["locks"].filter(func(at: Variant) -> bool: return at is int and at >= 0 and at < made["subs"].size())
				items.append(made)
				_next_uid = maxi(_next_uid, made["uid"] + 1)
	for slot in slots():
		levels[slot] = clampi(int(_from(saved, "levels", slot, 0)), 0, 300)
		var item := find(int(_from(saved, "equipped", slot, 0)))
		equipped[slot] = item["uid"] if not item.is_empty() and kind_of(item) == kind_in(slot) else 0
		var used: Variant = _from(saved, "spent", slot, null)
		if used is Array and used.size() == 2:
			spent[slot] = [maxi(0, int(used[0])), maxf(0.0, float(used[1]))]
	for kind: String in KINDS:
		shards[kind] = maxi(0, int(_from(saved, "shards", kind, 0)))
		var assist: Variant = saved["assists"].get(kind) if saved.get("assists") is Dictionary else null
		if assist is Dictionary:
			for part: String in assists[kind]:
				assists[kind][part] = clampi(int(assist.get(part, 0)), 1 if part in ["main", "sub"] else 0, {"open": 1, "unique": 3}.get(part, GameSettings.TOWER_ASSIST_MOST.get(part, 0)))
		var banned: Variant = _from(saved, "bans", kind, null)
		if banned is Array:
			bans[kind] = banned.filter(func(id: Variant) -> bool: return GameSettings.TOWER_MODULE_EFFECTS[kind].has(id))
	rerolls = maxi(0, int(saved.get("rerolls", 0)))
	tickets = maxi(0, int(saved.get("tickets", 0)))
	draws = maxi(0, int(saved.get("draws", 0)))
	since_epic = maxi(0, int(saved.get("since_epic", 0)))
	opened = saved.get("opened") == true
	if saved.get("waves") is Array and saved["waves"].size() == 2:
		reroll_wave = int(saved["waves"][0])
		common_wave = int(saved["waves"][1])
	if saved.get("sets") is Array:
		for i in mini(sets.size(), saved["sets"].size()):
			if saved["sets"][i] is Dictionary:
				sets[i] = saved["sets"][i].duplicate()
	set_now = clampi(int(saved.get("set_now", 0)), 0, sets.size() - 1)


## A number (or list) for one kind from a save, or `otherwise`.
func _from(saved: Dictionary, part: String, kind: String, otherwise: Variant) -> Variant:
	if not saved.get(part) is Dictionary:
		return otherwise
	var found: Variant = saved[part].get(kind, otherwise)
	return found if found is int or found is float or found is Array else otherwise


# --- About a module ---

func find(uid: int) -> Dictionary:
	for item in items:
		if item["uid"] == uid:
			return item
	return {}


func kind_of(item: Dictionary) -> String:
	return GameSettings.TOWER_MODULES[item["id"]]["kind"]


static func top_rarity(id: String) -> int:
	return GameSettings.TOWER_MERGE_TOPS[GameSettings.TOWER_MODULES[id]["rarity"]]


## Which column of values this rarity reaches: 0 Common to 5 Ancestral.
func tier_of(item: Dictionary) -> int:
	return GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]["tier"]


## All eight slots: the four main ones, then the assist ones.
static func slots() -> Array[String]:
	var all: Array[String] = []
	all.assign(KINDS + KINDS.map(func(kind: String) -> String: return kind + ASSIST))
	return all


static func kind_in(slot: String) -> String:
	return slot.trim_suffix(ASSIST)


static func is_assist(slot: String) -> bool:
	return slot.ends_with(ASSIST)


## The slot a module is in, or its kind's main one.
func slot_of(item: Dictionary) -> String:
	return kind_of(item) + (ASSIST if equipped[kind_of(item) + ASSIST] == item["uid"] else "")


## The level its slot counts for.
func level_of(item: Dictionary) -> int:
	return mini(levels[slot_of(item)], GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]["level"])


## What it multiplies by where it is now.
func main_effect(item: Dictionary) -> float:
	var bonus := GameSettings.tower_module_main(kind_of(item), item["rarity"], level_of(item)) - 1.0
	return 1.0 + bonus * (assist_share(kind_of(item), "main") if is_assist(slot_of(item)) else 1.0 + _lab("primary_" + kind_of(item)))


## How much of its main effect or sub-effects ("sub") an assist slot gives.
func assist_share(kind: String, part: String) -> float:
	return minf(1.0, assists[kind][part] / 100.0 + _lab("assist_%s_%s" % [part, kind]))


## Stones for the next step of an assist slot: "open", "main", "sub" or "unique". -1 at the top.
func assist_cost(kind: String, part: String) -> int:
	var now: int = assists[kind][part]
	match part:
		"open":
			return GameSettings.TOWER_ASSIST_STONES if now == 0 else -1
		"unique":
			return GameSettings.TOWER_ASSIST_UNIQUES[now] if now < 3 else -1
	return GameSettings.TOWER_ASSIST_STEP[0] + GameSettings.TOWER_ASSIST_STEP[1] * (now - 1) if now < GameSettings.TOWER_ASSIST_MOST[part] else -1


## How many sub-effects work at its slot's level.
func subs_open(item: Dictionary) -> int:
	var open := 1 if GameSettings.TOWER_MODULES[item["id"]]["rarity"] == "common" else 2
	for level: int in GameSettings.TOWER_SUB_LEVELS:
		if level_of(item) >= level:
			open += 1
	return mini(open, GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]["subs"])


## An epic's unique value, or 0. Rare modules never have one, whatever they're merged to.
func unique_value(item: Dictionary) -> float:
	var info: Dictionary = GameSettings.TOWER_MODULES[item["id"]]
	var column := clampi(tier_of(item) - 2, 0, 3)
	if is_assist(slot_of(item)):
		column = mini(column, assists[kind_of(item)]["unique"])
	return float(info["unique"][column]) if info.has("unique") else 0.0


func is_used(item: Dictionary) -> bool:
	return equipped.values().has(item["uid"]) or sets.any(func(set_of: Dictionary) -> bool: return set_of.values().has(item["uid"]))


# --- Getting them ---

func _make(id: String, rarity: int, uid := 0) -> Dictionary:
	if uid == 0:
		uid = _next_uid
		_next_uid += 1
	return {"uid": uid, "id": id, "rarity": rarity, "subs": [], "locks": [], "kept": false}


func add(id: String, rarity := -1) -> Dictionary:
	if rarity < 0:
		rarity = {"common": 0, "rare": 1, "epic": 3}[GameSettings.TOWER_MODULES[id]["rarity"]]
	var item := _make(id, rarity)
	fill(item)
	items.append(item)
	return item


## Epics you already have at 5 stars come up less.
func _random_of(rarity: String) -> Dictionary:
	var ids := GameSettings.TOWER_MODULES.keys().filter(func(id: String) -> bool: return GameSettings.TOWER_MODULES[id]["rarity"] == rarity)
	var weights: Array = ids.map(func(id: String) -> float: return GameSettings.TOWER_FULL_WEIGHT if has_five_stars(id) else 1.0)
	return add(ids[rng.rand_weighted(PackedFloat32Array(weights))])


func has_five_stars(id: String) -> bool:
	return items.any(func(item: Dictionary) -> bool: return item["id"] == id and item["rarity"] == 14)


## Gems for this many draws. Tickets are used first.
func draw_cost(count: int) -> int:
	return maxi(0, count - tickets) * GameSettings.TOWER_MODULE_GEMS


## Draws modules, already paid for. Ten at once always have a rare.
func draw(count: int) -> Array[Dictionary]:
	tickets = maxi(0, tickets - count)
	var found: Array[Dictionary] = []
	var rare := false
	for i in count:
		draws += 1
		since_epic += 1
		var roll := rng.randf() * 100.0
		var rarity := "common"
		if roll < GameSettings.TOWER_MODULE_CHANCES["epic"] or since_epic >= GameSettings.TOWER_MODULE_PITY or (draws == GameSettings.TOWER_MODULE_TICKETS and since_epic == draws):
			rarity = "epic"
		elif roll < GameSettings.TOWER_MODULE_CHANCES["epic"] + GameSettings.TOWER_MODULE_CHANCES["rare"] or (i == 9 and not rare):
			rarity = "rare"
		if rarity == "epic":
			since_epic = 0
		rare = rare or rarity == "rare"
		found.append(_random_of(rarity))
	return found


## Whether there isn't room for this many more.
func is_full(room := 1) -> bool:
	return items.size() + room > GameSettings.TOWER_MODULE_LIMIT


func new_run() -> void:
	reroll_wave = -100
	common_wave = -100


## What a beaten Overlord or fleet leaves: {"rerolls": n, "module": item}, both
## optional. Elites and recovery packages leave modules less often (`share`),
## and no reroll shards.
func drop(tier: int, wave: int, share := 1.0, more_commons := 0.0, fleet := false) -> Dictionary:
	var left := {}
	if not opened:
		return left
	if fleet:
		if rng.randf() < GameSettings.TOWER_FLEET_REROLLS[0]:
			left["rerolls"] = GameSettings.tower_fleet_rerolls(tier)
			rerolls += left["rerolls"]
	elif share == 1.0 and wave - reroll_wave > GameSettings.TOWER_DROP_REST and rng.randf() < GameSettings.TOWER_DROP_REROLL:
		reroll_wave = wave
		left["rerolls"] = GameSettings.TOWER_REROLL_DROPS[tier - 1] + int(labs.get("reroll_shards", 0))
		rerolls += left["rerolls"]
	if is_full():
		return left
	if rng.randf() < (GameSettings.TOWER_DROP_RARE + _lab("drop_rare")) * share:
		left["module"] = _random_of("rare")
	elif wave - common_wave > GameSettings.TOWER_DROP_REST and rng.randf() < (GameSettings.TOWER_DROP_COMMON + _lab("drop_common")) * share + more_commons:
		common_wave = wave
		left["module"] = _random_of("common")
	return left


## Gift wrap: a common module, if there's room.
func gift() -> Dictionary:
	return {"module": _random_of("common")} if opened and not is_full() else {}


## Scavenger: reroll shards from a beaten elite, by chance.
func scavenge(tier: int, chance: float) -> Dictionary:
	if not opened or rng.randf() >= chance:
		return {}
	var amount: int = GameSettings.TOWER_REROLL_DROPS[tier - 1] + int(labs.get("reroll_shards", 0))
	rerolls += amount
	return {"rerolls": amount}


## Module shards from a fleet, by chance: {"shards": n, "kind": kind} or nothing.
func fleet_shards(tier: int, wave: int) -> Dictionary:
	if not opened or rng.randf() >= GameSettings.TOWER_FLEET_SHARDS[0]:
		return {}
	var past := maxi(0, wave - GameSettings.TOWER_FLEET_WAVE + GameSettings.TOWER_FLEET_SOONER * (tier - 1))
	var amount := roundi(rng.randi_range(GameSettings.TOWER_FLEET_SHARDS[1], GameSettings.TOWER_FLEET_SHARDS[2]) * (1.0 + GameSettings.TOWER_FLEET_SHARDS_MORE * past / 1000.0))
	return {"shards": amount, "kind": find_shards(amount)}


## Shards of a random kind, or kind number `which`. Returns the kind.
func find_shards(amount: int, which := 0) -> String:
	var kind: String = KINDS[rng.randi_range(0, KINDS.size() - 1) if which == 0 else which - 1]
	shards[kind] += amount
	return kind


func _lab(id: String) -> float:
	return GameSettings.TOWER_LABS[id]["step"] * int(labs.get(id, 0))


# --- Slots ---

## Puts a module in a slot, or takes it out. Returns why it can't, or "".
func equip(uid: int, slot := "") -> String:
	var item := find(uid)
	var kind := kind_of(item)
	if slot == "":
		slot = kind
	var beside := kind if is_assist(slot) else kind + ASSIST
	if is_assist(slot) and assists[kind]["open"] == 0:
		return "Open this assist slot first."
	if equipped[slot] == uid:
		equipped[slot] = 0
	else:
		var other := find(equipped[beside])
		if not other.is_empty() and other["uid"] != uid and other["id"] == item["id"]:
			return "The other %s slot already has a %s." % [GameSettings.TOWER_MODULE_KINDS[kind]["name"], title(item)]
		if equipped[beside] == uid:
			equipped[beside] = 0
		equipped[slot] = uid
	sets[set_now] = equipped.duplicate()
	fill(item)
	return ""


## [shards, coins] for a slot's next level, or [] at the top.
func level_cost(slot: String) -> Array:
	if levels[slot] >= 300:
		return []
	var cost := GameSettings.tower_module_cost(levels[slot] + 1)
	return [ceili(cost[0] * (1.0 - _lab("module_shards"))), minf(GameSettings.TOWER_LEVEL_COINS, ceilf(cost[1] * (1.0 - _lab("module_coins"))))]


## Raises a slot, once the coins are paid.
func level_up(slot: String) -> void:
	var cost := level_cost(slot)
	shards[kind_in(slot)] -= cost[0]
	spent[slot] = [spent[slot][0] + cost[0], spent[slot][1] + cost[1]]
	levels[slot] += 1
	var item := find(equipped[slot])
	if not item.is_empty():
		fill(item)


## Back to level 0. Returns the coins to give back.
func restore(slot: String) -> float:
	shards[kind_in(slot)] += spent[slot][0]
	var coins: float = spent[slot][1]
	spent[slot] = [0, 0.0]
	levels[slot] = 0
	return coins


func use_set(number: int) -> void:
	set_now = number
	for slot in slots():
		var item := find(int(sets[number].get(slot, 0)))
		equipped[slot] = item["uid"] if not item.is_empty() and (not is_assist(slot) or assists[kind_in(slot)]["open"] == 1) else 0
		if equipped[slot] != 0:
			fill(item)


# --- Sub-effects ---

## Gives it any sub-effects it has room for now.
func fill(item: Dictionary) -> void:
	while item["subs"].size() < subs_open(item):
		var sub := _roll_sub(item, [])
		if sub.is_empty():
			return
		item["subs"].append(sub)


## A random sub-effect it doesn't have yet, no rarer than the module.
func _roll_sub(item: Dictionary, banned: Array) -> Array:
	var tier := 0
	var total := 0.0
	for i in tier_of(item) + 1:
		total += GameSettings.TOWER_SUB_TIERS[i][1]
	var roll := rng.randf() * total
	for i in tier_of(item) + 1:
		roll -= GameSettings.TOWER_SUB_TIERS[i][1]
		if roll < 0.0:
			tier = i
			break
	var effects: Dictionary = GameSettings.TOWER_MODULE_EFFECTS[kind_of(item)]
	var held: Array = item["subs"].map(func(sub: Array) -> String: return sub[0] if not sub.is_empty() else "")
	while tier <= tier_of(item):
		var choices := effects.keys().filter(func(id: String) -> bool: return effects[id]["values"][tier] != 0 and not held.has(id) and not banned.has(id))
		if not choices.is_empty():
			return [choices[rng.randi_range(0, choices.size() - 1)], tier]
		tier += 1 # there are more effects higher up
	return []


func reroll_cost(item: Dictionary) -> int:
	return ceili(GameSettings.TOWER_REROLL_COSTS[mini(item["locks"].size(), 7)] * (1.0 - GameSettings.TOWER_VAULT["cheap_rerolls"]["step"] * int(vault.get("cheap_rerolls", 0))) - 0.0001)


func can_reroll(item: Dictionary) -> bool:
	return rerolls >= reroll_cost(item) and item["locks"].size() < item["subs"].size()


## New sub-effects in place of the ones that aren't locked.
func reroll(item: Dictionary) -> bool:
	if not can_reroll(item):
		return false
	rerolls -= reroll_cost(item)
	var before: Array = item["subs"].duplicate()
	for i in item["subs"].size():
		if not item["locks"].has(i):
			item["subs"][i] = []
	for i in item["subs"].size():
		if item["subs"][i].is_empty():
			var sub := _roll_sub(item, bans[kind_of(item)])
			item["subs"][i] = sub if not sub.is_empty() else before[i]
	return true


## Whether it has a sub-effect at least this rare that isn't locked: any, or a certain one.
func has_sub(item: Dictionary, effect: String, tier: int) -> bool:
	for i in item["subs"].size():
		if not item["locks"].has(i) and item["subs"][i][1] >= tier and effect in ["", item["subs"][i][0]]:
			return true
	return false


func toggle_lock(item: Dictionary, index: int) -> void:
	if item["locks"].has(index):
		item["locks"].erase(index)
	else:
		item["locks"].append(index)


## Bans a sub-effect from rerolls, or allows it. False when there's no room.
func toggle_ban(kind: String, effect: String) -> bool:
	if bans[kind].has(effect):
		bans[kind].erase(effect)
	elif bans[kind].size() < int(labs.get("ban_" + kind, 0)):
		bans[kind].append(effect)
	else:
		return false
	return true


# --- Merging and breaking up ---

## What merging this takes: [how many, rarity, same or any], or [].
func recipe(item: Dictionary) -> Array:
	return GameSettings.TOWER_MERGES[item["rarity"]] if item["rarity"] < top_rarity(item["id"]) else []


## The modules a merge would use up, the least useful first. Favourites and
## ones in use are left alone. Fewer than the recipe wants when there aren't enough.
func materials(item: Dictionary) -> Array[Dictionary]:
	var wants := recipe(item)
	var found: Array[Dictionary] = []
	if wants.is_empty():
		return found
	for other in items:
		if other["uid"] != item["uid"] and other["rarity"] == wants[1] and kind_of(other) == kind_of(item) and not other["kept"] and not is_used(other) \
				and (wants[2] == "any" or other["id"] == item["id"]):
			found.append(other)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return top_rarity(a["id"]) < top_rarity(b["id"]) if top_rarity(a["id"]) != top_rarity(b["id"]) else a["uid"] < b["uid"])
	return found.slice(0, wants[0])


func can_merge(item: Dictionary) -> bool:
	return not recipe(item).is_empty() and materials(item).size() == recipe(item)[0]


func merge(item: Dictionary) -> bool:
	if not can_merge(item):
		return false
	for other in materials(item):
		items.erase(other)
	item["rarity"] += 1
	fill(item)
	return true


## Shards from shattering it, or 0 when it can't be.
func shatter_value(item: Dictionary) -> int:
	if item["kept"] or is_used(item):
		return 0
	var amount := 0
	if GameSettings.TOWER_MODULES[item["id"]]["rarity"] == "epic":
		if items.any(func(other: Dictionary) -> bool: return other["id"] == item["id"] and other["uid"] != item["uid"] and other["rarity"] == GameSettings.TOWER_MERGE_TOPS["epic"]):
			amount = GameSettings.TOWER_SHATTER_EPIC
	elif item["rarity"] < GameSettings.TOWER_SHATTER.size():
		amount = GameSettings.TOWER_SHATTER[item["rarity"]]
	return roundi(amount * (1.0 + _lab("shatter")))


func shatter(item: Dictionary) -> int:
	var amount := shatter_value(item)
	if amount > 0:
		shards[kind_of(item)] += amount
		items.erase(item)
	return amount


## Shatter Rares: turns new Rare modules straight into shards. Returns how many shards.
func shatter_new(found: Array[Dictionary]) -> int:
	var total := 0
	if int(vault.get("auto_shatter", 0)) == 1:
		for item in found:
			if item["rarity"] == 1:
				total += shatter(item)
	return total


## Shatters every common module that isn't a favourite or in use.
func shatter_commons() -> int:
	var total := 0
	for item in items.duplicate():
		if item["rarity"] == 0:
			total += shatter(item)
	return total


func unmerge_shards(item: Dictionary) -> int:
	return roundi(GameSettings.TOWER_UNMERGES[item["rarity"]].get("shards", 0) * (1.0 + _lab("shatter")))


func can_unmerge(item: Dictionary) -> bool:
	return int(labs.get("unmerge", 0)) > 0 and GameSettings.TOWER_UNMERGES.has(item["rarity"]) and item["rarity"] > (3 if GameSettings.TOWER_MODULES[item["id"]]["rarity"] == "epic" else 1)


## Undoes a merge, already paid for. What comes back has new sub-effects.
func unmerge(item: Dictionary) -> void:
	var back := unmerge_shards(item)
	var gives: Dictionary = GameSettings.TOWER_UNMERGES[item["rarity"]]
	item["rarity"] -= 1
	item["subs"].clear()
	item["locks"].clear()
	fill(item)
	for i in gives.get("copies", 0):
		add(item["id"], gives["rarity"])
	shards[kind_of(item)] += back


# --- What they add up to ---

static func no_effects() -> Dictionary:
	return {"times": {}, "plus": {}, "weapons": {}, "special": {}}


## For TowerRules.gear: "times" and "plus" by upgrade, "weapons" by
## weapon/part, and "special" for everything else, unique effects by module id.
func effects() -> Dictionary:
	var all := no_effects()
	if not opened:
		return all
	for slot in slots():
		var item := find(equipped[slot])
		if item.is_empty():
			continue
		var kind := kind_in(slot)
		var main: String = GameSettings.TOWER_MODULE_KINDS[kind]["main"]
		all["times"][main] = all["times"].get(main, 1.0) * main_effect(item)
		for sub: Array in item["subs"].slice(0, subs_open(item)):
			var info: Dictionary = GameSettings.TOWER_MODULE_EFFECTS[kind][sub[0]]
			var amount: float = float(info["values"][sub[1]]) * float(info["to"][2])
			if is_assist(slot):
				amount *= assist_share(kind, "sub")
				if sub[0] in ["orbs", "multishot_targets", "bounce_targets"] or sub[0].ends_with("/quantity"):
					amount = floorf(amount + 0.0001) # there's no such thing as half an orb
			if info["to"][0] == "times":
				all["times"][info["to"][1]] = all["times"].get(info["to"][1], 1.0) * (1.0 + amount)
			else:
				var part: Dictionary = all[{"plus": "plus", "weapon": "weapons", "special": "special"}[info["to"][0]]]
				part[info["to"][1]] = part.get(info["to"][1], 0.0) + amount
		if unique_value(item) != 0.0:
			all["special"][item["id"]] = unique_value(item)
	return all


# --- Words for the screen ---

func title(item: Dictionary) -> String:
	return GameSettings.TOWER_MODULES[item["id"]]["name"]


func sub_text(kind: String, sub: Array) -> String:
	var info: Dictionary = GameSettings.TOWER_MODULE_EFFECTS[kind][sub[0]]
	return "%s %s" % [info["name"], info["format"] % str(info["values"][sub[1]]).trim_suffix(".0")]


func unique_text(item: Dictionary) -> String:
	var info: Dictionary = GameSettings.TOWER_MODULES[item["id"]]
	return info["tip"] % str(unique_value(item)).trim_suffix(".0") if info.has("tip") else ""

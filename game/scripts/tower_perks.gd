class_name TowerPerks
extends RefCounted
## The perks of one run of The Tower: when they're due, what's on offer, what
## has been taken and what that changes. TowerRules makes one and calls it;
## `rules` is passed in each time. The perks are TOWER_PERKS in game_settings.gd.

## Everything a saved run needs. taken: perk id -> how many; offer: the perks
## on offer now, which stay until one is taken; lend: the weapon that "Borrow a
## weapon" on that offer would give; loan: the one being borrowed.
var state := {}
## What upgrades and enemies are multiplied by, and what is added to upgrades.
var times := {}
var plus := {}
## The wave the next perk is due on, or -1 when there are none left.
var next_wave := -1


func _init() -> void:
	reset()


func reset() -> void:
	state = {"taken": {}, "offer": [], "lend": "", "loan": ""}
	times.clear()
	plus.clear()
	next_wave = -1


func save() -> Dictionary:
	return state.duplicate(true)


## Takes only what looks right from a save.
func load_state(rules: TowerRules, saved: Variant) -> void:
	reset()
	if saved is Dictionary:
		if saved.get("taken") is Dictionary:
			for id in saved["taken"]:
				if GameSettings.TOWER_PERKS.has(id) and saved["taken"][id] is int:
					state["taken"][id] = clampi(saved["taken"][id], 1, GameSettings.TOWER_PERKS[id]["most"])
		if saved.get("offer") is Array:
			state["offer"] = saved["offer"].filter(func(id: Variant) -> bool: return GameSettings.TOWER_PERKS.has(id))
		for key in ["lend", "loan"]:
			if GameSettings.TOWER_LOANS.has(saved.get(key)):
				state[key] = saved[key]
		if state["lend"] == "":
			state["offer"].erase("loan")
	refresh(rules)


# --- What they change ---

func count(id: String) -> int:
	return state["taken"].get(id, 0)


func total() -> int:
	var all := 0
	for id: String in state["taken"]:
		all += state["taken"][id]
	return all


func factor(what: String) -> float:
	return times.get(what, 1.0)


## 1 plus the Standard perk bonus research.
func standard_bonus(rules: TowerRules) -> float:
	return 1.0 + GameSettings.TOWER_LABS["perk_bonus"]["step"] * int(rules.labs.get("perk_bonus", 0))


## How much the good half of a trade-off is multiplied by.
func _trade_bonus(rules: TowerRules, id: String) -> float:
	var better: float = GameSettings.TOWER_LABS["improve_trades"]["step"] * int(rules.labs.get("improve_trades", 0))
	return 1.0 + better * (0.5 if GameSettings.TOWER_PERKS[id].has("half") else 1.0)


## A standard perk's effect with this many taken.
func standard_value(rules: TowerRules, id: String, taken: int) -> float:
	var info: Dictionary = GameSettings.TOWER_PERKS[id]
	if info.has("times"):
		return (1.0 + info["step"] * taken) * standard_bonus(rules) if taken > 0 else 1.0
	return info.get("step", 1.0) * taken * (1.0 if info.has("whole") else standard_bonus(rules))


## Works everything out again: after taking a perk, and as research finishes.
func refresh(rules: TowerRules) -> void:
	times.clear()
	plus.clear()
	for id: String in state["taken"]:
		var info: Dictionary = GameSettings.TOWER_PERKS[id]
		for what: String in info.get("times", []):
			_multiply(what, standard_value(rules, id, count(id)))
		for what: String in info.get("plus", []):
			plus[what] = plus.get(what, 0.0) + standard_value(rules, id, count(id))
		for what: String in info.get("good", {}):
			_multiply(what, info["good"][what] * _trade_bonus(rules, id))
		for what: String in info.get("cut", {}):
			_multiply(what, 1.0 - info["cut"][what] * _trade_bonus(rules, id))
		for what: String in info.get("bad", {}):
			_multiply(what, info["bad"][what])
	next_wave = due_wave(rules, total() + 1) if not _available(rules, "").is_empty() else -1


func _multiply(what: String, by: float) -> void:
	times[what] = times.get(what, 1.0) * by


## Added to the top game speed.
func extra_speed(rules: TowerRules) -> float:
	return standard_value(rules, "speed", count("speed"))


# --- When they come ---

func unlocked(rules: TowerRules) -> bool:
	return int(rules.labs.get("unlock_perks", 0)) > 0


## The wave that perk number `number` of a run is due on.
func due_wave(rules: TowerRules, number: int) -> int:
	var share := 1.0 - standard_value(rules, "perk_waves", count("perk_waves"))
	var wave := 0
	for i in number:
		wave += maxi(1, floori((GameSettings.tower_perk_wait(i + 1) - int(rules.labs.get("waves_required", 0))) * share + 0.0001))
	return wave


func step(rules: TowerRules, events: Array[TowerRules.Event]) -> void:
	if not unlocked(rules):
		return
	if state["offer"].is_empty():
		if next_wave < 0 or rules.wave < next_wave:
			return
		_make_offer(rules)
		events.append(TowerRules.Event.PERK)
	if rules.perk_plan.get("auto", false) and int(rules.labs.get("auto_perk", 0)) > 0:
		take(rules, _auto_choice(rules))


## The highest on offer in the player's ranking, or else the first.
func _auto_choice(rules: TowerRules) -> String:
	for id: String in rules.perk_plan.get("ranking", []):
		if state["offer"].has(id):
			return id
	return state["offer"][0]


## The perks of a kind ("" for all) that could be offered now.
func _available(rules: TowerRules, kind: String) -> Array:
	return GameSettings.TOWER_PERKS.keys().filter(func(id: String) -> bool:
		var info: Dictionary = GameSettings.TOWER_PERKS[id]
		return (kind == "" or info["kind"] == kind) and count(id) < info["most"] and not rules.perk_plan.get("banned", []).has(id) \
			and (not info.has("weapon") or rules.ultimates.has(info["weapon"])) and (not info.has("needs_open") or rules.is_open(info["needs_open"])) and (id != "loan" or not _to_lend(rules).is_empty()))


func _to_lend(rules: TowerRules) -> Array:
	return GameSettings.TOWER_LOANS.keys().filter(func(id: String) -> bool: return not rules.ultimates.has(id))


func _make_offer(rules: TowerRules) -> void:
	var offer: Array = state["offer"]
	var number := total() # how many offers came before this one
	var chosen: Array = rules.perk_plan.get("first", [])
	if number < mini(chosen.size(), int(rules.labs.get("first_perk", 0))) and _available(rules, "").has(chosen[number]):
		offer.append(chosen[number])
	while offer.size() < GameSettings.TOWER_PERK_CHOICES + int(rules.labs.get("perk_options", 0)):
		var pools := {}
		for kind: String in GameSettings.TOWER_PERK_KINDS:
			var pool := _available(rules, kind).filter(func(id: String) -> bool: return not offer.has(id))
			if not pool.is_empty():
				pools[kind] = pool
		if pools.is_empty():
			break
		var shares: Dictionary = GameSettings.TOWER_PERK_SHARES if pools.has("weapon") else GameSettings.TOWER_PERK_NO_WEAPON
		var roll := rules._rng.randf() * 100.0
		var picked: String = pools.keys()[0] # if its kind has run out
		for kind: String in shares:
			roll -= shares[kind]
			if roll < 0.0:
				picked = kind if pools.has(kind) else picked
				break
		offer.append(pools[picked][rules._rng.randi_range(0, pools[picked].size() - 1)])
	if offer.has("loan"):
		var lend := _to_lend(rules)
		state["lend"] = lend[rules._rng.randi_range(0, lend.size() - 1)]


## Takes one of the perks on offer.
func take(rules: TowerRules, id: String) -> bool:
	if not state["offer"].has(id):
		return false
	var before := rules.value("health")
	state["taken"][id] = count(id) + 1
	if id == "loan":
		state["loan"] = state["lend"]
	state["offer"].clear()
	state["lend"] = ""
	refresh(rules)
	# More health also fills up by the amount gained.
	var most := rules.most_health() if rules.health > before + 0.01 else rules.value("health")
	rules.health = minf(most, rules.health + maxf(0.0, rules.value("health") - before))
	return true


# --- Words for the screens ---

func title(id: String) -> String:
	if id == "loan" and (state["lend"] != "" or state["loan"] != ""):
		return "Borrow %s" % GameSettings.TOWER_ULTIMATES[state["lend"] if state["lend"] != "" else state["loan"]]["name"]
	return GameSettings.TOWER_PERKS[id]["name"]


## What a perk does with this many taken.
func text(rules: TowerRules, id: String, taken: int) -> String:
	var info: Dictionary = GameSettings.TOWER_PERKS[id]
	if info["kind"] == "trade":
		if info.has("good"):
			return info["tip"] % _number(info["good"].values()[0] * _trade_bonus(rules, id))
		if info.has("cut"):
			return info["tip"] % (_number(info["cut"].values()[0] * _trade_bonus(rules, id) * 100.0) + "%")
		return info["tip"]
	if info.has("tip"):
		return info["tip"]
	var amount := standard_value(rules, id, taken)
	if id == "perk_waves":
		return "%s%% fewer waves" % _number(amount * 100.0)
	if id == "speed":
		return "Up to ×%s for this run" % _number(GameSettings.TOWER_SPEEDS.back() + amount)
	if info.has("whole"):
		return "+%d" % roundi(amount)
	return "×%.2f" % amount if info.has("times") else "+%s%%" % _number(amount * 100.0)


func _number(value: float) -> String:
	return ("%.2f" % value).trim_suffix("0").trim_suffix("0").trim_suffix(".")

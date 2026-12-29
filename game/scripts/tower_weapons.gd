class_name TowerWeapons
extends RefCounted
## The ultimate weapons during a run of The Tower: their timers, what they do
## and the on/off switch. TowerRules makes one and calls it; `rules` is passed
## in each time. The numbers are TOWER_ULTIMATES in game_settings.gd.

const FUSED: Array[String] = ["reaper", "goldrush", "well"]
const FIELD_EDGE := 520.0 # pixels from the tower: past the corners of the play area

## Everything a saved run needs. waits: seconds until each weapon fires again;
## times: seconds it's still working; off: switched off.
var state := {}
## Seekers in the air: pos, target, damage, time (left). Like bolts, they aren't saved.
var seekers: Array[Dictionary] = []
## For the board to draw, from the last step.
var just_arcs: Array[Dictionary] = [] # from, to
var just_blasts: Array[Vector2] = []
var just_pops: Array[Dictionary] = [] # Seekers that hit: pos, size

var _stolen := {} # weapon id -> levels Gremlins have taken


func _init() -> void:
	reset()


func reset() -> void:
	state = {"waits": {}, "times": {}, "off": [], "mines": [], "pool": 0.0, "ring": -1.0, "marks": 0, "mark_wait": 0.0,
		"mark_rings": [], "well": Vector2.ZERO, "well_two": Vector2.INF, "well_three": Vector2.INF, "well_tick": 0.0, "light_wait": 0.0, "aegis_wave": 0, "tick": 0.0, "charges": 0, "turn": 0.0, "cover": 0.0, "barrage": 0, "grown": 0, "stored": 0, "mine_turn": 0.0,
		"mires": 0, "rush": 0, "rush_kills": 0, "rush_cash": 0.0, "rush_coins": 0.0}
	seekers.clear()
	_stolen.clear()
	clear_drawing()


func clear_drawing() -> void:
	just_arcs.clear()
	just_blasts.clear()
	just_pops.clear()


func save() -> Dictionary:
	return state.duplicate(true)


## Takes only what looks right from a save.
func load_state(saved: Variant) -> void:
	reset()
	if not saved is Dictionary:
		return
	for key: String in state:
		if typeof(saved.get(key)) == typeof(state[key]):
			state[key] = saved[key].duplicate(true) if saved[key] is Dictionary or saved[key] is Array else saved[key]
	state["mines"] = state["mines"].filter(func(mine: Variant) -> bool: return mine is Dictionary and mine.get("slot") is int and mine.get("ring") is int and mine.get("angle") is float and mine.get("charge") is float)
	state["mark_rings"] = state["mark_rings"].filter(func(ring: Variant) -> bool: return ring is float)
	for part in ["waits", "times"]:
		for id in state[part].keys():
			if not GameSettings.TOWER_ULTIMATES.has(id) or not (state[part][id] is float or state[part][id] is int):
				state[part].erase(id)


# --- Levels ---

func owns(rules: TowerRules, id: String) -> bool:
	return rules.armoury().has(id)


## Owned, switched on, and not shut down by Gremlins.
func is_on(rules: TowerRules, id: String) -> bool:
	return owns(rules, id) and not state["off"].has(id) and _stolen.get(id, 0) <= _total(rules, id)


func _total(rules: TowerRules, id: String) -> int:
	var total := 0
	for part: String in rules.armoury()[id]:
		total += int(rules.armoury()[id][part])
	return total


## A part's level, less what Gremlins have taken: always from the highest.
func level(rules: TowerRules, id: String, part: String) -> int:
	var owned: Dictionary = rules.armoury()[id]
	var stolen: int = _stolen.get(id, 0)
	if stolen == 0:
		return int(owned.get(part, 0))
	var levels := {}
	for each: String in GameSettings.TOWER_ULTIMATES[id]["parts"]:
		levels[each] = int(owned.get(each, 0))
	for i in mini(stolen, _total(rules, id)):
		var top: String = levels.keys()[0]
		for each: String in levels:
			if levels[each] > levels[top]:
				top = each
		levels[top] -= 1
	return levels[part]


func amount(rules: TowerRules, id: String, part: String) -> float:
	if part == "cooldown" and is_fused(rules, id):
		var total := 0.0
		for each: String in FUSED:
			total += _own_amount(rules, each, part)
		return maxf(GameSettings.TOWER_LEAST_WAIT["all"], total / FUSED.size() + rules.special("three_as_one"))
	return _own_amount(rules, id, part)


## Whether a weapon's plus works: you own them all, and it's on.
func has_plus(rules: TowerRules, id: String) -> bool:
	return rules.ultimates.size() == GameSettings.TOWER_ULTIMATES.size() and is_on(rules, id)


func plus(rules: TowerRules, id: String) -> float:
	return GameSettings.tower_ultimate_value(id, "plus", int(rules.pluses.get(id, 0)))


## With its modules and perk, but on its own.
func _own_amount(rules: TowerRules, id: String, part: String) -> float:
	var value: float = GameSettings.tower_ultimate_value(id, part, level(rules, id, part)) + rules.gear["weapons"].get(id + "/" + part, 0.0)
	if GameSettings.TOWER_WEAPON_LABS.has(id + "/" + part):
		value += rules.lab_amount(GameSettings.TOWER_WEAPON_LABS[id + "/" + part])
	if rules.perks.count("w_" + id) > 0: # a perk
		match [id, part]:
			["seekers", "quantity"]:
				value += 4.0
			["reaper", "quantity"]:
				value += 1.0
			["slowfield", "duration"]:
				value += 5.0
			["well", "duration"]:
				value += 12.0
			["goldrush", "bonus"], ["lights", "bonus"]:
				value *= 1.5
			["arc", "damage"]:
				value *= 2.0
	if part == "cooldown":
		value = maxf(GameSettings.TOWER_LEAST_WAIT.get(id, GameSettings.TOWER_LEAST_WAIT["all"]), value)
	elif part == "slow":
		value = minf(GameSettings.TOWER_SLOW_MOST, value)
	return value


## Three as one: these fire together once all three are owned.
func is_fused(rules: TowerRules, id: String) -> bool:
	return rules.has_special("three_as_one") and id in FUSED and FUSED.all(func(each: String) -> bool: return owns(rules, each))


## Quick parcel: takes seconds off every wait but Mire's.
func hurry(seconds: float) -> void:
	for id: String in state["waits"]:
		if id != "mire":
			state["waits"][id] = maxf(0.0, state["waits"][id] - seconds)


## What a weapon's hit does: its multiplier x Damage x the average critical hit.
func damage(rules: TowerRules, id: String) -> float:
	return strike(rules, id, amount(rules, id, "damage"))


func strike(rules: TowerRules, id: String, times: float) -> float:
	var hit := times * rules.value("damage") * float(rules.gear["times"].get("ultimate", 1.0)) * (1.0 + rules.value("crit_factor") * rules.value("crit_chance")) \
		* (1.0 + rules.value("super_factor") * rules.value("super_chance") * rules.value("crit_chance"))
	hit *= rules.power_times("w_all") * (1.0 + TowerRelics.share(rules.relics, "ultimate"))
	if id in ["arc", "seekers", "reaper", "mines", "mire"]:
		hit *= rules.power_times("w_" + id)
	if id in ["seekers", "mines", "mire", "ember"] and rules.cards.has("area_of_effect"):
		hit *= 1.0 + rules.card_value("area_of_effect")
	if rules.has_mastery("super_tower") and rules.is_super(): # Super weapons
		hit *= maxf(1.0, GameSettings.TOWER_SUPER_SHARE * rules.card_value("super_tower"))
	return hit


func time_left(id: String) -> float:
	return state["times"].get(id, 0.0)


func wait_left(id: String) -> float:
	return state["waits"].get(id, 0.0)


## Switches a weapon on or off. Switching on starts its wait again.
func toggle(rules: TowerRules, id: String) -> bool:
	if not owns(rules, id):
		return false
	if state["off"].has(id):
		state["off"].erase(id)
	else:
		state["off"].append(id)
		state["times"].erase(id)
		_stop(id)
	state["waits"].erase(id)
	return true


## Clears away what a weapon has left on the field.
func _stop(id: String) -> void:
	match id:
		"seekers":
			seekers.clear()
		"mines":
			state["mines"].clear()
		"reaper":
			state["ring"] = -1.0
			state["pool"] = 0.0
			state["marks"] = 0
			state["mark_rings"].clear()
		"aegis":
			state["charges"] = 0


## Adds up what the Gremlins on screen have taken.
func count_stolen(rules: TowerRules) -> void:
	_stolen.clear()
	for enemy in rules.enemies:
		for id: String in enemy.get("stolen", []):
			_stolen[id] = _stolen.get(id, 0) + 1


## A Gremlin's hit: a level from a random weapon that still works.
func steal(rules: TowerRules, gremlin: Dictionary) -> void:
	var working := rules.armoury().keys().filter(func(id: String) -> bool: return is_on(rules, id))
	if working.is_empty():
		return
	gremlin.get_or_add("stolen", []).append(working[rules._rng.randi_range(0, working.size() - 1)])
	count_stolen(rules)


# --- Every step ---

func step(rules: TowerRules, delta: float, events: Array[TowerRules.Event]) -> void:
	state["turn"] = fmod(state["turn"] + GameSettings.TOWER_LIGHT_TURN * delta, TAU)
	var together := FUSED.filter(func(id: String) -> bool: return is_fused(rules, id) and state["waits"].has(id))
	for id: String in together: # they share the shortest wait
		state["waits"][id] = together.map(func(each: String) -> float: return state["waits"][each]).min()
	for id: String in rules.armoury():
		if state["times"].has(id):
			if id == "well" and state["times"][id] <= delta:
				_close_wells(rules, events)
			state["times"][id] -= delta
			if state["times"][id] <= 0.0:
				state["times"].erase(id)
				if id == "goldrush":
					_end_rush(rules)
		if not is_on(rules, id):
			continue
		if GameSettings.TOWER_ULTIMATES[id]["parts"].has("cooldown"):
			# It waits once before its first use, then the wait starts again at once.
			state["waits"][id] = state["waits"].get(id, amount(rules, id, "cooldown")) - delta
			if state["waits"][id] <= 0.0:
				state["waits"][id] += amount(rules, id, "cooldown")
				if id == "well":
					_close_wells(rules, events) # if the last ones are still open
				_fire(rules, id)
				events.append(TowerRules.Event.WEAPON)
	if rules.has_special("welcome_mat") and owns(rules, "mines"):
		_welcome(rules, events)
	_step_cover(rules, delta)
	_step_light_seekers(rules, delta)
	_step_seekers(rules, delta, events)
	_step_mines(rules, delta, events)
	_step_reaper(rules, delta, events)
	_step_mire(rules, delta, events)
	_step_wells(rules, delta, events)


## Welcome mat: mines fired at big enemies as they come into range.
func _welcome(rules: TowerRules, events: Array[TowerRules.Event]) -> void:
	for enemy: Dictionary in rules.enemies.duplicate():
		if rules._group(enemy) == "normal" or enemy.has("welcomed") or rules._distance(enemy) > rules.value("range"):
			continue
		enemy["welcomed"] = true
		if rules._group(enemy) == "elite" and rules._rng.randf() >= GameSettings.TOWER_WELCOME_ELITES:
			continue
		for i in int(rules.special("welcome_mat")):
			_blast(rules, enemy["pos"], 0.0, events)


func _fire(rules: TowerRules, id: String) -> void:
	match id:
		"seekers":
			_launch(rules, int(amount(rules, id, "quantity")), damage(rules, id))
		"mines":
			# Mines still there keep their place and their charge. New ones fill the gaps.
			var count := int(amount(rules, id, "quantity"))
			for ring in 2 if rules.perks.count("w_mines") > 0 else 1: # a perk adds the second
				for slot in count:
					if not state["mines"].any(func(mine: Dictionary) -> bool: return mine["slot"] == slot and mine["ring"] == ring):
						state["mines"].append({"slot": slot, "ring": ring, "angle": state["mine_turn"] + TAU * (slot + 0.5 * ring) / count, "charge": 0.0})
		"reaper":
			state["marks"] += int(amount(rules, id, "quantity"))
			state["stored"] = state["stored"] + 1 if state["pool"] > 0.0 else 1 # how many uses are in it
			state["pool"] += damage(rules, id)
		"well":
			var angle := rules._rng.randf() * TAU
			var nearest := rules._nearest_in_range()
			if not nearest.is_empty():
				angle = (nearest["pos"] - rules.centre()).angle()
			state["well"] = rules.centre() + Vector2.from_angle(angle) * well_distance(rules)
			state["well_two"] = rules.centre() * 2.0 - state["well"] # on the other side
			state["well_three"] = rules.centre() + (state["well"] - rules.centre()).orthogonal()
			state["times"][id] = amount(rules, id, "duration")
		"mire":
			state["mires"] += 1
			state["times"][id] = amount(rules, id, "duration")
		"goldrush":
			_end_rush(rules) # if the last one is still on
			state["rush"] += 1
			state["times"][id] = amount(rules, id, "duration")
		"aegis":
			state["charges"] += 1
			state["aegis_wave"] = rules.wave
		_:
			state["times"][id] = amount(rules, id, "duration")


func _launch(rules: TowerRules, count: int, strike: float) -> void:
	for i in count:
		seekers.append({"pos": rules.centre() + Vector2.from_angle(TAU * i / count) * 30.0, "target": {}, "damage": strike,
			"time": GameSettings.TOWER_SEEKER_TIME + rules.lab_amount("seeker_time")})


## The Seeker barrage: once a run, or again after some waves with research.
func can_barrage(rules: TowerRules) -> bool:
	if rules.over or rules.is_sprinting() or int(rules.labs.get("barrage", 0)) == 0 or not is_on(rules, "seekers"):
		return false
	var wait: int = GameSettings.TOWER_BARRAGE_WAVES[int(rules.labs.get("barrage_again", 0))]
	return state["barrage"] == 0 or wait > 0 and rules.wave - state["barrage"] >= wait


func barrage(rules: TowerRules) -> bool:
	if not can_barrage(rules):
		return false
	state["barrage"] = rules.wave
	_launch(rules, int(rules.lab_amount("barrage_size")), damage(rules, "seekers"))
	return true


## `critical` can come from the Ultimate crit card. `mission` counts it if it beats the enemy.
func _hit(rules: TowerRules, enemy: Dictionary, strike: float, events: Array[TowerRules.Event], mission := "") -> void:
	var critical := rules.cards.has("ultimate_crit") and rules._rng.randf() < rules.card_value("ultimate_crit") + rules.mastery("ultimate_crit")
	rules._damage_enemy(enemy, strike * light(rules, enemy) * rules.bots.weapon_echo(rules, enemy) * (rules.value("crit_factor") if critical else 1.0), critical, events)
	if mission != "" and enemy["health"] <= 0.0:
		rules._note(mission)


## Slow charge adds damage for each second of `charge`, and Charge jump more
## seconds for each time this enemy has been hit before.
func _blast(rules: TowerRules, at: Vector2, charge: float, events: Array[TowerRules.Event]) -> Array[Dictionary]:
	var strike := damage(rules, "mines")
	var growth := plus(rules, "mines") if has_plus(rules, "mines") else 0.0
	var reach := blast_reach(rules)
	just_blasts.append(at)
	var caught: Array[Dictionary] = []
	for enemy: Dictionary in rules.enemies.duplicate():
		if enemy["pos"].distance_to(at) <= reach + enemy["size"]:
			caught.append(enemy)
			var hits: int = enemy.get("mine_hits", 0)
			enemy["mine_hits"] = hits + 1
			rules._note("spark_hit")
			_hit(rules, enemy, strike * (1.0 + growth * (charge + rules.lab_amount("spark_jump") * hits)), events, "spark_mine")
			if int(rules.labs.get("spark_stun", 0)) > 0:
				enemy["held"] = maxf(enemy.get("held", 0.0), GameSettings.TOWER_MINE_HOLD * (0.5 if rules._group(enemy) == "fleet" else 1.0))
	return caught


func _step_seekers(rules: TowerRules, delta: float, events: Array[TowerRules.Event]) -> void:
	for i in range(seekers.size() - 1, -1, -1):
		var seeker := seekers[i]
		seeker["time"] -= delta
		if seeker["time"] <= 0.0:
			seekers.remove_at(i)
			continue
		if seeker["target"].get("health", 0.0) <= 0.0:
			if rules.enemies.is_empty():
				continue # it waits for something to chase
			seeker["target"] = rules.enemies[rules._rng.randi_range(0, rules.enemies.size() - 1)]
		var target: Dictionary = seeker["target"]
		seeker["pos"] = seeker["pos"].move_toward(target["pos"], GameSettings.TOWER_SEEKER_SPEED * delta)
		if seeker["pos"].distance_to(target["pos"]) <= target["size"]:
			seekers.remove_at(i)
			_seeker_hit(rules, seeker, events)


## Explosions only hurt the enemies around once they're researched. Each hit
## makes the next one on the same enemy stronger, with research.
func _seeker_hit(rules: TowerRules, seeker: Dictionary, events: Array[TowerRules.Event]) -> void:
	var target: Dictionary = seeker["target"]
	var reach := rules.lab_amount("seeker_radius") * GameSettings.TOWER_METRE * (1.0 + rules.mastery("area_of_effect")) if int(rules.labs.get("seeker_blast", 0)) > 0 else 0.0
	var amplify := rules.lab_amount("seeker_amplify") if int(rules.labs.get("seeker_amplify", 0)) > 0 else 0.0
	just_pops.append({"pos": seeker["pos"], "size": maxf(12.0, reach)})
	for enemy: Dictionary in rules.enemies.duplicate():
		if is_same(enemy, target) or reach > 0.0 and enemy["pos"].distance_to(seeker["pos"]) <= reach + enemy["size"]:
			_hit(rules, enemy, seeker["damage"] * (1.0 + amplify * enemy.get("seekers", 0)), events, "seekers")
	target["seekers"] = target.get("seekers", 0) + 1
	rules._note_best("seeker_hits", target["seekers"])


## Cover fire: Seekers' plus.
func _step_cover(rules: TowerRules, delta: float) -> void:
	if not has_plus(rules, "seekers"):
		return
	state["cover"] += delta
	if state["cover"] >= plus(rules, "seekers"):
		state["cover"] = 0.0
		_launch(rules, 1, damage(rules, "seekers"))


## Research: Searchlights bring Seekers of their own.
func _step_light_seekers(rules: TowerRules, delta: float) -> void:
	if int(rules.labs.get("light_seekers", 0)) == 0 or not is_on(rules, "lights"):
		return
	state["light_wait"] += delta
	if state["light_wait"] >= rules.lab_amount("light_seekers"):
		state["light_wait"] = 0.0
		_launch(rules, 1, strike(rules, "seekers", amount(rules, "seekers", "damage") if owns(rules, "seekers") else GameSettings.TOWER_LIGHT_SEEKER))


func _step_mines(rules: TowerRules, delta: float, events: Array[TowerRules.Event]) -> void:
	if not is_on(rules, "mines"):
		return
	var spin := deg_to_rad(GameSettings.TOWER_MINE_SPIN + rules.lab_amount("spark_spin")) * delta
	state["mine_turn"] = fmod(state["mine_turn"] + spin, TAU)
	for i in range(state["mines"].size() - 1, -1, -1):
		state["mines"][i]["angle"] = fmod(state["mines"][i]["angle"] + spin, TAU)
		state["mines"][i]["charge"] += delta
		var mine := mine_at(rules, state["mines"][i])
		if not rules.enemies.any(func(enemy: Dictionary) -> bool: return enemy["pos"].distance_to(mine) <= enemy["size"] + 7.0):
			continue
		var charge: float = state["mines"][i]["charge"]
		state["mines"].remove_at(i)
		_blast(rules, mine, charge, events)


func mine_at(rules: TowerRules, mine: Dictionary) -> Vector2:
	return rules.centre() + Vector2.from_angle(mine["angle"]) * GameSettings.TOWER_MINE_REACH * (1.6 if mine["ring"] == 1 else 1.0)


## How far a Spark mine's blast reaches.
func blast_reach(rules: TowerRules) -> float:
	return GameSettings.TOWER_BLAST + rules.lab_amount("spark_blast") * GameSettings.TOWER_METRE


## Marking waves first, one at a time, then the damage: a ring that sweeps out
## again and again until its pool is spent.
func _step_reaper(rules: TowerRules, delta: float, events: Array[TowerRules.Event]) -> void:
	if not is_on(rules, "reaper"):
		return
	if state["marks"] > 0:
		state["mark_wait"] -= delta
		if state["mark_wait"] <= 0.0:
			state["mark_wait"] = GameSettings.TOWER_MARK_GAP
			state["marks"] -= 1
			state["mark_rings"].append(0.0)
	var rings: Array = state["mark_rings"]
	for i in range(rings.size() - 1, -1, -1):
		var before: float = rings[i]
		rings[i] += GameSettings.TOWER_REAPER_SPEED * delta
		for enemy in _swept(rules, before, rings[i]):
			enemy["marked"] = true
			enemy["marks"] = enemy.get("marks", 0) + 1
			rules._note("reaper_hit")
			if has_plus(rules, "reaper"): # Gathering wave
				state["pool"] += plus(rules, "reaper") * damage(rules, "reaper")
		if rings[i] > FIELD_EDGE * rules.arena():
			rings.remove_at(i)
	if state["ring"] < 0.0:
		if state["pool"] <= 0.0 or state["marks"] > 0 or not rings.is_empty() or rules.enemies.is_empty():
			return
		state["ring"] = 0.0
	var from: float = state["ring"]
	state["ring"] += GameSettings.TOWER_REAPER_SPEED * delta
	for enemy in _swept(rules, from, state["ring"]):
		var full: float = enemy["health"]
		var times: float = 1.0 + rules.lab_amount("reaper_amplify") * enemy.get("marks", 0)
		var spent_by := times * light(rules, enemy) * rules.bots.weapon_echo(rules, enemy) # bonuses make the pool last longer
		enemy["marked"] = true
		rules._note("reaper_hit")
		_hit(rules, enemy, minf(state["pool"] * times, full / (1.0 - GameSettings.TOWER_BULWARK_BLOCK)), events, "reaper")
		state["pool"] = maxf(0.0, state["pool"] - (full - maxf(0.0, enemy["health"])) / spent_by)
		if enemy["health"] > 0.0: # it took everything
			state["pool"] = 0.0
			if not enemy.has("marks"):
				enemy.erase("marked") # only the ones it beats count
		if state["pool"] <= 0.0:
			break
	if state["ring"] > rules.value("range") or state["pool"] <= 0.0: # it stays inside the range, and starts again
		state["ring"] = -1.0


## The share that marked enemies you've beaten have added to health this run.
func health_bonus(rules: TowerRules) -> float:
	return minf(state["grown"] * GameSettings.TOWER_MARK_HEALTH, rules.lab_amount("reaper_health"))


## The enemies a growing ring has just passed over.
func _swept(rules: TowerRules, from: float, to: float) -> Array[Dictionary]:
	return rules.enemies.filter(func(enemy: Dictionary) -> bool:
		var distance: float = enemy["pos"].distance_to(rules.centre())
		return distance >= from and distance < to)


func _step_mire(rules: TowerRules, delta: float, events: Array[TowerRules.Event]) -> void:
	if time_left("mire") <= 0.0 or not is_on(rules, "mire"):
		return
	for enemy in rules.enemies:
		if not in_mire(rules, enemy):
			enemy.erase("mired")
		elif enemy.get("mired", 0) != state["mires"]: # it walked in, or this is a new Mire
			enemy["mired"] = state["mires"]
			if int(rules.labs.get("mire_stun", 0)) > 0 and rules._rng.randf() < rules.lab_amount("mire_stun_chance"):
				enemy["held"] = maxf(enemy.get("held", 0.0), rules.lab_amount("mire_stun_time") * (0.5 if rules._group(enemy) == "fleet" else 1.0))
	state["tick"] -= delta
	if state["tick"] > 0.0:
		return
	state["tick"] = 1.0
	var strike := damage(rules, "mire")
	var growth := 1.0 + (plus(rules, "mire") if has_plus(rules, "mire") else GameSettings.TOWER_MIRE_GROWTH)
	for enemy: Dictionary in rules.enemies.duplicate():
		if in_mire(rules, enemy):
			var before: int = enemy.get("mire_hits", 0) # which also marks it as poisoned
			enemy["mire_hits"] = before + 1
			if before == 0:
				rules._note("mire")
			_hit(rules, enemy, strike * (growth * before if before > 0 else 1.0) * mire_rend(rules, enemy), events)


func in_mire(rules: TowerRules, enemy: Dictionary) -> bool:
	return time_left("mire") > 0.0 and is_on(rules, "mire") and enemy["pos"].distance_to(rules.centre()) <= mire_reach(rules) + enemy["size"]


## Mire rend: what the Rend armour on an enemy does to the Mire's damage.
func mire_rend(rules: TowerRules, enemy: Dictionary) -> float:
	var kind: String = "splitter" if enemy["kind"] == "shard" else enemy["kind"]
	if GameSettings.TOWER_MIRE_KINDS.find(kind) > int(rules.labs.get("mire_kinds", 0)):
		return 1.0
	return 1.0 + (rules.rend(enemy) - 1.0) * rules.lab_amount("mire_rend")


func mire_reach(rules: TowerRules) -> float:
	return (GameSettings.TOWER_MIRE_REACH + rules.lab_amount("mire_size") * GameSettings.TOWER_METRE) * (1.5 if rules.perks.count("w_mire") > 0 else 1.0) * (1.0 + rules.mastery("area_of_effect")) * rules.vault.get("mire_size", 100) / 100.0


# --- What the rules ask about ---

## Storm arc: called for each bolt that hits.
func bolt_hit(rules: TowerRules, struck: Dictionary, events: Array[TowerRules.Event]) -> void:
	if not is_on(rules, "arc") or rules._rng.randf() >= amount(rules, "arc", "chance"):
		return
	var strike := damage(rules, "arc")
	var from: Vector2 = struck["pos"]
	var near := rules.enemies.filter(func(enemy: Dictionary) -> bool: return enemy["pos"].distance_to(from) <= GameSettings.TOWER_ARC_REACH)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pos"].distance_squared_to(from) < b["pos"].distance_squared_to(from))
	for enemy: Dictionary in near.slice(0, int(amount(rules, "arc", "quantity"))):
		just_arcs.append({"from": from, "to": enemy["pos"]})
		if rules.has_special("static_charge"):
			enemy["shock"] = mini(int(rules.special("static_charge")), enemy.get("shock", 0) + 1)
		_arc_hit(rules, enemy, strike, events)


func _arc_hit(rules: TowerRules, enemy: Dictionary, strike: float, events: Array[TowerRules.Event]) -> void:
	if enemy["kind"] == "splitter" or enemy["kind"] == "shard": # Splitter arc
		strike *= 1.0 + rules.lab_amount("arc_splitter") * enemy.get("arcs", 0)
		enemy["arcs"] = enemy.get("arcs", 0) + 1
	var before: float = enemy["health"]
	rules._note("arc")
	_hit(rules, enemy, strike, events)
	if enemy["health"] > 0.0 and has_plus(rules, "arc") and enemy.get("claps", 0) < GameSettings.TOWER_THUNDERCLAPS and rules._rng.randf() < amount(rules, "arc", "chance"):
		enemy["claps"] = enemy.get("claps", 0) + 1
		rules._damage_enemy(enemy, plus(rules, "arc") * rules.enemy_health(), false, events)
	if enemy["health"] <= 0.0:
		return
	enemy["arc_lost"] = enemy.get("arc_lost", 0.0) + (before - enemy["health"]) / enemy["max_health"]
	if int(rules.labs.get("arc_shock", 0)) > 0 and rules._rng.randf() < rules.lab_amount("arc_shock_chance"):
		enemy["shocked"] = true


## Weakening arc: what an enemy's hits are multiplied by.
func weakened(rules: TowerRules, enemy: Dictionary) -> float:
	var steps := floorf(enemy.get("arc_lost", 0.0) / GameSettings.TOWER_ARC_WEAKEN[0] + 0.000001)
	return 1.0 - minf(steps * GameSettings.TOWER_ARC_WEAKEN[1], rules.lab_amount("arc_weaken"))


## Searchlights and bots: what damage to this enemy is multiplied by.
func light(rules: TowerRules, enemy: Dictionary) -> float:
	return _searchlight(rules, enemy) * rules.bots.light(rules, enemy)


func _searchlight(rules: TowerRules, enemy: Dictionary) -> float:
	if not is_on(rules, "lights"):
		return 1.0
	if not in_light(rules, enemy):
		return _watched(rules, enemy)
	var far := plus(rules, "lights") * rules.value("damage_metre") * rules.metres_to(enemy) if has_plus(rules, "lights") else 0.0 # Long beam
	return amount(rules, "lights", "bonus") * rules.power_times("w_lights") * (1.0 + far) * _watched(rules, enemy)


func in_light(rules: TowerRules, enemy: Dictionary) -> bool:
	if not is_on(rules, "lights"):
		return false
	var angle: float = (enemy["pos"] - rules.centre()).angle()
	var half := deg_to_rad(amount(rules, "lights", "angle")) / 2.0
	for middle in light_angles(rules):
		if absf(angle_difference(middle, angle)) <= half:
			return true
	return false


## The Overlord that Watchful eye follows, or {}.
func _watched_boss(rules: TowerRules) -> Dictionary:
	if rules.has_special("watchful_eye"):
		for enemy in rules.enemies:
			if enemy["kind"] == "boss" and rules._distance(enemy) <= rules.value("range"):
				return enemy
	return {}


## What damage is multiplied by near that Overlord.
func _watched(rules: TowerRules, enemy: Dictionary) -> float:
	var boss := _watched_boss(rules)
	if boss.is_empty() or is_same(boss, enemy) or boss["pos"].distance_to(enemy["pos"]) > GameSettings.TOWER_EYE_REACH:
		return 1.0
	return rules.special("watchful_eye")


## Where the middle of each light points.
func light_angles(rules: TowerRules) -> Array[float]:
	var angles: Array[float] = []
	var count := int(amount(rules, "lights", "quantity"))
	for i in count:
		angles.append(state["turn"] + TAU * i / count)
	var boss := _watched_boss(rules)
	if not boss.is_empty() and not angles.is_empty():
		angles[0] = (boss["pos"] - rules.centre()).angle()
	return angles


## Time field: what an enemy's speed is multiplied by.
func pace(rules: TowerRules, enemy: Dictionary) -> float:
	var bog := 1.0 - GameSettings.TOWER_MIRE_SLOW if enemy.has("mire_hits") and in_mire(rules, enemy) else 1.0
	if not in_field(rules, enemy):
		return bog
	var part := 0.5 if rules._group(enemy) == "fleet" else 1.0
	var speed := 1.0 - amount(rules, "slowfield", "slow") * part
	if has_plus(rules, "slowfield"): # Merry-go-round has a slow of its own
		speed *= 1.0 - GameSettings.TOWER_SPIRAL_SLOW[int(rules.pluses.get("slowfield", 0))] * part
	return speed * bog


## Whether Time field is working.
func field_on(rules: TowerRules) -> bool:
	return time_left("slowfield") > 0.0 and is_on(rules, "slowfield")


## How far Time field reaches: research takes it past the tower's range.
func field_reach(rules: TowerRules) -> float:
	return rules.value("range") + rules.lab_amount("field_range") * GameSettings.TOWER_METRE


func in_field(rules: TowerRules, enemy: Dictionary) -> bool:
	return field_on(rules) and rules._distance(enemy) <= field_reach(rules)


## Merry-go-round: turns an enemy in Time field round the tower.
func spin(rules: TowerRules, enemy: Dictionary, delta: float) -> void:
	if has_plus(rules, "slowfield") and in_field(rules, enemy):
		enemy["pos"] = rules.centre() + (enemy["pos"] - rules.centre()).rotated(plus(rules, "slowfield") / 2.0 * delta)


## The share of a hit that gets past Time field's shelter.
func sheltered(rules: TowerRules) -> float:
	return 1.0 - rules.lab_amount("field_guard_more") if int(rules.labs.get("field_guard", 0)) > 0 and field_on(rules) else 1.0


## Gravity well: moves an enemy it has hold of. True if it does.
func pull(rules: TowerRules, enemy: Dictionary, delta: float) -> bool:
	if time_left("well") <= 0.0 or not is_on(rules, "well") or rules._group(enemy) != "normal":
		return false
	for well in wells(rules):
		if enemy["pos"].distance_to(well) <= well_reach(rules):
			enemy["pos"] = enemy["pos"].move_toward(well, GameSettings.TOWER_WELL_PULL * (GameSettings.TOWER_WELL_HASTE if has_plus(rules, "well") else 1.0) * delta)
			return true
	return false


## Whether a well keeps this enemy from attacking: only a Spitter can fire out
## of one, until there's research.
func hushed(rules: TowerRules, enemy: Dictionary) -> bool:
	return enemy["kind"] != "spitter" or int(rules.labs.get("well_hush", 0)) > 0


func in_well(rules: TowerRules, enemy: Dictionary) -> bool:
	return wells(rules).any(func(well: Vector2) -> bool: return enemy["pos"].distance_to(well) <= well_reach(rules))


## Research: a well takes a share of the health of everything in it.
func _step_wells(rules: TowerRules, delta: float, events: Array[TowerRules.Event]) -> void:
	if floori(rules.run_time * 2.0) != floori((rules.run_time - delta) * 2.0): # for events, twice a second
		for well in wells(rules):
			rules._note_best("well", rules.enemies.filter(func(enemy: Dictionary) -> bool: return enemy["pos"].distance_to(well) <= well_reach(rules)).size())
	var share := rules.lab_amount("well_damage")
	if share <= 0.0 or wells(rules).is_empty():
		return
	state["well_tick"] -= delta
	if state["well_tick"] > 0.0:
		return
	state["well_tick"] = 1.0
	for enemy: Dictionary in rules.enemies.duplicate():
		if in_well(rules, enemy):
			rules._damage_enemy(enemy, enemy["max_health"] * share, false, events, false, false)


## Last gulp: what the wells do as they close.
func _close_wells(rules: TowerRules, events: Array[TowerRules.Event]) -> void:
	if not has_plus(rules, "well"):
		return
	for enemy: Dictionary in rules.enemies.duplicate():
		if rules._group(enemy) == "normal" and in_well(rules, enemy):
			rules._damage_enemy(enemy, plus(rules, "well") * rules.enemy_health(), false, events)


## How far from the tower a well opens: its distance grows faster than the range.
func well_distance(rules: TowerRules) -> float:
	var reach := rules.value("range")
	return minf(reach + maxf(0.0, reach - 30.0 * GameSettings.TOWER_METRE) * GameSettings.TOWER_WELL_STRETCH, rules.centre().y * rules.arena())


## Where the open Gravity wells are. Research opens a second, and Twin wells one more.
func wells(rules: TowerRules) -> Array[Vector2]:
	var found: Array[Vector2] = []
	if time_left("well") > 0.0 and is_on(rules, "well"):
		found.append(state["well"])
		var more := int(rules.has_special("twin_wells")) + int(int(rules.labs.get("well_second", 0)) > 0)
		for place: String in ["well_two", "well_three"].slice(0, more):
			if state[place] != Vector2.INF:
				found.append(state[place])
	return found


## What an enemy's hit is multiplied by: less in a well with Twin wells.
func softened(rules: TowerRules, enemy: Dictionary) -> float:
	if rules.has_special("twin_wells") and in_well(rules, enemy):
		return 1.0 - rules.special("twin_wells") / 100.0
	return 1.0


## Swamp fever: whether an enemy that the Mire has hurt misses.
func misses(rules: TowerRules, enemy: Dictionary) -> bool:
	if not rules.has_special("swamp_fever") or not enemy.has("mire_hits"):
		return false
	return rules._rng.randf() * 100.0 < rules.special("swamp_fever") * (0.5 if enemy["kind"] == "boss" else 1.0)


func well_reach(rules: TowerRules) -> float:
	return amount(rules, "well", "size") * GameSettings.TOWER_WELL_METRE * rules.power_times("w_well") * rules.vault.get("well_size", 100) / 100.0


## Gold rush: what cash and coins from an enemy are multiplied by.
func rush_on(rules: TowerRules) -> bool:
	return time_left("goldrush") > 0.0 and is_on(rules, "goldrush")


## Counts a beaten enemy for the missions about weapons.
func count_kill(rules: TowerRules, enemy: Dictionary) -> void:
	if rush_on(rules):
		rules._note("rush")
	if in_field(rules, enemy):
		rules._note("slowed")
	if in_light(rules, enemy):
		rules._note("lit")


## Counts what an enemy paid during Gold rush, for Gold streak.
func count_rush(rules: TowerRules, enemy: Dictionary, cash: float, coins: float) -> void:
	if rush_on(rules):
		state["rush_cash"] += cash
		state["rush_coins"] += coins
		if enemy.get("rush", 0) == state["rush"]: # it arrived during this one
			state["rush_kills"] += 1


## Gold streak pays when Gold rush ends.
func _end_rush(rules: TowerRules) -> void:
	if has_plus(rules, "goldrush"):
		var bonus := pow(1.0 + plus(rules, "goldrush"), state["rush_kills"]) - 1.0
		rules.earn(state["rush_cash"] * bonus, state["rush_coins"] * bonus)
	state["rush_kills"] = 0
	state["rush_cash"] = 0.0
	state["rush_coins"] = 0.0


func gold(rules: TowerRules) -> float:
	return amount(rules, "goldrush", "bonus") * rules.power_times("w_gold") if rush_on(rules) else 1.0


## A skipped wave makes the Aegis stronger too, if it has already grown in this one.
func wave_skipped(rules: TowerRules) -> void:
	if is_on(rules, "aegis") and state["aegis_wave"] == rules.wave:
		state["charges"] += 1


## Aegis: the share of a hit that gets through.
func shielded(rules: TowerRules, hit: float) -> float:
	if not is_on(rules, "aegis"):
		return hit
	return hit * maxf(GameSettings.TOWER_AEGIS_LEAST, (1.0 - amount(rules, "aegis", "block")) * pow(1.0 - amount(rules, "aegis", "amplify"), state["charges"]))

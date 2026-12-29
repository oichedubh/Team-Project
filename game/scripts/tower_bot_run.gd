class_name TowerBotRun
extends RefCounted
## What The Tower's bots are doing in a run. TowerRules owns this and passes
## itself in, as with tower_weapons.gd. Which bots you have is in `kit`.

var kit := TowerBots.new() # shared with TowerProgress
var clocks := {} # bot -> seconds since it last started
var just_started: Array[String] = [] # for the board to draw


func reset() -> void:
	clocks.clear()
	just_started.clear()


func save() -> Dictionary:
	return clocks.duplicate()


func load_state(saved: Variant) -> void:
	reset()
	if saved is Dictionary:
		for bot: String in GameSettings.TOWER_BOTS:
			if saved.get(bot) is float or saved.get(bot) is int:
				clocks[bot] = maxf(0.0, saved[bot])


func has(bot: String) -> bool:
	return kit.own.has(bot) and not kit.off.has(bot)


## A part with its research and what the Vault adds.
func amount(rules: TowerRules, bot: String, part: String) -> float:
	var info := GameSettings.tower_bot_part(bot, part)
	var found := GameSettings.tower_bot_value(bot, part, kit.level(bot, part))
	if info.has("lab"):
		found += rules.lab_amount(info["lab"])
	if part == "range":
		found += GameSettings.TOWER_VAULT["bot_range"]["step"] * int(rules.vault.get("bot_range", 0)) + TowerRelics.share(rules.relics, "bot_range")
	elif part == "cooldown" and rules.vault.has("bot_slider"):
		found = minf(info["from"], found + kit.slower.get(bot, 0))
	return found


func has_plus(bot: String) -> bool:
	return kit.plus.has(bot) and kit.all_owned() and has(bot)


## Bots start working as a run begins, and again after each cooldown. Ember and
## Static work at once; the others stay on for their duration.
func is_working(rules: TowerRules, bot: String) -> bool:
	return has(bot) and clocks.has(bot) and GameSettings.TOWER_BOTS[bot]["parts"].has("duration") and bot != "static" and clocks[bot] < amount(rules, bot, "duration")


## Pixels it reaches. A longer tower Range helps, by its square root.
func reach(rules: TowerRules, bot: String) -> float:
	var wide := amount(rules, bot, "range") * GameSettings.TOWER_METRE * sqrt(rules.value("range") / GameSettings.TOWER_UPGRADES["range"]["base"])
	return wide * (1.0 + rules.mastery("area_of_effect")) if bot == "ember" else wide


## Each goes round the tower, nearer and further by turns, inside its Range.
func place(rules: TowerRules, bot: String) -> Vector2:
	var number := 0 if kit.together.has(bot) else GameSettings.TOWER_BOTS.keys().find(bot) + 1
	var time := rules.run_time
	var turn := time * GameSettings.TOWER_BOT_TURN * (1.0 if number % 2 == 0 else -1.0) + number * 1.9
	return rules.centre() + Vector2.from_angle(turn) * rules.value("range") * (0.52 + 0.22 * sin(time * 0.17 + number * 2.3))


func _near(rules: TowerRules, bot: String, at: Vector2) -> bool:
	return place(rules, bot).distance_squared_to(at) <= pow(reach(rules, bot), 2.0)


## What a Helper near this bot multiplies its work by, and what it has learned.
func _help(rules: TowerRules, bot: String) -> float:
	return amount(rules, "helper", "bonus") if is_working(rules, "helper") and _near(rules, "helper", place(rules, bot)) else 1.0


func plus(rules: TowerRules, bot: String) -> float:
	var found := GameSettings.tower_bot_value(bot, "plus", kit.plus[bot])
	if bot != "helper" and has_plus("helper") and is_working(rules, "helper") and _near(rules, "helper", place(rules, bot)):
		found *= plus(rules, "helper")
	return found


func step(rules: TowerRules, delta: float, events: Array[TowerRules.Event]) -> void:
	for bot: String in kit.own:
		if not has(bot):
			clocks.erase(bot)
			continue
		var before: float = clocks.get(bot, INF)
		clocks[bot] = before + delta
		if before + delta >= amount(rules, bot, "cooldown"):
			clocks[bot] = 0.0
			just_started.append(bot)
			if bot == "ember":
				_ignite(rules)
			elif bot == "static":
				_shock(rules)
	_burn(rules, delta, events)


## Ember: everything near it starts to burn. Burns keep the damage it had then.
func _ignite(rules: TowerRules) -> void:
	var at := place(rules, "ember")
	var far := reach(rules, "ember")
	var times := amount(rules, "ember", "damage") * _help(rules, "ember")
	for enemy in rules.enemies:
		if enemy["pos"].distance_to(at) > far + enemy["size"]:
			continue
		var more := int(rules.lab_amount("ember_stacks"))
		var burns: int = enemy.get("burns", 0) if enemy.get("burn_left", 0.0) > 0.0 else 0
		enemy["burns"] = mini(GameSettings.TOWER_BOT_BURNS, maxi(1, burns + more))
		enemy["burn_left"] = GameSettings.TOWER_BOT_BURN
		enemy["burn"] = times
		if has_plus("ember"):
			enemy["wild"] = plus(rules, "ember")
			enemy["wild_left"] = times / GameSettings.TOWER_BOT_WILD


func _burn(rules: TowerRules, delta: float, events: Array[TowerRules.Event]) -> void:
	if kit.own.is_empty():
		return
	for i in range(rules.enemies.size() - 1, -1, -1):
		var enemy := rules.enemies[i]
		if enemy.get("wild_left", 0.0) > 0.0:
			enemy["wild_left"] -= delta
		if enemy.get("slow_left", 0.0) > 0.0 and enemy.get("held", 0.0) <= 0.0:
			enemy["slow_left"] -= delta
		if enemy.get("burn_left", 0.0) <= 0.0:
			continue
		enemy["burn_left"] -= delta
		enemy["burn_tick"] = enemy.get("burn_tick", 0.0) + delta * enemy["burns"]
		if enemy["burn_tick"] >= 1.0:
			enemy["burn_tick"] -= 1.0
			rules._damage_enemy(enemy, rules.weapons.strike(rules, "ember", enemy["burn"]) * rules.weapons.light(rules, enemy), false, events)


## Static: a stun, and then a slow. Half as good on Overlords, elites and fleets.
func _shock(rules: TowerRules) -> void:
	var at := place(rules, "static")
	var far := reach(rules, "static")
	var stun := amount(rules, "static", "duration") * _help(rules, "static")
	for enemy in rules.enemies:
		if enemy["pos"].distance_to(at) > far + enemy["size"]:
			continue
		var part := 1.0 if rules._group(enemy) == "normal" else 0.5
		enemy["held"] = maxf(enemy.get("held", 0.0), stun * part)
		enemy["slow"] = amount(rules, "static", "linger") * part
		enemy["slow_left"] = rules.lab_amount("static_linger")
		if has_plus("static"):
			var digits := str(maxi(1, floori(GameSettings.tower_enemy_mass(enemy["kind"], rules.wave)))).length()
			enemy["titan"] = maxf(enemy.get("titan", 0.0), minf(GameSettings.TOWER_BOT_TITAN, plus(rules, "static") * digits))


# --- What the rest of the rules ask ---

func pace(enemy: Dictionary) -> float:
	return 1.0 - enemy["slow"] if enemy.get("slow_left", 0.0) > 0.0 else 1.0


## What an enemy's hits are multiplied by.
func weakened(rules: TowerRules, enemy: Dictionary) -> float:
	return 1.0 - amount(rules, "ember", "weaken") if enemy.get("burn_left", 0.0) > 0.0 and kit.own.has("ember") else 1.0


## Lens and Wild fire: what damage to an enemy is multiplied by.
func light(rules: TowerRules, enemy: Dictionary) -> float:
	var times: float = enemy["wild"] if enemy.get("wild_left", 0.0) > 0.0 else 1.0
	if is_working(rules, "lens") and _near(rules, "lens", enemy["pos"]):
		times *= amount(rules, "lens", "bonus") * _help(rules, "lens")
	return times


## How many bolts one counts as near Lens.
func echo(rules: TowerRules, enemy: Dictionary) -> float:
	return plus(rules, "lens") if has_plus("lens") and is_working(rules, "lens") and _near(rules, "lens", enemy["pos"]) else 1.0


## The same for ultimate weapons, which get a third of the extra.
func weapon_echo(rules: TowerRules, enemy: Dictionary) -> float:
	return 1.0 + (echo(rules, enemy) - 1.0) / 3.0


func _golden(rules: TowerRules, enemy: Dictionary) -> bool:
	return is_working(rules, "midas") and _near(rules, "midas", enemy["pos"])


func coins(rules: TowerRules, enemy: Dictionary) -> float:
	return amount(rules, "midas", "bonus") * _help(rules, "midas") if _golden(rules, enemy) else 1.0


func cells(rules: TowerRules, enemy: Dictionary) -> float:
	return plus(rules, "midas") if has_plus("midas") and _golden(rules, enemy) else 1.0

class_name TowerRules
extends RefCounted
## The rules of game 5, The Tower: enemies, shooting, waves, cash, coins and
## upgrades. No drawing or input here, so the tests can run it on its own.
## tower_game.gd calls step() every frame; tower_board.gd draws what's here.
## All the numbers are in game_settings.gd under "Game 5: The Tower".

enum Event { SHOT, HIT, KILLED, TOWER_HIT, WAVE_STARTED, BOSS_ARRIVED, WAVE_SURVIVED, FREE_UPGRADE, SECOND_WIND, GAME_OVER }

const MAX_STEP := 1.0 / 30.0 # longer steps are cut up, so fast speeds stay accurate

## Workshop levels (permanent) and levels bought this run, by upgrade id.
var workshop := {}
var bought := {}
## Lab levels (permanent), and this run's equipped cards with their levels.
var labs := {}
var cards := {}
var second_wind_used := false
var tier := 1 # difficulty, from 1; see TOWER_TIERS

var wave := 1
var wave_time := 0.0 # seconds into this wave
var health := 0.0
var cash := 0.0
var coins_earned := 0.0 # this run; the whole coins are banked by tower_game.gd
var kills := 0
var over := false

## Enemies: kind, pos, health, max_health, damage, speed, size, hit_timer,
## incoming (damage already on its way in bolts) and flash (for drawing).
var enemies: Array[Dictionary] = []
## Bolts from the tower: pos, target (an enemy), damage, critical.
var bolts: Array[Dictionary] = []
## Spitter shots: pos, damage.
var spits: Array[Dictionary] = []

## What happened in the last step, for the board to animate.
var just_killed: Array[Dictionary] = [] # pos, kind, cash, coins
var just_hit: Array[Dictionary] = [] # pos, damage, critical
var just_beams: Array[Vector2] = [] # where Lancers fired from
var last_free_upgrade := ""

var _to_spawn: Array[String] = []
var _spawn_gap := 1.0
var _spawn_timer := 0.0
var _shot_timer := 0.0
var _rng := RandomNumberGenerator.new()


func _init(random_seed := -1) -> void:
	if random_seed >= 0:
		_rng.seed = random_seed
	else:
		_rng.randomize()
	new_run()


## A fresh run. Workshop levels carry over; everything else starts again.
func new_run() -> void:
	bought = {}
	for id in GameSettings.TOWER_UPGRADES:
		bought[id] = 0
	health = value("health")
	second_wind_used = false
	cash = GameSettings.TOWER_START_CASH + GameSettings.TOWER_LABS["start_cash"]["step"] * int(labs.get("start_cash", 0))
	coins_earned = 0.0
	kills = 0
	over = false
	_shot_timer = 0.0
	enemies.clear()
	bolts.clear()
	spits.clear()
	just_killed.clear()
	just_hit.clear()
	just_beams.clear()
	_begin_wave(1)


# --- Upgrades ---

func level(id: String) -> int:
	return int(workshop.get(id, 0)) + int(bought.get(id, 0))


## What an upgrade is worth now, with Lab research and cards.
func value(id: String) -> float:
	return value_at(id, level(id))


func value_at(id: String, at_level: int) -> float:
	var amount := GameSettings.tower_value(id, at_level)
	if labs.has(id):
		amount *= 1.0 + GameSettings.TOWER_LABS[id]["step"] * labs[id]
	for card: String in cards:
		var info: Dictionary = GameSettings.TOWER_CARDS[card]
		if info["changes"] == id:
			if info["how"] == "times":
				amount *= GameSettings.tower_card_value(card, cards[card])
			else:
				amount += GameSettings.tower_card_value(card, cards[card])
	return amount


## The value of a special card, or 0 when it isn't equipped.
func card_value(card: String) -> float:
	return GameSettings.tower_card_value(card, cards[card]) if cards.has(card) else 0.0


## What every coin earned is multiplied by: upgrades, Lab, cards and the tier.
func coin_rate() -> float:
	return value("coin_bonus") * float(GameSettings.TOWER_TIERS[tier - 1]["coins"])


## An ordinary enemy's health and hit on this wave and tier.
func enemy_health() -> float:
	return GameSettings.tower_enemy_health(wave) * float(GameSettings.TOWER_TIERS[tier - 1]["health"])


func enemy_damage() -> float:
	return GameSettings.tower_enemy_damage(wave) * float(GameSettings.TOWER_TIERS[tier - 1]["damage"])


func is_maxed(id: String) -> bool:
	return level(id) >= GameSettings.TOWER_UPGRADES[id]["max"]


func cost(id: String) -> int:
	return GameSettings.tower_cash_cost(id, bought[id])


func can_buy(id: String) -> bool:
	return not over and not is_maxed(id) and cash >= cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	cash -= cost(id)
	_add_level(id)
	return true


func _add_level(id: String) -> void:
	var old_health := value("health")
	bought[id] += 1
	# More health also fills up by the amount gained.
	health += value("health") - old_health


# --- Time ---

func centre() -> Vector2:
	return GameSettings.TOWER_FIELD / 2.0


## How far through the wave we are, 0 to 1 (the breather included).
func wave_progress() -> float:
	return clampf(wave_time / (GameSettings.TOWER_WAVE_TIME + GameSettings.TOWER_BREAK_TIME), 0.0, 1.0)


## Moves the game on by this many seconds and returns what happened.
func step(delta: float) -> Array[Event]:
	var events: Array[Event] = []
	just_killed.clear()
	just_hit.clear()
	just_beams.clear()
	while delta > 0.0001 and not over:
		var part := minf(delta, MAX_STEP)
		delta -= part
		_step_once(part, events)
	return events


func _step_once(delta: float, events: Array[Event]) -> void:
	_step_wave(delta, events)
	_step_enemies(delta, events)
	_step_spits(delta, events)
	if health <= 0.0 and cards.has("second_wind") and not second_wind_used:
		_second_wind()
		events.append(Event.SECOND_WIND)
	if health <= 0.0:
		health = 0.0
		over = true
		events.append(Event.GAME_OVER)
		return
	health = minf(value("health"), health + value("regen") * delta)
	_step_shooting(delta, events)
	_step_bolts(delta, events)


func _second_wind() -> void:
	second_wind_used = true
	health = value("health") * card_value("second_wind")
	spits.clear()
	for enemy in enemies:
		var away: Vector2 = enemy["pos"] - centre()
		enemy["pos"] += away.normalized() * GameSettings.TOWER_SECOND_WIND_PUSH


# --- Saving a run in progress ---

const _SAVED := ["wave", "wave_time", "health", "cash", "coins_earned", "kills", "second_wind_used", "_spawn_gap", "_spawn_timer", "_shot_timer"]


## Everything needed to carry this run on later. Bolts in the air are left
## out; the tower just shoots again.
func save_run() -> Dictionary:
	var saved := {"tier": tier, "bought": bought.duplicate(), "cards": cards.duplicate(), "enemies": enemies.duplicate(true), "spits": spits.duplicate(true), "to_spawn": Array(_to_spawn)}
	for key: String in _SAVED:
		saved[key] = get(key)
	for enemy: Dictionary in saved["enemies"]:
		enemy["incoming"] = 0.0
	return saved


## Whether a save has everything load_run() needs.
static func is_good_save(saved: Dictionary) -> bool:
	for key: String in _SAVED:
		if not (saved.get(key) is float or saved.get(key) is int or saved.get(key) is bool):
			return false
	var saved_tier: Variant = saved.get("tier", 1) # runs from before tiers have none
	if not saved_tier is int or saved_tier < 1 or saved_tier > GameSettings.TOWER_TIERS.size():
		return false
	for key in ["bought", "cards"]:
		if not saved.get(key) is Dictionary:
			return false
	for key in ["enemies", "spits", "to_spawn"]:
		if not saved.get(key) is Array:
			return false
	for id in saved["cards"]:
		if not GameSettings.TOWER_CARDS.has(id):
			return false
	for kind in saved["to_spawn"]:
		if not GameSettings.TOWER_ENEMIES.has(kind):
			return false
	for enemy in saved["enemies"]:
		if not enemy is Dictionary or not GameSettings.TOWER_ENEMIES.has(enemy.get("kind")) \
				or not enemy.has_all(["pos", "health", "max_health", "damage", "speed", "size", "stop", "cash", "hit_timer", "incoming", "flash"]):
			return false
	for spit in saved["spits"]:
		if not spit is Dictionary or not spit.has_all(["pos", "damage"]):
			return false
	return saved["health"] > 0.0 and saved["wave"] >= 1


## Carries on a run from save_run().
func load_run(saved: Dictionary) -> void:
	tier = saved.get("tier", 1)
	new_run()
	for id in bought:
		bought[id] = int(saved["bought"].get(id, 0))
	cards = saved["cards"].duplicate()
	for key: String in _SAVED:
		set(key, saved[key])
	enemies.assign(saved["enemies"].duplicate(true))
	spits.assign(saved["spits"].duplicate(true))
	_to_spawn.assign(saved["to_spawn"])


# --- Waves ---

func _begin_wave(number: int) -> void:
	wave = number
	wave_time = 0.0
	_spawn_timer = 0.0
	_to_spawn.clear()
	for i in GameSettings.tower_wave_enemies(number):
		_to_spawn.append(_pick_kind(number))
	_spawn_gap = GameSettings.TOWER_WAVE_TIME / _to_spawn.size()
	if is_boss_wave(number):
		_to_spawn.push_front("boss")


static func is_boss_wave(number: int) -> bool:
	return number % GameSettings.TOWER_BOSS_EVERY == 0


## A random enemy kind for this wave, by its share of the wave: first the
## rare kinds, then the rest.
func _pick_kind(number: int) -> String:
	for rare in [true, false]:
		var roll := _rng.randf() * 100.0
		for kind in GameSettings.TOWER_ENEMIES:
			if GameSettings.TOWER_ENEMIES[kind].get("rare", false) != rare:
				continue
			roll -= GameSettings.tower_enemy_chance(kind, number)
			if roll < 0.0:
				return kind
	return "drifter"


func _step_wave(delta: float, events: Array[Event]) -> void:
	wave_time += delta
	_spawn_timer -= delta
	while _spawn_timer <= 0.0 and not _to_spawn.is_empty():
		if enemies.size() >= GameSettings.TOWER_ENEMY_LIMIT:
			break
		var kind: String = _to_spawn.pop_front()
		spawn(kind)
		if kind == "boss":
			events.append(Event.BOSS_ARRIVED)
		else:
			_spawn_timer += _spawn_gap
	if wave_time >= GameSettings.TOWER_WAVE_TIME + GameSettings.TOWER_BREAK_TIME:
		_survived_wave(events)
		_begin_wave(wave + 1)
		events.append(Event.WAVE_STARTED)


func _survived_wave(events: Array[Event]) -> void:
	events.append(Event.WAVE_SURVIVED)
	var interest := minf(cash * value("interest"), GameSettings.TOWER_INTEREST_LIMIT * wave)
	cash += value("wave_cash") + interest
	coins_earned += value("wave_coins") * coin_rate()
	if _rng.randf() < value("free_upgrade"):
		var choices: Array = GameSettings.TOWER_UPGRADES.keys().filter(func(id: String) -> bool: return not is_maxed(id))
		if not choices.is_empty():
			last_free_upgrade = choices[_rng.randi_range(0, choices.size() - 1)]
			_add_level(last_free_upgrade)
			events.append(Event.FREE_UPGRADE)


## Puts an enemy just outside a random point on the edge of the play area.
func spawn(kind: String, at := Vector2.INF) -> Dictionary:
	var info: Dictionary = GameSettings.TOWER_ENEMIES[kind]
	if at == Vector2.INF:
		var direction := Vector2.from_angle(_rng.randf() * TAU)
		var half: Vector2 = centre() + Vector2.ONE * float(info["size"])
		var reach := minf(half.x / maxf(absf(direction.x), 0.0001), half.y / maxf(absf(direction.y), 0.0001))
		at = centre() + direction * reach
	var full := enemy_health() * float(info["health"])
	var enemy := {
		"kind": kind, "pos": at, "health": full, "max_health": full,
		"damage": enemy_damage() * float(info["damage"]),
		"speed": GameSettings.tower_enemy_speed(kind, wave), "size": float(info["size"]), "stop": float(info["stop"]),
		"cash": float(info["cash"]) * (1.0 + GameSettings.TOWER_CASH_GROWTH * (wave - 1)),
		"hit_timer": 0.0, "incoming": 0.0, "flash": 0.0,
	}
	enemies.append(enemy)
	return enemy


# --- Enemies ---

func _step_enemies(delta: float, events: Array[Event]) -> void:
	# Goes backwards because thorns can remove the enemy we're on.
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		enemy["flash"] = maxf(0.0, enemy["flash"] - delta)
		enemy["hit_timer"] = maxf(0.0, enemy["hit_timer"] - delta)
		var to_tower: Vector2 = centre() - enemy["pos"]
		var stop := maxf(enemy["stop"], GameSettings.TOWER_RADIUS + enemy["size"])
		var distance := to_tower.length()
		if distance > stop + 0.01:
			var pace: float = enemy["speed"]
			if cards.has("cold_ring") and _distance(enemy) <= value("range"):
				pace *= 1.0 - card_value("cold_ring")
			if enemy["kind"] == "lancer":
				enemy["hit_timer"] = _hit_time(enemy) # it charges up once it's in place
			enemy["pos"] += to_tower / distance * minf(pace * delta, distance - stop)
			continue
		if enemy["hit_timer"] > 0.0:
			continue
		enemy["hit_timer"] = _hit_time(enemy)
		if enemy["kind"] == "lancer":
			just_beams.append(enemy["pos"])
			_hurt_tower(enemy["damage"], events)
			continue
		if enemy["stop"] > 0.0:
			spits.append({"pos": enemy["pos"], "damage": enemy["damage"]})
			continue
		_hurt_tower(enemy["damage"], events)
		if enemy["kind"] == "leech":
			enemy["health"] = minf(enemy["max_health"], enemy["health"] + enemy["max_health"] * GameSettings.TOWER_LEECH_HEAL)
		if value("thorns") > 0.0:
			_damage_enemy(enemy, enemy["max_health"] * value("thorns"), false, events)


func _hit_time(enemy: Dictionary) -> float:
	return GameSettings.TOWER_ENEMIES[enemy["kind"]].get("hit_time", GameSettings.TOWER_HIT_TIME)


func _step_spits(delta: float, events: Array[Event]) -> void:
	for i in range(spits.size() - 1, -1, -1):
		var spit := spits[i]
		spit["pos"] = spit["pos"].move_toward(centre(), 240.0 * delta)
		if spit["pos"].distance_to(centre()) <= GameSettings.TOWER_RADIUS:
			_hurt_tower(spit["damage"], events)
			spits.remove_at(i)


func _hurt_tower(amount: float, events: Array[Event]) -> void:
	health -= amount * (1.0 - value("defence"))
	events.append(Event.TOWER_HIT)


func _damage_enemy(enemy: Dictionary, amount: float, critical: bool, events: Array[Event]) -> void:
	if enemy["health"] <= 0.0:
		return
	enemy["health"] -= amount
	enemy["flash"] = 0.1
	just_hit.append({"pos": enemy["pos"], "damage": amount, "critical": critical})
	if enemy["health"] > 0.0:
		events.append(Event.HIT)
		return
	enemies.erase(enemy)
	kills += 1
	if enemy["kind"] == "splitter":
		var turn := _rng.randf() * TAU
		for i in GameSettings.TOWER_SPLITTER_SHARDS:
			spawn("shard", enemy["pos"] + Vector2.from_angle(turn + TAU * i / GameSettings.TOWER_SPLITTER_SHARDS) * 14.0)
	var info: Dictionary = GameSettings.TOWER_ENEMIES[enemy["kind"]]
	var earned: float = enemy["cash"] * value("cash_bonus")
	cash += earned
	var coins := 0.0
	if _rng.randf() < info["coin_chance"]:
		coins = info["coins"] * coin_rate()
		coins_earned += coins
	just_killed.append({"pos": enemy["pos"], "kind": enemy["kind"], "cash": earned, "coins": coins})
	events.append(Event.KILLED)


# --- Shooting ---

func _step_shooting(delta: float, events: Array[Event]) -> void:
	_shot_timer = maxf(0.0, _shot_timer - delta)
	if _shot_timer > 0.0 or bolts.size() >= GameSettings.TOWER_BOLT_LIMIT:
		return
	var count := GameSettings.TOWER_MULTISHOT if _rng.randf() < value("multishot") else 1
	var targets := _targets(count)
	if targets.is_empty():
		return
	_shot_timer = 1.0 / value("attack_speed")
	for enemy in targets:
		var critical := _rng.randf() < value("crit_chance")
		var amount := value("damage") * (value("crit_factor") if critical else 1.0)
		enemy["incoming"] += amount
		bolts.append({"pos": centre(), "target": enemy, "damage": amount, "critical": critical})
	events.append(Event.SHOT)


## The nearest enemies in range. Ones that bolts already in the air will
## finish off are left alone, so shots aren't wasted.
func _targets(count: int) -> Array[Dictionary]:
	var reach := value("range")
	var found: Array[Dictionary] = []
	for enemy in enemies:
		if enemy["incoming"] < enemy["health"] and _distance(enemy) <= reach:
			found.append(enemy)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _distance(a) < _distance(b))
	return found.slice(0, count)


func _distance(enemy: Dictionary) -> float:
	return enemy["pos"].distance_to(centre()) - enemy["size"]


func _step_bolts(delta: float, events: Array[Event]) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		var bolt := bolts[i]
		var target: Dictionary = bolt["target"]
		if target["health"] <= 0.0:
			bolts.remove_at(i) # something else got there first
			continue
		bolt["pos"] = bolt["pos"].move_toward(target["pos"], GameSettings.TOWER_BOLT_SPEED * delta)
		if bolt["pos"].distance_to(target["pos"]) > target["size"]:
			continue
		bolts.remove_at(i)
		target["incoming"] -= bolt["damage"]
		var dealt := minf(bolt["damage"], target["health"])
		_damage_enemy(target, bolt["damage"], bolt["critical"], events)
		health = minf(value("health"), health + dealt * value("life_steal"))
		if target["health"] > 0.0 and _rng.randf() < value("knockback"):
			var away: Vector2 = target["pos"] - centre()
			target["pos"] += away.normalized() * GameSettings.TOWER_KNOCKBACK / GameSettings.TOWER_ENEMIES[target["kind"]]["mass"]

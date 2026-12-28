class_name TowerRules
extends RefCounted
## The rules of game 5, The Tower: enemies, shooting, waves, cash, coins and
## upgrades. No drawing or input here, so the tests can run it on its own.
## tower_game.gd calls step() every frame; tower_board.gd draws what's here.
## All the numbers are in game_settings.gd under "Game 5: The Tower".

enum Event { SHOT, HIT, KILLED, TOWER_HIT, WAVE_STARTED, BOSS_ARRIVED, WAVE_SURVIVED, FREE_UPGRADE, GAME_OVER }

const MAX_STEP := 1.0 / 30.0 # longer steps are cut up, so fast speeds stay accurate

## Workshop levels (permanent) and levels bought this run, by upgrade id.
var workshop := {}
var bought := {}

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
	cash = GameSettings.TOWER_START_CASH
	coins_earned = 0.0
	kills = 0
	over = false
	_shot_timer = 0.0
	enemies.clear()
	bolts.clear()
	spits.clear()
	just_killed.clear()
	just_hit.clear()
	_begin_wave(1)


# --- Upgrades ---

func level(id: String) -> int:
	return int(workshop.get(id, 0)) + int(bought.get(id, 0))


func value(id: String) -> float:
	return GameSettings.tower_value(id, level(id))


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
	while delta > 0.0001 and not over:
		var part := minf(delta, MAX_STEP)
		delta -= part
		_step_once(part, events)
	return events


func _step_once(delta: float, events: Array[Event]) -> void:
	_step_wave(delta, events)
	_step_enemies(delta, events)
	_step_spits(delta, events)
	if health <= 0.0:
		health = 0.0
		over = true
		events.append(Event.GAME_OVER)
		return
	health = minf(value("health"), health + value("regen") * delta)
	_step_shooting(delta, events)
	_step_bolts(delta, events)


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


## A random enemy kind that can appear on this wave, by weight.
func _pick_kind(number: int) -> String:
	var total := 0.0
	for kind in GameSettings.TOWER_ENEMIES:
		if number >= GameSettings.TOWER_ENEMIES[kind]["from"]:
			total += GameSettings.TOWER_ENEMIES[kind]["weight"]
	var roll := _rng.randf() * total
	for kind in GameSettings.TOWER_ENEMIES:
		if number >= GameSettings.TOWER_ENEMIES[kind]["from"]:
			roll -= GameSettings.TOWER_ENEMIES[kind]["weight"]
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
	coins_earned += value("wave_coins") * value("coin_bonus")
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
	var full := GameSettings.tower_enemy_health(wave) * float(info["health"])
	var enemy := {
		"kind": kind, "pos": at, "health": full, "max_health": full,
		"damage": GameSettings.tower_enemy_damage(wave) * float(info["damage"]),
		"speed": float(info["speed"]), "size": float(info["size"]), "stop": float(info["stop"]),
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
			enemy["pos"] += to_tower / distance * minf(enemy["speed"] * delta, distance - stop)
			continue
		if enemy["hit_timer"] > 0.0:
			continue
		enemy["hit_timer"] = GameSettings.TOWER_HIT_TIME
		if enemy["stop"] > 0.0:
			spits.append({"pos": enemy["pos"], "damage": enemy["damage"]})
			continue
		_hurt_tower(enemy["damage"], events)
		if value("thorns") > 0.0:
			_damage_enemy(enemy, enemy["max_health"] * value("thorns"), false, events)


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
	var info: Dictionary = GameSettings.TOWER_ENEMIES[enemy["kind"]]
	var earned: float = enemy["cash"] * value("cash_bonus")
	cash += earned
	var coins := 0.0
	if _rng.randf() < info["coin_chance"]:
		coins = info["coins"] * value("coin_bonus")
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
		if target["health"] > 0.0 and target["kind"] != "boss" and _rng.randf() < value("knockback"):
			var away: Vector2 = target["pos"] - centre()
			target["pos"] += away.normalized() * GameSettings.TOWER_KNOCKBACK

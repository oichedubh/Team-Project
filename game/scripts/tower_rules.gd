class_name TowerRules
extends RefCounted
## The rules of game 5, The Tower: enemies, shooting, waves, cash, coins and
## upgrades. No drawing or input here, so the tests can run it on its own.
## tower_game.gd calls step() every frame; tower_board.gd draws what's here.
## All the numbers are in game_settings.gd under "Game 5: The Tower".

enum Event { SHOT, HIT, KILLED, TOWER_HIT, WAVE_STARTED, BOSS_ARRIVED, WAVE_SURVIVED, FREE_UPGRADE, SECOND_WIND, WEAPON, PACKAGE, WAVE_SKIPPED, RAY, PERK, GAME_OVER }

## Levels of these are worth less than in older saves, so those get this many
## times more of them.
const LEVELS_VERSION := 2
const SMALLER_LEVELS := {"range": 2.25, "multishot": 4.0, "life_steal": 2.0, "cash_bonus": 2.0}
const OLDEST_LEVELS := {"range": 2.25, "multishot": 4.0, "life_steal": 2.0, "cash_bonus": 4.0, "coin_bonus": 5.0, "defence": 2.0, "interest": 16.0} # from when there was one Free upgrade
const MAX_STEP := 1.0 / 30.0 # longer steps are cut up, so fast speeds stay accurate

## Workshop levels (permanent) and levels bought this run, by upgrade id.
var workshop := {}
var bought := {}
## Lab levels (permanent), and this run's equipped cards with their levels.
var labs := {}
var lab_choice := {} # research id -> a lower level the player has set it to
var cards := {}
## Unlock groups opened in the Workshop, and ultimate weapons owned: weapon id
## -> {part id: level}.
var unlocks: Array[String] = []
var packs := {} # claimed in the Store: id -> times
var ultimates := {}
var pluses := {} # and the level of their "plus"
var enhance := {} # Enhancement -> level, shared with TowerProgress
var bots := TowerBotRun.new() # and the bots
var weapons := TowerWeapons.new() # what the ultimate weapons are doing
var perks := TowerPerks.new() # and the perks taken this run
var gear := TowerModules.no_effects() # what the equipped modules add, from TowerModules.effects()
var perk_plan := {} # the player's choices for perks, from TowerProgress
# What the special cards are up to. All of these are in _SAVED_LATER.
var orb_angle := 0.0 # where the first orb is on its circle
var extra_angle := 0.0 # and the first from the Extra orb card
var extra_shift := 0.0 # how far the adjuster has moved those, as a share of Range
var shock_clock := 0.0 # seconds since the last shockwave
var shock_shown := 0.0 # seconds its ring still shows for
var guard_time := 0.0 # seconds the tower can't be hurt (Second wind, Demon mode)
var demon_time := 0.0
var demon_used := false
var nuke_used := false
var super_clock := 0.0 # seconds into Super tower's work and rest
var ray_time := 0.0 # seconds left of this Death ray...
var ray_wait := 0.0 # ...and until the next
var ray_angle := 0.0
var shield_wait := 0.0 # until the Energy shield is back
var hurt_total := 0.0 # for Berserker
var run_time := 0.0 # seconds, for the end of the run; so are these two
var cash_total := 0.0
var damage_dealt := 0.0
var wave_earned_cash := 0.0 # this wave, for Wave skip
var wave_earned_coins := 0.0
var wave_earned_cells := 0.0
var masteries: Array[String] = [] # mastered cards, shared with TowerProgress
var kept_out: Array[String] = [] # upgrades that are never free, with Hands off
var vault := {} # choices made in the Vault, by upgrade, shared with TowerProgress
var power := {} # and levels of its Power tab
var relics := {} # what relics add up to, by stat, shared with TowerRelics
var rescues: Array[String] = [] # what saves the tower, in order; empty means the usual order
var hungry_total := 0.0 # for Berserker, from enemies beaten
var regen_until := 0 # the waves that New lungs, Old grudge and Fallout last until
var grudge_until := 0
var fallout_until := 0
var fury_time := 0.0 # seconds of Last fury left
var gift_modules := 0 # common modules that Gift wrap has just brought
var _nuke_due := false # Nuke has just saved the tower
var _push_due := false # Energy shield has just blocked a hit, with Push back
var calm_waves := 0 # in a row without damage, for events; so are the next three
var full_interest := 0 # waves in a row
var carded := false # had a card equipped at some point in this run
var hurt_before := 0.0 # hurt_total when the wave began
var second_wind_used := false
var drain_time := 0.0 # seconds a Leech still stops repairs and Life steal
var bulwark_wave := 0 # the last wave with a Bulwark
# What modules are up to. These are saved too.
var skipped_attack := 0 # waves that enemies are behind, for how hard they hit...
var skipped_health := 0 # ...and for their health
var skip_attack_part := 0.0 # how much of the next skip has added up
var skip_health_part := 0.0
var rapid_time := 0.0 # seconds of Rapid fire left
var trophy_time := 0.0
var breath_time := 0.0
var small_orb_wait := 0.0
var free_last_wave := 0 # free upgrades the last wave gave
var small_orbs: Array[Dictionary] = [] # pos, going (a direction). Like bolts, they aren't saved.
var tier := 1 # difficulty, from 1; see TOWER_TIERS
var best_wave := 0 # on this tier: as far as Intro sprint goes

var wave := 1
var wave_time := 0.0 # seconds into this wave
var health := 0.0
var cash := 0.0
var coins_earned := 0.0 # this run; the whole coins are banked by tower_game.gd
var cells_earned := 0.0 # this run; banked like the coins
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
var did := {} # what happened since tower_game.gd last counted it for missions: how many of each
var just_killed: Array[Dictionary] = [] # pos, kind, cash, coins
var just_hit: Array[Dictionary] = [] # pos, damage, critical, super
var just_beams: Array[Dictionary] = [] # pos and kind of Lancers and Leeches that fired
var wall_left := 0.0 # the Wall's health: 0 while it's broken or not unlocked
var wall_wait := 0.0 # seconds until it's rebuilt
var wall_guard := 0.0 # seconds that nothing can damage it
var land_mines: Array[Dictionary] = [] # pos, time (seconds until it blows up by itself)
var just_blasts: Array[Vector2] = [] # where Land mines blew up
var just_pulsed: Array[Vector2] = [] # where Heralds pulsed
var last_free_upgrades: Array[String] = []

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
	perks.reset()
	perks.refresh(self)
	weapons.reset()
	bots.reset()
	bought = {}
	for id in GameSettings.TOWER_UPGRADES:
		bought[id] = 0
	health = value("health")
	second_wind_used = false
	for key: String in _SAVED_LATER:
		set(key, type_convert(0, typeof(get(key))))
	super_clock = GameSettings.TOWER_SUPER_TIME # Super tower rests first
	cash = GameSettings.TOWER_START_CASH + GameSettings.TOWER_LABS["start_cash"]["step"] * int(labs.get("start_cash", 0))
	coins_earned = 0.0
	cells_earned = 0.0
	kills = 0
	over = false
	_shot_timer = 0.0
	enemies.clear()
	bolts.clear()
	spits.clear()
	small_orbs.clear()
	just_killed.clear()
	just_hit.clear()
	just_beams.clear()
	just_pulsed.clear()
	just_blasts.clear()
	land_mines.clear()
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
		var lab: float = GameSettings.TOWER_LABS[id]["step"] * mini(labs[id], lab_choice.get(id, labs[id]))
		match GameSettings.TOWER_LABS[id].get("how", ""):
			"add":
				amount += lab
			_:
				amount *= 1.0 + lab
	if id == "coin_bonus": # Ciaran's formula: (Workshop x Lab + module) x card x perks
		amount = (amount + special("kill_coins")) * perks.factor("coins")
	for card: String in cards:
		var info: Dictionary = GameSettings.TOWER_CARDS[card]
		if info["changes"].has(id):
			if info["how"] == "times":
				amount *= GameSettings.tower_card_value(card, cards[card])
			else:
				amount += GameSettings.tower_card_value(card, cards[card])
	amount = amount * gear["times"].get(id, 1.0) * perks.factor(id) + perks.plus.get(id, 0.0) + gear["plus"].get(id, 0.0)
	if not masteries.is_empty():
		amount = _mastered_value(id, amount)
	if power.has(id): # from the Vault
		var more := GameSettings.tower_power_amount(id, power[id])
		amount = amount * (1.0 + more) if GameSettings.TOWER_POWER[id]["how"] == "times" else amount + more
	if not enhance.is_empty() and GameSettings.TOWER_ENHANCED.has(id):
		amount *= enhanced(GameSettings.TOWER_ENHANCED[id])
	if relics.has(id):
		var extra := TowerRelics.share(relics, id)
		amount = amount + extra if GameSettings.TOWER_RELIC_STATS[id].get("how", "") == "plus" else amount * (1.0 + extra)
	if id == "health":
		amount *= 1.0 + weapons.health_bonus(self)
	elif id == "defence":
		amount = minf(amount, GameSettings.TOWER_DEFENCE_MOST)
	elif id == "shock_time":
		amount = maxf(amount, GameSettings.TOWER_SHOCK_FASTEST)
	elif id == "wall_rebuild":
		amount = maxf(amount, GameSettings.TOWER_WALL_SOONEST)
	elif id == "defy":
		amount = minf(amount, GameSettings.TOWER_DEFY_MOST)
	elif id == "orbs":
		amount += perks.count("orb")
	elif id == "damage" and has_special("deep_ledger"):
		amount *= maxf(1.0, special("deep_ledger") / 100.0 * str(int(minf(cash, 9e18))).length())
	return amount


## What an Enhancement multiplies by now.
func enhanced(id: String) -> float:
	return GameSettings.tower_enhance_times(id, enhance.get(id, 0))


func orb_size() -> float:
	return GameSettings.TOWER_ORB_SIZE * enhanced("orbs")


## What the Vault multiplies something about ultimate weapons by.
func power_times(id: String) -> float:
	return 1.0 + GameSettings.tower_power_amount(id, int(power.get(id, 0)))


## What the Vault changes about a kind of enemy: "attack", "health" or "third",
## as -0.3 for 30% less.
func foe(kind: String, what: String) -> float:
	var id := "%s/%s" % ["splitter" if kind == "shard" else kind, what]
	return GameSettings.tower_power_amount(id, power[id]) if power.has(id) else 0.0


## Whether a card's mastery works: it's mastered and equipped.
func has_mastery(card: String) -> bool:
	return masteries.has(card) and cards.has(card)


## What a card's mastery is worth, or 0 without it.
func mastery(card: String) -> float:
	return lab_amount("m_" + card) if has_mastery(card) else 0.0


## An upgrade's value with the masteries that change it.
func _mastered_value(id: String, amount: float) -> float:
	if GameSettings.TOWER_MASTERY_TIMES.has(id) and has_mastery(GameSettings.TOWER_MASTERY_TIMES[id]):
		amount *= mastery(GameSettings.TOWER_MASTERY_TIMES[id])
	match id:
		"damage":
			if wave < grudge_until and has_mastery("demon_mode"):
				amount *= mastery("demon_mode")
		"regen":
			if wave < regen_until and has_mastery("second_wind"):
				amount *= mastery("second_wind")
		"crit_chance", "super_chance":
			amount += mastery("weak_spots")
		"super_factor":
			amount *= 1.0 + mastery("weak_spots")
		"defence":
			amount += mastery("extra_defence")
		"wall_rebuild":
			amount += mastery("fortress")
	return amount


## What a piece of research is worth now.
func lab_amount(id: String) -> float:
	return GameSettings.tower_lab_amount(id, int(labs.get(id, 0)))


## The value of a module's special effect, or 0 without it.
func special(id: String) -> float:
	return gear["special"].get(id, 0.0)


func has_special(id: String) -> bool:
	return gear["special"].has(id)


## The value of a special card, or 0 when it isn't equipped.
func card_value(card: String) -> float:
	return GameSettings.tower_card_value(card, cards[card]) if cards.has(card) else 0.0


## What every coin earned is multiplied by: the tier, packs, modules, the Coins
## card and perks. Coins for enemies are multiplied by Coins / kill as well.
func coin_rate() -> float:
	return _base_coin_rate() * perks.factor("coins") * (card_value("treasure_map") if cards.has("treasure_map") else 1.0) * (mastery("treasure_map") if has_mastery("treasure_map") else 1.0)


## What coins for destroying enemies are multiplied by. Coins / kill already
## counts the Coins card and perks.
func kill_coin_rate() -> float:
	return _base_coin_rate() * value("coin_bonus")


func _base_coin_rate() -> float:
	var rate := float(GameSettings.TOWER_TIERS[tier - 1]["coins"]) * float(gear["times"].get("coins", 1.0)) * enhanced("coins") * (1.0 + TowerRelics.share(relics, "coins"))
	for id: String in packs:
		rate *= pow(GameSettings.TOWER_STORE[id].get("coins", 1.0), packs[id])
	return rate


## An ordinary enemy's health and hit on this wave and tier.
func enemy_health() -> float:
	return GameSettings.tower_enemy_health(maxi(1, wave - skipped_health)) * float(GameSettings.TOWER_TIERS[tier - 1]["health"]) * perks.factor("enemy_health")


func enemy_damage() -> float:
	return GameSettings.tower_enemy_damage(maxi(1, wave - skipped_attack)) * float(GameSettings.TOWER_TIERS[tier - 1]["damage"]) * perks.factor("enemy_damage")


func is_maxed(id: String) -> bool:
	return level(id) >= GameSettings.TOWER_UPGRADES[id]["max"]


func cost(id: String) -> int:
	return GameSettings.tower_cash_cost(id, bought[id])


## Whether an upgrade can be bought: some have to be opened in the Workshop.
## Levels from before that rule count as opened.
func is_open(id: String) -> bool:
	var group: String = GameSettings.TOWER_UPGRADES[id].get("unlock", "")
	return group == "" or unlocks.has(group) or int(workshop.get(id, 0)) > 0


func can_buy(id: String) -> bool:
	return not over and is_open(id) and not is_maxed(id) and cash >= cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	cash -= cost(id)
	_add_level(id)
	_note("battle")
	return true


## Buys these upgrades while there's cash for them, the cheapest first. Returns
## how many.
func auto_buy(ids: Array) -> int:
	for count in GameSettings.TOWER_AUTO_BUY_MOST:
		var cheapest := ""
		for id: String in ids:
			if can_buy(id) and (cheapest == "" or cost(id) < cost(cheapest)):
				cheapest = id
		if cheapest == "":
			return count
		buy(cheapest)
	return GameSettings.TOWER_AUTO_BUY_MOST


func _note(what: String, times := 1) -> void:
	did[what] = did.get(what, 0) + times


## The same for what events count the most of at once.
func _note_best(what: String, amount: int) -> void:
	did[what] = maxi(did.get(what, 0), amount)


func _add_level(id: String) -> void:
	var old_health := value("health")
	var old_wall := wall_full()
	bought[id] += 1
	# More health also fills up by the amount gained.
	health += value("health") - old_health
	if wall_left > 0.0:
		wall_left += maxf(0.0, wall_full() - old_wall)


# --- Time ---

## How many times its normal size the play area is. It grows once the range
## would reach past the edge, so enemies always start outside it.
func arena() -> float:
	var room := value("range") * GameSettings.TOWER_VIEW_ROOM
	if cards.has("extra_orb"):
		room = maxf(room, extra_reach() + orb_size() * 1.5)
	return maxf(1.0, room / (GameSettings.TOWER_FIELD.y / 2.0))


func centre() -> Vector2:
	return GameSettings.TOWER_FIELD / 2.0


## Ultimate weapons to use this run: the ones owned, and one a perk has lent.
func armoury() -> Dictionary:
	var loan: String = perks.state["loan"]
	if loan == "" or ultimates.has(loan):
		return ultimates
	var levels := {}
	var parts: Array = GameSettings.TOWER_ULTIMATES[loan]["parts"].keys()
	for i in parts.size():
		levels[parts[i]] = GameSettings.TOWER_LOANS[loan][i]
	return ultimates.merged({loan: levels})


## How far through the wave we are, 0 to 1 (the breather included).
func wave_progress() -> float:
	return clampf(wave_time / wave_length(), 0.0, 1.0)


## Moves the game on by this many seconds and returns what happened.
func step(delta: float) -> Array[Event]:
	var events: Array[Event] = []
	just_killed.clear()
	just_hit.clear()
	just_beams.clear()
	just_pulsed.clear()
	just_blasts.clear()
	weapons.clear_drawing()
	bots.just_started.clear()
	while delta > 0.0001 and not over:
		var part := minf(delta, MAX_STEP)
		delta -= part
		_step_once(part, events)
	return events


## The Vault's automatic Demon mode, Nuke and Seeker barrage.
func _step_automation() -> void:
	if vault.get("demon_auto", 0) == 1:
		use_card("demon_mode")
	if vault.get("nuke_auto", 0) == 1:
		use_card("nuke")
	if vault.get("barrage_auto", 0) == 1:
		weapons.barrage(self)


func _step_once(delta: float, events: Array[Event]) -> void:
	run_time += delta
	if _push_due:
		_push_back()
	if _nuke_due:
		_nuke_due = false
		use_card("nuke")
	perks.step(self, events)
	if not enemies.is_empty():
		_step_automation()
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
	drain_time = maxf(0.0, drain_time - delta)
	if drain_time <= 0.0:
		heal(value("regen") * delta)
	guard_time = maxf(0.0, guard_time - delta)
	demon_time = maxf(0.0, demon_time - delta)
	shield_wait = maxf(0.0, shield_wait - delta)
	super_clock = fmod(super_clock + delta, GameSettings.TOWER_SUPER_TIME + maxf(0.0, GameSettings.TOWER_SUPER_REST + mastery("super_tower")))
	rapid_time = maxf(0.0, rapid_time - delta)
	trophy_time = maxf(0.0, trophy_time - delta)
	fury_time = maxf(0.0, fury_time - delta)
	breath_time = maxf(0.0, breath_time - delta)
	_step_orb(delta, events)
	shock_shown = maxf(0.0, shock_shown - delta)
	_step_wall(delta)
	_step_shock(delta)
	_step_land_mines(delta, events)
	_step_small_orbs(delta, events)
	_step_ray(delta, events)
	_step_overlord_cards(events)
	weapons.step(self, delta, events)
	bots.step(self, delta, events)
	_step_shooting(delta, events)
	_step_bolts(delta, events)


## Every orb: "pos", its "angle", its "reach" from the tower, and which "way" it
## turns: 1 is clockwise, -1 the other way and 0 not at all. The ones from the
## Workshop, perks and modules go clockwise, and the Extra orb card's the other way.
func orbs() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var from_workshop := level("orbs")
	var others := int(value("orbs")) - from_workshop
	var extra := 1 + int(labs.get("extra_orbs", 0)) if cards.has("extra_orb") else 0
	if has_special("standing_guard"): # only the Workshop's still turn
		_ring(found, from_workshop, orb_angle, orb_reach(), 1)
		_ring(found, others, 0.3, orb_reach(), 0)
		_ring(found, extra, 0.8, extra_reach(), 0)
	else:
		_ring(found, from_workshop + others, orb_angle, orb_reach(), 1)
		_ring(found, extra, extra_angle, extra_reach(), -1)
	return found


func _ring(found: Array[Dictionary], count: int, angle: float, reach: float, way: int) -> void:
	for i in count:
		var at := angle + TAU * i / count
		found.append({"pos": centre() + Vector2.from_angle(at) * reach, "angle": at, "reach": reach, "way": way})


func orb_positions() -> Array[Vector2]:
	var found: Array[Vector2] = []
	found.assign(orbs().map(func(orb: Dictionary) -> Vector2: return orb["pos"]))
	return found


## How far out the clockwise orbs are. Range moves them, but not as much.
func orb_reach() -> float:
	return (GameSettings.TOWER_ORB_REACH + maxf(0.0, value("range") - GameSettings.TOWER_ORB_REACH) * GameSettings.TOWER_ORB_FOLLOW) * vault.get("orb_ring", 100) / 100.0


## How far out the Extra orb card's orbs are: the edge of Range, unless the
## adjuster has moved them.
func extra_reach() -> float:
	var edge := value("range")
	return clampf(edge * (1.0 + extra_shift), minf(GameSettings.TOWER_ORB_REACH, edge), edge * GameSettings.TOWER_EXTRA_ORB_MOST)


## Turns a minute of the Extra orb card's orbs.
func extra_speed() -> float:
	return (value("orb_speed") + card_value("extra_orb")) * (1.0 - GameSettings.TOWER_EXTRA_ORB_DRAG * int(labs.get("extra_orbs", 0)))


func has_adjuster() -> bool:
	return cards.has("extra_orb") and int(labs.get("extra_adjust", 0)) > 0


func can_shift_orbs() -> bool:
	return has_adjuster() and not over and not enemies.any(func(enemy: Dictionary) -> bool: return enemy["kind"] == "boss")


func shift_orbs(by: int) -> bool:
	if not can_shift_orbs():
		return false
	var before := extra_reach()
	extra_shift = before / value("range") - 1.0 + by * GameSettings.TOWER_EXTRA_ORB_STEP
	extra_shift = extra_reach() / value("range") - 1.0
	return not is_equal_approx(before, extra_reach())


func _step_orb(delta: float, events: Array[Event]) -> void:
	var turning := orbs()
	if turning.is_empty() and not has_special("moonlets"):
		return
	orb_angle = fmod(orb_angle + value("orb_speed") * TAU / 60.0 * delta, TAU)
	extra_angle = fmod(extra_angle - extra_speed() * TAU / 60.0 * delta, TAU)
	var places := orb_positions()
	var moonlets := moonlet_positions()
	var boss_hit: float = GameSettings.TOWER_LABS["orb_boss"]["step"] * int(labs.get("orb_boss", 0))
	for enemy: Dictionary in enemies.duplicate():
		var touching := []
		for i in places.size():
			if enemy["pos"].distance_to(places[i]) <= enemy["size"] + orb_size():
				touching.append(i)
		if not touching.is_empty():
			_orb_touch(enemy, events)
		if boss_hit > 0.0 and enemy["kind"] == "boss":
			# Once as each orb reaches it, not all the time it's passing.
			var last: Array = enemy.get("orbs_on", [])
			var hits := touching.filter(func(i: int) -> bool: return not last.has(i)).size()
			enemy["orbs_on"] = touching
			if hits > 0 and not is_protected(enemy):
				_damage_enemy(enemy, enemy["max_health"] * boss_hit * hits, false, events)
		if moonlets.any(func(at: Vector2) -> bool: return enemy["pos"].distance_to(at) <= enemy["size"] + 5.0) and _can_touch(enemy, "moonlet"):
			_damage_enemy(enemy, enemy["health"] * GameSettings.TOWER_MOONLET_HIT * (0.25 if _group(enemy) in ["boss", "fleet"] else 1.0), false, events)


## Shockwave: every so often, everything near the tower is pushed away.
func _step_shock(delta: float) -> void:
	if not is_open("shock_size"):
		return
	shock_clock += delta
	if shock_clock < value("shock_time"):
		return
	shock_clock = 0.0
	shock_shown = GameSettings.TOWER_SHOCK_SHOWN
	for enemy in enemies:
		if enemy["kind"] != "boss" and _distance(enemy) <= shock_reach():
			enemy["pos"] += (enemy["pos"] - centre()).normalized() * GameSettings.TOWER_SHOCK_PUSH


# The Wall keeps enemies out until its health is gone, then comes back later.

func wall_full() -> float:
	return value("wall_health") * value("health") if is_open("wall_health") else 0.0


## The most that Wall regen can bring it to.
func wall_most() -> float:
	return wall_full() * (1.0 + GameSettings.TOWER_LABS["wall_over"]["step"] * int(labs.get("wall_over", 0)))


func _step_wall(delta: float) -> void:
	if not is_open("wall_health"):
		return
	wall_guard = maxf(0.0, wall_guard - delta)
	if wall_left > 0.0:
		var repair: float = value("regen") * GameSettings.TOWER_LABS["wall_regen"]["step"] * int(labs.get("wall_regen", 0))
		if repair > 0.0:
			wall_left = maxf(wall_left, minf(wall_most(), wall_left + repair * delta))
		return
	wall_wait = maxf(0.0, wall_wait - delta)
	if wall_wait > 0.0:
		return
	wall_left = wall_full()
	wall_guard = GameSettings.TOWER_LABS["wall_guard"]["step"] * int(labs.get("wall_guard", 0))
	for enemy in enemies:
		_keep_out(enemy)


## Moves an enemy that's inside the Wall to just outside it.
func _keep_out(enemy: Dictionary) -> void:
	var away: Vector2 = enemy["pos"] - centre()
	var edge: float = GameSettings.TOWER_WALL_REACH + enemy["size"]
	if away.length() < edge:
		enemy["pos"] = centre() + (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * edge


## A hit on the Wall. The tower's Defence protects it too, but nothing else does.
func _hurt_wall(amount: float) -> void:
	if wall_guard > 0.0:
		return
	wall_left -= maxf(0.0, amount * (1.0 - value("defence")) - value("defence_flat"))
	if wall_left <= 0.0:
		wall_left = 0.0
		wall_wait = value("wall_rebuild")


## Heat and Thorns after an enemy's hit on the Wall.
func _after_wall_hit(enemy: Dictionary, events: Array[Event]) -> void:
	_heat_up(enemy)
	_thorns(enemy, events, GameSettings.TOWER_LABS["wall_thorns"]["step"] * int(labs.get("wall_thorns", 0)))


## Land mines: a beaten enemy may leave one where it was.
func _drop_mine(at: Vector2) -> void:
	if value("mine_chance") > 0.0 and land_mines.size() < GameSettings.TOWER_LAND_MINES_MOST and _rng.randf() < value("mine_chance"):
		land_mines.append({"pos": at, "time": GameSettings.TOWER_LAND_MINE_WAIT + GameSettings.TOWER_LABS["mine_decay"]["step"] * int(labs.get("mine_decay", 0))})


func _step_land_mines(delta: float, events: Array[Event]) -> void:
	var reach := mine_reach()
	for i in range(land_mines.size() - 1, -1, -1):
		var mine := land_mines[i]
		mine["time"] -= delta
		var near := enemies.filter(func(enemy: Dictionary) -> bool: return enemy["pos"].distance_to(mine["pos"]) <= reach + enemy["size"])
		if near.is_empty() and mine["time"] > 0.0:
			continue
		land_mines.remove_at(i) # any that this one's victims leave go on the end
		just_blasts.append(mine["pos"])
		for enemy: Dictionary in near:
			_note("mine_hit")
			_damage_enemy(enemy, mine_strike() * weapons.light(self, enemy), false, events)
			if enemy["health"] > 0.0:
				_stun(enemy)
			else:
				_note("land_mine")


func mine_reach() -> float:
	return value("mine_radius") * GameSettings.TOWER_LAND_MINE_UNIT * (1.0 + mastery("area_of_effect"))


## What a Land mine does. Critical shots are averaged in, not rolled.
func mine_strike() -> float:
	return value("mine_damage") * value("damage") * (1.0 + (card_value("area_of_effect") if cards.has("area_of_effect") else 0.0)) * (1.0 + value("crit_factor") * value("crit_chance")) \
		* (1.0 + value("super_factor") * value("super_chance") * value("crit_chance"))


## The Mine stun card.
func _stun(enemy: Dictionary) -> void:
	if enemy["kind"] != "boss" and cards.has("mine_stun") and _rng.randf() < GameSettings.TOWER_STUN_CHANCE:
		enemy["held"] = maxf(enemy.get("held", 0.0), card_value("mine_stun") * (0.5 if _group(enemy) == "fleet" else 1.0))
		enemy["dazed"] = true # for Seeing stars
		_note("stun")


func shock_reach() -> float:
	return value("shock_size") * value("range")


## Destroys ordinary enemies. Leaden orbit weighs down the rest.
func _orb_touch(enemy: Dictionary, events: Array[Event]) -> void:
	enemy["gilded"] = true # for Gilded orbs
	if _is_simple(enemy):
		_destroy(enemy, events)
		_note("orb")
	elif has_special("leaden_orbit") and _can_touch(enemy, "orb"):
		var before: float = enemy.get("weight", 0.0)
		enemy["weight"] = minf(GameSettings.TOWER_ORBIT_MOST, before + special("leaden_orbit") / 100.0)
		for what in ["damage", "speed"]:
			enemy[what] *= (1.0 - enemy["weight"]) / (1.0 - before)


## Whether this enemy has rested from the last touch of this kind.
func _can_touch(enemy: Dictionary, kind: String) -> bool:
	if run_time < enemy.get(kind + "_rest", 0.0):
		return false
	enemy[kind + "_rest"] = run_time + GameSettings.TOWER_TOUCH_REST
	return true


func moonlet_positions() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for i in int(special("moonlets")):
		found.append(centre() + Vector2.from_angle(-run_time * GameSettings.TOWER_MOONLET_SPEED + TAU * i / special("moonlets")) * GameSettings.TOWER_MOONLET_REACH)
	return found


## Standing guard: every orb fires small ones, spread round it.
func _step_small_orbs(delta: float, events: Array[Event]) -> void:
	if has_special("standing_guard"):
		small_orb_wait -= delta
		if small_orb_wait <= 0.0:
			small_orb_wait = GameSettings.TOWER_SMALL_ORBS[0]
			for orb in orbs().filter(func(one: Dictionary) -> bool: return one["way"] == 0):
				for i in int(special("standing_guard")):
					small_orbs.append({"pos": orb["pos"], "going": Vector2.from_angle(_rng.randf() * TAU)})
	for i in range(small_orbs.size() - 1, -1, -1):
		var small := small_orbs[i]
		small["pos"] += small["going"] * GameSettings.TOWER_SMALL_ORBS[1] * delta
		if small["pos"].distance_to(centre()) > TowerWeapons.FIELD_EDGE * arena():
			small_orbs.remove_at(i)
			continue
		for enemy in enemies:
			if enemy["pos"].distance_to(small["pos"]) <= enemy["size"] + GameSettings.TOWER_SMALL_ORBS[2]:
				small_orbs.remove_at(i)
				_orb_touch(enemy, events)
				break


func _group(enemy: Dictionary) -> String:
	return GameSettings.TOWER_ENEMIES[enemy["kind"]]["group"]


## Whether an Extra orb or Death ray can destroy it: not an Overlord, an
## elite, a fleet or anything in a Bulwark's field.
func _is_simple(enemy: Dictionary) -> bool:
	return _group(enemy) == "normal" and not is_protected(enemy)


## In a Bulwark's field, or a Bulwark itself.
func is_protected(enemy: Dictionary) -> bool:
	for other in enemies:
		if other["kind"] == "bulwark" and other["pos"].distance_to(enemy["pos"]) <= GameSettings.TOWER_BULWARK_REACH:
			return true
	return false


## Beaten outright by a card.
func _destroy(enemy: Dictionary, events: Array[Event]) -> void:
	_damage_enemy(enemy, enemy["health"], true, events)


func _step_ray(delta: float, events: Array[Event]) -> void:
	if not cards.has("death_ray"):
		return
	ray_wait = maxf(0.0, ray_wait - delta)
	if ray_wait <= 0.0:
		var nearest := _nearest_in_range(has_mastery("death_ray"))
		if nearest.is_empty():
			return # it waits for something to hit
		ray_time = card_value("death_ray")
		ray_wait = GameSettings.TOWER_RAY_WAIT
		ray_angle = (nearest["pos"] - centre()).angle() - PI / 4.0
		for enemy in enemies:
			enemy.erase("rayed")
		events.append(Event.RAY)
	if ray_time <= 0.0:
		return
	ray_time -= delta
	ray_angle += PI / 2.0 * delta / card_value("death_ray")
	var end := centre() + Vector2.from_angle(ray_angle) * value("range")
	for enemy: Dictionary in enemies.duplicate():
		if Geometry2D.get_closest_point_to_segment(enemy["pos"], centre(), end).distance_to(enemy["pos"]) > enemy["size"] + GameSettings.TOWER_RAY_WIDTH / 2.0:
			continue
		if _is_simple(enemy):
			if vault.get("soft_ray", 0) == 0:
				_destroy(enemy, events)
				_note("ray")
			elif not enemy.has("rayed"): # Soft Death ray, once each time
				enemy["rayed"] = true
				_damage_enemy(enemy, enemy["health"] * 0.99, false, events)
		elif has_mastery("death_ray") and not enemy.has("rayed") and is_protected(enemy): # Piercing ray, once each time
			enemy["rayed"] = true
			_damage_enemy(enemy, enemy["max_health"] * mastery("death_ray"), false, events, false, false)


func _nearest_in_range(protected_too := false) -> Dictionary:
	var nearest := {}
	var closest := value("range")
	for enemy in enemies:
		if _distance(enemy) <= closest and (_is_simple(enemy) or protected_too and is_protected(enemy)):
			closest = _distance(enemy)
			nearest = enemy
	return nearest


## Plasma cannon and Energy net, once for each Overlord that comes into range.
func _step_overlord_cards(events: Array[Event]) -> void:
	if not cards.has("plasma_cannon") and not cards.has("energy_net"):
		return
	for enemy: Dictionary in enemies.duplicate():
		if _group(enemy) == "elite" and has_mastery("plasma_cannon") and not enemy.has("blasted") and _distance(enemy) <= value("range") + GameSettings.TOWER_PLASMA_REACH:
			enemy["blasted"] = true
			_damage_enemy(enemy, enemy["max_health"] * card_value("plasma_cannon") * mastery("plasma_cannon"), true, events)
		if enemy["kind"] != "boss" or enemy.has("met"):
			continue
		if cards.has("plasma_cannon") and not enemy.has("blasted") and _distance(enemy) <= value("range") + GameSettings.TOWER_PLASMA_REACH:
			enemy["blasted"] = true
			_damage_enemy(enemy, enemy["max_health"] * card_value("plasma_cannon"), true, events)
		if _distance(enemy) <= value("range"):
			enemy["met"] = true
			enemy["held"] = maxf(enemy.get("held", 0.0), card_value("energy_net"))
			if cards.has("energy_net"):
				_note("net")
				enemy["netted"] = run_time + card_value("energy_net") + GameSettings.TOWER_NET_AFTER


func is_super() -> bool:
	return cards.has("super_tower") and super_clock < GameSettings.TOWER_SUPER_TIME


## Damage of an ordinary bolt now, with everything that comes and goes.
func strength() -> float:
	var amount := value("damage")
	if is_super():
		amount *= card_value("super_tower")
	if demon_time > 0.0:
		amount *= GameSettings.TOWER_DEMON_DAMAGE
	if trophy_time > 0.0:
		amount *= GameSettings.TOWER_TROPHY_DAMAGE
	if cards.has("berserker"):
		amount += rage()
	return amount


## What Berserker adds to each bolt: up to 7 times the Damage, so 8 in all.
func rage() -> float:
	return minf((hurt_total + hungry_total) * card_value("berserker"), value("damage") * (GameSettings.TOWER_FURY_LIMIT if fury_time > 0.0 and has_mastery("berserker") else GameSettings.TOWER_BERSERK_LIMIT))


## The two cards with a button. True if it worked.
func use_card(card: String) -> bool:
	if over or not can_use(card):
		return false
	if card == "demon_mode":
		demon_used = true
		demon_time = card_value(card)
		guard_time = maxf(guard_time, demon_time)
		grudge_until = wave + GameSettings.TOWER_MASTERY_WAVES[card]
		return true
	nuke_used = true
	fallout_until = wave + GameSettings.TOWER_MASTERY_WAVES[card]
	guard_time = maxf(guard_time, GameSettings.TOWER_NUKE_GUARD)
	var hit := enemies.filter(func(enemy: Dictionary) -> bool: return enemy["kind"] != "boss" and not is_protected(enemy))
	for i in range(hit.size() - 1, 0, -1): # shuffled with our own dice
		var other := _rng.randi_range(0, i)
		var kept: Dictionary = hit[i]
		hit[i] = hit[other]
		hit[other] = kept
	var events: Array[Event] = []
	for enemy: Dictionary in hit.slice(0, ceili(hit.size() * card_value(card))):
		_destroy(enemy, events)
		_note("nuke")
	return true


func can_use(card: String) -> bool:
	return cards.has(card) and not is_sprinting() and not (demon_used if card == "demon_mode" else nuke_used)


func _second_wind() -> void:
	second_wind_used = true
	regen_until = wave + GameSettings.TOWER_MASTERY_WAVES["second_wind"]
	health = value("health") * GameSettings.TOWER_REVIVE_HEALTH
	guard_time = maxf(guard_time, card_value("second_wind"))
	if is_open("wall_health"):
		wall_left = maxf(wall_left, wall_full())


# --- Saving a run in progress ---

const _SAVED := ["wave", "wave_time", "health", "cash", "coins_earned", "kills", "second_wind_used", "_spawn_gap", "_spawn_timer", "_shot_timer"]
const _SAVED_LATER := ["wall_left", "wall_wait", "wall_guard", "orb_angle", "extra_angle", "extra_shift", "shock_clock", "shock_shown", "guard_time", "demon_time", "demon_used", "nuke_used", "super_clock",
	"ray_time", "ray_wait", "ray_angle", "shield_wait", "hurt_total", "run_time", "cash_total", "damage_dealt", "wave_earned_cash", "wave_earned_coins", "cells_earned", "wave_earned_cells",
	"hungry_total", "regen_until", "grudge_until", "fallout_until", "fury_time", "drain_time", "bulwark_wave", "skipped_attack", "skipped_health", "rapid_time", "trophy_time", "breath_time", "small_orb_wait", "free_last_wave", "skip_attack_part", "skip_health_part", "calm_waves", "full_interest", "carded", "hurt_before"] # older saves don't have these


## Everything needed to carry this run on later. Bolts in the air are left
## out; the tower just shoots again.
func save_run() -> Dictionary:
	var saved := {"tier": tier, "bought": bought.merged({"version": LEVELS_VERSION}), "cards": cards.duplicate(), "enemies": enemies.duplicate(true), "spits": spits.map(func(spit: Dictionary) -> Dictionary: return spit.duplicate()), "to_spawn": Array(_to_spawn)}
	for key: String in _SAVED + _SAVED_LATER:
		saved[key] = get(key)
	saved["weapons"] = weapons.save()
	saved["bots"] = bots.save()
	saved["land_mines"] = land_mines.duplicate(true)
	saved["perks"] = perks.save()
	for enemy: Dictionary in saved["enemies"]:
		enemy["incoming"] = 0.0
	# A shot is saved with its Spitter's place in the list, if it's still there.
	for spit: Dictionary in saved["spits"]:
		var from: Dictionary = spit.get("from", {})
		spit.erase("from")
		for i in enemies.size():
			if is_same(enemies[i], from):
				spit["from"] = i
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
		var from: Variant = spit.get("from", 0)
		if not from is int or from < 0 or (spit.has("from") and from >= saved["enemies"].size()):
			return false
	return saved["health"] > 0.0 and saved["wave"] >= 1


## Upgrade levels from a save, brought up to date: "Free upgrade" has become
## three, and each gets the level it had.
static func carry_over(levels: Dictionary) -> Dictionary:
	if levels.get("version", 1) >= LEVELS_VERSION:
		return levels
	var updated := levels.duplicate()
	if levels.has("free_upgrade"):
		for id in ["free_attack", "free_defence", "free_utility"]:
			updated[id] = int(levels["free_upgrade"]) * 2
		updated.erase("free_upgrade")
	var times: Dictionary = OLDEST_LEVELS if levels.has("free_upgrade") else SMALLER_LEVELS
	for id: String in times:
		updated[id] = ceili(int(levels.get(id, 0)) * times[id])
	return updated


## Carries on a run from save_run().
func load_run(saved: Dictionary) -> void:
	tier = saved.get("tier", 1)
	new_run()
	var saved_levels := carry_over(saved["bought"])
	for id in bought:
		bought[id] = clampi(int(saved_levels.get(id, 0)), 0, GameSettings.TOWER_UPGRADES[id]["max"])
	cards = saved["cards"].duplicate()
	for key: String in _SAVED:
		set(key, saved[key])
	for key: String in _SAVED_LATER:
		set(key, type_convert(saved.get(key, 0), typeof(get(key))))
	enemies.assign(saved["enemies"].duplicate(true))
	spits.assign(saved["spits"].duplicate(true))
	for spit in spits:
		if spit.has("from"):
			spit["from"] = enemies[spit["from"]]
	_to_spawn.assign(saved["to_spawn"])
	perks.load_state(self, saved.get("perks"))
	var mines: Variant = saved.get("land_mines") # older saves have none
	if mines is Array:
		land_mines.assign(mines.filter(func(mine: Variant) -> bool: return mine is Dictionary and mine.get("pos") is Vector2 and mine.get("time") is float))
	weapons.load_state(saved.get("weapons"))
	bots.load_state(saved.get("bots"))
	weapons.count_stolen(self)


# --- Waves ---

func _begin_wave(number: int) -> void:
	wave = number
	hurt_before = hurt_total
	carded = carded or not cards.is_empty()
	_note_best("reach", wave)
	if not carded:
		_note_best("bare_%d" % tier, wave)
	perks.refresh(self) # perk research may have finished
	wave_time = 0.0
	wave_earned_cash = 0.0
	wave_earned_coins = 0.0
	wave_earned_cells = 0.0
	_spawn_timer = 0.0
	_to_spawn.clear()
	for i in GameSettings.tower_wave_enemies(number):
		_to_spawn.append(_pick_kind(number))
		if cards.has("enemy_balance") and _to_spawn.back() == "drifter" and _rng.randf() < GameSettings.TOWER_BALANCE_CHANCE:
			_to_spawn.append("drifter")
	var guests: Array[String] = []
	if GameSettings.tower_is_fleet_wave(number, tier):
		var fleets := GameSettings.TOWER_ENEMIES.keys().filter(func(kind: String) -> bool: return GameSettings.TOWER_ENEMIES[kind]["group"] == "fleet")
		guests.append(fleets[_rng.randi_range(0, fleets.size() - 1)])
		for i in _rng.randi_range(GameSettings.TOWER_FLEET_ESCORTS[0], GameSettings.TOWER_FLEET_ESCORTS[1]):
			_to_spawn.append(GameSettings.TOWER_ENEMIES[guests[0]]["escort"])
	_spawn_gap = GameSettings.TOWER_WAVE_TIME / _to_spawn.size()
	for steps: Array in [GameSettings.TOWER_ELITES, GameSettings.TOWER_SECOND_ELITES]:
		if _rng.randf() * 100.0 < GameSettings.tower_elite_chance(steps, number, tier):
			guests.append(["leech", "splitter", "lancer"][_rng.randi_range(0, 2)])
	for kind in guests: # at any time in the wave
		_to_spawn.insert(_rng.randi_range(0, _to_spawn.size()), kind)
	if is_boss_wave(number, tier) or is_sprinting():
		_to_spawn.push_front("boss")


static func is_boss_wave(number: int, on_tier := 1) -> bool:
	return number % GameSettings.tower_boss_every(on_tier) == 0


## A random normal enemy for this wave, by its share of the wave. Bulwarks come
## one at a time, with a rest in between.
func _pick_kind(number: int) -> String:
	var roll := _rng.randf() * 100.0
	var mix := _mix_wave(number)
	for kind in GameSettings.TOWER_ENEMIES:
		if GameSettings.TOWER_ENEMIES[kind]["group"] != "normal":
			continue
		roll -= GameSettings.tower_enemy_chance(kind, mix, tier)
		if roll < 0.0:
			if kind == "bulwark":
				if bulwark_wave > 0 and number - bulwark_wave < GameSettings.tower_bulwark_rest(tier) \
						or enemies.filter(func(e: Dictionary) -> bool: return e["kind"] == "bulwark").size() >= GameSettings.TOWER_BULWARK_LIMIT:
					return "drifter"
				bulwark_wave = number
			return kind
	return "drifter"


## The wave whose mix of enemies comes on this one: a later one with Crowded waves.
func _mix_wave(number: int) -> int:
	return roundi(number * mastery("wave_accelerator")) if has_mastery("wave_accelerator") and vault.get("crowd_switch", 0) == 0 else number


func _step_wave(delta: float, events: Array[Event]) -> void:
	wave_time += delta
	_spawn_timer -= delta
	while _spawn_timer <= 0.0 and not _to_spawn.is_empty():
		var group: String = GameSettings.TOWER_ENEMIES[_to_spawn[0]]["group"]
		var room := _has_room(_to_spawn[0])
		if group == "normal" and not room:
			break # it waits its turn
		var kind: String = _to_spawn.pop_front()
		if group == "normal":
			_spawn_timer += _spawn_gap
		if room:
			spawn(kind)
			if group == "elite" and has_mastery("enemy_balance") and _has_room(kind) and _rng.randf() < mastery("enemy_balance"):
				spawn(kind)
			if kind == "boss":
				events.append(Event.BOSS_ARRIVED)
	if wave_time >= wave_length():
		var sprinting := is_sprinting()
		_survived_wave(events)
		_begin_wave(_next_wave(events))
		if not sprinting:
			_pay_coins()
		events.append(Event.WAVE_STARTED)


## Whether another of this kind fits on screen.
func _has_room(kind: String) -> bool:
	var group: String = GameSettings.TOWER_ENEMIES[kind]["group"]
	var same_group := 0
	var same_kind := 0
	for enemy in enemies:
		same_group += int(_group(enemy) == group and enemy["kind"] != "shard")
		same_kind += int(enemy["kind"] == kind)
	match group:
		"normal":
			return same_group < GameSettings.TOWER_ENEMY_LIMIT
		"elite":
			return same_group < GameSettings.TOWER_ELITE_LIMIT and same_kind < GameSettings.TOWER_ELITE_KIND_LIMIT
		"boss":
			return same_group < GameSettings.TOWER_BOSS_LIMIT
	return true


## Seconds in a wave, with its breather.
func wave_length() -> float:
	return GameSettings.TOWER_WAVE_TIME + GameSettings.TOWER_BREAK_TIME * (1.0 - card_value("wave_accelerator"))


## The wave Intro sprint jumps ahead to, and whether it's still on its way.
func sprint_end() -> int:
	return mini(int(card_value("intro_sprint") * (mastery("intro_sprint") if has_mastery("intro_sprint") else 1.0)), best_wave)


func is_sprinting() -> bool:
	return wave < sprint_end()


func _next_wave(events: Array[Event]) -> int:
	if is_sprinting():
		var ahead := mini(wave + GameSettings.TOWER_SPRINT_JUMP, sprint_end())
		_note("sprint_skip", ahead - wave - 1)
		return ahead
	var next := wave + 1
	var last_cash := wave_earned_cash * GameSettings.TOWER_SKIP_PAY
	var last_coins := wave_earned_coins * GameSettings.TOWER_SKIP_PAY
	while cards.has("wave_skip") and wave > 1 and not is_boss_wave(next, tier) and _rng.randf() < card_value("wave_skip"):
		_skip_wave(last_cash, last_coins, events)
		next += 1
		if has_mastery("wave_skip") and not is_boss_wave(next, tier) and _rng.randf() < mastery("wave_skip"): # Double skip
			_skip_wave(last_cash, last_coins, events)
			next += 1
	return next


## What a skipped wave pays.
func _skip_wave(last_cash: float, last_coins: float, events: Array[Event]) -> void:
	_note("wave_skip")
	_pay_cash()
	_pay_coins()
	_skip_levels()
	cash += last_cash
	cash_total += last_cash
	coins_earned += last_coins
	cells_earned += wave_earned_cells * GameSettings.TOWER_SKIP_PAY
	_free_upgrades(events)
	events.append(Event.WAVE_SKIPPED)
	weapons.wave_skipped(self)


func _survived_wave(events: Array[Event]) -> void:
	events.append(Event.WAVE_SURVIVED)
	_note("waves")
	calm_waves = calm_waves + 1 if hurt_total == hurt_before else 0
	_note_best("calm", calm_waves)
	_pay_cash()
	_skip_levels()
	last_free_upgrades.clear()
	_free_upgrades(events)
	if is_open("recovery") and (labs.get("package_boss", 0) > 0 and is_boss_wave(wave, tier) or _rng.randf() < value("package_chance")):
		health = maxf(health, minf(most_health(), health + value("health") * value("recovery")))
		if has_special("second_breath"):
			breath_time = special("second_breath") + GameSettings.TOWER_BREATH[1]
		if has_special("quick_parcel"):
			weapons.hurry(special("quick_parcel"))
		if has_mastery("package_chance") and _rng.randf() < mastery("package_chance"):
			gift_modules += 1
		_note("package")
		events.append(Event.PACKAGE)


## Enemy level skips. The shares add up, and each whole 100% keeps enemies'
## attack or health at the same level for a wave. Happens after each wave, and
## for each one skipped.
func _skip_levels() -> void:
	if is_open("skip_attack") or gear["plus"].has("skip_attack") or relics.has("skip_attack"):
		skip_attack_part += value("skip_attack")
		var whole := floori(skip_attack_part + 0.000001)
		skipped_attack += whole
		_note("level_skip", whole)
		skip_attack_part -= whole
	if is_open("skip_health") or gear["plus"].has("skip_health") or relics.has("skip_health"):
		skip_health_part += value("skip_health")
		var whole := floori(skip_health_part + 0.000001)
		skipped_health += whole
		_note("level_skip", whole)
		skip_health_part -= whole


## How far recovery packages can lift health.
func most_health() -> float:
	return value("health") * value("max_recovery")


## Health regen and Life steal stop at full health.
func heal(amount: float) -> void:
	health = maxf(health, minf(value("health"), health + amount))


## A chance of a free upgrade from each tab. Past 100%, the rest is the chance
## of one more. Happens after each wave, and again for each one skipped.
func _free_upgrades(events: Array[Event]) -> void:
	for tab: String in ["attack", "defence", "utility"]:
		var chance := value("free_" + tab)
		for i in int(chance) + int(_rng.randf() < fmod(chance, 1.0)):
			var choices: Array = GameSettings.TOWER_UPGRADES.keys().filter(func(id: String) -> bool:
				return GameSettings.TOWER_UPGRADES[id]["tab"] == tab and is_open(id) and not is_maxed(id) and not (has_mastery("free_upgrades") and kept_out.has(id)))
			if choices.is_empty():
				break
			last_free_upgrades.append(choices[_rng.randi_range(0, choices.size() - 1)])
			_add_level(last_free_upgrades.back())
			_note("free")
	free_last_wave = last_free_upgrades.size()
	if not last_free_upgrades.is_empty() and not events.has(Event.FREE_UPGRADE):
		events.append(Event.FREE_UPGRADE)


## The most cash that one wave's interest can pay.
func most_interest() -> float:
	return GameSettings.TOWER_INTEREST_MOST[int(labs.get("max_interest", 0))] * enhanced("cash")


## Whether interest would pay the most it can if the wave ended now.
func is_interest_full() -> bool:
	return (cash + value("wave_cash") * value("cash_bonus")) * value("interest") >= most_interest()


## The cash and then the interest for getting to the end of a wave, from wave 2.
func _pay_cash() -> void:
	if wave < 2:
		return
	var paid := value("wave_cash") * value("cash_bonus")
	cash += paid
	var interest := minf(cash * value("interest"), most_interest()) # counts what was just paid
	full_interest = full_interest + 1 if interest > 0.0 and interest >= most_interest() else 0
	_note_best("interest", full_interest)
	cash += interest
	cash_total += paid + interest


## The coins for getting to a new wave.
func _pay_coins() -> void:
	coins_earned += value("wave_coins") * coin_rate()
	wave_earned_coins += value("wave_coins") * coin_rate()


## Puts an enemy just outside a random point on the edge of the play area.
func spawn(kind: String, at := Vector2.INF) -> Dictionary:
	var info: Dictionary = GameSettings.TOWER_ENEMIES[kind]
	if at == Vector2.INF:
		var direction := Vector2.from_angle(_rng.randf() * TAU)
		var half: Vector2 = centre() * arena() + Vector2.ONE * float(info["size"])
		var reach := minf(half.x / maxf(absf(direction.x), 0.0001), half.y / maxf(absf(direction.y), 0.0001))
		at = centre() + direction * reach
	var full := enemy_health() * float(info["health"])
	var enemy := {
		"kind": kind, "pos": at, "health": full, "max_health": full,
		"damage": enemy_damage() * float(info["damage"]),
		"speed": GameSettings.tower_enemy_speed(kind, wave) * perks.factor("enemy_speed"), "size": float(info["size"]), "stop": float(info["stop"]),
		"cash": float(info["cash"]) * GameSettings.tower_enemy_cash(wave), "wave": wave,
		"hit_timer": 0.0, "incoming": 0.0, "flash": 0.0,
	}
	enemy["health"] *= 1.0 + foe(kind, "health")
	enemy["max_health"] = enemy["health"]
	if kind == "dart":
		enemy["speed"] *= 1.0 + foe(kind, "third")
	if kind == "spitter":
		enemy["stop"] *= 1.0 + foe(kind, "third")
	if weapons.rush_on(self):
		enemy["rush"] = weapons.state["rush"]
	if kind == "boss":
		enemy["health"] *= perks.factor("boss_health")
		enemy["max_health"] = enemy["health"]
		enemy["speed"] *= perks.factor("boss_speed")
	if kind == "spitter":
		enemy["stop"] *= perks.factor("ranged_stop")
		enemy["damage"] *= perks.factor("ranged_damage")
	# Ciaran chose every Overlord, not just one in 50 waves. Not in Intro sprint,
	# or starting again and again would be the quickest way to earn them.
	if kind == "boss":
		enemy["stones"] = 0 if is_sprinting() else tier
	if kind == "drifter" and cards.has("critical_coin") and _rng.randf() < card_value("critical_coin"):
		enemy["extra_coin"] = true
	if kind == "splitter":
		enemy["splits"] = GameSettings.TOWER_SPLITTER_SPLITS
	if kind == "dynamo": # starts as weak as wave 1, but grows with each hit
		enemy["damage"] = GameSettings.tower_enemy_damage(1) * float(GameSettings.TOWER_TIERS[tier - 1]["damage"]) * perks.factor("enemy_damage")
	if _group(enemy) == "normal" and has_special("grim_notice") and _rng.randf() * 100.0 < special("grim_notice"):
		enemy["doomed"] = true
	enemies.append(enemy)
	return enemy


# --- Enemies ---

func _step_enemies(delta: float, events: Array[Event]) -> void:
	# Goes backwards because thorns can remove the enemy we're on.
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		enemy["flash"] = maxf(0.0, enemy["flash"] - delta)
		enemy["hit_timer"] = maxf(0.0, enemy["hit_timer"] - delta)
		if enemy.get("held", 0.0) > 0.0: # by an Energy net
			enemy["held"] -= delta
			continue
		var caught := weapons.pull(self, enemy, delta)
		if caught and (weapons.hushed(self, enemy) or _distance(enemy) > enemy["stop"]):
			continue
		if wall_left > 0.0:
			_keep_out(enemy) # such as the halves of a Splitter
		weapons.spin(self, enemy, delta)
		var to_tower: Vector2 = centre() - enemy["pos"]
		var stop := maxf(enemy["stop"], (GameSettings.TOWER_WALL_REACH if wall_left > 0.0 else GameSettings.TOWER_RADIUS) + enemy["size"])
		var distance := to_tower.length()
		if distance > stop + 0.01:
			var pace: float = enemy["speed"]
			if cards.has("cold_ring") and _distance(enemy) <= value("range"):
				pace *= 1.0 - card_value("cold_ring")
			pace *= weapons.pace(self, enemy) * bots.pace(enemy)
			if enemy["kind"] == "lancer":
				enemy["hit_timer"] = _hit_time(enemy) # it charges up once it's in place
			enemy["pos"] += to_tower / distance * minf(pace * delta, distance - stop)
			continue
		if enemy["hit_timer"] > 0.0:
			continue
		enemy["hit_timer"] = _hit_time(enemy)
		if weapons.misses(self, enemy) or enemy.has("dazed") and has_mastery("mine_stun") and _rng.randf() < mastery("mine_stun"):
			continue
		if enemy["kind"] == "lancer":
			just_beams.append({"pos": enemy["pos"], "kind": "lancer"})
			_hurt_tower(_hit_strength(enemy), events)
			_heat_up(enemy)
			_thorns(enemy, events)
			continue
		if enemy["kind"] == "leech":
			just_beams.append({"pos": enemy["pos"], "kind": "leech"})
			_drain_tower(events)
			_thorns(enemy, events, GameSettings.TOWER_LABS["leech_thorns"]["step"] * int(labs.get("leech_thorns", 0)))
			continue
		if enemy["kind"] == "herald":
			_pulse(enemy)
			continue
		if wall_left > 0.0 and enemy["stop"] <= 0.0: # it can only reach the Wall
			_hurt_wall(_hit_strength(enemy))
			_after_wall_hit(enemy, events)
			continue
		if enemy["kind"] == "gremlin" and foe("gremlin", "third") > 0.0 and _rng.randf() < foe("gremlin", "third"):
			continue
		if enemy["kind"] == "gremlin":
			weapons.steal(self, enemy)
			_thorns(enemy, events)
			continue
		if enemy["stop"] > 0.0:
			_shoot_tower(enemy)
			continue
		_hurt_tower(_hit_strength(enemy), events)
		_heat_up(enemy)
		_thorns(enemy, events)


## What an enemy's next hit would do, before the tower's defences.
func _hit_strength(enemy: Dictionary) -> float:
	return enemy["damage"] * (1.0 + foe(enemy["kind"], "attack")) * enemy.get("heat", 1.0) * weapons.softened(self, enemy) * weapons.weakened(self, enemy) * bots.weakened(self, enemy)


## Every hit makes an enemy's next one harder.
func _heat_up(enemy: Dictionary) -> void:
	enemy["heat"] = enemy.get("heat", 1.0) * (pow(GameSettings.TOWER_DYNAMO_GROWTH, 1.0 + foe("dynamo", "third")) if enemy["kind"] == "dynamo" else GameSettings.TOWER_HEAT)


func _shoot_tower(enemy: Dictionary) -> void:
	spits.append({"pos": enemy["pos"], "damage": _hit_strength(enemy), "from": enemy, "kind": enemy["kind"]})


## A Leech's beam: a share of the tower's full health, whatever its defences.
func _drain_tower(events: Array[Event]) -> void:
	if guard_time > 0.0:
		return
	drain_time = GameSettings.TOWER_HIT_TIME * _hit_wait() / _foe_pace("leech") + MAX_STEP * 2.0 # until its next
	var amount := value("health") * GameSettings.TOWER_LEECH_DRAIN * (1.0 + foe("leech", "attack"))
	if amount >= health:
		for rescue: String in GameSettings.TOWER_RESCUES if rescues.is_empty() else rescues:
			if rescue != "energy_shield" and _rescue(rescue, amount, events): # no shield stops a Leech
				return
	health -= amount
	hurt_total += amount
	events.append(Event.TOWER_HIT)


## A Herald gives the enemies round it more health.
func _pulse(herald: Dictionary) -> void:
	just_pulsed.append(herald["pos"])
	for enemy in enemies:
		var pulses: int = enemy.get("pulses", 0)
		if _group(enemy) in ["boss", "fleet"] or pulses >= GameSettings.TOWER_HERALD_PULSES \
				or enemy["pos"].distance_to(herald["pos"]) > GameSettings.TOWER_HERALD_REACH:
			continue
		enemy["pulses"] = pulses + 1
		for what in ["health", "max_health"]:
			enemy[what] *= 1.0 + (GameSettings.TOWER_HERALD_BOOST - 1.0) * (1.0 + foe("herald", "attack"))


## Thorn damage, for an enemy whose hit has just landed on the tower, even if
## it did no damage. `part` is how much of it: a Leech only takes what research gives.
func _thorns(enemy: Dictionary, events: Array[Event], part := 1.0) -> void:
	var share := value("thorns") * part
	if _group(enemy) == "fleet":
		share *= GameSettings.TOWER_FLEET_THORNS * enemy["health"] / enemy["max_health"]
	if enemy["kind"] == "boss":
		share *= GameSettings.TOWER_BOSS_THORNS
	if share > 0.0 and is_protected(enemy):
		share *= 1.0 - GameSettings.TOWER_BULWARK_THORNS
	if share > 0.0:
		_damage_enemy(enemy, enemy["max_health"] * share, false, events, false, false)


func _hit_time(enemy: Dictionary) -> float:
	return GameSettings.TOWER_ENEMIES[enemy["kind"]].get("hit_time", GameSettings.TOWER_HIT_TIME) * _hit_wait() / _foe_pace(enemy["kind"]) / (1.0 - enemy.get("titan", 0.0)) # titan is from the Static bot


## Attack speed left to elites and fleets after the Vault, from 1 down to 0.7.
func _foe_pace(kind: String) -> float:
	match kind:
		"gremlin":
			return 1.0 + foe(kind, "attack")
		"leech", "splitter", "shard", "lancer", "herald":
			return 1.0 + foe(kind, "third")
	return 1.0


## How many times as long enemies wait between hits, with Cold hands and Fallout.
func _hit_wait() -> float:
	return (1.0 + mastery("cold_ring")) / (1.0 - (mastery("nuke") if wave < fallout_until else 0.0))


## Push back: what Energy shield does as it blocks a hit.
func _push_back() -> void:
	_push_due = false
	spits.clear()
	for enemy in enemies:
		enemy["pos"] += (enemy["pos"] - centre()).normalized() * value("range") * mastery("energy_shield")
		if enemy["kind"] == "lancer":
			enemy["hit_timer"] = _hit_time(enemy)


func _step_spits(delta: float, events: Array[Event]) -> void:
	for i in range(spits.size() - 1, -1, -1):
		var spit := spits[i]
		var outside: bool = spit["pos"].distance_to(centre()) >= GameSettings.TOWER_WALL_REACH
		spit["pos"] = spit["pos"].move_toward(centre(), 240.0 * delta)
		if wall_left > 0.0 and outside and spit["pos"].distance_to(centre()) < GameSettings.TOWER_WALL_REACH:
			_hurt_wall(spit["damage"])
			spits.remove_at(i)
			if spit.has("from"):
				_after_wall_hit(spit["from"], events)
			continue
		if spit["pos"].distance_to(centre()) <= GameSettings.TOWER_RADIUS:
			_hurt_tower(spit["damage"], events)
			spits.remove_at(i)
			if spit.has("from"): # shots in older saves don't say who fired them
				_heat_up(spit["from"])
				_thorns(spit["from"], events)


func _hurt_tower(amount: float, events: Array[Event]) -> void:
	if guard_time > 0.0:
		return
	amount = weapons.shielded(self, amount)
	amount = maxf(0.0, amount * (1.0 - value("defence")) - value("defence_flat")) * weapons.sheltered(self)
	for rescue: String in GameSettings.TOWER_RESCUES if rescues.is_empty() else rescues:
		if amount > 0.0 and _rescue(rescue, amount, events):
			return
	if amount > 0.0:
		health -= amount
		hurt_total += amount
		weapons.state["charges"] = 0 # the Aegis starts again
		events.append(Event.TOWER_HIT)
		if vault.get("barrage_auto", 0) == 2:
			weapons.barrage(self)


## Whether this saves the tower from a hit. All but Energy shield only try
## when it would destroy the tower.
func _rescue(what: String, amount: float, events: Array[Event]) -> bool:
	var deadly := amount >= health
	match what:
		"defy":
			return deadly and _defies()
		"energy_shield":
			if not cards.has(what) or shield_wait > 0.0 or (not deadly and vault.get("careful_shield", 0) == 1):
				return false
			shield_wait = card_value(what) * 60.0
			_push_due = has_mastery(what)
			_note("shield")
			return true
		"second_wind":
			if not deadly or not cards.has(what) or second_wind_used:
				return false
			hurt_total += amount
			weapons.state["charges"] = 0
			events.append(Event.TOWER_HIT)
			_second_wind()
			events.append(Event.SECOND_WIND)
			return true
		"demon_mode", "nuke":
			if not deadly or vault.get("demon_auto" if what == "demon_mode" else "nuke_auto", 0) != 2 or not can_use(what):
				return false
			hurt_total += amount
			weapons.state["charges"] = 0
			events.append(Event.TOWER_HIT)
			health = minf(health, 1.0)
			if what == "nuke":
				_nuke_due = true # after the enemies have had their turn
				guard_time = maxf(guard_time, GameSettings.TOWER_NUKE_GUARD)
			else:
				use_card(what)
			return true
	return false


## Defy death: whether this deadly hit is ignored.
func _defies() -> bool:
	var saved := value("defy") > 0.0 and _rng.randf() < value("defy")
	if saved and has_mastery("berserker"):
		fury_time = mastery("berserker")
	return saved


## Returns the damage done, counting any beyond what the enemy had left.
func _damage_enemy(enemy: Dictionary, amount: float, critical: bool, events: Array[Event], twice := false, blockable := true) -> float:
	if enemy["health"] <= 0.0:
		return 0.0
	amount *= 1.0 + GameSettings.TOWER_SHOCK_STEP * enemy.get("shock", 0) # Static charge
	if enemy.has("shocked"): # by Storm arc
		amount *= 1.0 + lab_amount("arc_shock_power")
	if enemy.get("netted", 0.0) > run_time and has_mastery("energy_net"):
		amount *= mastery("energy_net")
	if blockable and amount < enemy["health"] / (1.0 - GameSettings.TOWER_BULWARK_BLOCK) and is_protected(enemy):
		amount *= 1.0 - GameSettings.TOWER_BULWARK_BLOCK # a bigger hit gets through anyway
	damage_dealt += minf(amount, enemy["health"])
	enemy["health"] -= amount
	enemy["flash"] = 0.1
	just_hit.append({"pos": enemy["pos"], "damage": amount, "critical": critical, "super": twice})
	if enemy["health"] > 0.0:
		events.append(Event.HIT)
		return amount
	enemies.erase(enemy)
	kills += 1
	if vault.has("hungry_berserker"):
		hungry_total += enemy["damage"] * GameSettings.TOWER_HUNGRY_SHARE
	if enemy.has("stolen"): # the levels it took come back
		weapons.count_stolen(self)
	_note("enemies")
	_note(enemy["kind"])
	if enemy["kind"] == "boss" and enemy["pos"].distance_to(centre()) > value("range") + enemy["size"]:
		_note("far_boss")
	if demon_time > 0.0:
		_note("demon")
	weapons.count_kill(self, enemy)
	if has_special("trophy_hunter") and _group(enemy) != "normal":
		trophy_time = special("trophy_hunter")
	if enemy.get("splits", 0) > 0:
		var turn := _rng.randf() * TAU
		var split: int = GameSettings.TOWER_SPLITTER_SPLITS - enemy["splits"] + 1
		var weaker := 0.5 if split == 1 else pow(float(split - 1) / split, 2.0) # makes 1, 1/4, 1/9 and 1/16 of a Drifter
		for side in [0.0, PI]:
			var half := spawn("shard", enemy["pos"] + Vector2.from_angle(turn + side) * enemy["size"] * 0.8)
			half["splits"] = enemy["splits"] - 1
			half["size"] = enemy["size"] * 0.82
			half["max_health"] = enemy["max_health"] * weaker
			half["health"] = half["max_health"]
			half["damage"] = enemy["damage"]
			half["speed"] = enemy["speed"]
	if enemy["kind"] == "dynamo" and enemy["pos"].distance_to(centre()) <= enemy["stop"] + 1.0:
		_shoot_tower(enemy) # one last shot
	var info: Dictionary = GameSettings.TOWER_ENEMIES[enemy["kind"]]
	var gold := weapons.gold(self)
	var earned: float = gold * enemy["cash"] * value("cash_bonus") * perks.factor("kill_cash") * (card_value("enemy_balance") if cards.has("enemy_balance") else 1.0)
	var coins := 0.0
	if not is_sprinting():
		coins = (info["coins"] + int(enemy.has("extra_coin")) + (foe("drifter", "third") if enemy["kind"] == "drifter" else 0.0)) * kill_coin_rate()
	coins *= gold
	if enemy.has("extra_coin") and has_mastery("critical_coin") and _rng.randf() < mastery("critical_coin"):
		coins *= 2.0
	if enemy.has("gilded") and has_mastery("extra_orb"):
		coins *= mastery("extra_orb")
	if weapons.in_well(self, enemy):
		coins *= 1.0 + lab_amount("well_coins")
	if weapons.in_light(self, enemy):
		coins *= 1.0 + lab_amount("light_coins")
	coins *= bots.coins(self, enemy)
	if enemy.has("marked"): # by Reaper wave
		coins *= 1.0 + lab_amount("reaper_coins")
		var full := value("health")
		weapons.state["grown"] += 1
		health += value("health") - full
	coins *= (1.0 + special("lucky_dip") / 100.0 * free_last_wave)
	if wave - int(enemy.get("wave", wave)) >= GameSettings.TOWER_LATE_WAVES:
		coins *= GameSettings.TOWER_LATE_COINS
	var cells := elite_cells(enemy)
	cells_earned += cells
	wave_earned_cells += cells
	earn(earned, coins)
	weapons.count_rush(self, enemy, earned, coins)
	just_killed.append({"pos": enemy["pos"], "kind": enemy["kind"], "cash": earned, "coins": coins, "cells": cells, "stones": enemy.get("stones", 0)})
	events.append(Event.KILLED)
	_drop_mine(enemy["pos"])
	return amount


## The cells an enemy drops: only from elites, and not from the pieces a
## Splitter breaks into.
func elite_cells(enemy: Dictionary) -> float:
	if GameSettings.TOWER_ENEMIES[enemy["kind"]]["group"] != "elite" or enemy["kind"] == "shard":
		return 0.0
	var range_of := GameSettings.tower_elite_cells(tier)
	var cells := float(_rng.randi_range(range_of[0], range_of[1]))
	if enemy.has("marked"): # by Reaper wave
		cells *= 1.0 + lab_amount("reaper_cells")
	cells += card_value("cells")
	if has_mastery("cells"):
		cells *= mastery("cells")
	cells *= bots.cells(self, enemy) * enhanced("cells")
	return cells * (GameSettings.TOWER_CELL_SPRINT if is_sprinting() else 1.0)


func earn(more_cash: float, more_coins: float) -> void:
	cash += more_cash
	wave_earned_cash += more_cash
	cash_total += more_cash
	coins_earned += more_coins
	wave_earned_coins += more_coins


# --- Shooting ---

func _step_shooting(delta: float, events: Array[Event]) -> void:
	_shot_timer = maxf(0.0, _shot_timer - delta)
	if _shot_timer > 0.0 or bolts.size() >= GameSettings.TOWER_BOLT_LIMIT:
		return
	var count := int(value("multishot_targets")) if _rng.randf() < value("multishot") else 1
	var targets := _targets(count)
	if targets.is_empty():
		return
	if rapid_time <= 0.0 and value("rapid_chance") > 0.0 and _rng.randf() < value("rapid_chance"):
		rapid_time = value("rapid_time")
	_shot_timer = 1.0 / (value("attack_speed") * haste())
	var bolt_damage := strength()
	for enemy in targets:
		var critical := _rng.randf() < value("crit_chance")
		var twice := critical and _rng.randf() < value("super_chance")
		var amount := bolt_damage * (value("crit_factor") if critical else 1.0) * (value("super_factor") if twice else 1.0)
		var bolt := {"pos": centre(), "from": centre(), "strength": amount, "critical": critical, "super": twice}
		_aim(bolt, enemy)
		bolts.append(bolt)
	events.append(Event.SHOT)


## Sends a bolt to an enemy, with what Damage / metre adds.
func _aim(bolt: Dictionary, enemy: Dictionary) -> void:
	bolt["target"] = enemy
	bolt["damage"] = bolt["strength"] * (1.0 + value("damage_metre") * metres_to(enemy))
	enemy["incoming"] += bolt["damage"]


## Bounce shot: a bolt that has just hit may carry on to the nearest enemy that
## it hasn't hit yet. The chance is rolled once, at its first hit.
func _bounce(bolt: Dictionary, enemy: Dictionary) -> void:
	if not bolt.has("bounces"):
		bolt["bounces"] = int(value("bounce_targets")) if _rng.randf() < value("bounce_chance") else 0
		bolt["hit"] = []
	if bolt["bounces"] <= 0:
		return
	bolt["bounces"] -= 1
	bolt["hit"].append(enemy)
	var next := {}
	var closest := value("bounce_range")
	for other in enemies:
		var apart: float = enemy["pos"].distance_to(other["pos"]) - enemy["size"] - other["size"]
		if apart <= closest and other["health"] > 0.0 and other["incoming"] < other["health"] and not bolt["hit"].any(func(hit: Dictionary) -> bool: return is_same(hit, other)):
			closest = apart
			next = other
	if not next.is_empty():
		_note("bounce")
		bolt["from"] = bolt["pos"]
		_aim(bolt, next)
		bolts.append(bolt)


## How much faster Rapid fire and Second breath make the tower shoot.
func haste() -> float:
	var times := 1.0 + GameSettings.TOWER_BREATH[0] * minf(1.0, breath_time / GameSettings.TOWER_BREATH[1])
	return times * (GameSettings.TOWER_RAPID if rapid_time > 0.0 else 1.0)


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


## Whole metres to an enemy, rounded down, for Damage / metre.
func metres_to(enemy: Dictionary) -> int:
	return maxi(0, floori(_distance(enemy) / GameSettings.TOWER_METRE + 0.0001))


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
		_bolt_modules(target)
		var dealt: float = bolt["damage"] * weapons.light(self, target) * rend(target) * bots.echo(self, target)
		if vault.get("damage_cap", 0) > 0 and not is_sprinting():
			dealt = minf(dealt, target["max_health"] * vault["damage_cap"] / 100.0)
		if target.has("doomed") and _is_simple(target):
			_destroy(target, events)
		else:
			dealt = _damage_enemy(target, dealt, bolt["critical"], events, bolt["super"])
		if bolt.get("critical", false):
			_note("crit")
		if bolt.get("super", false):
			_note("super")
		if (is_open("rend_chance") or gear["plus"].has("rend_chance") or power.has("rend_chance")) and _rng.randf() < value("rend_chance"): # it counts from the next hit
			target["rend"] = target.get("rend", 0.0) + value("rend_factor")
		if drain_time <= 0.0:
			heal(dealt * value("life_steal"))
		weapons.bolt_hit(self, target, events)
		if target["health"] > 0.0 and _group(target) != "fleet" and target["kind"] != "lancer" and _rng.randf() < value("knockback"):
			_note("push")
			var away: Vector2 = target["pos"] - centre()
			target["pos"] += away.normalized() * GameSettings.TOWER_KNOCKBACK * value("knockback_force") \
				/ (GameSettings.tower_enemy_mass(target["kind"], wave) * _foe_mass(target["kind"]) * target.get("mass", 1.0))
		if value("bounce_chance") > 0.0:
			_bounce(bolt, target)


## How many times their damage bolts do to an enemy whose armour is weakened.
func rend(enemy: Dictionary) -> float:
	if not enemy.has("rend"):
		return 1.0
	return minf(1.0 + enemy["rend"], (GameSettings.TOWER_REND_MOST + GameSettings.TOWER_LABS["rend_max"]["step"] * int(labs.get("rend_max", 0)) + special("rend_max")) * enhanced("rend"))


func _foe_mass(kind: String) -> float:
	return 1.0 + foe(kind, "third") if kind in ["brute", "bulwark"] else 1.0


## Feather shot and Slow leak, as a bolt hits.
func _bolt_modules(target: Dictionary) -> void:
	if has_special("feather_shot") and not target.has("mass") and _rng.randf() < 0.01:
		target["mass"] = 1.0 - special("feather_shot") / 100.0
	if has_special("slow_leak") and _rng.randf() * 100.0 < special("slow_leak"):
		var health_level := maxi(1, wave - skipped_health - int(target.get("leaks", 0)))
		var damage_level := maxi(1, wave - skipped_attack - int(target.get("leaks", 0)))
		target["leaks"] = target.get("leaks", 0) + 1
		var weaker := GameSettings.tower_enemy_health(maxi(1, health_level - 1)) / GameSettings.tower_enemy_health(health_level)
		target["health"] *= weaker
		target["max_health"] *= weaker
		target["damage"] *= GameSettings.tower_enemy_damage(maxi(1, damage_level - 1)) / GameSettings.tower_enemy_damage(damage_level)


## This wave's numbers for one kind of enemy, for the wave information box:
## its chance in percent, health, damage, speed (Drifters start at 1) and mass.
func enemy_info(kind: String) -> Dictionary:
	var info: Dictionary = GameSettings.TOWER_ENEMIES[kind]
	var chance := 0.0
	match info["group"]:
		"normal":
			chance = GameSettings.tower_enemy_chance(kind, _mix_wave(wave), tier)
		"elite":
			chance = (GameSettings.tower_elite_chance(GameSettings.TOWER_ELITES, wave, tier) + GameSettings.tower_elite_chance(GameSettings.TOWER_SECOND_ELITES, wave, tier)) / 3.0
		"fleet":
			chance = 100.0 / 3.0 if GameSettings.tower_is_fleet_wave(wave, tier) else 0.0
		"boss":
			chance = 100.0 if is_boss_wave(wave, tier) or is_sprinting() else 0.0
	var made := {"chance": chance, "health": enemy_health() * float(info["health"]), "damage": enemy_damage() * float(info["damage"]),
		"speed": GameSettings.tower_enemy_speed(kind, wave) * perks.factor("enemy_speed") / GameSettings.TOWER_SPEED_UNIT, "mass": GameSettings.tower_enemy_mass(kind, wave) * _foe_mass(kind)}
	made["health"] *= 1.0 + foe(kind, "health")
	if kind == "dart":
		made["speed"] *= 1.0 + foe(kind, "third")
	if kind == "boss":
		made["health"] *= perks.factor("boss_health")
		made["speed"] *= perks.factor("boss_speed")
	elif kind == "spitter":
		made["damage"] *= perks.factor("ranged_damage")
	elif kind == "dynamo": # it grows with each hit
		made["damage"] = GameSettings.tower_enemy_damage(1) * float(GameSettings.TOWER_TIERS[tier - 1]["damage"]) * perks.factor("enemy_damage")
	made["damage"] *= 1.0 + foe(kind, "attack")
	return made

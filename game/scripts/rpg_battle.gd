class_name RpgBattle
extends RefCounted
## Game 7, Lanternmoor: the rules of one turn-based battle, with no drawing.
##
## Each turn you pick one thing (attack, a skill, an item, guard or run) and
## then the monster takes its turn. act() does the whole turn and returns what
## happened, step by step, as a list for rpg_battle_screen.gd to play:
##   {"text": what to say, "who": "hero" or "monster" (who it happened to),
##    "amount": damage (+) or healing (-), "kind": which effect to show,
##    "hero": her HP, MP, TP and gear after the step, "hp": the monster's HP}

enum State { FIGHTING, WON, LOST, RAN }

var hero: RpgHero
var id := ""
var monster := {}
var hp := 0
var state := State.FIGHTING
var turn := 0
var charging := false # Old Thornhide has pawed the ground: a charge is next
var guarding := false
var rng := RandomNumberGenerator.new()

var _steps: Array[Dictionary] = []


func _init(the_hero: RpgHero, monster_id: String, rng_seed := -1) -> void:
	hero = the_hero
	id = monster_id
	monster = GameSettings.RPG_MONSTERS[monster_id]
	hp = monster["hp"]
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()


## Can this be picked now? (Enough MP or TP, or an item that would help.)
func can(action: String, what := "") -> bool:
	if state != State.FIGHTING:
		return false
	if action == "skill":
		var skill: Dictionary = GameSettings.RPG_SKILLS[what]
		if skill.has("heal") and hero.hp >= hero.max_hp():
			return false
		return hero.mp >= int(skill.get("mp", 0)) and hero.tp >= int(skill.get("tp", 0))
	if action == "item":
		return hero.can_use(what)
	return true


## Plays one turn. Returns no steps (and nothing changes) if it isn't allowed.
func act(action: String, what := "") -> Array[Dictionary]:
	_steps = []
	if not can(action, what):
		return _steps
	turn += 1
	guarding = action == "guard"
	match action:
		"attack":
			hero.add_tp(GameSettings.RPG_TP_ATTACK)
			_hit_monster("%s swings her sword.", 1.0, false, "slash")
		"skill":
			_use_skill(what)
		"item":
			var before := hero.hp
			hero.use(what)
			_say("%s uses a %s." % [GameSettings.RPG_HERO_NAME, GameSettings.RPG_ITEMS[what]["name"]], "hero", before - hero.hp, "heal")
		"guard":
			hero.add_tp(GameSettings.RPG_TP_GUARD)
			hero.add_mp(GameSettings.RPG_MP_GUARD)
			_say("%s raises her guard." % GameSettings.RPG_HERO_NAME, "hero", 0, "guard")
		"run":
			if rng.randf() < GameSettings.RPG_RUN_CHANCE + edge() * GameSettings.RPG_DODGE_PER_POINT:
				state = State.RAN
				_say("%s gets away!" % GameSettings.RPG_HERO_NAME, "hero", 0, "run")
				return _steps
			_say("%s can't get away!" % GameSettings.RPG_HERO_NAME, "hero", 0, "")
	if hp <= 0:
		state = State.WON
		_say("%s is beaten!" % monster["name"], "monster", 0, "beaten")
	else:
		_monster_turn()
	return _steps


func _use_skill(what: String) -> void:
	var skill: Dictionary = GameSettings.RPG_SKILLS[what]
	hero.add_mp(-int(skill.get("mp", 0)))
	hero.add_tp(-int(skill.get("tp", 0)))
	if skill.has("heal"):
		var healed := hero.heal(roundi(hero.max_hp() * float(skill["heal"])))
		_say("%s's light mends her wounds." % GameSettings.RPG_HERO_NAME, "hero", -healed, "heal")
	elif skill.get("light", false):
		_hit_monster("%s's lantern blazes!", skill["power"], true, "flare")
	else:
		_hit_monster("%s brings down a sundering blow!", skill["power"], false, "sunder")


func _hit_monster(text: String, power: float, light: bool, kind: String) -> void:
	var damage := (float(hero.stats()["magic"]) if light else hero.attack()) * power
	if light:
		damage *= float(monster.get("light_weak", 1.0))
	else:
		damage -= monster["defence"]
		hero.wear(GameSettings.RPG_WEAR_ATTACK)
	var amount := _roll(damage)
	hp = maxi(0, hp - amount)
	_say(text % GameSettings.RPG_HERO_NAME, "monster", amount, kind)


func _monster_turn() -> void:
	var its_name: String = monster["name"]
	if charging:
		charging = false
		_hit_hero("%s charges!" % its_name, GameSettings.RPG_CHARGE_POWER, "charge")
	elif monster.has("charge_every") and turn % int(monster["charge_every"]) == 0:
		charging = true
		_say("%s paws the ground. Guard yourself!" % its_name, "monster", 0, "warn")
	elif rng.randf() < float(monster.get("spores", 0.0)):
		hero.add_mp(-GameSettings.RPG_SPORES_MP)
		_hit_hero("%s puffs out spores that sap your MP." % its_name, 0.8, "spores", "magic_defence")
	else:
		_hit_hero("%s attacks." % its_name, 1.0, "bash")
	if hero.hp <= 0:
		state = State.LOST
		_say("%s falls..." % GameSettings.RPG_HERO_NAME, "hero", 0, "beaten")


## How much quicker she is than the monster (less than 0 if it is quicker).
func edge() -> int:
	return int(hero.stats()["agility"]) - int(monster.get("agility", 0))


func _hit_hero(text: String, power: float, kind: String, against := "defence") -> void:
	var dodge := minf(edge() * GameSettings.RPG_DODGE_PER_POINT, GameSettings.RPG_DODGE_MAX)
	if against == "defence" and dodge > 0.0 and rng.randf() < dodge:
		_say(text + " %s slips aside!" % GameSettings.RPG_HERO_NAME, "hero", 0, "dodge")
		return
	var damage := float(monster["attack"]) * power - float(hero.stats()[against])
	if guarding:
		damage *= GameSettings.RPG_GUARD_CUT
	var amount := _roll(damage)
	hero.hp = maxi(0, hero.hp - amount)
	hero.add_tp(GameSettings.RPG_TP_HURT)
	hero.wear(GameSettings.RPG_WEAR_HURT)
	_say(text, "hero", amount, kind)


## Damage varies by a tenth either way, and is never less than 1.
func _roll(damage: float) -> int:
	return maxi(1, roundi(damage * rng.randf_range(0.9, 1.1)))


func _say(text: String, who: String, amount: int, kind: String) -> void:
	_steps.append({"text": text, "who": who, "amount": amount, "kind": kind, "hp": hp,
		"hero": {"hp": hero.hp, "mp": hero.mp, "tp": hero.tp, "gear": hero.gear}})

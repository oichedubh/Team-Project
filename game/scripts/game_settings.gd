class_name GameSettings
## Every number from the design (docs/GAME_DESIGN.md, sections 5 and 6, plus
## the Clarifications at the end) lives here, so balancing the game means editing this one file.
## class_name lets any script use these as GameSettings.SOMETHING.

# --- Theme words shown on screen. The code says "hero" and "enemy"
# everywhere else, so a re-theme only needs changes here (and in the names,
# pictures and sounds below and in data/classes/).
const GAME_TITLE := "Gatewarden"

# --- Window ---
const WINDOW_SIZE := Vector2i(1280, 720)

# --- Hero classes (section 5). Each class's stats live in its own data file,
# listed here in the order the class picker shows them.
const HERO_CLASS_FILES := {
	"knight": "res://data/classes/knight.tres",
	"ranger": "res://data/classes/ranger.tres",
	"alchemist": "res://data/classes/alchemist.tres",
}
const STARTING_CLASS := "knight"

# --- Skills. A skill is how the hero attacks. Its numbers are shares of the
# hero's base stats: "damage" 1.0 = 100% of Power, "speed" 0.9 = 90% of the
# class's attack speed (so with a 3 s base it attacks every 3 / 0.9 = 3.33 s).
# Every hero starts with Default attack; more skills can be added here later.
const SKILLS := {
	"default_attack": {"name": "Default attack", "damage": 1.0, "speed": 0.9},
}
const STARTING_SKILL := "default_attack"

# --- Enemies (wave number n starts at 1). Value = base × growth^(n−1).
const ENEMY_BASE_HEALTH := 30.0
const ENEMY_HEALTH_GROWTH := 1.18 # Design tip: lower to 1.16 if bosses feel too hard.
const ENEMY_BASE_DAMAGE := 4.0
const ENEMY_DAMAGE_GROWTH := 1.13 # was 1.12; raised with the slower Default attack (skills pass)
const ENEMY_ATTACK_TIME := 1.5
const ENEMY_BASE_COINS := 3.0
const ENEMY_COINS_GROWTH := 1.15
# A new enemy type every 10 waves (waves 1–10 goblins, 11–20 wolves, ...);
# the 10th wave of each block is that type's boss. After the last type the
# list repeats, a little darker each time round.
const ENEMY_TYPES := [
	{"name": "Goblin", "boss_name": "Goblin Chief",
		"sheet": "res://assets/images/monsters/goblin_sheet.png",
		"boss_sheet": "res://assets/images/monsters/boss_goblin_chief_sheet.png"},
	{"name": "Wolf", "boss_name": "Alpha Wolf",
		"sheet": "res://assets/images/monsters/wolf_sheet.png",
		"boss_sheet": "res://assets/images/monsters/boss_alpha_wolf_sheet.png"},
	{"name": "Bog troll", "boss_name": "Troll King",
		"sheet": "res://assets/images/monsters/bog_troll_sheet.png",
		"boss_sheet": "res://assets/images/monsters/boss_troll_king_sheet.png"},
	{"name": "Stone golem", "boss_name": "Golem Lord",
		"sheet": "res://assets/images/monsters/stone_golem_sheet.png",
		"boss_sheet": "res://assets/images/monsters/boss_golem_lord_sheet.png"},
]
const ENEMY_TINT_PER_ROUND := Color(0.8, 0.8, 0.9) # multiplied in once per time round

# Which frame of each sprite sheet to show for each pose (see docs/ASSETS.md).
const HERO_FRAMES := {"idle": [0, 1], "attack": [2, 3], "hurt": [4, 5]}
const ENEMY_FRAMES := {"idle": [0, 1], "attack": [2], "hurt": [3], "beaten": [4]}
const IDLE_FRAME_TIME := 0.4 # seconds per idle frame

# --- Waves and bosses (section 4) ---
const ENEMIES_PER_WAVE := 5
const BOSS_EVERY := 10
const BOSS_HEALTH_MULTIPLIER := 10.0
const BOSS_DAMAGE_MULTIPLIER := 1.25
const BOSS_COINS_MULTIPLIER := 10.0
const BOSS_TIME_LIMIT := 30.0 # seconds
const PAUSE_BETWEEN_FIGHTS := 0.5 # seconds, so you can see who won

# --- Stat upgrades. Cost of next level = base_cost × growth^level.
# "amount" is what one level adds (for speed, what attack time is multiplied by).
const UPGRADES := {
	"power": {"name": "Power", "amount": 11, "base_cost": 10.0, "growth": 1.15,
		"icon": "res://assets/images/icons/icon_power.png"},
	"toughness": {"name": "Toughness", "amount": 20, "base_cost": 10.0, "growth": 1.15,
		"icon": "res://assets/images/icons/icon_toughness.png"},
	"speed": {"name": "Speed", "amount": 0.95, "base_cost": 50.0, "growth": 1.35,
		"icon": "res://assets/images/icons/icon_speed.png"},
}
# Power and Toughness also grow by 2% per level on top of the flat amount:
# Power = (class Power + 3 × level) × 1.02^level (same shape for health).
const UPGRADE_COMPOUND := 1.02
const MIN_ATTACK_TIME := 0.3 # floor for Speed upgrades only
const MIN_ATTACK_TIME_WITH_HUNTERS_FOCUS := 0.15 # Hunter's Focus may halve below the floor, down to this

# --- Cheer hit: clicking the enemy does this share of the hero's Power
# (rounded, at least 1). Clicks closer together than the gap are ignored,
# so at most 5 count per second.
const CHEER_POWER_FRACTION := 0.03 # was 0.10, before Power went up ~3.7x
const CHEER_MIN_DAMAGE := 1
const CHEER_MIN_GAP := 0.2 # seconds

# --- When hero and enemy would both be knocked out at once, the hero wins
# and is left on this much health.
const TIE_HERO_HEALTH := 1

# --- Special powers (design section 5). Unlock by reaching the wave AND
# paying "cost"; that's level 1. Level n+1 costs cost × cost_growth^n.
# "kind" says what the power does:
#   strike: every cooldown, a hit for (amount + per_level × (level−1)) × Power
#   rush:   every cooldown, attack time halved for (amount + per_level × (level−1)) s
#   ward:   every cooldown, blocks all damage for (amount + per_level × (level−1)) s
#   coins:  always on, +(amount + per_level × (level−1)) coins (added to other bonuses)
const POWERS := {
	"mighty_swing": {"name": "Mighty Swing", "kind": "strike", "cooldown": 8.0,
		"amount": 5.0, "per_level": 1.0, "unlock_wave": 5, "cost": 100, "cost_growth": 1.6,
		"icon": "res://assets/images/icons/icon_mighty_swing.png", "sound": "mighty_swing"},
	"hunters_focus": {"name": "Hunter's Focus", "kind": "rush", "cooldown": 10.0,
		"amount": 3.0, "per_level": 0.5, "unlock_wave": 5, "cost": 100, "cost_growth": 1.6,
		"icon": "res://assets/images/icons/icon_hunters_focus.png", "sound": "hunters_focus_hum"},
	"fire_flask": {"name": "Fire Flask", "kind": "strike", "cooldown": 6.0,
		"amount": 3.0, "per_level": 0.5, "unlock_wave": 5, "cost": 100, "cost_growth": 1.6,
		"icon": "res://assets/images/icons/icon_fire_flask.png", "sound": "fire_flask"},
	"stone_ward": {"name": "Stone Ward", "kind": "ward", "cooldown": 15.0,
		"amount": 3.0, "per_level": 0.5, "unlock_wave": 15, "cost": 1000, "cost_growth": 1.8,
		"icon": "res://assets/images/icons/icon_stone_ward.png", "sound": "stone_ward_shimmer"},
	"lucky_charm": {"name": "Lucky Charm", "kind": "coins", "cooldown": 0.0,
		"amount": 0.5, "per_level": 0.25, "unlock_wave": 25, "cost": 5000, "cost_growth": 2.0,
		"icon": "res://assets/images/icons/icon_lucky_charm.png", "sound": ""},
}
## The three slots in the panel. "signature" means the current class's own power.
const POWER_SLOTS := ["signature", "stone_ward", "lucky_charm"]

# --- Saving and offline earnings (Milestones 3 and 4) ---
const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1 # bump if the save format changes
const AUTOSAVE_EVERY := 10.0 # seconds
const OFFLINE_CAP_HOURS := 8.0
const OFFLINE_RATE := 0.5
const COINS_PER_SECOND_WINDOW := 60.0 # seconds of play to average over


# --- Formulas. "static" means you call them on the class itself,
# e.g. GameSettings.enemy_health(3).

static func is_boss_wave(wave: int) -> bool:
	return wave % BOSS_EVERY == 0


# Shared by the three enemy stats: base × growth^(wave−1), ×boss multiplier.
# Round once, at the very end, after every multiplier (design Clarification 1):
# wave 10 boss = 887 health, 16 damage, 176 coins.
static func _wave_value(base: float, growth: float, wave: int, boss_multiplier: float, extra_multiplier := 1.0) -> int:
	var value := base * pow(growth, wave - 1) * extra_multiplier
	if is_boss_wave(wave):
		value *= boss_multiplier
	return maxi(1, roundi(value))


static func enemy_health(wave: int) -> int:
	return _wave_value(ENEMY_BASE_HEALTH, ENEMY_HEALTH_GROWTH, wave, BOSS_HEALTH_MULTIPLIER)


static func enemy_damage(wave: int) -> int:
	return _wave_value(ENEMY_BASE_DAMAGE, ENEMY_DAMAGE_GROWTH, wave, BOSS_DAMAGE_MULTIPLIER)


## coin_multiplier is 1.0 plus any bonuses (Alchemist +0.2 makes 1.2).
static func enemy_coins(wave: int, coin_multiplier := 1.0) -> int:
	return _wave_value(ENEMY_BASE_COINS, ENEMY_COINS_GROWTH, wave, BOSS_COINS_MULTIPLIER, coin_multiplier)


static func enemy_type(wave: int) -> Dictionary:
	var block := (wave - 1) / BOSS_EVERY
	return ENEMY_TYPES[block % ENEMY_TYPES.size()]


## Plain white (no change) for the first time round, then darker each round.
static func enemy_tint(wave: int) -> Color:
	var round_number := (wave - 1) / (BOSS_EVERY * ENEMY_TYPES.size())
	var tint := Color.WHITE
	for i in round_number:
		tint *= ENEMY_TINT_PER_ROUND
	tint.a = 1.0
	return tint


## Seconds between hits for a skill, from the class's base attack time.
## A skill at 90% speed attacks less often: 3 s / 0.9 = 3.33 s.
static func skill_attack_time(base_attack_time: float, skill_id: String) -> float:
	return base_attack_time / SKILLS[skill_id]["speed"]


## Damage of one hit with a skill (rounded once, at least 1).
static func skill_damage(power: int, skill_id: String) -> int:
	return maxi(1, roundi(power * SKILLS[skill_id]["damage"]))


## What a power does at a level (see POWERS above). 0 if not unlocked.
static func power_amount(id: String, level: int) -> float:
	if level <= 0:
		return 0.0
	var power: Dictionary = POWERS[id]
	return power["amount"] + power["per_level"] * (level - 1)


## Cost of the next level of a power (level 0 → unlocking it).
static func power_cost(id: String, level: int) -> int:
	var power: Dictionary = POWERS[id]
	return roundi(power["cost"] * pow(power["cost_growth"], level))


static func upgrade_cost(kind: String, level: int) -> int:
	var upgrade: Dictionary = UPGRADES[kind]
	return roundi(upgrade["base_cost"] * pow(upgrade["growth"], level))


## Shows big numbers the way the design asks: commas up to 999,999,
## then 1.2M, 3.4B, 5.6T.
static func format_number(value: float) -> String:
	var n := absf(value)
	var sign := "-" if value < 0 else ""
	if n < 1e6:
		# Add a comma every three digits.
		var digits := str(roundi(n))
		var result := ""
		while digits.length() > 3:
			result = "," + digits.right(3) + result
			digits = digits.left(digits.length() - 3)
		return sign + digits + result
	# Pick the unit after rounding to one decimal place, so 999,950,000
	# shows as "1.0B" rather than "1000.0M".
	var suffixes := ["M", "B", "T"]
	var scaled := n / 1e6
	var unit := 0
	while unit < suffixes.size() - 1 and snappedf(scaled, 0.1) >= 1000.0:
		scaled /= 1000.0
		unit += 1
	return sign + "%.1f%s" % [scaled, suffixes[unit]]

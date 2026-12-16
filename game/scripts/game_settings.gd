class_name GameSettings
## Every number from the design (docs/GAME_DESIGN.md, sections 5 and 6, plus
## the Clarifications at the end) lives here, so balancing the game means editing this one file.
## class_name lets any script use these as GameSettings.SOMETHING.

# --- Theme words shown on screen. The code says "hero" and "enemy"
# everywhere else, so a re-theme only needs changes here (and in the names below).
const GAME_TITLE := "Gatewarden"
const ENEMY_NAME := "Monster"
const BOSS_NAME := "Boss monster"

# --- Window ---
const WINDOW_SIZE := Vector2i(1280, 720)

# --- Hero classes (section 5). Only the Knight is used in the first playable.
# "attack_time" is seconds between hits. "coin_bonus" 0.2 means +20% coins.
const HERO_CLASSES := {
	"knight": {
		"name": "Knight", "health": 130, "power": 9, "attack_time": 1.0,
		"coin_bonus": 0.0, "colour": Color(0.86, 0.25, 0.22),
	},
	"ranger": {
		"name": "Ranger", "health": 80, "power": 6, "attack_time": 0.6,
		"coin_bonus": 0.0, "colour": Color(0.22, 0.48, 0.9),
	},
	"alchemist": {
		"name": "Alchemist", "health": 100, "power": 8, "attack_time": 1.0,
		"coin_bonus": 0.2, "colour": Color(0.25, 0.7, 0.35),
	},
}
const STARTING_CLASS := "knight"

# --- Enemies (wave number n starts at 1). Value = base × growth^(n−1).
const ENEMY_BASE_HEALTH := 20.0
const ENEMY_HEALTH_GROWTH := 1.18 # Design tip: lower to 1.16 if bosses feel too hard.
const ENEMY_BASE_DAMAGE := 4.0
const ENEMY_DAMAGE_GROWTH := 1.14
const ENEMY_ATTACK_TIME := 1.5
const ENEMY_BASE_COINS := 5.0
const ENEMY_COINS_GROWTH := 1.15
# Enemy colour changes every 10 waves so progress shows.
const ENEMY_COLOURS := [
	Color(0.93, 0.55, 0.2),  # orange, waves 1–10
	Color(0.2, 0.7, 0.7),    # teal, waves 11–20
	Color(0.6, 0.35, 0.8),   # purple, waves 21–30
	Color(0.9, 0.35, 0.55),  # pink, waves 31–40
	Color(0.55, 0.75, 0.25), # lime, waves 41–50
]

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
	"power": {"name": "Power", "amount": 3, "base_cost": 10.0, "growth": 1.15},
	"toughness": {"name": "Toughness", "amount": 20, "base_cost": 10.0, "growth": 1.15},
	"speed": {"name": "Speed", "amount": 0.95, "base_cost": 50.0, "growth": 1.35},
}
const MIN_ATTACK_TIME := 0.3 # floor for Speed upgrades only
const MIN_ATTACK_TIME_WITH_HUNTERS_FOCUS := 0.15 # Hunter's Focus may halve below the floor, down to this

# --- Cheer hit: clicking the enemy does this share of the hero's Power
# (rounded, at least 1). Clicks closer together than the gap are ignored,
# so at most 5 count per second.
const CHEER_POWER_FRACTION := 0.10
const CHEER_MIN_DAMAGE := 1
const CHEER_MIN_GAP := 0.2 # seconds

# --- When hero and enemy would both be knocked out at once, the hero wins
# and is left on this much health.
const TIE_HERO_HEALTH := 1

# --- Special powers (shown as locked slots for now; they arrive in Milestone 4).
const SPECIAL_POWERS := [
	{"name": "Signature power", "unlock_wave": 5, "cost": 100, "cost_growth": 1.6},
	{"name": "Stone Ward", "unlock_wave": 15, "cost": 1000, "cost_growth": 1.8},
	{"name": "Lucky Charm", "unlock_wave": 25, "cost": 5000, "cost_growth": 2.0},
]
const MIGHTY_SWING := {"cooldown": 8.0, "power_multiplier": 5.0, "per_level": 1.0}
const HUNTERS_FOCUS := {"cooldown": 10.0, "duration": 3.0, "per_level": 0.5}
const FIRE_FLASK := {"cooldown": 6.0, "power_multiplier": 3.0, "per_level": 0.5}
const STONE_WARD := {"cooldown": 15.0, "duration": 3.0, "per_level": 0.5}
# Coin bonuses add together: Alchemist +20% and Lucky Charm +50% = ×1.7.
const LUCKY_CHARM := {"coin_bonus": 0.5, "per_level": 0.25}

# --- Saving and offline earnings (Milestones 3 and 4) ---
const SAVE_PATH := "user://save.json"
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
static func _wave_value(base: float, growth: float, wave: int, boss_multiplier: float) -> int:
	var value := base * pow(growth, wave - 1)
	if is_boss_wave(wave):
		value *= boss_multiplier
	return maxi(1, roundi(value))


static func enemy_health(wave: int) -> int:
	return _wave_value(ENEMY_BASE_HEALTH, ENEMY_HEALTH_GROWTH, wave, BOSS_HEALTH_MULTIPLIER)


static func enemy_damage(wave: int) -> int:
	return _wave_value(ENEMY_BASE_DAMAGE, ENEMY_DAMAGE_GROWTH, wave, BOSS_DAMAGE_MULTIPLIER)


static func enemy_coins(wave: int) -> int:
	return _wave_value(ENEMY_BASE_COINS, ENEMY_COINS_GROWTH, wave, BOSS_COINS_MULTIPLIER)


static func enemy_colour(wave: int) -> Color:
	var index := ((wave - 1) / BOSS_EVERY) % ENEMY_COLOURS.size()
	return ENEMY_COLOURS[index]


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

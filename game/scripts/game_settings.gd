class_name GameSettings
## Every number from the design (docs/GAME_DESIGN.md, sections 5 and 6, plus
## the Clarifications at the end) lives here, so balancing the game means editing this one file.
## class_name lets any script use these as GameSettings.SOMETHING.

# --- Theme words shown on screen. The code says "hero" and "enemy"
# everywhere else, so a re-theme only needs changes here (and in the names,
# pictures and sounds below and in data/classes/).
const GAME_TITLE := "Gatewarden"

# --- Start menu: a 3 by 3 grid of game boxes. Box 1 is Gatewarden, box 2 is
# Snake, box 3 is Brick Smash, box 4 is Runestack and box 5 is The Tower; the rest are locked until more games are made.
# Add a game by adding a line here. A game goes in the box after the one
# before it, unless its line says which box ("box": 4).
const START_MENU_TITLE := "Choose a game"
const START_MENU_BOXES := 9
const START_MENU_COLUMNS := 3
const START_MENU_GAMES := [
	{"name": GAME_TITLE, "scene": "res://scenes/title_screen.tscn", "picture": "res://assets/images/background/gate_background.png"},
	{"name": "Snake", "scene": "res://scenes/snake_menu.tscn", "picture": "res://assets/images/ui/snake_box.png"},
	{"name": "Brick Smash", "scene": "res://scenes/bricks.tscn", "picture": "res://assets/images/ui/bricks_box.png"},
	{"name": "Runestack", "box": 4, "scene": "res://scenes/runestack.tscn", "picture": "res://assets/images/ui/runestack_box.png"},
	{"name": "The Tower", "box": 5, "scene": "res://scenes/tower.tscn", "picture": "res://assets/images/ui/tower_box.png"},
	{"name": "Polyglow", "box": 6, "scene": "res://scenes/polyglow.tscn", "picture": "res://assets/images/ui/polyglow_box.png"},
	{"name": "Lanternmoor", "box": 7, "scene": "res://scenes/rpg.tscn", "picture": "res://assets/images/ui/rpg_box.png"},
]
const START_MENU_SCENE := "res://scenes/start_menu.tscn"
# This game's own title screen (Continue / New game, Load game, Settings) and
# the game itself.
const TITLE_SCREEN_SCENE := "res://scenes/title_screen.tscn"
const GAME_SCENE := "res://scenes/main.tscn"

# --- Game 2: Snake (docs/SNAKE_DESIGN.md). Eat apples to grow; hitting a
# wall or your own tail ends the run. The snake speeds up with each apple.
# With walls wrapping (the default, SNAKE_WRAP_WALLS, changeable in Options),
# going off one edge brings the snake back in on the opposite edge.
# The levels and the maze are in scripts/snake_levels.gd.
const SNAKE_COLUMNS := 30
const SNAKE_ROWS := 18
const SNAKE_CELL := 34 # pixels per square on a 1280 x 720 window
const SNAKE_WRAP_WALLS := true
const SNAKE_START_LENGTH := 3
const SNAKE_START_STEP := 0.15 # seconds per square at the start (about 6.7 squares a second)
const SNAKE_STEP_SPEEDUP := 0.003 # each apple takes this off the time per square...
const SNAKE_MIN_STEP := 0.06 # ...down to this (about 16.7 squares a second)
const SNAKE_TURN_BUFFER := 2 # quick turns remembered ahead, so fast U-turns aren't lost
const SNAKE_BEST_KEY := "snake_best" # where the best score is kept in settings.cfg
# Bonus fruit: sometimes, after an apple, a golden pear appears for a short time.
const SNAKE_BONUS_CHANCE := 0.25 # chance after each apple, if there isn't one already
const SNAKE_BONUS_TIME := 6.0 # seconds before it vanishes
const SNAKE_BONUS_POINTS := 3 # an apple is worth 1
# Options (Snake menu > Options). Speed multiplies the time per square.
const SNAKE_SPEEDS := {"slow": 1.3, "normal": 1.0, "fast": 0.75}
const SNAKE_SPEED_NAMES := {"slow": "Slow", "normal": "Normal", "fast": "Fast"}


## Seconds per square for a snake that has eaten this many apples.
static func snake_step_time(apples: int) -> float:
	return maxf(SNAKE_MIN_STEP, SNAKE_START_STEP - apples * SNAKE_STEP_SPEEDUP)


# --- Game 3: Brick Smash (docs/BRICKS_DESIGN.md). Bounce the ball off your
# paddle to break every brick; don't let it fall past you. Sizes are pixels.
const BRICKS_FIELD := Vector2(960, 600) # the play area inside the walls
const BRICKS_COLUMNS := 12
const BRICKS_SIZE := Vector2(72, 26) # one brick
const BRICKS_GAP := 6.0 # space between bricks
const BRICKS_TOP := 56.0 # space above the top row of bricks
const BRICKS_PADDLE_SIZE := Vector2(130, 18)
const BRICKS_PADDLE_Y := 556.0 # top edge of the paddle
const BRICKS_PADDLE_SPEED := 760.0 # pixels a second with keys, d-pad or stick
const BRICKS_BALL_RADIUS := 9.0
const BRICKS_BALL_SPEED := 420.0 # pixels a second at the start of level 1...
const BRICKS_PADDLE_SPEEDUP := 6.0 # ...plus this for each paddle hit...
const BRICKS_LEVEL_SPEEDUP := 40.0 # ...plus this for each level after the first...
const BRICKS_MAX_BALL_SPEED := 760.0 # ...but never more than this
const BRICKS_MAX_BOUNCE_ANGLE := 60.0 # degrees from straight up, off the paddle's very edge
const BRICKS_LAUNCH_ANGLE := 20.0 # degrees from straight up when the ball leaves the paddle
const BRICKS_LIVES := 3
const BRICKS_ROW_POINTS := 10 # a brick in the bottom row is worth this; each row up adds this again
const BRICKS_TOUGH_HITS := 2 # hits a tough brick ("2" in a layout) takes
const BRICKS_LEVEL_BONUS := 100 # times the level number, for clearing it
const BRICKS_BEST_KEY := "bricks_best" # where the best score is kept in settings.cfg
# Power-ups: a broken brick sometimes drops a capsule. Catch it with the
# paddle to use it. Each kind has a weight: bigger means it drops more often.
const BRICKS_POWER_CHANCE := 0.15 # chance a broken brick drops a capsule
const BRICKS_POWER_MAX_FALLING := 3 # capsules falling at once, at most
const BRICKS_POWER_FALL_SPEED := 170.0 # pixels a second
const BRICKS_POWER_SIZE := Vector2(46, 20)
const BRICKS_POWER_POINTS := 50 # for catching any capsule
const BRICKS_POWERS := {
	"wide": {"name": "Wide paddle", "letter": "W", "weight": 3, "seconds": 15.0},
	"multi": {"name": "Three balls", "letter": "M", "weight": 3, "seconds": 0.0},
	"slow": {"name": "Slow ball", "letter": "S", "weight": 2, "seconds": 10.0},
	"catch": {"name": "Catch", "letter": "C", "weight": 2, "seconds": 15.0},
	"life": {"name": "Extra ball", "letter": "+", "weight": 1, "seconds": 0.0},
}
const BRICKS_WIDE_SCALE := 1.6 # how much wider "Wide paddle" makes the paddle
const BRICKS_SLOW_SCALE := 0.6 # how fast the ball goes during "Slow ball"
const BRICKS_MULTI_SPREAD := 25.0 # degrees either side for the two extra balls
const BRICKS_MAX_LIVES := 5 # "Extra ball" can't take you past this
## The levels, top row first, one character per column: "1" is a normal
## brick, "2" a tough one, "." a gap. After the last level they repeat, faster.
const BRICKS_LEVELS := [
	{"name": "Warm-up", "rows": [
		"111111111111",
		"111111111111",
		"111111111111",
		"111111111111",
		"111111111111",
	]},
	{"name": "Stripes", "rows": [
		"222222222222",
		"111111111111",
		"............",
		"222222222222",
		"111111111111",
		"111111111111",
	]},
	{"name": "Diamond", "rows": [
		".....11.....",
		"....1221....",
		"...122221...",
		"..12222221..",
		"...122221...",
		"....1221....",
		".....11.....",
	]},
	{"name": "Castle", "rows": [
		"2.2.2..2.2.2",
		"222222222222",
		"211111111112",
		"21..1111..12",
		"211111111112",
		"222222222222",
	]},
]


## Ball speed at the start of a level (1 is the first), before paddle hits.
static func bricks_ball_speed(level: int, paddle_hits := 0) -> float:
	var speed := BRICKS_BALL_SPEED + (level - 1) * BRICKS_LEVEL_SPEEDUP + paddle_hits * BRICKS_PADDLE_SPEEDUP
	return minf(BRICKS_MAX_BALL_SPEED, speed)


# --- Game 4: Runestack (docs/RUNESTACK_DESIGN.md). Carved runestones fall
# into a well; fill a whole row to clear it. Stones fall faster each level.
const RUNESTACK_COLUMNS := 10
const RUNESTACK_ROWS := 20 # visible rows
const RUNESTACK_HIDDEN_ROWS := 2 # rows above the well where new stones appear
const RUNESTACK_CELL := 30 # pixels per square on a 1280 x 720 window
const RUNESTACK_PREVIEW := 2 # stones shown in the "Next" box
const RUNESTACK_START_FALL := 0.55 # seconds per row at level 1...
const RUNESTACK_FALL_SPEEDUP := 0.8 # ...times this for each level after...
const RUNESTACK_MIN_FALL := 0.03 # ...but never quicker than this
const RUNESTACK_SOFT_DROP := 0.035 # seconds per row while Down is held
const RUNESTACK_LINES_PER_LEVEL := 8
const RUNESTACK_LINE_POINTS := [0, 100, 300, 600, 1000] # for 0 to 4 rows at once, times the level
const RUNESTACK_SOFT_DROP_POINTS := 1 # per row
const RUNESTACK_HARD_DROP_POINTS := 2 # per row
const RUNESTACK_LOCK_DELAY := 0.4 # seconds a landed stone waits before it settles
const RUNESTACK_LOCK_RESETS := 8 # moves or turns that restart that wait, per stone
const RUNESTACK_SHIFT_DELAY := 0.17 # seconds Left/Right is held before it repeats...
const RUNESTACK_SHIFT_REPEAT := 0.05 # ...then one square every this many seconds
const RUNESTACK_CLEAR_FLASH := 0.3 # seconds full rows glow before they go
# Rubble: every so many settled stones, a row of grey rubble with one gap
# pushes up from the bottom of the well. It comes more often at higher levels.
const RUNESTACK_RUBBLE_START := 10 # stones between rubble rows at level 1...
const RUNESTACK_RUBBLE_MIN := 4 # ...one fewer each level, down to this
const RUNESTACK_RUBBLE_POINTS := 50 # extra per rubble row cleared, times the level
const RUNESTACK_BEST_KEY := "runestack_best" # where the best score is kept in settings.cfg


## Seconds per row for a falling stone at this level.
static func runestack_fall_time(level: int) -> float:
	return maxf(RUNESTACK_MIN_FALL, RUNESTACK_START_FALL * pow(RUNESTACK_FALL_SPEEDUP, level - 1))


## Settled stones between rubble rows at this level.
static func runestack_rubble_every(level: int) -> int:
	return maxi(RUNESTACK_RUBBLE_MIN, RUNESTACK_RUBBLE_START - (level - 1))


## Points for clearing this many rows with one stone (before the level bonus).
static func runestack_line_points(count: int) -> int:
	return RUNESTACK_LINE_POINTS[clampi(count, 0, RUNESTACK_LINE_POINTS.size() - 1)]


# --- Game 5: The Tower (docs/TOWER_DESIGN.md). A tower in the middle of the
# screen shoots by itself while waves of shapes close in from every side.
# Cash buys upgrades for this run; coins buy permanent ones in the Workshop.
const TOWER_FIELD := Vector2(760, 592) # the play area, with the tower in the middle
const TOWER_METRE := 140.0 / 30.0 # pixels: Range starts at 30 m
const TOWER_VIEW_ROOM := 1.12 # a Range past the edge makes the play area bigger, with this much room round it
const TOWER_RADIUS := 24.0
const TOWER_BOLT_SPEED := 620.0 # pixels a second
const TOWER_REND_MOST := 8.0 # Rend armour can raise the damage of bolts to this many times, before research
const TOWER_BOLT_LIMIT := 60 # most bolts in the air at once
const TOWER_START_CASH := 80.0
const TOWER_WAVE_TIME := 26.0 # seconds of enemies arriving...
const TOWER_BREAK_TIME := 9.0 # ...then a breather before the next wave
const TOWER_ENEMY_LIMIT := 120 # most normal enemies on screen at once
# How enemies change by wave. Each is a list of [wave, value] points, with
# tower_curve() filling in the waves between. Waves 50, 114, 226, 250, 451, 502 and 525 are
# Ciaran's balance targets (and wave 2's health and damage); the points before
# wave 50 are otherwise our own choice. Wave 4500 is from his tier 24
# screenshot (45.66ah health and 11.51ab hits), divided by that tier's numbers.
const TOWER_ENEMY_COUNT := [[1, 8.0], [50, 17.0], [114, 22.0], [226, 26.0], [250, 28.0], [451, 32.0], [502, 32.0], [525, 32.0]] # per wave
const TOWER_ENEMY_HEALTH := [[1, 2.0], [2, 3.31], [10, 8.0], [20, 30.0], [35, 150.0], [50, 477.46], [114, 6190.0], [226, 84290.0], [250, 142350.0], [451, 2539500.0], [502, 4563500.0], [525, 5514500.0], [870, 1.7979e8], [4500, 5.514e11]]
const TOWER_ENEMY_DAMAGE := [[1, 1.0], [2, 1.48], [10, 3.0], [20, 10.0], [35, 35.0], [50, 81.33], [114, 543.8], [226, 3360.0], [250, 4610.0], [451, 27620.0], [502, 39250.0], [525, 45030.0], [870, 267440.0], [4500, 2.955e7]]
const TOWER_SPEED_UNIT := 46.0 # pixels a second for a speed of 1
const TOWER_ENEMY_SPEED := [[1, 1.0], [50, 1.03], [114, 1.08], [226, 1.17], [250, 1.21], [451, 1.35], [502, 1.37], [525, 1.38]]
const TOWER_DART_SPEED := [[1, 2.1], [50, 2.16], [114, 2.63], [226, 3.2], [250, 3.31], [451, 4.33], [502, 4.7], [525, 4.73]] # Darts speed up more...
const TOWER_DART_TOP := [750, 3.9] # ...until this wave, when they are this many times as fast as a Drifter
const TOWER_HIT_TIME := 1.0 # seconds between an enemy's hits
const TOWER_KNOCKBACK := 45.0 # pixels for each 1 of Knockback force, divided by the enemy's mass
# Every mass is the same on Ciaran's screenshots of waves 50 to 525, and his text
# says it rises later. How fast is our guess: this share of itself for each wave.
const TOWER_MASS_FROM := 525
const TOWER_MASS_GROWTH := 0.001
const TOWER_INTEREST_MOST := [50, 100, 200, 300, 500, 700, 1000, 1500, 2000, 2500, 3500, 5000, 7500, 10000, 12500, 15000] # most cash one wave's interest can pay, for each level of Max interest in the Lab
const TOWER_SPEEDS := [1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0] # game speeds, changed with - and +
const TOWER_AUTOSAVE := 10.0 # seconds between saves of a run in progress
const TOWER_BEST_KEY := "tower_best_wave" # tier 1 only; these are all kept in settings.cfg
const TOWER_COINS_KEY := "tower_coins"
const TOWER_WELCOME_KEY := "tower_workshop_opened"
const TOWER_WELCOME_COINS := 50 # for opening the Workshop for the first time
const TOWER_WORKSHOP_KEY := "tower_workshop"
const TOWER_LAB_KEY := "tower_lab"
const TOWER_CARDS_KEY := "tower_cards"
const TOWER_RUN_KEY := "tower_run"
const TOWER_TIERS_KEY := "tower_tiers"
const TOWER_MILESTONES_KEY := "tower_milestones"
# Difficulty tiers, picked on the main menu. Reaching wave TOWER_TIER_WAVE on
# one tier opens the next, or TOWER_LATE_TIER_WAVE from TOWER_LATE_TIER on.
# "health" and "damage" multiply every enemy's, and "coins" multiplies all the
# coins the run earns. The coins are Ciaran's; the others were looked up.
const TOWER_TIER_WAVE := 100
const TOWER_LATE_TIER := 16
const TOWER_LATE_TIER_WAVE := 300
const TOWER_TIERS := [
	{"health": 1.0, "damage": 1.0, "coins": 1.0},
	{"health": 20.0, "damage": 20.0, "coins": 1.8},
	{"health": 60.0, "damage": 60.0, "coins": 2.6},
	{"health": 120.0, "damage": 120.0, "coins": 3.4},
	{"health": 240.0, "damage": 240.0, "coins": 4.2},
	{"health": 480.0, "damage": 480.0, "coins": 5.0},
	{"health": 960.0, "damage": 960.0, "coins": 5.8},
	{"health": 1920.0, "damage": 1920.0, "coins": 6.6},
	{"health": 5760.0, "damage": 5760.0, "coins": 7.5},
	{"health": 42048.0, "damage": 17856.0, "coins": 8.7},
	{"health": 2.859e6, "damage": 232128.0, "coins": 10.3},
	{"health": 2.430e9, "damage": 1.486e7, "coins": 12.2},
	{"health": 2.066e12, "damage": 1.634e8, "coins": 14.7},
	{"health": 1.157e15, "damage": 1.111e9, "coins": 17.6},
	{"health": 6.825e17, "damage": 7.556e9, "coins": 21.3},
	{"health": 3.413e19, "damage": 6.272e10, "coins": 25.2},
	{"health": 1.024e21, "damage": 3.763e11, "coins": 29.1},
	{"health": 2.560e22, "damage": 1.882e12, "coins": 33.0},
	{"health": 3.327e25, "damage": 4.892e14, "coins": 40.0},
	{"health": 3.993e28, "damage": 1.174e17, "coins": 48.0},
	{"health": 4.791e31, "damage": 2.818e19, "coins": 60.0},
	{"health": 5.750e36, "damage": 6.763e23, "coins": 72.0},
	{"health": 6.900e41, "damage": 1.623e28, "coins": 86.0},
	{"health": 8.280e46, "damage": 3.895e32, "coins": 103.0},
]
# Waves between Overlords, from each of these tiers on.
const TOWER_BOSS_EVERY := [[1, 10], [14, 9], [15, 8], [16, 7], [17, 6], [18, 5]]
# Milestones: one-off rewards for first reaching each wave, on every tier.
# "free" and "bonus" are the two columns; both are free for everyone. A reward
# is one of: coins, gems, stones, or opens (lab, tier, or a
# kind of research). Waves and coins are from Ciaran's screenshots; what
# we swapped is in docs/TOWER_DESIGN.md. Coins are for tier 1: higher tiers
# multiply them by the tier's coin bonus.
const TOWER_LAB_WAVE := 30 # the Lab opens on reaching this wave
const TOWER_MILESTONES := [
	{"wave": 10, "free": {"coins": 40}, "bonus": {"coins": 50}},
	{"wave": 20, "free": {"gems": 10}, "bonus": {"gems": 10}},
	{"wave": TOWER_LAB_WAVE, "free": {"opens": "lab"}, "bonus": {"gems": 10}},
	{"wave": 40, "free": {"coins": 150}, "bonus": {"coins": 300}},
	{"wave": 50, "free": {"gems": 15}, "bonus": {"gems": 15}},
	{"wave": 60, "free": {"coins": 300}, "bonus": {"gems": 20}},
	{"wave": 70, "free": {"coins": 400, "also": "Opens events"}, "bonus": {"coins": 600}},
	{"wave": 80, "free": {"coins": 1500}, "bonus": {"coins": 8000}},
	{"wave": 90, "free": {"gems": 20}, "bonus": {"gems": 20}},
	{"wave": TOWER_TIER_WAVE, "free": {"opens": "tier"}, "bonus": {"gems": 50}},
	{"wave": 150, "free": {"opens": "lab_speed"}, "bonus": {"coins": 2500}},
	{"wave": 200, "free": {"gems": 20}, "bonus": {"gems": 25}},
	{"wave": 250, "free": {"opens": "round_stats"}, "bonus": {"coins": 30000}},
	{"wave": 300, "free": {"gems": 25}, "bonus": {"gems": 25}},
	{"wave": 400, "free": {"opens": "presets"}, "bonus": {"coins": 100000}},
	{"wave": 500, "free": {"gems": 25}, "bonus": {"gems": 30}},
	{"wave": 750, "free": {"gems": 30}, "bonus": {"gems": 35}},
	{"wave": 1000, "free": {"gems": 30}, "bonus": {"gems": 40}},
	{"wave": 1250, "free": {"gems": 30}, "bonus": {"gems": 40}},
	{"wave": 1500, "free": {"stones": 5}, "bonus": {"stones": 10}},
	{"wave": 2000, "free": {"gems": 30}, "bonus": {"gems": 40}},
	{"wave": 2500, "free": {"coins": 300000}, "bonus": {"stones": 10}},
	{"wave": 4500, "free": {"coins": 500000}, "bonus": {"stones": 15}},
]
# The same waves on tiers 2 to 18, as "free/bonus" for each: c is coins, g gems
# and s stones. T opens the next tier, and @ some research. A dash is something this game doesn't
# have or already gives you, which pays gems instead. Higher tiers use tier
# 18's, with TOWER_MILESTONE_COINS times the coins for each tier.
const TOWER_TIER_MILESTONES := {
	2: "c250/c350 -/c500 -/g25 @attack_discount/c1k @defence_discount/g30 @utility_discount/c1k g20/g30 @interest/c5k @modules/c25k T/g50 @unlock_perks/c100k g25/g30 @first_perk/c200k g30/g35 @improve_trades/c3m g30/g40 -/s5 -/g45 s5/s10 g35/g45 g40/g50 s10/- -/s20",
	3: "-/c5k g10/g15 -/c7.5k c10k/c10k @shock_size/g30 c25k/c25k g25/g35 @orb_speed/c50k g30/g40 T/g70 -/c300k @package_boss/c500k @reaper_health/c1m -/c2.5m @light_seekers/c5m g30/g40 g35/g45 s5/s10 g35/g50 s5/s15 g40/g60 -/s15 -/s20",
	4: "c50k/c100k g20/g25 -/c150k g25/g30 @auto_perk/c200k g30/g40 -/c250k @perk_options/c300k g35/g45 T/g70 -/c1m @rush_bonus/c1.5m g35/g45 -/c8m g40/g50 g40/s10 g45/g60 s5/s10 g50/g70 s5/s10 g60/g80 -/s15 -/s25",
	5: "c150k/c300k g20/g25 -/c500k @ban_perks/g30 c500k/c750k @ember_cooldown/g40 @static_cooldown/c1m @midas_cooldown/g45 @lens_cooldown/c2.5m T/g80 @well_damage/c3m -/c5m s5/s10 g35/g50 g45/g60 @well_second/c14m g50/g70 s5/s10 g55/g75 s10/s15 g70/g90 s20/- -/s25",
	6: "c500k/c600k g20/g25 @mine_decay/c900k g25/g30 @extra_adjust/c1.3m c1m/c2.5m s5/s10 @extra_orbs/c4m g35/g60 T/g85 @recovery/c7m g40/g50 s5/s10 g40/g60 g45/s10 g50/g70 @orb_boss/c20m s10/s15 g60/g80 s10/s15 g75/g100 -/s20 -/s25",
	7: "-/c3m g25/g30 @seeker_time/c5m @spark_blast/g30 @mire_size/c7m @arc_shock/s10 c5m/c10m @light_coins/s10 @field_time/c15m T/g100 g40/g50 g45/g60 -/s10 g50/g70 s5/s15 g50/g75 s10/s15 g60/g85 s10/s15 g70/g100 s10/s20 -/s20 -/s25",
	8: "@wall_health/c6m -/g30 s5/s5 g30/g40 @barrage/c12m g35/g50 c10m/c20m s5/s10 g40/g60 T/g110 g45/g50 s5/s15 g50/g60 -/s15 g60/g75 s10/s15 g70/g85 s10/s20 g75/g100 s10/s20 g85/g110 s25/- -/s30",
	9: "@enhance/c15m -/g35 -/g45 -/s10 -/g50 -/c3.5m g40/g50 g70/g80 s5/s10 T/g130 g50/g50 s5/s10 g55/g60 -/s15 -/g80 s10/s15 g75/g90 s10/s20 g75/g100 s10/s20 g85/g120 -/s25 -/s30",
	10: "c20m/c40m g40/g40 s5/s10 -/g50 @midas_time/g60 s5/s10 @wall_regen/c65m g60/g70 s5/s10 T/g140 g60/g60 s5/s15 g60/g70 s10/s15 g65/g85 s10/s15 g80/g100 s10/s20 g80/g115 s10/s20 g90/g130 -/s25 -/s30",
	11: "-/c100m g45/g45 s5/s10 g50/g60 s5/s10 c50m/c150m s5/s10 g60/g80 s5/s15 T/g150 g60/g70 @skip_attack/s15 g70/g80 s10/s15 g75/g90 s10/s15 g80/g100 s10/s20 g80/g120 s15/s20 g90/g140 s25/- -/s35",
	12: "@wall_guard/c150m g45/g45 s10/s15 g50/g60 s10/s15 -/c300m s10/s15 g90/g90 s10/s15 T/g160 s15/s20 g70/g80 s15/s20 g90/g105 s15/s20 g100/g125 s15/s20 g100/g145 s15/s20 g100/g160 s20/s25 -/s30 -/s40",
	13: "-/c300m g50/g50 s15/s20 g60/g60 s15/s20 c300m/c600m s15/s20 g100/g100 s15/s20 T/g180 s20/s25 g100/g100 s20/s25 g100/g130 s20/s25 g115/g150 s20/s25 g130/g180 s20/s25 g150/g200 s25/s30 -/s30 -/s45",
	14: "c1.5b/c3b @well_hush/g75 s20/s30 -/g90 -/s30 @wall_over/c6b s20/s30 g150/g150 s20/s30 T/g200 s30/s40 g150/g150 s30/s40 g200/g300 s30/s40 g150/g200 s30/s40 g200/g250 s30/s40 g200/g300 s40/s50 s50/- -/s60",
	15: "c15b/c30b g100/g100 s30/s40 g120/g120 s30/s40 c30b/c60b s30/s40 g200/g200 s30/s40 g200/g250 s40/s50 g200/g200 s40/s50 T/g400 s40/s50 g200/g250 s40/s50 g250/g300 s40/s50 g250/g350 s50/s70 -/s75 -/s100",
	16: "c30b/c60b g60/g60 s20/s30 -/g90 @mire_rend/s30 @arc_weaken/c120b s25/s30 g120/g120 s25/s30 -/g150 s25/s35 g120/g120 s25/s35 T/g160 s30/s35 g150/g180 s25/s35 g150/g180 s25/s35 g150/g200 s25/s35 -/s50 -/s60",
	17: "c60b/c150b g80/g80 s30/s35 g100/g100 s30/s35 c100b/c300b s30/s35 g150/g150 s30/s35 g180/g180 s30/s40 g160/g180 s30/s40 T/g250 s30/s45 g200/g220 s30/s45 g220/g280 s35/s45 g220/g300 s35/s50 s80/- -/s100",
	18: "c100b/c300b g110/g110 s35/s40 g125/g125 s30/s45 c200b/c500b s30/s45 g220/g200 s35/s40 g250/g250 s40/s55 g200/g200 s45/s50 T/g400 s40/s55 g200/g260 s40/s50 g250/g300 s40/s50 g250/g350 s50/s70 -/s110 -/s130",
}
const TOWER_MILESTONE_COINS := 3.0
const TOWER_SWAP_GEMS := [10, 5, 100] # for a dash: this many, plus this many for each tier, up to the last
# Perks: chosen every so often during a run, once Unlock perks is researched.
# From the rules Ciaran sent; what's looked up or estimated is in
# docs/TOWER_DESIGN.md. TOWER_PERK_WAITS is [perks already due, waves until
# the next]. "most" is how many times a perk can be taken.
#   standard: "times" upgrades are multiplied by (1 + step x taken) x (1 + the
#     Standard perk bonus), and "plus" ones have step x taken x (1 + it) added,
#     without the bonus for "whole" ones. "needs_open" is an upgrade that has to be unlocked first.
#   weapon: only for an ultimate weapon you own; tower_weapons.gd applies it.
#   trade: "good" is a multiplier the Improve trade-off perks research helps
#     ("cut" for one that makes something smaller, by "by"), "bad" isn't.
const TOWER_PERK_WAITS := [[0, 200], [20, 250], [30, 300], [40, 350]]
const TOWER_PERK_CHOICES := 2 # on offer at first
const TOWER_PERK_SHARES := {"weapon": 20.0, "trade": 12.0, "standard": 68.0} # percent, for each choice
const TOWER_PERK_NO_WEAPON := {"weapon": 0.0, "trade": 15.0, "standard": 85.0} # when no weapon perk is left
const TOWER_PERK_KINDS := {
	"standard": {"name": "Standard", "colour": Color("66b3ff")},
	"weapon": {"name": "Ultimate weapon", "colour": Color("6fe08a")},
	"trade": {"name": "Trade-off", "colour": Color("ff9a5c")},
}
# What the perks that are only a number do, for their information box.
const TOWER_PERK_TIPS := {
	"health": "Multiplies the tower's Health.",
	"damage": "Multiplies the tower's Damage.",
	"coins": "Multiplies all the coins you earn.",
	"defence_flat": "Multiplies Defence absolute, which is taken off every hit.",
	"cash": "Multiplies the cash enemies drop.",
	"regen": "Multiplies the health the tower repairs each second.",
	"interest": "Multiplies the extra cash you get for savings after each wave.",
	"free": "Adds to the chance of a free Attack, Defence and Utility upgrade after each wave.",
	"defence": "Adds to Defence %, the share of every hit that the tower ignores.",
	"bounce": "A bouncing bolt hits more enemies. For this you need Bounce shot unlocked in the Workshop.",
	"mines": "Multiplies Land mine damage. For this you need Land mines unlocked in the Workshop.",
	"perk_waves": "Shortens the wait for every later perk.",
	"speed": "Raises the game's top speed.",
}
const TOWER_PERKS := {
	"health": {"name": "Health", "kind": "standard", "most": 5, "step": 0.2, "times": ["health"]},
	"damage": {"name": "Damage", "kind": "standard", "most": 5, "step": 0.15, "times": ["damage"]},
	"coins": {"name": "All coins", "kind": "standard", "most": 5, "step": 0.15, "times": ["coins"]},
	"defence_flat": {"name": "Defence absolute", "kind": "standard", "most": 5, "step": 0.15, "times": ["defence_flat"]},
	"cash": {"name": "Cash bonus", "kind": "standard", "most": 5, "step": 0.15, "times": ["cash_bonus"]},
	"regen": {"name": "Health regen", "kind": "standard", "most": 5, "step": 0.75, "times": ["regen"]},
	"interest": {"name": "Interest", "kind": "standard", "most": 5, "step": 0.5, "times": ["interest"]},
	"free": {"name": "Free upgrade chances", "kind": "standard", "most": 5, "step": 0.05, "plus": ["free_attack", "free_defence", "free_utility"]},
	"defence": {"name": "Defence %", "kind": "standard", "most": 5, "step": 0.04, "plus": ["defence"]},
	"bounce": {"name": "Bounce shot targets", "kind": "standard", "most": 3, "step": 2.0, "plus": ["bounce_targets"], "whole": true, "needs_open": "bounce_targets"},
	"mines": {"name": "Land mine damage", "kind": "standard", "most": 5, "step": 2.5, "times": ["mine_damage"], "needs_open": "mine_damage"},
	"perk_waves": {"name": "Waves between perks", "kind": "standard", "most": 3, "step": 0.2},
	"orb": {"name": "One more orb", "kind": "standard", "most": 2, "tip": "Another orb circles the tower with the Workshop's, even if you have none there."},
	"loan": {"name": "Borrow a weapon", "kind": "standard", "most": 1, "tip": "A partly upgraded ultimate weapon you don't own, for the rest of this run."},
	"speed": {"name": "Top game speed", "kind": "standard", "most": 1, "step": 1.0},
	"w_seekers": {"name": "4 more Seekers", "kind": "weapon", "most": 1, "weapon": "seekers", "tip": "4 more missiles in each launch."},
	"w_mire": {"name": "Wider Mire", "kind": "weapon", "most": 1, "weapon": "mire", "tip": "The swamp reaches 1.5 times as far."},
	"w_reaper": {"name": "One more Reaper wave", "kind": "weapon", "most": 1, "weapon": "reaper", "tip": "1 more marking wave each time."},
	"w_mines": {"name": "Extra set of Spark mines", "kind": "weapon", "most": 1, "weapon": "mines", "tip": "A second ring of mines, further out."},
	"w_goldrush": {"name": "Richer Gold rush", "kind": "weapon", "most": 1, "weapon": "goldrush", "tip": "Its bonus is multiplied by 1.5."},
	"w_arc": {"name": "Stronger Storm arc", "kind": "weapon", "most": 1, "weapon": "arc", "tip": "Its damage is doubled."},
	"w_slowfield": {"name": "Longer Time field", "kind": "weapon", "most": 1, "weapon": "slowfield", "tip": "It lasts 5 seconds longer."},
	"w_well": {"name": "Longer Gravity well", "kind": "weapon", "most": 1, "weapon": "well", "tip": "It lasts 12 seconds longer."},
	"w_lights": {"name": "Brighter Searchlights", "kind": "weapon", "most": 1, "weapon": "lights", "tip": "Their bonus is multiplied by 1.5."},
	"t_damage": {"name": "Damage or Overlords", "kind": "trade", "most": 1, "good": {"damage": 1.5}, "bad": {"boss_health": 8.0}, "tip": "Damage ×%s, but Overlords have 8 times the health."},
	"t_coins": {"name": "Coins or health", "kind": "trade", "most": 1, "good": {"coins": 1.8}, "bad": {"health": 0.3}, "tip": "All coins ×%s, but Health is 70%% lower."},
	"t_enemy_health": {"name": "Weak enemies, slow repairs", "kind": "trade", "most": 1, "cut": {"enemy_health": 0.5}, "bad": {"regen": 0.1, "life_steal": 0.1}, "tip": "Enemies have %s less health, but Health regen and Life steal are 90%% lower."},
	"t_enemy_damage": {"name": "Softer fight", "kind": "trade", "most": 1, "cut": {"enemy_damage": 0.5}, "bad": {"damage": 0.5}, "tip": "Enemies do %s less damage, but the tower's Damage is halved."},
	"t_ranged": {"name": "Close-up Spitters", "kind": "trade", "most": 1, "bad": {"ranged_stop": 0.5, "ranged_damage": 3.0}, "tip": "Spitters come closer before they shoot, but do 3 times the damage."},
	"t_speed": {"name": "Slow but strong enemies", "kind": "trade", "most": 1, "cut": {"enemy_speed": 0.4}, "bad": {"enemy_damage": 2.5}, "tip": "Enemies are %s slower, but do 2.5 times the damage."},
	"t_cash": {"name": "Cash for waves only", "kind": "trade", "most": 1, "good": {"wave_cash": 12.0}, "bad": {"kill_cash": 0.0}, "tip": "Cash / wave ×%s, but beaten enemies drop no cash."},
	"t_regen": {"name": "Regen or health", "kind": "trade", "most": 1, "good": {"regen": 8.0}, "bad": {"health": 0.4}, "tip": "Health regen ×%s, but Health is 60%% lower."},
	"t_boss": {"name": "Weak but fast Overlords", "kind": "trade", "most": 1, "cut": {"boss_health": 0.7}, "half": true, "bad": {"boss_speed": 1.5}, "tip": "Overlords have %s less health, but are 1.5 times as fast."},
	"t_steal": {"name": "Life steal or Knockback", "kind": "trade", "most": 1, "good": {"life_steal": 2.5}, "bad": {"knockback_force": 0.3}, "tip": "Life steal ×%s, but Knockback pushes 70%% less far."},
}
# The levels a borrowed weapon has, in the order of its parts.
const TOWER_LOANS := {"arc": [7, 2, 7], "seekers": [7, 6, 5], "reaper": [7, 1, 9], "slowfield": [17, 4, 6], "mines": [3, 2, 7], "goldrush": [5, 15, 7], "mire": [7, 4, 7], "well": [10, 5, 7], "lights": [14, 15, 0]}
const TOWER_PERKS_KEY := "tower_perks"
const TOWER_HIDE_MAXED_KEY := "tower_hide_maxed"
const TOWER_AUTO_BUY_KEY := "tower_auto_buy"
const TOWER_AUTO_BUY_MOST := 20 # upgrades that Auto buy gets in one frame

# Modules: found by drawing with tickets or gems, and from Overlords. Each of
# the 4 kinds has a slot, and it's the slot that has levels. From the rules
# Ciaran sent; what's looked up, estimated or left out is in
# docs/TOWER_DESIGN.md.
const TOWER_MODULES_KEY := "tower_modules"
const TOWER_MODULE_WAVE := 90 # on tier 2, opens them
const TOWER_MODULE_TICKETS := 10 # given when they open; an epic is certain in the first 10 draws
const TOWER_MODULE_GEMS := 20 # for one draw
const TOWER_MODULE_PITY := 150 # draws without an epic, at most
const TOWER_MODULE_LIMIT := 350
const TOWER_MODULE_CHANCES := {"common": 68.5, "rare": 29.0, "epic": 2.5}
const TOWER_MODULE_KINDS := { # "main" is what the main effect multiplies
	"cannon": {"name": "Cannon", "icon": "cannon", "main": "damage", "main_name": "Damage", "tip": "Makes every bolt hit harder. Its sub-effects are for attacking.", "colour": Color("66b3ff")},
	"armour": {"name": "Armour", "icon": "shield", "main": "health", "main_name": "Health", "tip": "Gives the tower more health. Its sub-effects are for defending.", "colour": Color("ff7a9a")},
	"generator": {"name": "Generator", "icon": "coin", "main": "coins", "main_name": "All coins", "tip": "You earn more of every kind of coin. Its sub-effects are for cash, coins and free upgrades.", "colour": Color("ffd84d")},
	"core": {"name": "Core", "icon": "well", "main": "ultimate", "main_name": "Ultimate weapon damage", "tip": "Makes ultimate weapons hit harder. Its sub-effects improve single weapons you own.", "colour": Color("6fe08a")},
}
# From common to 5 stars. "level" is as high as the slot counts, "subs" the most
# sub-effects, "tier" which column of a sub-effect's values it can reach, and
# "main" and "coins" the main effect before levels (see tower_module_main).
const TOWER_MODULE_RARITIES := [
	{"name": "Common", "level": 20, "subs": 1, "tier": 0, "main": 0.012, "coins": 0.011, "core": 0.04, "colour": Color("b9bedb")},
	{"name": "Rare", "level": 30, "subs": 2, "tier": 1, "main": 0.032, "coins": 0.013, "core": 0.06, "colour": Color("5cc8ff")},
	{"name": "Rare+", "level": 40, "subs": 2, "tier": 1, "main": 0.052, "coins": 0.016, "core": 0.09, "colour": Color("5cc8ff")},
	{"name": "Epic", "level": 60, "subs": 3, "tier": 2, "main": 0.072, "coins": 0.019, "core": 0.13, "colour": Color("d07bff")},
	{"name": "Epic+", "level": 80, "subs": 3, "tier": 2, "main": 0.102, "coins": 0.023, "core": 0.16, "colour": Color("d07bff")},
	{"name": "Legendary", "level": 100, "subs": 3, "tier": 3, "main": 0.132, "coins": 0.026, "core": 0.21, "colour": Color("ff9a3c")},
	{"name": "Legendary+", "level": 120, "subs": 4, "tier": 3, "main": 0.162, "coins": 0.029, "core": 0.26, "colour": Color("ff9a3c")},
	{"name": "Mythic", "level": 140, "subs": 4, "tier": 4, "main": 0.202, "coins": 0.033, "core": 0.31, "colour": Color("ff5470")},
	{"name": "Mythic+", "level": 160, "subs": 5, "tier": 4, "main": 0.252, "coins": 0.036, "core": 0.36, "colour": Color("ff5470")},
	{"name": "Ancestral", "level": 200, "subs": 6, "tier": 5, "main": 0.302, "coins": 0.041, "core": 0.41, "colour": Color("6fe08a")},
	{"name": "Ancestral 1 star", "level": 220, "subs": 7, "tier": 5, "main": 0.302, "coins": 0.041, "core": 0.41, "stars": 1.04, "colour": Color("6fe08a")},
	{"name": "Ancestral 2 stars", "level": 240, "subs": 7, "tier": 5, "main": 0.302, "coins": 0.041, "core": 0.41, "stars": 1.08, "colour": Color("6fe08a")},
	{"name": "Ancestral 3 stars", "level": 260, "subs": 8, "tier": 5, "main": 0.302, "coins": 0.041, "core": 0.41, "stars": 1.12, "colour": Color("6fe08a")},
	{"name": "Ancestral 4 stars", "level": 280, "subs": 8, "tier": 5, "main": 0.302, "coins": 0.041, "core": 0.41, "stars": 1.16, "colour": Color("6fe08a")},
	{"name": "Ancestral 5 stars", "level": 300, "subs": 8, "tier": 5, "main": 0.302, "coins": 0.041, "core": 0.41, "stars": 1.2, "colour": Color("6fe08a")},
]
const TOWER_MODULE_GROWTH := [[1, 1.0], [80, 5.0], [100, 7.44], [120, 11.27], [127, 14.05], [200, 50.0]] # [slot level, how many times the main effect]
const TOWER_MODULE_COIN_SHARE := 0.51 # Generators grow this much slower
const TOWER_SUB_LEVELS := [41, 101, 141, 161, 201, 241] # slot levels that open the 3rd to 8th sub-effect
const TOWER_SUB_TIERS := [["Common", 61.2], ["Rare", 25.0], ["Epic", 10.0], ["Legendary", 2.5], ["Mythic", 1.0], ["Ancestral", 0.3]] # and percent chances
const TOWER_REROLL_COSTS := [10, 40, 160, 500, 1000, 1600, 2250, 3000] # reroll shards, by how many sub-effects are locked
# What merging takes, by the rarity it starts from: [how many, of which rarity, "same" module or "any" of its kind].
const TOWER_MERGES := {1: [2, 1, "same"], 2: [2, 2, "any"], 3: [1, 3, "same"], 4: [2, 4, "any"], 5: [1, 4, "same"], 6: [1, 6, "any"], 7: [1, 6, "any"], 8: [2, 4, "same"],
	9: [1, 4, "same"], 10: [1, 4, "same"], 11: [1, 4, "same"], 12: [1, 4, "same"], 13: [1, 4, "same"]}
const TOWER_MERGE_TOPS := {"common": 0, "rare": 6, "epic": 14}
const TOWER_SHATTER := [5, 10, 30, 90] # shards for a Common, Rare, Rare+ and a merged Epic...
const TOWER_SHATTER_EPIC := 1000 # ...and one drawn as an Epic, if you have another at 5 stars
const TOWER_UNMERGES := {2: {"copies": 2, "rarity": 1}, 3: {"shards": 60}, 4: {"copies": 1, "rarity": 3}, 5: {"shards": 360}, 6: {"copies": 1, "rarity": 4}, 7: {"shards": 360}, 8: {"shards": 720}}
const TOWER_UNMERGE_GEMS := 20
const TOWER_DROP_REST := 5 # waves without another drop of the same kind
const TOWER_DROP_REROLL := 0.15 # chance from each Overlord
const TOWER_DROP_COMMON := 0.02
const TOWER_DROP_RARE := 0.005
const TOWER_REROLL_DROPS := [1, 3, 5, 8, 12, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100, 105] # by tier
const TOWER_FLEET_REROLLS := [0.8, [[14, 1080], [15, 1200], [16, 1350], [17, 1500], [18, 1650], [19, 1800], [20, 1950], [21, 2100], [22, 2300], [23, 2500], [24, 2750]]] # chance from each fleet, and [up to this tier, how many]
const TOWER_FLEET_SHARDS := [0.2, 5, 25] # chance of module shards from each fleet, and the fewest and most...
const TOWER_FLEET_SHARDS_MORE := 0.1 # ...and this much more for each 1,000 waves past a tier's first fleet (our guess)
const TOWER_MODULE_SETS := 2
const TOWER_FULL_WEIGHT := 0.5 # how likely an epic is next to the others once you have it at 5 stars
# Assist slots: a second module of each kind, at a share of its strength.
const TOWER_ASSIST_TIER := 19
const TOWER_ASSIST_WAVE := 40
const TOWER_ASSIST_STONES := 1000 # to open each one
const TOWER_ASSIST_UNIQUES := [1000, 1200, 1400] # stones for a Legendary, Mythic and Ancestral unique effect
const TOWER_ASSIST_STEP := [15, 3] # stones for the second percent, and how much more each after that costs
const TOWER_ASSIST_MOST := {"main": 100, "sub": 70} # percent that stones go up to
const TOWER_DROP_SHARE := 0.25 # elites and recovery packages drop modules this much less often than Overlords and fleets
const TOWER_LEVEL_COINS := 9e18 # the most a level costs: a bigger number than this can't be counted
# How the effects of modules work in a run.
const TOWER_DEFENCE_MOST := 0.98
const TOWER_SLOW_MOST := 0.9
const TOWER_WEAPON_LABS := {"slowfield/duration": "field_time", "goldrush/bonus": "rush_bonus", "goldrush/duration": "rush_time"} # research that adds to a weapon's upgrade
const TOWER_SPIRAL_SLOW := [0.025, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6, 0.65] # Merry-go-round's own slow, on top
const TOWER_DEFY_MOST := 0.5
const TOWER_LEAST_WAIT := {"mines": 37.0, "all": 5.0} # seconds an ultimate weapon always waits
const TOWER_RAPID := 4.0 # Rapid fire: this many times faster
const TOWER_TOUCH_REST := 0.5 # seconds before the same orb or moonlet effect works on an enemy again
const TOWER_MOONLET_REACH := 62.0 # pixels from the tower
const TOWER_MOONLET_HIT := 0.15 # of the health an enemy has left
const TOWER_ORBIT_MOST := 0.5
const TOWER_SMALL_ORBS := [2.0, 150.0, 6.0] # seconds between them, pixels a second, size
const TOWER_TROPHY_DAMAGE := 5.0
const TOWER_BREATH := [0.5, 10.0] # how much faster Second breath shoots, and seconds it takes to wear off
const TOWER_EYE_REACH := 90.0 # pixels round the Overlord
const TOWER_SHOCK_STEP := 0.05
const TOWER_WELCOME_ELITES := 0.25
# "unique" is what an epic does, with its value at Epic, Legendary, Mythic and Ancestral.
const TOWER_MODULES := {
	"plain_barrel": {"kind": "cannon", "rarity": "common", "name": "Plain barrel"},
	"iron_sight": {"kind": "cannon", "rarity": "common", "name": "Iron sight"},
	"twin_barrel": {"kind": "cannon", "rarity": "rare", "name": "Twin barrel"},
	"long_lens": {"kind": "cannon", "rarity": "rare", "name": "Long lens"},
	"grim_notice": {"kind": "cannon", "rarity": "epic", "name": "Grim notice", "unique": [5, 8, 11, 15], "tip": "%s%% of ordinary enemies arrive marked. The first bolt to hit one destroys it."},
	"feather_shot": {"kind": "cannon", "rarity": "epic", "name": "Feather shot", "unique": [10, 20, 30, 40], "tip": "Bolts have a 1%% chance to make an enemy %s%% lighter, so Knockback pushes it further."},
	"trophy_hunter": {"kind": "cannon", "rarity": "epic", "name": "Trophy hunter", "unique": [5, 11, 18, 26], "tip": "Beating an Overlord, elite or fleet makes bolts do 5 times the damage for %s seconds."},
	"tin_plate": {"kind": "armour", "rarity": "common", "name": "Tin plate"},
	"old_bricks": {"kind": "armour", "rarity": "common", "name": "Old bricks"},
	"steel_ribs": {"kind": "armour", "rarity": "rare", "name": "Steel ribs"},
	"moss_mortar": {"kind": "armour", "rarity": "rare", "name": "Moss mortar"},
	"leaden_orbit": {"kind": "armour", "rarity": "epic", "name": "Leaden orbit", "unique": [1, 1.5, 2, 2.5], "tip": "Each time an orb touches an enemy it can't destroy, that enemy gets %s%% slower and weaker, up to 50%%."},
	"moonlets": {"kind": "armour", "rarity": "epic", "name": "Moonlets", "unique": [2, 4, 6, 8], "tip": "%s moonlets circle the tower. Each touch takes 15%% of an enemy's health, or a quarter of that from Overlords and fleets."},
	"standing_guard": {"kind": "armour", "rarity": "epic", "name": "Standing guard", "unique": [1, 2, 3, 4], "tip": "Orbs from cards, perks or sub-effects stand still. Each fires %s small orbs every 2 seconds instead."},
	"copper_coil": {"kind": "generator", "rarity": "rare", "name": "Copper coil"},
	"tide_wheel": {"kind": "generator", "rarity": "rare", "name": "Tide wheel"},
	"small_spring": {"kind": "generator", "rarity": "common", "name": "Small spring"},
	"clay_battery": {"kind": "generator", "rarity": "common", "name": "Clay battery"},
	"quick_parcel": {"kind": "generator", "rarity": "epic", "name": "Quick parcel", "unique": [10, 13, 17, 20], "tip": "Each recovery package takes %s seconds off the wait of every ultimate weapon but Mire."},
	"slow_leak": {"kind": "generator", "rarity": "epic", "name": "Slow leak", "unique": [1, 1.5, 2, 2.5], "tip": "Bolts have a %s%% chance to make an enemy as weak as one from the wave before."},
	"lucky_dip": {"kind": "generator", "rarity": "epic", "name": "Lucky dip", "unique": [3, 5, 7, 10], "tip": "Enemies drop %s%% more coins for each free upgrade the last wave gave."},
	"deep_ledger": {"kind": "generator", "rarity": "epic", "name": "Deep ledger", "unique": [12.5, 25, 50, 100], "tip": "Damage is multiplied by %s%% of the number of digits in your cash, when that's more than 1."},
	"second_breath": {"kind": "generator", "rarity": "epic", "name": "Second breath", "unique": [15, 20, 25, 30], "tip": "A recovery package makes the tower shoot 50%% faster for %s seconds. Then it wears off."},
	"glass_bead": {"kind": "core", "rarity": "common", "name": "Glass bead"},
	"dim_spark": {"kind": "core", "rarity": "common", "name": "Dim spark"},
	"cut_prism": {"kind": "core", "rarity": "rare", "name": "Cut prism"},
	"warm_ember": {"kind": "core", "rarity": "rare", "name": "Warm ember"},
	"watchful_eye": {"kind": "core", "rarity": "epic", "name": "Watchful eye", "unique": [2, 4, 7, 15], "tip": "A Searchlight follows an Overlord in range, and other enemies near it take %s times the damage from bolts and weapons."},
	"swamp_fever": {"kind": "core", "rarity": "epic", "name": "Swamp fever", "unique": [15, 20, 25, 30], "tip": "Enemies the Mire has hurt miss %s%% of the time. Half that for Overlords."},
	"static_charge": {"kind": "core", "rarity": "epic", "name": "Static charge", "unique": [5, 10, 15, 20], "tip": "Each Storm arc strike makes an enemy take 5%% more damage, up to %s times over."},
	"three_as_one": {"kind": "core", "rarity": "epic", "name": "Three as one", "unique": [20, 10, 1, -10], "tip": "Reaper wave, Gold rush and Gravity well fire together, once you own all three. Their wait is the average of the three, changed by %s seconds."},
	"welcome_mat": {"kind": "core", "rarity": "epic", "name": "Welcome mat", "unique": [1, 2, 3, 4], "tip": "Fires %s Spark mines at each Overlord and fleet that comes into range, and at a quarter of elites."},
	"twin_wells": {"kind": "core", "rarity": "epic", "name": "Twin wells", "unique": [60, 65, 75, 90], "tip": "Opens one more Gravity well. Enemies in a well do %s%% less damage."},
}
# Sub-effects. "values" are for Common to Ancestral, with 0 where it can't be
# that rarity. "to" says what it changes and what the value is multiplied by first:
# plus and times change an upgrade, weapon part of an ultimate weapon, and
# special is looked after by tower_rules.gd.
const TOWER_MODULE_EFFECTS := {
	"cannon": {
		"attack_speed": {"name": "Attack speed", "values": [0.3, 0.5, 0.7, 1, 3, 5], "format": "+%s", "to": ["plus", "attack_speed", 1.0]},
		"crit_chance": {"name": "Critical chance", "values": [2, 3, 4, 6, 8, 10], "format": "+%s%%", "to": ["plus", "crit_chance", 0.01]},
		"crit_factor": {"name": "Critical factor", "values": [2, 4, 6, 8, 12, 15], "format": "+%s", "to": ["plus", "crit_factor", 1.0]},
		"range": {"name": "Range", "values": [2, 4, 8, 12, 20, 30], "format": "+%s m", "to": ["plus", "range", TOWER_METRE]},
		"damage_metre": {"name": "Damage / metre", "values": [0.005, 0.01, 0.025, 0.04, 0.075, 0.15], "format": "+%s", "to": ["plus", "damage_metre", 1.0]},
		"multishot": {"name": "Multishot chance", "values": [0, 3, 5, 7, 10, 13], "format": "+%s%%", "to": ["plus", "multishot", 0.01]},
		"multishot_targets": {"name": "Multishot targets", "values": [0, 0, 1, 2, 3, 4], "format": "+%s", "to": ["plus", "multishot_targets", 1.0]},
		"rapid_chance": {"name": "Rapid fire chance", "values": [0, 2, 4, 6, 9, 12], "format": "+%s%%", "to": ["plus", "rapid_chance", 0.01]},
		"rapid_time": {"name": "Rapid fire duration", "values": [0, 0.4, 0.8, 1.4, 2.5, 3.5], "format": "+%s s", "to": ["plus", "rapid_time", 1.0]},
		"bounce_chance": {"name": "Bounce shot chance", "values": [0, 2, 3, 5, 9, 12], "format": "+%s%%", "to": ["plus", "bounce_chance", 0.01]},
		"bounce_targets": {"name": "Bounce shot targets", "values": [0, 0, 1, 2, 3, 4], "format": "+%s", "to": ["plus", "bounce_targets", 1.0]},
		"bounce_range": {"name": "Bounce shot range", "values": [0, 0.5, 0.8, 1.2, 1.8, 2], "format": "+%s m", "to": ["plus", "bounce_range", TOWER_METRE]},
		"super_chance": {"name": "Super critical chance", "values": [0, 0, 3, 5, 7, 10], "format": "+%s%%", "to": ["plus", "super_chance", 0.01]},
		"super_factor": {"name": "Super critical factor", "values": [0, 0, 2, 3, 5, 7], "format": "+%s", "to": ["plus", "super_factor", 1.0]},
		"rend_chance": {"name": "Rend armour chance", "values": [0, 0, 0, 2, 5, 8], "format": "+%s%%", "to": ["plus", "rend_chance", 0.01]},
		"rend_factor": {"name": "Rend armour factor", "values": [0, 0, 0, 2, 5, 8], "format": "+%s%%", "to": ["plus", "rend_factor", 0.01]},
		"rend_max": {"name": "Rend armour limit", "values": [0, 0, 0, 200, 300, 500], "format": "+%s%%", "to": ["special", "rend_max", 0.01]},
	},
	"armour": {
		"regen": {"name": "Health regen", "values": [20, 40, 60, 100, 200, 400], "format": "+%s%%", "to": ["times", "regen", 0.01]},
		"defence": {"name": "Defence %", "values": [1, 2, 3, 5, 6, 8], "format": "+%s%%", "to": ["plus", "defence", 0.01]},
		"defence_flat": {"name": "Defence absolute", "values": [15, 25, 40, 100, 500, 1000], "format": "+%s%%", "to": ["times", "defence_flat", 0.01]},
		"thorns": {"name": "Thorn damage", "values": [0, 0, 2, 4, 7, 10], "format": "+%s%%", "to": ["plus", "thorns", 0.01]},
		"life_steal": {"name": "Life steal", "values": [0, 0, 0.3, 0.5, 1.5, 2], "format": "+%s%%", "to": ["plus", "life_steal", 0.01]},
		"knockback": {"name": "Knockback chance", "values": [0, 0, 2, 4, 6, 9], "format": "+%s%%", "to": ["plus", "knockback", 0.01]},
		"knock_force": {"name": "Knockback force", "values": [0, 0, 0.1, 0.4, 0.9, 1.5], "format": "+%s", "to": ["plus", "knockback_force", 1.0]},
		"orb_speed": {"name": "Orb speed", "values": [0, 0, 1, 1.5, 2, 3], "format": "+%s", "to": ["plus", "orb_speed", 1.0]},
		"orbs": {"name": "Orbs", "values": [0, 0, 0, 0, 1, 2], "format": "+%s", "to": ["plus", "orbs", 1.0]},
		"shock_size": {"name": "Shockwave size", "values": [0, 0, 0.1, 0.3, 0.7, 1], "format": "+%s", "to": ["plus", "shock_size", 1.0]},
		"shock_time": {"name": "Shockwave frequency", "values": [0, 0, -1, -2, -3, -4], "format": "%s s", "to": ["plus", "shock_time", 1.0]},
		"defy": {"name": "Defy death", "values": [0, 0, 0, 1.5, 3.5, 5], "format": "+%s%%", "to": ["plus", "defy", 0.01]},
		"mine_damage": {"name": "Land mine damage", "values": [0, 30, 50, 150, 500, 800], "format": "+%s%%", "to": ["plus", "mine_damage", 0.01]},
		"mine_chance": {"name": "Land mine chance", "values": [0, 1.5, 3, 6, 9, 12], "format": "+%s%%", "to": ["plus", "mine_chance", 0.01]},
		"wall_health": {"name": "Wall health", "values": [0, 0, 20, 40, 90, 120], "format": "+%s%%", "to": ["plus", "wall_health", 0.01]},
		"wall_rebuild": {"name": "Wall rebuild", "values": [0, 0, -20, -40, -80, -100], "format": "%s s", "to": ["plus", "wall_rebuild", 1.0]},
		"mine_radius": {"name": "Land mine radius", "values": [0, 0.1, 0.15, 0.3, 0.75, 1], "format": "+%s", "to": ["plus", "mine_radius", 1.0]},
	},
	"generator": {
		"cash_bonus": {"name": "Cash bonus", "values": [0.1, 0.2, 0.3, 0.5, 1.2, 2.5], "format": "+%s", "to": ["plus", "cash_bonus", 1.0]},
		"wave_cash": {"name": "Cash / wave", "values": [30, 50, 100, 200, 500, 1000], "format": "+$%s", "to": ["plus", "wave_cash", 1.0]},
		"kill_coins": {"name": "Coins / kill", "values": [0.1, 0.2, 0.3, 0.4, 0.5, 0.6], "format": "+%s", "to": ["special", "kill_coins", 1.0]},
		"wave_coins": {"name": "Coins / wave", "values": [20, 35, 60, 120, 200, 350], "format": "+%s", "to": ["plus", "wave_coins", 1.0]},
		"free_attack": {"name": "Free attack upgrade", "values": [2, 4, 6, 8, 10, 12], "format": "+%s%%", "to": ["plus", "free_attack", 0.01]},
		"free_defence": {"name": "Free defence upgrade", "values": [2, 4, 6, 8, 10, 12], "format": "+%s%%", "to": ["plus", "free_defence", 0.01]},
		"free_utility": {"name": "Free utility upgrade", "values": [2, 4, 6, 8, 10, 12], "format": "+%s%%", "to": ["plus", "free_utility", 0.01]},
		"interest": {"name": "Interest / wave", "values": [0, 0, 2, 4, 6, 8], "format": "+%s%%", "to": ["plus", "interest", 0.01]},
		"recovery": {"name": "Package repair", "values": [0, 0, 3, 5, 7, 10], "format": "+%s%%", "to": ["plus", "recovery", 0.01]},
		"package_chance": {"name": "Package chance", "values": [0, 0, 5, 8, 11, 15], "format": "+%s%%", "to": ["plus", "package_chance", 0.01]},
		"skip_attack": {"name": "Enemy attack level skip", "values": [0, 0, 2, 4, 6, 8], "format": "+%s%%", "to": ["plus", "skip_attack", 0.01]},
		"skip_health": {"name": "Enemy health level skip", "values": [0, 0, 2, 4, 6, 8], "format": "+%s%%", "to": ["plus", "skip_health", 0.01]},
	},
	"core": {
		"goldrush/bonus": {"name": "Gold rush: bonus", "values": [0, 0, 1, 2, 3, 4], "format": "+×%s", "to": ["weapon", "goldrush/bonus", 1.0]},
		"goldrush/duration": {"name": "Gold rush: duration", "values": [0, 0, 0, 2, 4, 7], "format": "+%s s", "to": ["weapon", "goldrush/duration", 1.0]},
		"goldrush/cooldown": {"name": "Gold rush: cooldown", "values": [0, 0, 0, -5, -8, -12], "format": "%s s", "to": ["weapon", "goldrush/cooldown", 1.0]},
		"well/size": {"name": "Gravity well: size", "values": [2, 4, 6, 8, 10, 12], "format": "+%s m", "to": ["weapon", "well/size", 1.0]},
		"well/duration": {"name": "Gravity well: duration", "values": [0, 0, 0, 2, 3, 4], "format": "+%s s", "to": ["weapon", "well/duration", 1.0]},
		"well/cooldown": {"name": "Gravity well: cooldown", "values": [0, 0, 0, -2, -3, -4], "format": "%s s", "to": ["weapon", "well/cooldown", 1.0]},
		"lights/bonus": {"name": "Searchlights: bonus", "values": [1.2, 2.5, 3.5, 10, 15, 20], "format": "+×%s", "to": ["weapon", "lights/bonus", 1.0]},
		"lights/angle": {"name": "Searchlights: angle", "values": [0, 0, 3, 6, 11, 15], "format": "+%s°", "to": ["weapon", "lights/angle", 1.0]},
		"slowfield/duration": {"name": "Time field: duration", "values": [0, 0, 0, 4, 7, 10], "format": "+%s s", "to": ["weapon", "slowfield/duration", 1.0]},
		"slowfield/slow": {"name": "Time field: slow", "values": [0, 0, 3, 8, 11, 15], "format": "+%s%%", "to": ["weapon", "slowfield/slow", 0.01]},
		"slowfield/cooldown": {"name": "Time field: cooldown", "values": [0, 0, 0, -4, -7, -10], "format": "%s s", "to": ["weapon", "slowfield/cooldown", 1.0]},
		"reaper/damage": {"name": "Reaper wave: damage", "values": [8, 15, 25, 50, 100, 250], "format": "+×%s", "to": ["weapon", "reaper/damage", 1.0]},
		"reaper/quantity": {"name": "Reaper wave: quantity", "values": [0, 0, 0, 1, 2, 3], "format": "+%s", "to": ["weapon", "reaper/quantity", 1.0]},
		"reaper/cooldown": {"name": "Reaper wave: cooldown", "values": [0, 0, 0, -6, -10, -13], "format": "%s s", "to": ["weapon", "reaper/cooldown", 1.0]},
		"seekers/damage": {"name": "Seekers: damage", "values": [8, 15, 25, 50, 100, 250], "format": "+×%s", "to": ["weapon", "seekers/damage", 1.0]},
		"seekers/quantity": {"name": "Seekers: quantity", "values": [0, 0, 1, 2, 4, 5], "format": "+%s", "to": ["weapon", "seekers/quantity", 1.0]},
		"seekers/cooldown": {"name": "Seekers: cooldown", "values": [0, 0, 0, -2, -4, -6], "format": "%s s", "to": ["weapon", "seekers/cooldown", 1.0]},
		"mines/damage": {"name": "Spark mines: damage", "values": [8, 15, 25, 50, 100, 250], "format": "+×%s", "to": ["weapon", "mines/damage", 1.0]},
		"mines/quantity": {"name": "Spark mines: quantity", "values": [0, 0, 0, 1, 2, 3], "format": "+%s", "to": ["weapon", "mines/quantity", 1.0]},
		"mines/cooldown": {"name": "Spark mines: cooldown", "values": [0, 0, -5, -8, -10, -13], "format": "%s s", "to": ["weapon", "mines/cooldown", 1.0]},
		"mire/damage": {"name": "Mire: damage", "values": [8, 15, 25, 50, 100, 250], "format": "+×%s", "to": ["weapon", "mire/damage", 1.0]},
		"mire/duration": {"name": "Mire: duration", "values": [0, 0, 0, 2, 5, 10], "format": "+%s s", "to": ["weapon", "mire/duration", 1.0]},
		"mire/cooldown": {"name": "Mire: cooldown", "values": [0, -2, -4, -6, -8, -10], "format": "%s s", "to": ["weapon", "mire/cooldown", 1.0]},
		"arc/damage": {"name": "Storm arc: damage", "values": [8, 15, 25, 50, 100, 250], "format": "+×%s", "to": ["weapon", "arc/damage", 1.0]},
		"arc/quantity": {"name": "Storm arc: quantity", "values": [0, 0, 1, 2, 3, 4], "format": "+%s", "to": ["weapon", "arc/quantity", 1.0]},
		"arc/chance": {"name": "Storm arc: chance", "values": [2, 4, 6, 9, 12, 15], "format": "+%s%%", "to": ["weapon", "arc/chance", 0.01]},
	},
}
# Enhancements: a second row of Workshop upgrades, opened by one piece of
# research. Each multiplies the upgrades in "ids" and starts at ×1. "opens" is
# the coins to spend on a tab's Enhancements before you can buy it. The numbers
# are from Ciaran's pages, except what docs/TOWER_DESIGN.md calls estimates.
# "curve" is its prices: [level, coins], with a smooth curve in between.
const TOWER_ENHANCE_KEY := "tower_enhance"
const TOWER_ENHANCE := {
	"damage": {"tab": "attack", "name": "Damage", "ids": ["damage"], "opens": 0, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Damage."},
	"rend": {"tab": "attack", "name": "Rend armour", "ids": ["rend_chance", "rend_factor"], "opens": 50000000000, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Rend armour's chance, factor and limit."},
	"crit": {"tab": "attack", "name": "Critical factor", "ids": ["crit_factor"], "opens": 500000000000, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Critical factor."},
	"metre": {"tab": "attack", "name": "Damage / metre", "ids": ["damage_metre"], "opens": 5000000000000, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Damage / metre."},
	"super": {"tab": "attack", "name": "Super critical factor", "ids": ["super_factor"], "opens": 50000000000000, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Super critical factor."},
	"speed": {"tab": "attack", "name": "Attack speed", "ids": ["attack_speed"], "opens": 500000000000000, "step": 0.01, "max": 100, "curve": "free", "tip": "Multiplies Attack speed."},
	"health": {"tab": "defence", "name": "Health", "ids": ["health"], "opens": 0, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Health."},
	"regen": {"tab": "defence", "name": "Health regen", "ids": ["regen"], "opens": 50000000000, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Health regen."},
	"flat": {"tab": "defence", "name": "Defence absolute", "ids": ["defence_flat"], "opens": 500000000000, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Defence absolute."},
	"mines": {"tab": "defence", "name": "Land mine damage", "ids": ["mine_damage"], "opens": 5000000000000, "step": 0.06, "max": 400, "curve": "wide", "tip": "Multiplies Land mine damage."},
	"wall": {"tab": "defence", "name": "Wall health", "ids": ["wall_health"], "opens": 50000000000000, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Wall health."},
	"orbs": {"tab": "defence", "name": "Orb size", "ids": [], "opens": 500000000000000, "step": 0.01, "max": 200, "curve": "coins", "tip": "Makes every orb bigger, so it touches more enemies."},
	"cash": {"tab": "utility", "name": "Cash bonus", "ids": ["cash_bonus", "wave_cash", "interest"], "opens": 0, "step": 0.01, "max": 400, "curve": "wide", "tip": "Multiplies Cash bonus, Cash / wave, Interest and the most that interest can pay."},
	"coins": {"tab": "utility", "name": "Coin bonus", "ids": ["coin_bonus"], "opens": 50000000000, "step": 0.01, "max": 200, "curve": "coins", "tip": "Multiplies the tier's coin bonus and Coins / kill, so it counts twice for enemies you beat."},
	"cells": {"tab": "utility", "name": "Cells / kill", "ids": [], "opens": 500000000000, "step": 0.01, "max": 200, "curve": "coins", "tip": "Multiplies the cells that elites drop."},
	"free": {"tab": "utility", "name": "Free upgrades", "ids": ["free_attack", "free_defence", "free_utility"], "opens": 5000000000000, "step": 0.01, "max": 100, "curve": "free", "tip": "Multiplies the chance of all three free upgrades."},
	"packages": {"tab": "utility", "name": "Recovery packages", "ids": ["recovery", "max_recovery"], "opens": 50000000000000, "step": 0.01, "max": 300, "curve": "wide", "tip": "Multiplies Package repair and Max recovery."},
	"skips": {"tab": "utility", "name": "Enemy level skips", "ids": ["skip_attack", "skip_health"], "opens": 500000000000000, "step": 0.01, "max": 60, "curve": "skips", "tip": "Multiplies the chance to skip enemy attack and health levels."},
}
const TOWER_ENHANCED := {"damage": "damage", "rend_chance": "rend", "rend_factor": "rend", "crit_factor": "crit", "damage_metre": "metre", "super_factor": "super", "attack_speed": "speed",
	"health": "health", "regen": "regen", "defence_flat": "flat", "mine_damage": "mines", "wall_health": "wall",
	"cash_bonus": "cash", "wave_cash": "cash", "interest": "cash", "coin_bonus": "coins", "free_attack": "free", "free_defence": "free", "free_utility": "free",
	"recovery": "packages", "max_recovery": "packages", "skip_attack": "skips", "skip_health": "skips"} # the same the other way round
const TOWER_ENHANCE_MOST := 9000000000000000000 # coins: nothing costs more, because the game can't count much further
const TOWER_ENHANCE_PRICES := {
	"wide": [[1, 5000000000], [5, 5300000000], [8, 5850000000], [10, 6530000000], [17, 10000000000], [18, 22000000000], [20, 48300000000], [30, 313070000000], [40, 2540000000000], [50, 9590000000000], [60, 60080000000000], [70, 216080000000000], [80, 580270000000000], [90, 1310000000000000], [100, 2630000000000000], [110, 4850000000000000], [120, 8359999999999999], [130, 13670000000000000], [140, 21400000000000000], [150, 32310000000000004], [160, 47310000000000000], [170, 67459999999999992], [180, 94010000000000000], [190, 128410000000000000], [200, 172310000000000000], [210, 637220000000000000], [220, 1420000000000000000], [230, 2590000000000000000], [240, 4260000000000000000], [250, 6570000000000000000], [260, 9000000000000000000]],
	"coins": [[1, 5000000000], [2, 6250000000], [3, 12460000000], [4, 27420000000], [5, 54500000000], [6, 96850000000], [7, 157450000000], [8, 239170000000], [9, 344790000000], [10, 477010000000], [11, 638460000000], [12, 831700000000], [13, 1060000000000], [14, 1320000000000], [15, 1630000000000], [16, 1970000000000], [17, 2360000000000], [18, 5590000000000], [19, 9840000000000], [20, 15260000000000], [21, 22020000000000], [22, 30290000000000], [23, 40240000000000], [24, 52080000000000], [25, 65990000000000], [26, 82190000000000], [27, 100890000000000], [28, 122320000000000], [29, 146710000000000], [30, 174290000000000], [31, 205320000000000], [32, 288060000000000], [33, 390250000000000], [34, 514700000000000], [35, 664460000000000], [36, 842820000000000], [37, 1050000000000000], [38, 1300000000000000], [39, 1590000000000000], [40, 1920000000000000], [41, 2300000000000000], [42, 2730000000000000], [43, 3220000000000000], [44, 3780000000000000], [45, 4410000000000000], [46, 5110000000000000], [47, 5900000000000000], [48, 6770000000000000], [49, 7740000000000000], [50, 8820000000000000], [51, 10010000000000000], [52, 13010000000000000], [53, 16579999999999998], [54, 20770000000000000], [55, 25670000000000000], [56, 31360000000000000], [57, 37930000000000000], [58, 45470000000000000], [59, 54090000000000000], [60, 63900000000000000], [61, 75020000000000000], [62, 87570000000000000], [63, 101690000000000000], [64, 117520000000000000], [65, 135220000000000000], [66, 154950000000000000], [67, 176870000000000000], [68, 201180000000000000], [69, 228070000000000000], [70, 257740000000000000], [71, 290410000000000000], [72, 326300000000000000], [73, 365650000000000000], [74, 408720000000000000], [75, 455770000000000000], [76, 507080000000000000], [77, 562940000000000064], [78, 623660000000000000], [79, 689550000000000000], [80, 760970000000000000], [81, 838250000000000000], [82, 921760000000000000], [83, 1010000000000000000], [84, 1110000000000000128], [85, 1210000000000000000], [86, 1330000000000000000], [87, 1450000000000000000], [88, 1580000000000000000], [89, 1720000000000000000], [90, 1860000000000000000], [91, 2020000000000000000], [92, 2190000000000000000], [93, 2370000000000000000], [94, 2570000000000000000], [95, 2770000000000000000], [96, 2990000000000000000], [97, 3230000000000000000], [98, 3480000000000000000], [99, 3740000000000000000], [100, 4019999999999999488], [101, 4309999999999999488], [102, 4630000000000000000], [103, 4960000000000000000], [104, 5310000000000000000], [105, 5690000000000000000], [106, 6080000000000000000], [107, 6490000000000000000], [108, 6930000000000000000], [109, 7400000000000000000], [110, 7880000000000000000], [111, 8400000000000000000], [112, 8940000000000000000], [113, 9000000000000000000]],
	"free": [[1, 5000000000], [2, 6050000000], [3, 22250000000], [4, 95560000000], [5, 299270000000], [6, 739390000000], [7, 1560000000000], [8, 2920000000000], [9, 5050000000000], [10, 8180000000000], [11, 12590000000000], [12, 18610000000000], [13, 26590000000000], [14, 36920000000000], [15, 50020000000000], [16, 66380000000000], [17, 86480000000000], [18, 221770000000000], [19, 420490000000000], [20, 699780000000000], [21, 1080000000000000], [22, 1580000000000000], [23, 2230000000000000], [24, 3060000000000000], [25, 4100000000000000], [26, 5390000000000000], [27, 6960000000000000], [28, 8869999999999999], [29, 11150000000000000], [30, 13870000000000000], [31, 17070000000000000], [32, 25000000000000000], [33, 35290000000000000], [34, 48450000000000000], [35, 65030000000000000], [36, 85650000000000000], [37, 111040000000000000], [38, 141990000000000016], [39, 179400000000000000], [40, 224250000000000000], [41, 277660000000000032], [42, 340830000000000000], [43, 415110000000000000], [44, 501970000000000000], [45, 603030000000000000], [46, 720030000000000000], [47, 854910000000000000], [48, 1010000000000000000], [49, 1190000000000000000], [50, 1390000000000000000], [51, 1620000000000000000], [52, 2160000000000000256], [53, 2820000000000000000], [54, 3620000000000000000], [55, 4590000000000000000], [56, 5740000000000000000], [57, 7100000000000000000], [58, 8720000000000001024], [59, 9000000000000000000]],
	"skips": [[1, 5000000000], [2, 15500000000], [3, 202980000000], [4, 1130000000000], [5, 3890000000000], [6, 10140000000000], [7, 22190000000000], [8, 43050000000000], [9, 76440000000000], [10, 126850000000000], [11, 199540000000000], [12, 300610000000000], [13, 437010000000000], [14, 616540000000000], [15, 847920000000000], [16, 1140000000000000], [17, 1510000000000000], [18, 3910000000000000], [19, 7500000000000000], [20, 12610000000000000], [21, 19650000000000000], [22, 29090000000000000], [23, 41450000000000000], [24, 57350000000000000], [25, 77470000000000000], [26, 102600000000000000], [27, 133590000000000000], [28, 171410000000000000], [29, 217130000000000000], [30, 271920000000000000], [31, 337060000000000000], [32, 496770000000000000], [33, 705870000000000000], [34, 975000000000000000], [35, 1320000000000000000], [36, 1740000000000000000], [37, 2270000000000000000], [38, 2920000000000000000], [39, 3710000000000000000], [40, 4670000000000000000], [41, 5810000000000000000], [42, 7160000000000000000], [43, 8770000000000000000], [44, 9000000000000000000]],
}
# The Lab: research costs coins and takes real time, even with the game closed.
# Each level adds "step": a share on top of the upgrade with the same id (0.02
# is ×1.02), dollars for start_cash, and so on. "first" is the coins and
# seconds for level 1; later levels are in the tables below. "needs_wave" opens
# it at that milestone on tier 1, or on "needs_tier". The numbers are from Ciaran's screenshots
# (with his Lab speed and discount taken off) and looked up; what's estimated
# is in docs/TOWER_DESIGN.md.
# Elites drop cells, which make a lab work faster for a while. Up to tier 13 an
# elite drops 1 to the tier's number; these are the least and most after that.
const TOWER_CELLS_KEY := "tower_cells"
const TOWER_CELL_TIERS := [[7, 14], [11, 15], [12, 16], [12, 17], [12, 18], [15, 19], [15, 20], [15, 21], [15, 22], [15, 23], [15, 24]] # tiers 14 to 24
const TOWER_CELL_SPRINT := 0.2 # share of them during Intro sprint
const TOWER_BOOSTS := [[1.5, 15], [2.0, 100], [3.0, 840], [4.0, 3360], [5.0, 11900], [6.0, 60000], [7.0, 250000], [8.0, 1000000]] # [how fast, cells an hour]
const TOWER_BOOST_HOURS := [1, 8, 24]
const TOWER_BOOST_MOST := 7 * 24 # hours a boost can add up to; our own limit
const TOWER_LAB_SLOTS := [0, 100, 400, 1400, 3000] # gems for each lab; the first is free
const TOWER_LAB_GROUPS := {"main": "Main", "attack": "Attack", "defence": "Defence", "utility": "Utility", "weapons": "Ultimate weapon", "bots": "Bot", "perks": "Perks", "modules": "Module", "mastery": "Card mastery"}
# "step" multiplies the upgrade by 1 + step x level, unless "how" is add (step
# x level is added). "from" is what it starts at.
const TOWER_LABS := {
	"start_cash": {"group": "main", "name": "Starting cash", "step": 5.0, "max": 99, "format": "cash", "curve": "main", "first": [30, 15], "tip": "Every run starts with more cash."},
	"lab_discount": {"group": "main", "name": "Lab coin discount", "step": 0.003, "max": 99, "format": "percent", "curve": "lab", "first": [40, 20], "tip": "All research costs fewer coins."},
	"lab_speed": {"group": "main", "name": "Lab speed", "step": 0.02, "max": 99, "format": "times", "curve": "lab", "first": [40, 20], "needs_wave": 150, "tip": "New research finishes sooner."},
	"attack_discount": {"group": "main", "name": "Attack discount", "step": 0.003, "max": 99, "format": "percent", "curve": "lab", "first": [40, 20], "needs_wave": 40, "needs_tier": 2, "tip": "Attack upgrades cost fewer coins in the Workshop."},
	"defence_discount": {"group": "main", "name": "Defence discount", "step": 0.003, "max": 99, "format": "percent", "curve": "lab", "first": [40, 20], "needs_wave": 50, "needs_tier": 2, "tip": "Defence upgrades cost fewer coins in the Workshop."},
	"utility_discount": {"group": "main", "name": "Utility discount", "step": 0.003, "max": 99, "format": "percent", "curve": "lab", "first": [40, 20], "needs_wave": 60, "needs_tier": 2, "tip": "Utility upgrades cost fewer coins in the Workshop."},
	"round_stats": {"group": "main", "name": "More round stats", "step": 1.0, "max": 1, "format": "unlock", "curve": "round_stats", "first": [250000, 43200], "needs_wave": 250, "tip": "Shows more about each run when it ends, and keeps a history of your last 20."},
	"presets": {"group": "main", "name": "Presets", "step": 1.0, "max": 2, "format": "sets", "curve": "presets", "first": [350000, 49964], "needs_wave": 400, "tip": "Level 1 keeps 2 sets of modules and 5 sets of equipped cards to switch between. Level 2 keeps 2 sets of bots."},
	"damage": {"group": "attack", "name": "Damage", "step": 0.02, "max": 100, "format": "times", "curve": "main", "first": [30, 15], "tip": "More damage from every bolt."},
	"attack_speed": {"group": "attack", "name": "Attack speed", "step": 0.02, "max": 99, "format": "times", "curve": "main", "first": [30, 15], "tip": "Shots come faster."},
	"range": {"group": "attack", "name": "Range", "step": 0.02, "max": 80, "format": "times", "curve": "main", "first": [30, 15], "needs_wave": 30, "needs_tier": 2, "adjust": true, "tip": "The tower shoots further. Between runs you can set it lower, if you'd like enemies to come closer."},
	"damage_metre": {"group": "attack", "name": "Damage / metre", "step": 0.02, "max": 99, "format": "times", "curve": "damage_metre", "first": [40, 20], "needs_wave": 30, "needs_tier": 3, "tip": "Far-off enemies take even more extra damage."},
	"crit_factor": {"group": "attack", "name": "Critical factor", "step": 0.03, "max": 99, "format": "times", "curve": "main", "first": [30, 15], "tip": "Critical shots hit harder."},
	"super_chance": {"group": "attack", "name": "Super critical chance", "step": 0.001, "max": 50, "format": "percent", "how": "add", "curve": "super_chance", "first": [200000, 99960], "needs_wave": 200, "needs_tier": 5, "tip": "Added to Super critical chance."},
	"super_factor": {"group": "attack", "name": "Super critical factor", "step": 0.02, "max": 40, "format": "times", "curve": "super_factor", "first": [200000, 99960], "needs_wave": 200, "needs_tier": 5, "tip": "Super critical shots hit harder."},
	"rend_max": {"group": "attack", "name": "Rend armour limit", "step": 0.25, "max": 30, "format": "rend", "curve": "rend_max", "first": [200000000000, 299940], "needs_wave": 10, "needs_tier": 13, "tip": "The most that weakened armour can raise the damage of bolts to."},
	"health": {"group": "defence", "name": "Health", "step": 0.03, "max": 100, "format": "times", "curve": "main", "first": [30, 15], "tip": "The tower can take more damage."},
	"regen": {"group": "defence", "name": "Health regen", "step": 0.03, "max": 100, "format": "times", "curve": "main", "first": [30, 15], "tip": "The tower repairs itself faster."},
	"leech_thorns": {"group": "defence", "name": "Bitter thorns", "step": 0.005, "max": 10, "format": "percent", "curve": "leech_thorns", "first": [4500, 97980], "needs_wave": 1000, "needs_tier": 2, "tip": "A Leech takes this share of Thorn damage each second while it drains the tower."},
	"orb_speed": {"group": "defence", "name": "Orb speed", "step": 0.1, "max": 20, "format": "plus", "how": "add", "curve": "orb_speed", "first": [15000, 4740], "needs_wave": 80, "needs_tier": 3, "tip": "Added to Orb speed, in turns a minute."},
	"orb_boss": {"group": "defence", "name": "Orb hits on Overlords", "step": 0.002, "max": 10, "format": "percent", "curve": "orb_boss", "first": [800000000, 99960], "needs_wave": 750, "needs_tier": 6, "tip": "Each time an orb hits an Overlord, it takes this share of its full health."},
	"extra_adjust": {"group": "defence", "name": "Extra orb adjuster", "step": 1.0, "max": 1, "format": "unlock", "curve": "extra_orbs", "first": [1500000, 179940], "needs_wave": 50, "needs_tier": 6, "tip": "Move the Extra orb card's orbs nearer or further during a run, except while an Overlord is alive."},
	"extra_orbs": {"group": "defence", "name": "More Extra orbs", "step": 1.0, "max": 2, "format": "count", "curve": "extra_orbs", "first": [25000000, 139980], "needs_wave": 80, "needs_tier": 6, "tip": "The Extra orb card gives another orb. Each one slows them all by 5%."},
	"shock_size": {"group": "defence", "name": "Shockwave size", "step": 0.05, "max": 20, "format": "plus", "how": "add", "curve": "shock_size", "first": [100000, 9960], "needs_wave": 50, "needs_tier": 3, "adjust": true, "tip": "Added to Shockwave size. Between runs you can set it lower."},
	"mine_decay": {"group": "defence", "name": "Land mine decay", "step": 0.5, "max": 35, "format": "seconds", "curve": "mines", "first": [25000, 5940], "needs_wave": 30, "needs_tier": 6, "tip": "Land mines wait longer for an enemy before they blow up by themselves."},
	"mine_damage": {"group": "defence", "name": "Land mine damage", "step": 0.1, "max": 20, "format": "percent", "how": "add", "curve": "mines", "first": [25000, 5940], "needs_wave": 30, "needs_tier": 6, "tip": "Added to Land mine damage."},
	"wall_health": {"group": "defence", "name": "Wall health", "step": 0.02, "max": 50, "format": "percent", "how": "add", "curve": "wall_health", "first": [1000000000, 19980], "needs_wave": 10, "needs_tier": 8, "tip": "Added to Wall health."},
	"wall_rebuild": {"group": "defence", "name": "Wall rebuild", "step": -10.0, "max": 20, "format": "sooner", "how": "add", "curve": "wall_rebuild", "first": [1600000000, 49980], "needs_wave": 10, "needs_tier": 8, "tip": "The Wall comes back sooner."},
	"wall_regen": {"group": "defence", "name": "Wall regen", "step": 0.1, "max": 30, "format": "percent", "curve": "wall_regen", "first": [30000000000, 99960], "needs_wave": 70, "needs_tier": 10, "tip": "The Wall repairs itself, by this share of the tower's Health regen."},
	"wall_thorns": {"group": "defence", "name": "Wall thorns", "step": 0.01, "max": 20, "format": "percent", "curve": "wall_thorns", "first": [30000000000, 99960], "needs_wave": 70, "needs_tier": 10, "tip": "Enemies that hit the Wall take this share of Thorn damage."},
	"wall_guard": {"group": "defence", "name": "Unbreakable wall", "step": 1.0, "max": 10, "format": "seconds", "curve": "wall_guard", "first": [300000000000, 299940], "needs_wave": 10, "needs_tier": 12, "tip": "Nothing can damage the Wall for this long after it's rebuilt."},
	"wall_over": {"group": "defence", "name": "Thicker wall", "step": 0.2, "max": 60, "format": "percent", "curve": "wall_over", "first": [300000000000, 199980], "needs_wave": 60, "needs_tier": 14, "tip": "Wall regen can build the Wall up past its full health, by this much of it. It does nothing without Wall regen."},
	"defence": {"group": "defence", "name": "Defence %", "step": 0.002, "max": 50, "format": "percent", "how": "add", "curve": "defence", "first": [5000, 3540], "needs_wave": 30, "needs_tier": 5, "tip": "Added to Defence %. The most that everything together can reach is 98%."},
	"defence_flat": {"group": "defence", "name": "Defence absolute", "step": 0.03, "max": 100, "format": "times", "curve": "main", "first": [30, 15], "tip": "More is taken off every hit."},
	"cash_bonus": {"group": "utility", "name": "Cash bonus", "step": 0.02, "max": 99, "format": "times", "curve": "cash", "first": [40, 20], "tip": "Multiplies Cash bonus."},
	"wave_cash": {"group": "utility", "name": "Cash / wave", "step": 0.02, "max": 99, "format": "times", "curve": "cash", "first": [40, 20], "tip": "More cash for each wave you survive."},
	"coin_bonus": {"group": "utility", "name": "Coins / kill", "step": 0.02, "max": 99, "format": "times", "curve": "cash", "first": [40, 20], "tip": "Multiplies Coins / kill."},
	"wave_coins": {"group": "utility", "name": "Coins / wave", "step": 0.02, "max": 99, "format": "times", "curve": "cash", "first": [40, 20], "tip": "More coins for each wave you survive."},
	"interest": {"group": "utility", "name": "Interest", "step": 0.02, "max": 99, "format": "times", "curve": "interest", "first": [50, 25], "needs_wave": 80, "needs_tier": 2, "tip": "Multiplies Interest / wave."},
	"max_interest": {"group": "utility", "name": "Max interest", "step": 1.0, "max": 15, "format": "most_interest", "curve": "max_interest", "first": [250, 2460], "needs_wave": 80, "needs_tier": 2, "tip": "The most that one wave's Interest can pay."},
	"package_boss": {"group": "utility", "name": "Package after boss", "step": 1.0, "max": 1, "format": "unlock", "curve": "package_boss", "first": [1000000000, 699960], "needs_wave": 200, "needs_tier": 3, "tip": "A recovery package always comes after an Overlord's wave."},
	"recovery": {"group": "utility", "name": "Package repair", "step": 0.004, "max": 20, "format": "percent", "how": "add", "curve": "recovery", "first": [20000000000, 199980], "needs_wave": 150, "needs_tier": 6, "tip": "Added to Package repair."},
	"max_recovery": {"group": "utility", "name": "Max recovery", "step": 0.01, "max": 20, "format": "plus", "how": "add", "curve": "recovery", "first": [20000000000, 199980], "needs_wave": 150, "needs_tier": 6, "tip": "Added to Max recovery."},
	"package_chance": {"group": "utility", "name": "Package chance", "step": 0.002, "max": 20, "format": "percent", "how": "add", "curve": "recovery", "first": [20000000000, 199980], "needs_wave": 150, "needs_tier": 6, "tip": "Added to Package chance."},
	"skip_attack": {"group": "utility", "name": "Enemy attack level skip", "step": 0.001, "max": 20, "format": "percent", "how": "add", "curve": "skips", "first": [900000000, 59940], "needs_wave": 200, "needs_tier": 11, "tip": "Added to Enemy attack level skip."},
	"skip_health": {"group": "utility", "name": "Enemy health level skip", "step": 0.001, "max": 20, "format": "percent", "how": "add", "curve": "skips", "first": [900000000, 59940], "needs_wave": 200, "needs_tier": 11, "tip": "Added to Enemy health level skip."},
	"arc_shock": {"group": "weapons", "name": "Storm arc shock", "step": 1.0, "max": 1, "format": "unlock", "curve": "arc_shock", "first": [950000, 85980], "needs_wave": 60, "needs_tier": 7, "tip": "Storm arc strikes have a 2.5% chance to shock an enemy, which then takes 10% more damage from everything."},
	"arc_shock_chance": {"group": "weapons", "name": "Shock chance", "step": 0.005, "max": 30, "format": "percent", "from": 0.025, "needs_lab": "arc_shock", "curve": "arc_shock_chance", "first": [250000, 72000], "needs_wave": 60, "needs_tier": 7, "tip": "Storm arc shocks enemies more often."},
	"arc_shock_power": {"group": "weapons", "name": "Shock strength", "step": 0.04, "max": 14, "format": "times", "from": 0.1, "needs_lab": "arc_shock", "curve": "arc_shock_chance", "first": [250000, 72000], "needs_wave": 60, "needs_tier": 7, "tip": "What damage to a shocked enemy is multiplied by."},
	"arc_weaken": {"group": "weapons", "name": "Weakening arc", "step": 0.03, "max": 30, "format": "percent", "curve": "arc_weaken", "first": [100000000000, 719940], "needs_wave": 60, "needs_tier": 16, "tip": "An enemy hits 10% less hard for every 6% of its health that Storm arc has taken. This is the most it can be."},
	"arc_splitter": {"group": "weapons", "name": "Splitter arc", "step": 1.25, "max": 30, "format": "plain_times", "curve": "arc_weaken", "first": [100000000000, 720000], "needs_wave": 60, "needs_tier": 16, "tip": "Each time Storm arc hits the same Splitter again, it does this many times the first hit's damage on top."},
	"seeker_time": {"group": "weapons", "name": "Seeker flight time", "step": 1.0, "max": 20, "format": "seconds", "curve": "seeker_time", "first": [250000, 71940], "needs_wave": 30, "needs_tier": 7, "tip": "Seekers with nothing to chase last longer before they fizzle out."},
	"seeker_amplify": {"group": "weapons", "name": "Seeker amplifier", "step": 1.5, "max": 25, "format": "plus", "from": 1.0, "curve": "seeker_amplify", "first": [500000, 71940], "needs_wave": 30, "needs_tier": 7, "tip": "Each Seeker that hits an enemy adds this many times the damage to the next one that hits it."},
	"seeker_blast": {"group": "weapons", "name": "Seeker explosions", "step": 1.0, "max": 1, "format": "unlock", "curve": "seeker_blast", "first": [900000, 79980], "needs_wave": 30, "needs_tier": 7, "tip": "Seekers also hurt other enemies within 3 metres."},
	"seeker_radius": {"group": "weapons", "name": "Seeker blast size", "step": 0.5, "max": 20, "format": "metres", "from": 3.0, "needs_lab": "seeker_blast", "curve": "seeker_radius", "first": [800000, 139980], "needs_wave": 30, "needs_tier": 7, "tip": "Seeker explosions reach further."},
	"barrage": {"group": "weapons", "name": "Seeker barrage", "step": 1.0, "max": 1, "format": "unlock", "curve": "barrage", "first": [1500000, 575940], "needs_wave": 50, "needs_tier": 8, "tip": "A button that launches 20 Seekers at once, once a run. You need Seekers."},
	"barrage_size": {"group": "weapons", "name": "Barrage size", "step": 5.0, "max": 6, "format": "count", "from": 20.0, "needs_lab": "barrage", "curve": "barrage_size", "first": [750000, 72000], "needs_wave": 50, "needs_tier": 8, "tip": "More Seekers in a barrage."},
	"barrage_again": {"group": "weapons", "name": "Barrage recharge", "step": 1.0, "max": 7, "format": "recharge", "needs_lab": "barrage", "curve": "barrage_again", "first": [550000000000, 450000], "needs_wave": 60, "needs_tier": 14, "tip": "The barrage can be used again after this many waves."},
	"reaper_health": {"group": "weapons", "name": "Reaper health", "step": 0.25, "max": 30, "format": "percent", "from": 5.0, "curve": "reaper_health", "first": [250000, 71999], "needs_wave": 250, "needs_tier": 3, "tip": "Marked enemies can add more to your health in a run. This is the most it can add."},
	"reaper_coins": {"group": "weapons", "name": "Reaper coins", "step": 0.05, "max": 20, "format": "times", "from": 0.5, "curve": "reaper_coins", "first": [250000, 72000], "needs_wave": 250, "needs_tier": 3, "tip": "What the coins from marked enemies are multiplied by."},
	"reaper_cells": {"group": "weapons", "name": "Reaper cells", "step": 0.1, "max": 20, "format": "times", "curve": "reaper_cells", "first": [1000000000, 279999], "needs_wave": 250, "needs_tier": 3, "tip": "What the cells from marked elites are multiplied by."},
	"reaper_amplify": {"group": "weapons", "name": "Reaper amplifier", "step": 1.5, "max": 30, "format": "plus", "from": 5.0, "curve": "reaper_amplify", "first": [100000000000, 720000], "needs_wave": 250, "needs_tier": 3, "tip": "Each marking wave that hits an enemy adds this many times the damage Reaper wave does to it."},
	"field_time": {"group": "weapons", "name": "Time field duration", "step": 1.0, "max": 30, "format": "seconds", "curve": "field_time", "first": [250000, 71940], "needs_wave": 90, "needs_tier": 7, "tip": "Time field lasts longer. It can stay on all the time."},
	"field_guard": {"group": "weapons", "name": "Time field shelter", "step": 1.0, "max": 1, "format": "unlock", "curve": "field_time", "first": [750000, 59940], "needs_wave": 90, "needs_tier": 7, "tip": "The tower takes 10% less damage while Time field is on."},
	"field_guard_more": {"group": "weapons", "name": "Shelter strength", "step": 0.005, "max": 30, "format": "percent", "from": 0.1, "needs_lab": "field_guard", "curve": "field_time", "first": [250000, 71940], "needs_wave": 90, "needs_tier": 7, "tip": "How much less damage the tower takes while Time field is on."},
	"field_range": {"group": "weapons", "name": "Time field range", "step": 3.0, "max": 20, "format": "metres", "curve": "arc_shock_chance", "first": [250000, 72000], "needs_wave": 90, "needs_tier": 7, "tip": "Time field reaches past the tower's range."},
	"spark_blast": {"group": "weapons", "name": "Spark mine blast", "step": 1.0, "max": 20, "format": "metres", "curve": "arc_shock_chance", "first": [250000, 72000], "needs_wave": 40, "needs_tier": 7, "tip": "Spark mines hurt enemies further away when they blow up."},
	"spark_spin": {"group": "weapons", "name": "Spark mine spin", "step": 0.8, "max": 20, "format": "turn_speed", "curve": "arc_shock_chance", "first": [250000, 72000], "needs_wave": 40, "needs_tier": 7, "tip": "Spark mines circle the tower faster."},
	"spark_stun": {"group": "weapons", "name": "Spark mine stun", "step": 1.0, "max": 1, "format": "unlock", "curve": "arc_shock_chance", "first": [250000000, 1199940], "needs_wave": 40, "needs_tier": 7, "tip": "Spark mines stop the enemies they hit for 2.4 seconds, and fleets for half as long."},
	"spark_jump": {"group": "weapons", "name": "Charge jump", "step": 5.0, "max": 10, "format": "seconds", "curve": "spark_jump", "first": [1000000000000000, 1440000], "needs_plus": true, "tip": "A Spark mine counts as charged for this much longer, for each time the enemy has been hit by one before."},
	"rush_bonus": {"group": "weapons", "name": "Gold rush bonus", "step": 0.15, "max": 25, "format": "plus", "curve": "rush", "first": [1000000, 144000], "needs_wave": 200, "needs_tier": 4, "tip": "Added to what Gold rush multiplies cash and coins by."},
	"rush_time": {"group": "weapons", "name": "Gold rush duration", "step": 1.0, "max": 20, "format": "seconds", "curve": "rush", "first": [1000000, 144000], "needs_wave": 200, "needs_tier": 4, "tip": "Gold rush lasts longer."},
	"mire_size": {"group": "weapons", "name": "Mire size", "step": 0.4, "max": 30, "format": "metres", "curve": "field_time", "first": [250000, 71940], "needs_wave": 50, "needs_tier": 7, "tip": "The Mire reaches further."},
	"mire_stun": {"group": "weapons", "name": "Mire stun", "step": 1.0, "max": 1, "format": "unlock", "curve": "field_time", "first": [700000, 71940], "needs_wave": 50, "needs_tier": 7, "tip": "Enemies have a 5% chance to stop for 1 second when they enter the Mire."},
	"mire_stun_chance": {"group": "weapons", "name": "Mire stun chance", "step": 0.025, "max": 30, "format": "percent", "from": 0.05, "curve": "field_time", "first": [250000, 71940], "needs_lab": "mire_stun", "needs_wave": 50, "needs_tier": 7, "tip": "Enemies are more likely to stop when they enter the Mire."},
	"mire_stun_time": {"group": "weapons", "name": "Mire stun time", "step": 0.3, "max": 30, "format": "long_seconds", "from": 1.0, "curve": "field_time", "first": [250000, 71940], "needs_lab": "mire_stun", "needs_wave": 50, "needs_tier": 7, "tip": "How long enemies stop for when they enter the Mire."},
	"mire_rend": {"group": "weapons", "name": "Mire rend", "step": 0.03, "max": 30, "format": "percent", "curve": "mire_rend", "first": [100000000000, 720000], "needs_wave": 50, "needs_tier": 16, "tip": "This share of the Rend armour already on a Drifter also raises the Mire's damage to it."},
	"mire_kinds": {"group": "weapons", "name": "Mire rend: more enemies", "step": 1.0, "max": 11, "format": "mire_kinds", "curve": "mire_kinds", "first": [100000000000, 719940], "needs_wave": 50, "needs_tier": 16, "tip": "Mire rend works on one more kind of enemy."},
	"well_damage": {"group": "weapons", "name": "Gravity well damage", "step": 0.002, "max": 10, "format": "percent", "curve": "well_damage", "first": [20000000, 143940], "needs_wave": 150, "needs_tier": 5, "tip": "Every enemy in a well loses this much of its full health each second. Bulwarks can't block it."},
	"well_coins": {"group": "weapons", "name": "Gravity well coins", "step": 0.5, "max": 20, "format": "times", "curve": "well_coins", "first": [20000000, 143940], "needs_wave": 150, "needs_tier": 5, "tip": "What the coins from enemies beaten inside a well are multiplied by."},
	"well_second": {"group": "weapons", "name": "Second Gravity well", "step": 1.0, "max": 1, "format": "unlock", "curve": "well_damage", "first": [15000000000, 1499940], "needs_wave": 500, "needs_tier": 5, "tip": "Another well opens on the other side of the tower."},
	"well_hush": {"group": "weapons", "name": "Quiet Gravity well", "step": 1.0, "max": 1, "format": "unlock", "curve": "well_damage", "first": [550000000000, 2499960], "needs_wave": 20, "needs_tier": 14, "tip": "Spitters can't fire while they're in a well."},
	"light_seekers": {"group": "weapons", "name": "Searchlight Seekers", "step": -1.0, "max": 18, "format": "every", "from": 20.0, "curve": "light_seekers", "first": [200000000, 576000], "needs_wave": 400, "needs_tier": 3, "tip": "With Searchlights on, the tower launches a Seeker this often. You don't need to own Seekers."},
	"light_coins": {"group": "weapons", "name": "Searchlight coins", "step": 0.1, "max": 20, "format": "times", "curve": "well_coins", "first": [20000000, 143940], "needs_wave": 80, "needs_tier": 7, "tip": "What the coins from enemies beaten in a light are multiplied by."},
	"m_keen_edge": {"group": "mastery", "name": "Sharper edge", "from": 1.4, "step": 0.4, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "keen_edge", "tip": "Multiplies Damage again."},
	"m_quick_hands": {"group": "mastery", "name": "Faster still", "from": 1.03, "step": 0.03, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "quick_hands", "tip": "Multiplies Attack speed again."},
	"m_thick_walls": {"group": "mastery", "name": "Thicker walls", "from": 1.2, "step": 0.2, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "thick_walls", "tip": "Multiplies Health again."},
	"m_fresh_mortar": {"group": "mastery", "name": "Quick mortar", "from": 1.4, "step": 0.4, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "fresh_mortar", "tip": "Multiplies Health regen again."},
	"m_spyglass": {"group": "mastery", "name": "Long shots", "from": 1.2, "step": 0.2, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "spyglass", "tip": "Multiplies Damage / metre."},
	"m_deep_pockets": {"group": "mastery", "name": "Scavenger", "from": 0.004, "step": 0.004, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "deep_pockets", "tip": "Chance that a beaten elite leaves reroll shards, for modules."},
	"m_treasure_map": {"group": "mastery", "name": "Golden map", "from": 1.03, "step": 0.03, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "treasure_map", "tip": "Multiplies all your coins again."},
	"m_cold_ring": {"group": "mastery", "name": "Cold hands", "from": 0.05, "step": 0.05, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "cold_ring", "tip": "Enemies wait this much longer between hits."},
	"m_weak_spots": {"group": "mastery", "name": "Weaker spots", "from": 0.01, "step": 0.01, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "weak_spots", "tip": "Adds to Critical chance and Super critical chance, and makes Super critical factor this much bigger."},
	"m_enemy_balance": {"group": "mastery", "name": "Elite company", "from": 0.06, "step": 0.06, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "enemy_balance", "tip": "Chance that each elite brings another of its kind."},
	"m_extra_defence": {"group": "mastery", "name": "Tougher hide", "from": 0.007, "step": 0.007, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "extra_defence", "tip": "Adds to Defence % again."},
	"m_fortress": {"group": "mastery", "name": "Fast masons", "from": -10.0, "step": -10.0, "max": 9, "format": "sooner", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "fortress", "tip": "The Wall is rebuilt this much sooner."},
	"m_free_upgrades": {"group": "mastery", "name": "Hands off", "from": 1.0, "step": 1.0, "max": 9, "format": "count", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "free_upgrades", "tip": "How many upgrades you can keep out of the free ones. Choose them in the Workshop, with an upgrade's small i."},
	"m_extra_orb": {"group": "mastery", "name": "Gilded orbs", "from": 1.04, "step": 0.04, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "extra_orb", "tip": "What the coins from enemies an orb has touched are multiplied by."},
	"m_plasma_cannon": {"group": "mastery", "name": "Elite hunter", "from": 0.05, "step": 0.05, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "plasma_cannon", "tip": "Plasma cannon also fires once at each elite, for this share of its usual shot."},
	"m_critical_coin": {"group": "mastery", "name": "Double coin", "from": 0.1, "step": 0.1, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "critical_coin", "tip": "Chance that a Drifter with an extra coin drops twice as many coins."},
	"m_wave_skip": {"group": "mastery", "name": "Double skip", "from": 0.1, "step": 0.05, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "wave_skip", "tip": "Chance that a skipped wave skips one more."},
	"m_intro_sprint": {"group": "mastery", "name": "Long sprint", "from": 1.8, "step": 1.8, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "intro_sprint", "tip": "Intro sprint goes on for this many times as many waves, still only up to your best."},
	"m_mine_stun": {"group": "mastery", "name": "Seeing stars", "from": 0.025, "step": 0.025, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "mine_stun", "tip": "Chance that enemies a Land mine has stunned miss their hits."},
	"m_package_chance": {"group": "mastery", "name": "Gift wrap", "from": 0.004, "step": 0.004, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "package_chance", "tip": "Chance that a recovery package also brings a common module."},
	"m_death_ray": {"group": "mastery", "name": "Piercing ray", "from": 0.05, "step": 0.05, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "death_ray", "tip": "Bulwarks, and what they protect, lose this share of their full health when the ray touches them."},
	"m_energy_net": {"group": "mastery", "name": "Live net", "from": 2.0, "step": 2.0, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "energy_net", "tip": "What damage to an Overlord is multiplied by while it's in a net, and for 10 seconds after."},
	"m_super_tower": {"group": "mastery", "name": "Super weapons", "from": -3.0, "step": -3.0, "max": 9, "format": "sooner", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "super_tower", "tip": "Super tower rests for less time, and gives 35% of its bonus to ultimate weapons."},
	"m_second_wind": {"group": "mastery", "name": "New lungs", "from": 1.9, "step": 0.9, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "second_wind", "tip": "Multiplies Health regen for 400 waves after Second wind."},
	"m_demon_mode": {"group": "mastery", "name": "Old grudge", "from": 1.5, "step": 0.5, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "demon_mode", "tip": "Multiplies Damage for 300 waves after you use Demon mode."},
	"m_energy_shield": {"group": "mastery", "name": "Push back", "from": 0.05, "step": 0.05, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "energy_shield", "tip": "Each hit the shield blocks pushes every enemy back by this share of your range, clears shots out of the air and makes Lancers charge up again."},
	"m_cells": {"group": "mastery", "name": "Rich elites", "from": 1.05, "step": 0.03, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "cells", "tip": "Multiplies the cells from every elite, after what the card adds."},
	"m_wave_accelerator": {"group": "mastery", "name": "Crowded waves", "from": 1.1, "step": 0.1, "max": 9, "format": "plain_times", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "wave_accelerator", "tip": "The mix of enemies in a wave is the one from this many times as far on."},
	"m_berserker": {"group": "mastery", "name": "Last fury", "from": 30.0, "step": 30.0, "max": 9, "format": "long_seconds", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "berserker", "tip": "After Defy death saves the tower, Berserker can reach 500 times the Damage for this long."},
	"m_ultimate_crit": {"group": "mastery", "name": "Keener weapons", "from": 0, "step": 0, "max": 9, "format": "percent", "values": [0.003, 0.007, 0.01, 0.013, 0.017, 0.02, 0.023, 0.027, 0.03, 0.033], "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "ultimate_crit", "tip": "Adds to the chance that ultimate weapon hits are critical."},
	"m_nuke": {"group": "mastery", "name": "Fallout", "from": 0.05, "step": 0.05, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "nuke", "tip": "Enemies hit this much less often for 300 waves after you use Nuke."},
	"m_area_of_effect": {"group": "mastery", "name": "Bigger bangs", "from": 0.025, "step": 0.025, "max": 9, "format": "percent", "curve": "mastery", "first": [1100000000000000, 1800000], "needs_mastery": "area_of_effect", "tip": "Land mines, Seeker explosions, Mire and the Ember bot reach this much further."},
	"ember_cooldown": {"group": "bots", "name": "Ember cooldown", "step": -1.0, "max": 25, "format": "sooner", "curve": "bot_cooldown", "first": [30000000, 139980], "needs_wave": 60, "needs_tier": 5, "tip": "The Ember bot starts again sooner."},
	"static_cooldown": {"group": "bots", "name": "Static cooldown", "step": -1.0, "max": 25, "format": "sooner", "curve": "bot_cooldown", "first": [30000000, 139980], "needs_wave": 70, "needs_tier": 5, "tip": "The Static bot starts again sooner."},
	"midas_cooldown": {"group": "bots", "name": "Midas cooldown", "step": -1.0, "max": 25, "format": "sooner", "curve": "bot_cooldown", "first": [30000000, 139980], "needs_wave": 80, "needs_tier": 5, "tip": "The Midas bot starts again sooner."},
	"lens_cooldown": {"group": "bots", "name": "Lens cooldown", "step": -1.0, "max": 25, "format": "sooner", "curve": "bot_cooldown", "first": [30000000, 139980], "needs_wave": 90, "needs_tier": 5, "tip": "The Lens bot starts again sooner."},
	"helper_cooldown": {"group": "bots", "name": "Helper cooldown", "step": -1.0, "max": 25, "format": "sooner", "curve": "bot_cooldown", "first": [30000000, 139980], "needs_wave": 90, "needs_tier": 5, "tip": "The Helper bot starts again sooner."},
	"ember_stacks": {"group": "bots", "name": "Burn stacks", "step": 1.0, "max": 5, "format": "count", "curve": "ember_stacks", "first": [43000000000000, 3942000], "needs_wave": 50, "needs_tier": 10, "tip": "Each time the Ember bot catches an enemy that's still burning, it adds this many burns, up to 10. Each burn hurts once a second."},
	"static_linger": {"group": "bots", "name": "Static linger time", "step": 0.5, "max": 20, "format": "long_seconds", "from": 3.0, "curve": "bot_time", "first": [100000000000, 720000], "needs_wave": 50, "needs_tier": 10, "tip": "How long enemies stay slow after the Static bot's stun."},
	"midas_time": {"group": "bots", "name": "Midas duration", "step": 0.5, "max": 20, "format": "seconds", "curve": "bot_time", "first": [100000000000, 720000], "needs_wave": 50, "needs_tier": 10, "tip": "The Midas bot works for longer each time."},
	"lens_time": {"group": "bots", "name": "Lens duration", "step": 0.5, "max": 20, "format": "seconds", "curve": "bot_time", "first": [100000000000, 720000], "needs_wave": 50, "needs_tier": 10, "tip": "The Lens bot works for longer each time."},
	"helper_time": {"group": "bots", "name": "Helper duration", "step": 0.5, "max": 20, "format": "seconds", "curve": "bot_time", "first": [100000000000, 720000], "needs_wave": 50, "needs_tier": 10, "tip": "The Helper bot works for longer each time."},
	"unlock_perks": {"group": "perks", "name": "Unlock perks", "step": 1.0, "max": 1, "format": "unlock", "curve": "unlock_perks", "first": [1500000, 299940], "needs_wave": 150, "needs_tier": 2, "tip": "Lets you pick a perk every 200 waves or so in a run."},
	"waves_required": {"group": "perks", "name": "Waves required", "step": 1.0, "max": 100, "format": "waves", "curve": "waves_required", "first": [100000, 5940], "needs_lab": "unlock_perks", "tip": "Perks come sooner. Each level takes a wave off the wait for every perk."},
	"perk_bonus": {"group": "perks", "name": "Standard perk bonus", "step": 0.01, "max": 25, "format": "percent", "curve": "perk_bonus", "first": [100000, 5940], "needs_lab": "unlock_perks", "tip": "Makes standard perks stronger."},
	"first_perk": {"group": "perks", "name": "First perk choice", "step": 1.0, "max": 3, "format": "count", "curve": "first_perk", "first": [1000000000, 399960], "needs_lab": "unlock_perks", "needs_wave": 250, "needs_tier": 2, "tip": "You choose the perk that heads your first offer. More levels do the same for the second and third."},
	"improve_trades": {"group": "perks", "name": "Improve trade-off perks", "step": 0.01, "max": 10, "format": "percent", "curve": "improve_trades", "first": [600000000, 89940], "needs_lab": "unlock_perks", "needs_wave": 400, "needs_tier": 2, "tip": "Makes the good half of trade-off perks better."},
	"auto_perk": {"group": "perks", "name": "Auto pick perks", "step": 1.0, "max": 1, "format": "unlock", "curve": "auto_perk", "first": [100000000, 429960], "needs_lab": "unlock_perks", "needs_wave": 50, "needs_tier": 4, "tip": "Perks can be picked for you."},
	"perk_options": {"group": "perks", "name": "Perk option quantity", "step": 1.0, "max": 2, "format": "count", "curve": "perk_options", "first": [200000000, 429960], "needs_lab": "unlock_perks", "needs_wave": 80, "needs_tier": 4, "tip": "One more perk to choose from each time."},
	"ban_perks": {"group": "perks", "name": "Ban perks", "step": 1.0, "max": 9, "format": "count", "curve": "ban_perks", "first": [10000000, 199980], "needs_lab": "unlock_perks", "needs_wave": 40, "needs_tier": 5, "tip": "Pick perks that will never be offered."},
	"perk_ranking": {"group": "perks", "name": "Auto pick ranking", "step": 1.0, "max": 32, "format": "count", "curve": "perk_ranking", "first": [100000, 171960], "needs_lab": "auto_perk", "needs_wave": 10, "needs_tier": 6, "tip": "Put more perks in order for Auto pick to choose by."},
	"drop_common": {"group": "modules", "name": "Common module drops", "step": 0.001, "max": 10, "format": "percent", "curve": "drop_common", "first": [6570000, 71400], "needs_wave": 70, "needs_tier": 4, "tip": "Overlords drop common modules more often."},
	"reroll_shards": {"group": "modules", "name": "Reroll shards", "step": 1.0, "max": 100, "format": "count", "curve": "reroll_shards", "first": [58700, 2000], "needs_wave": 70, "needs_tier": 4, "tip": "More reroll shards each time an Overlord drops them."},
	"enhance": {"group": "main", "name": "Enhancements", "step": 1.0, "max": 1, "format": "unlock", "curve": "unmerge", "first": [10000000000, 864000], "needs_wave": 10, "needs_tier": 9, "tip": "Opens Enhancements in the Workshop: a second set of upgrades that multiply the first."},
	"mission_swap": {"group": "main", "name": "Swap missions", "step": 1.0, "max": 1, "format": "unlock", "curve": "unmerge", "first": [20000000, 143940], "needs_wave": 30, "needs_tier": 4, "tip": "Swap a daily mission for another one, for 5 gems."},
	"mission_shards": {"group": "modules", "name": "Daily mission shards", "step": 1.0, "max": 50, "format": "count", "curve": "mission_shards", "first": [1200000, 120095], "needs_wave": 70, "needs_tier": 4, "tip": "More module shards from every daily mission."},
	"unmerge": {"group": "modules", "name": "Unmerge modules", "step": 1.0, "max": 1, "format": "unlock", "curve": "unmerge", "first": [10000000, 172800], "needs_wave": 20, "needs_tier": 8, "tip": "Undo a merge for 20 gems."},
	"module_shards": {"group": "modules", "name": "Module shard cost", "step": 0.01, "max": 30, "format": "percent", "curve": "module_shards", "first": [6750000, 27200], "needs_wave": 40, "needs_tier": 10, "tip": "Slot levels take fewer shards."},
	"module_coins": {"group": "modules", "name": "Module coin cost", "step": 0.01, "max": 30, "format": "percent", "curve": "module_coins", "first": [6760000, 27200], "needs_wave": 40, "needs_tier": 10, "tip": "Slot levels take fewer coins."},
	"drop_rare": {"group": "modules", "name": "Rare module drops", "step": 0.001, "max": 10, "format": "percent", "curve": "drop_rare", "first": [1120000000, 132000], "needs_wave": 40, "needs_tier": 10, "tip": "Overlords drop rare modules more often."},
	"ban_cannon": {"group": "modules", "name": "Cannon effect bans", "step": 1.0, "max": 4, "format": "count", "curve": "ban_cannon", "first": [1000000000000, 4160000], "needs_wave": 40, "needs_tier": 10, "tip": "Pick sub-effects that Cannon modules never get from a reroll."},
	"ban_armour": {"group": "modules", "name": "Armour effect bans", "step": 1.0, "max": 4, "format": "count", "curve": "ban_armour", "first": [1000000000000, 4160000], "needs_wave": 40, "needs_tier": 10, "tip": "Pick sub-effects that Armour modules never get from a reroll."},
	"ban_generator": {"group": "modules", "name": "Generator effect bans", "step": 1.0, "max": 3, "format": "count", "curve": "ban_generator", "first": [10000000000000, 6240000], "needs_wave": 40, "needs_tier": 10, "tip": "Pick sub-effects that Generator modules never get from a reroll."},
	"ban_core": {"group": "modules", "name": "Core effect bans", "step": 1.0, "max": 7, "format": "count", "curve": "ban_core", "first": [1000000000000, 2410000], "needs_wave": 40, "needs_tier": 10, "tip": "Pick sub-effects that Core modules never get from a reroll."},
	"shatter": {"group": "modules", "name": "Shatter shards", "step": 0.2, "max": 5, "format": "percent", "curve": "shatter", "first": [10000000000000, 12319776], "needs_wave": 40, "needs_tier": 16, "tip": "More shards from shattering modules."},
	"assist_main_cannon": {"group": "modules", "name": "Cannon assist bonus", "step": 0.01, "max": 30, "format": "percent", "curve": "assist", "first": [250000000000000000, 932400], "needs_wave": 50, "needs_tier": 19, "tip": "The assist slot gives more of its main effect."},
	"assist_sub_cannon": {"group": "modules", "name": "Cannon assist sub-effects", "step": 0.01, "max": 30, "format": "percent", "curve": "assist", "first": [250000000000000000, 932400], "needs_wave": 50, "needs_tier": 19, "tip": "The assist slot gives more of its sub-effects."},
	"primary_cannon": {"group": "modules", "name": "Cannon main bonus", "step": 0.01, "max": 30, "format": "percent", "curve": "primary", "first": [1000000000000000000, 672000], "needs_wave": 500, "needs_tier": 23, "tip": "More from the main effect of the module in the main slot."},
	"assist_main_armour": {"group": "modules", "name": "Armour assist bonus", "step": 0.01, "max": 30, "format": "percent", "curve": "assist", "first": [250000000000000000, 932400], "needs_wave": 50, "needs_tier": 19, "tip": "The assist slot gives more of its main effect."},
	"assist_sub_armour": {"group": "modules", "name": "Armour assist sub-effects", "step": 0.01, "max": 30, "format": "percent", "curve": "assist", "first": [250000000000000000, 932400], "needs_wave": 50, "needs_tier": 19, "tip": "The assist slot gives more of its sub-effects."},
	"primary_armour": {"group": "modules", "name": "Armour main bonus", "step": 0.01, "max": 30, "format": "percent", "curve": "primary", "first": [1000000000000000000, 672000], "needs_wave": 500, "needs_tier": 23, "tip": "More from the main effect of the module in the main slot."},
	"assist_main_generator": {"group": "modules", "name": "Generator assist bonus", "step": 0.01, "max": 30, "format": "percent", "curve": "assist", "first": [250000000000000000, 932400], "needs_wave": 50, "needs_tier": 19, "tip": "The assist slot gives more of its main effect."},
	"assist_sub_generator": {"group": "modules", "name": "Generator assist sub-effects", "step": 0.01, "max": 30, "format": "percent", "curve": "assist", "first": [250000000000000000, 932400], "needs_wave": 50, "needs_tier": 19, "tip": "The assist slot gives more of its sub-effects."},
	"primary_generator": {"group": "modules", "name": "Generator main bonus", "step": 0.01, "max": 30, "format": "percent", "curve": "primary", "first": [1000000000000000000, 672000], "needs_wave": 500, "needs_tier": 23, "tip": "More from the main effect of the module in the main slot."},
	"assist_main_core": {"group": "modules", "name": "Core assist bonus", "step": 0.01, "max": 30, "format": "percent", "curve": "assist", "first": [250000000000000000, 932400], "needs_wave": 50, "needs_tier": 19, "tip": "The assist slot gives more of its main effect."},
	"assist_sub_core": {"group": "modules", "name": "Core assist sub-effects", "step": 0.01, "max": 30, "format": "percent", "curve": "assist", "first": [250000000000000000, 932400], "needs_wave": 50, "needs_tier": 19, "tip": "The assist slot gives more of its sub-effects."},
	"primary_core": {"group": "modules", "name": "Core main bonus", "step": 0.01, "max": 30, "format": "percent", "curve": "primary", "first": [1000000000000000000, 672000], "needs_wave": 500, "needs_tier": 23, "tip": "More from the main effect of the module in the main slot."},
}
# Coins and minutes for each level from level 2, by "curve", exactly as in
# Ciaran's tables: "main" is Damage, "lab" is Lab speed.
const TOWER_LAB_TABLES := {
	"main": {
		"coins": [
		71, 178, 398, 772, 1340, 2120, 3170, 4510, 6170, 8170, 10560, 13350, 16580, 20270,
		24440, 29130, 34360, 40160, 46540, 53530, 61160, 69460, 78430, 88120, 98530, 109700, 121650, 134390,
		147950, 162350, 177620, 193780, 210830, 228820, 247760, 267660, 288560, 310470, 333400, 357390, 382450, 408600,
		435870, 464260, 493810, 524530, 556430, 589550, 623890, 659490, 696340, 734490, 773940, 814710, 856830, 900300,
		945160, 991410, 1040000, 1090000, 1140000, 1190000, 1240000, 1300000, 1360000, 1410000, 1470000, 1530000, 1600000, 1660000,
		1730000, 1800000, 1870000, 1940000, 2010000, 2080000, 2160000, 2240000, 2320000, 2400000, 2480000, 2570000, 2650000, 2740000,
		2830000, 2930000, 3020000, 3120000, 3220000, 3320000, 3420000, 3520000, 3630000, 3740000, 3850000, 3960000, 4070000, 4190000,
		4310000],
		"minutes": [
		6, 16, 31, 52, 80, 116, 159, 211, 272, 343, 423, 514, 615, 727,
		850, 985, 1132, 1291, 1462, 1646, 1844, 2054, 2278, 2516, 2767, 3033, 3313, 3608,
		3918, 4243, 4583, 4938, 5310, 5697, 6100, 6520, 6955, 7408, 7877, 8364, 8867, 9388,
		9926, 10482, 11055, 11647, 12257, 12885, 13531, 14197, 14880, 15583, 16305, 17046, 17806, 18586,
		19385, 20204, 21043, 21903, 22782, 23681, 24601, 25542, 26503, 27485, 28488, 29512, 30557, 31624,
		32712, 33821, 34952, 36106, 37280, 38478, 39697, 40938, 42202, 43488, 44797, 46129, 47484, 48861,
		50262, 51686, 53133, 54603, 56097, 57615, 59156, 60721, 62310, 63923, 65560, 67222, 68907, 70617,
		72352]},
	"damage_metre": {
		"coins": [
			81, 188, 408, 782, 1340, 2130, 3180, 4510, 6170, 8180, 10560, 13360, 16580, 20270,
			24450, 29140, 34370, 40160, 46540, 53540, 61170, 69460, 78440, 88120, 98540, 109700, 121650, 134390,
			147950, 162350, 177620, 193780, 210830, 228820, 247760, 267660, 288560, 310470, 333400, 357390, 382450, 408600,
			435870, 464260, 493810, 524530, 556430, 589550, 623890, 659490, 696340, 734490, 773940, 814710, 856830, 900300,
			945160, 991410, 1040000, 1090000, 1140000, 1190000, 1240000, 1300000, 1360000, 1410000, 1470000, 1530000, 1600000, 1660000,
			1730000, 1800000, 1870000, 1940000, 2010000, 2080000, 2160000, 2240000, 2320000, 2400000, 2480000, 2570000, 2650000, 2740000,
			2830000, 2930000, 3020000, 3120000, 3220000, 3320000, 3420000, 3520000, 3630000, 3740000, 3850000, 3960000, 4070000, 4190000],
		"minutes": [
			6, 16, 31, 52, 80, 116, 159, 211, 272, 343, 423, 514, 615, 727,
			850, 985, 1132, 1291, 1462, 1647, 1844, 2054, 2278, 2516, 2767, 3033, 3313, 3608,
			3918, 4243, 4583, 4939, 5310, 5697, 6100, 6520, 6955, 7408, 7877, 8364, 8867, 9388,
			9926, 10482, 11056, 11647, 12257, 12885, 13532, 14197, 14880, 15583, 16305, 17046, 17806, 18586,
			19385, 20205, 21044, 21903, 22782, 23681, 24601, 25542, 26503, 27485, 28488, 29512, 30557, 31624,
			32712, 33821, 34953, 36106, 37281, 38478, 39697, 40938, 42202, 43488, 44797, 46129, 47484, 48861,
			50262, 51686, 53133, 54603, 56097, 57615, 59156, 60721, 62310, 63923, 65560, 67222, 68907, 70618]},
	"super_chance": {
		"coins": [
			401000, 625990, 974770, 1680000, 3130000, 5940000, 10970000, 19360000, 32540000, 52320000, 80840000, 120670000, 174800000, 246670000,
			340200000, 459820000, 610490000, 797730000, 1030000000, 1310000000, 1640000000, 2040000000, 2520000000, 3070000000, 3720000000, 4480000000, 5340000000, 6340000000,
			7480000000, 8770000000, 10230000000, 11870000000, 13720000000, 15780000000, 18080000000, 20640000000, 23480000000, 26610000000, 30070000000, 33870000000, 38030000000, 42600000000,
			47580000000, 53000000000, 58910000000, 65320000000, 72260000000, 79780000000, 87900000000],
		"minutes": [
			2501, 3354, 4284, 5394, 6839, 8830, 11633, 15576, 21045, 28490, 38426, 51432, 68155, 89310,
			115681, 148122, 187557, 234985, 291475, 358171, 436292, 527132, 632061, 752525, 890050, 1046236, 1222766, 1421401,
			1643980, 1892426, 2168741, 2475009, 2813396, 3186152, 3595609, 4044184, 4534378, 5068774, 5650046, 6280949, 6964324, 7703102,
			8500298, 9359016, 10282446, 11273868, 12336652, 13474252, 14690218]},
	"defence": {
		"coins": [
			7500, 24000, 90500, 267000, 637500, 1310000, 2420000, 4110000, 6580000, 10020000, 14660000, 20760000, 28590000, 38440000,
			50650000, 65570000, 83550000, 105010000, 130350000, 160040000, 194520000, 234290000, 279880000, 331820000, 390670000, 457020000, 531490000, 614700000,
			707330000, 810050000, 923570000, 1050000000, 1190000000, 1340000000, 1500000000, 1680000000, 1870000000, 2090000000, 2310000000, 2560000000, 2830000000, 3110000000,
			3420000000, 3750000000, 4100000000, 4480000000, 4880000000, 5310000000, 5760000000],
		"minutes": [
			111, 171, 253, 373, 546, 791, 1127, 1574, 2154, 2887, 3798, 4908, 6242, 7825,
			9682, 11838, 14319, 17153, 20366, 23986, 28042, 32560, 37572, 43105, 49189, 55855, 63133, 71053,
			79647, 88947, 98983, 109788, 121395, 133836, 147145, 161354, 176497, 192608, 209721, 227870, 247091, 267418,
			288886, 311531, 335389, 360495, 386886, 414598, 443667]},
	"orb_speed": {
		"coins": [22500, 105740, 474530, 1500000, 3700000, 7780000, 14620000, 25250000, 40900000, 62990000, 93080000, 132970000, 184610000, 250140000, 331900000, 432430000, 554440000, 700850000, 874760000],
		"minutes": [181, 292, 428, 610, 857, 1196, 1651, 2252, 3028, 4010, 5232, 6727, 8530, 10679, 13212, 16166, 19582, 23500, 27964]},
	"orb_boss": {
		"coins": [1210000000, 1670000000, 2330000000, 3370000000, 5060000000, 7730000000, 11730000000, 17510000000, 25540000000],
		"minutes": [2167, 2680, 3227, 3838, 4549, 5405, 6452, 7746, 9345]},
	"extra_orbs": {
		"coins": [900000000],
		"minutes": [8333]},
	"shock_size": {
		"coins": [119000, 314980, 1250000, 4020000, 10270000, 22340000, 43210000, 76610000, 127020000, 199720000, 300800000, 437210000, 616750000, 848140000, 1140000000, 1510000000, 1950000000, 2500000000, 3150000000],
		"minutes": [401, 647, 931, 1283, 1748, 2374, 3217, 4341, 5814, 7711, 10112, 13104, 16778, 21228, 26558, 32872, 40281, 48900, 58849]},
	"mines": {
		"coins": [40000, 231980, 1170000, 3930000, 10180000, 22240000, 43100000, 76500000, 126910000, 199600000, 300680000, 437080000, 616620000, 848010000, 1140000000, 1510000000, 1950000000, 2500000000, 3150000000, 3930000000, 4850000000, 5920000000, 7170000000, 8610000000, 10260000000, 12140000000, 14280000000, 16700000000, 19420000000, 22470000000, 25870000000, 29660000000, 33850000000, 38490000000],
		"minutes": [301, 513, 754, 1049, 1426, 1917, 2558, 3389, 4451, 5789, 7450, 9483, 11941, 14878, 18349, 22414, 27132, 32566, 38780, 45839, 53812, 62767, 72776, 83910, 96245, 109857, 124821, 141218, 159128, 178632, 199814, 222757, 247549, 274276]},
	"wall_health": {
		"coins": [
			1200000000, 1400000000, 1600000000, 1810000000, 2020000000, 2240000000, 2460000000, 2700000000, 2940000000, 3200000000, 3470000000, 3760000000,
			4070000000, 4410000000, 4760000000, 5140000000, 5550000000, 5990000000, 6460000000, 6970000000, 7510000000, 8090000000, 8720000000, 9390000000,
			10100000000, 10870000000, 11690000000, 12570000000, 13500000000, 14490000000, 15550000000, 16670000000, 17860000000, 19120000000, 20460000000, 21870000000,
			23360000000, 24940000000, 26600000000, 28360000000, 30200000000, 32140000000, 34170000000, 36310000000, 38550000000, 40900000000, 43360000000, 45930000000,
			48610000000],
		"minutes": [
			337, 346, 359, 379, 405, 439, 481, 531, 590, 659, 738, 827,
			926, 1037, 1158, 1292, 1437, 1594, 1764, 1946, 2142, 2350, 2573, 2809,
			3059, 3323, 3601, 3895, 4203, 4526, 4864, 5218, 5588, 5973, 6375, 6793,
			7227, 7678, 8145, 8630, 9132, 9651, 10187, 10742, 11314, 11904, 12512, 13138,
			13783]},
	"wall_rebuild": {
		"coins": [
			1910000000, 2230000000, 2610000000, 3040000000, 3550000000, 4150000000, 4860000000, 5690000000, 6650000000, 7750000000, 9020000000, 10460000000,
			12080000000, 13890000000, 15920000000, 18160000000, 20640000000, 23360000000, 26330000000],
		"minutes": [
			1501, 2180, 2894, 3671, 4549, 5571, 6786, 8246, 10011, 12144, 14712, 17786,
			21443, 25762, 30826, 36721, 43540, 51374, 60323]},
	"wall_regen": {
		"coins": [
			35100000000, 40350000000, 45720000000, 51210000000, 56810000000, 62520000000, 68320000000, 74220000000, 80220000000, 86310000000, 92490000000, 98760000000,
			105120000000, 111560000000, 118090000000, 124700000000, 131400000000, 138180000000, 145030000000, 151970000000, 158990000000, 166080000000, 173260000000, 180510000000,
			187830000000, 195230000000, 202710000000, 210260000000, 217890000000],
		"minutes": [
			2001, 2356, 2798, 3452, 4515, 6254, 9021, 13250, 19464, 28278, 32519, 37397,
			43007, 49458, 56877, 65408, 75220, 86503, 99478, 114400, 131560, 151294, 173988, 200087,
			230100, 264615, 304307, 349953.8167, 402446]},
	"wall_thorns": {
		"coins": [
			38100000000, 46350000000, 54720000000, 63210000000, 71810000000, 80520000000, 89320000000, 98220000000, 107220000000, 116310000000, 125490000000, 134760000000,
			144120000000, 153560000000, 163090000000, 172700000000, 182400000000, 192180000000, 202030000000],
		"minutes": [
			2167, 2689, 3298, 4119, 5348, 7254, 10188, 14583, 20964, 29944, 42236, 58649,
			80095, 107589, 142254, 185322, 238136, 302153, 378946]},
	"wall_guard": {
		"coins": [
			351000000000, 403030000000, 455800000000, 509190000000, 563130000000, 617580000000, 672500000000, 727860000000, 783630000000],
		"minutes": [
			5834, 6689, 7631, 8786, 10348, 12588, 15855, 20583, 27297]},
	"wall_over": {
		"coins": [
			300070000000, 300440000000, 301410000000, 303280000000, 306350000000, 310920000000, 317290000000, 325760000000, 336620000000, 350200000000, 366770000000, 386640000000,
			410110000000, 437480000000, 469050000000, 505120000000, 545990000000, 591960000000, 643330000000, 700400000000, 763470000000, 832840000000, 908810000000, 991680000000,
			1080000000000, 1180000000000, 1280000000000, 1400000000000, 1520000000000, 1650000000000, 1790000000000, 1940000000000, 2100000000000, 2270000000000, 2440000000000, 2630000000000,
			2830000000000, 3040000000000, 3270000000000, 3500000000000, 3750000000000, 4010000000000, 4280000000000, 4560000000000, 4860000000000, 5170000000000, 5490000000000, 5830000000000,
			6180000000000, 6550000000000, 6930000000000, 7330000000000, 7740000000000, 8170000000000, 8620000000000, 9080000000000, 9560000000000, 10060000000000, 10570000000000],
		"minutes": [
			3484, 3640, 3805, 3982, 4173, 4380, 4606, 4853, 5123, 5418, 5739, 6089,
			6470, 6883, 7330, 7813, 8333, 8892, 9491, 10132.8333, 10817, 11547.9167, 12324, 13149,
			14023, 14949, 15926, 16958, 18044, 19187, 20389, 21649, 22970, 24353, 25799, 27309,
			28886, 30529, 32241, 34022, 35874, 37798, 39796, 41868, 44016, 46240, 48543, 50925,
			53388, 55932, 58559, 61270, 64066, 66948, 69917, 72976, 76123, 79362, 82692]},
	"cash": {
		"coins": [
			81, 188, 408, 782, 1350, 2130, 3180, 4520, 6180, 8180, 10570, 13360, 16590, 20280,
			24450, 29140, 34370, 40170, 46550, 53540, 61170, 69470, 78440, 88130, 98540, 109710, 121660, 134400,
			147960, 162360, 177630, 193790, 210840, 228830, 247770, 267670, 288570, 310480, 333410, 357400, 382460, 408610,
			435880, 464270, 493820, 524540, 556440, 589560, 623890, 659500, 696350, 734500, 773950, 814720, 856840, 900310,
			945160, 991420, 1040000, 1090000, 1140000, 1190000, 1240000, 1300000, 1360000, 1410000, 1470000, 1530000, 1600000, 1660000,
			1730000, 1800000, 1870000, 1940000, 2010000, 2080000, 2160000, 2240000, 2320000, 2400000, 2480000, 2570000, 2650000, 2740000,
			2830000, 2930000, 3020000, 3120000, 3220000, 3320000, 3420000, 3520000, 3630000, 3740000, 3850000, 3960000, 4070000, 4190000],
		"minutes": [
			6, 16, 31, 52, 80, 116, 159, 211, 272, 343, 423, 514, 615, 727,
			850, 985, 1132, 1291, 1462, 1647, 1844, 2054, 2278, 2516, 2767, 3033, 3313, 3608,
			3918, 4243, 4583, 4939, 5310, 5697, 6100, 6520, 6955, 7408, 7877, 8364, 8867, 9388,
			9926, 10482, 11056, 11647, 12257, 12885, 13532, 14197, 14880, 15583, 16305, 17046, 17806, 18586,
			19385, 20205, 21044, 21903, 22782, 23681, 24601, 25542, 26503, 27485, 28488, 29512, 30557, 31624,
			32712, 33821, 34953, 36106, 37281, 38478, 39697, 40938, 42202, 43488, 44797, 46129, 47484, 48861,
			50262, 51686, 53133, 54603, 56097, 57615, 59156, 60721, 62310, 63923, 65560, 67222, 68907, 70618]},
	"interest": {
		"coins": [
			93, 221, 532, 1130, 2110, 3590, 5680, 8480, 12130, 16720, 22370, 29210, 37350, 46920,
			58020, 70790, 85350, 101820, 120320, 140980, 163920, 189270, 217160, 247710, 281060, 317320, 356630, 399120,
			444910, 494150, 546940, 603440, 663770, 728060, 796440, 869050, 946020, 1030000, 1110000, 1200000, 1300000, 1400000,
			1510000, 1620000, 1730000, 1860000, 1990000, 2120000, 2260000, 2400000, 2560000, 2720000, 2880000, 3050000, 3230000, 3420000,
			3610000, 3810000, 4020000, 4230000, 4450000, 4680000, 4920000, 5170000, 5420000, 5680000, 5960000, 6240000, 6520000, 6820000,
			7130000, 7440000, 7770000, 8100000, 8450000, 8800000, 9170000, 9540000, 9920000, 10320000, 10720000, 11140000, 11570000, 12000000,
			12450000, 12910000, 13380000, 13870000, 14360000, 14870000, 15380000, 15910000, 16460000, 17010000, 17580000, 18160000, 18750000, 19360000],
		"minutes": [
			9, 24, 45, 76, 118, 173, 242, 327, 428, 548, 687, 846, 1027, 1231,
			1458, 1710, 1987, 2291, 2623, 2983, 3372, 3791, 4241, 4724, 5239, 5787, 6369, 6987,
			7641, 8331, 9058, 9824, 10628, 11472, 12356, 13282, 14249, 15258, 16310, 17406, 18546, 19732,
			20963, 22240, 23565, 24937, 26357, 27827, 29345, 30914, 32534, 34205, 35928, 37704, 39532, 41415,
			43352, 45343, 47390, 49494, 51653, 53870, 56145, 58478, 60870, 63321, 65832, 68404, 71037, 73731,
			76487, 79306, 82189, 85135, 88145, 91219, 94359, 97565, 100837, 104176, 107582, 111056, 114598, 118209,
			121890, 125640, 129460, 133351, 137313, 141347, 145453, 149632, 153884, 158210, 162610, 167084, 171634, 176259]},
	"max_interest": {
		"coins": [
			910, 2130, 4860, 10330, 20020, 35600, 58900, 91940, 136870, 195990, 271720, 366610, 483330, 624680],
		"minutes": [
			69, 128, 273, 582, 1151, 2090, 3523, 5590, 8439, 12234, 17148, 23365, 31079, 40495]},
	"recovery": {
		"coins": [25010000000, 30070000000, 35330000000, 40970000000, 47260000000, 54530000000, 63130000000, 73510000000, 86140000000, 101550000000, 120320000000, 143080000000, 170500000000, 203310000000, 242270000000, 288200000000, 341960000000, 404450000000, 476600000000],
		"minutes": [3834, 4347, 4894, 5504, 6216, 7071, 8119, 9413, 11011, 12977, 15379, 18286, 21777, 25929, 30826, 36555, 43206, 50874, 59656]},
	"skips": {
		"coins": [1010000000, 1160000000, 1430000000, 1940000000, 2800000000, 4150000000, 6140000000, 8940000000, 12730000000, 17710000000, 24070000000, 32030000000, 41810000000, 53640000000, 67760000000, 84420000000, 103880000000, 126420000000, 152290000000],
		"minutes": [1501, 2010, 2539, 3098, 3701, 4360, 5090, 5905, 6819, 7849, 9008, 10313, 11781, 13426, 15267, 17320, 19601, 22128, 24919]},
	"arc_shock_chance": {
		"coins": [560000, 1100000, 2800000, 7750000, 19540000, 43580000, 87410000, 160910000, 276620000, 449930000, 699340000, 1050000000, 1520000000, 2140000000, 2950000000, 3980000000, 5270000000, 6880000000, 8840000000, 11220000000, 14080000000, 17480000000, 21490000000, 26190000000, 31660000000, 37990000000, 45280000000, 53620000000, 63130000000],
		"minutes": [1701, 2213, 2754, 3349, 4026, 4817, 5758, 6889, 8251, 9889, 11850, 14183, 16941, 20178, 23949, 28314, 33332, 39066, 45580, 52939, 61212, 70467, 80776, 92210, 104845, 118757, 134021, 150718, 168928]},
	"arc_weaken": {
		"coins": [150000000000, 225000000000, 337500000000, 506250000000, 759380000000, 1140000000000, 1710000000000, 2560000000000, 3840000000000, 5770000000000, 8650000000000, 12970000000000, 19460000000000, 29190000000000, 43790000000000, 65680000000000, 98530000000000, 147790000000000, 221680000000000, 332530000000000, 498790000000000, 748180000000000, 1120000000000000, 1680000000000000, 2530000000000000, 3790000000000000, 5680000000000000, 8520000000000000, 12780000000000000],
		"minutes": [13440, 15052, 16859, 18882, 21148, 23685, 26528, 29711, 33276, 37270, 41742, 46751, 52361, 58645, 65682, 73564, 82392, 92279, 103353, 115755, 129646.1833, 145203, 162628, 182143, 204000, 228480, 255898, 286606.4167, 320999]},
	"seeker_time": {
		"coins": [285000, 496980, 1450000, 4230000, 10500000, 22580000, 43470000, 76880000, 127310000, 200030000, 301120000, 437550000, 617110000, 848510000, 1140000000, 1510000000, 1950000000, 2500000000, 3150000000],
		"minutes": [1401, 1613, 1854, 2149, 2526, 3017, 3658, 4489, 5551, 6889, 8550, 10583, 13041, 15978, 19449, 23514, 28232, 33666, 39880]},
	"seeker_amplify": {
		"coins": [860000, 1450000, 3200000, 8200000, 20040000, 44130000, 88010000, 161560000, 277320000, 450680000, 700140000, 1050000000, 1520000000, 2140000000, 2950000000, 3980000000, 5270000000, 6880000000, 8840000000, 11220000000, 14080000000, 17480000000, 21490000000, 26190000000],
		"minutes": [1701, 2213, 2754, 3349, 4026, 4817, 5758, 6889, 8251, 9889, 11850, 14183, 16941, 20178, 23949, 28314, 33332, 39066, 45580, 52939, 61212, 70467, 80776, 92210]},
	"seeker_radius": {
		"coins": [835000, 1050000, 2000000, 4780000, 11050000, 23130000, 44020000, 77430000, 127860000, 200580000, 301670000, 438100000, 617660000, 849060000, 1140000000, 1510000000, 1960000000, 2500000000, 3150000000],
		"minutes": [2534, 2746, 2987, 3282, 3659, 4150, 4792, 5622, 6684, 8022, 9683, 11716, 14174, 17111, 20583, 24648, 29366, 34800, 41013]},
	"barrage_size": {
		"coins": [1660000, 2860000, 5750000, 13900000, 34080000],
		"minutes": [2534, 3886, 5305, 6876, 8723]},
	"barrage_again": {
		"coins": [1050000000000, 1550000000000, 2050000000000, 2560000000000, 3070000000000, 3600000000000],
		"minutes": [9501, 11574.6500, 14350, 20278, 35729, 73932]},
	"reaper_health": {
		"coins": [560000, 1100000, 2800000, 7750000, 19540000, 43580000, 87410000, 160910000, 276620000, 334620000, 347440000, 363460000, 383110000, 406870000, 435210000, 468640000, 507670000, 552830000, 604680000, 663770000, 730690000, 806040000, 890410000, 984430000, 1090000000, 1200000000, 1330000000, 1470000000, 1620000000],
		"minutes": [1701.1500, 2213.1833, 2754.5500, 3349.3167, 4026.0833, 4817.2667, 5758.7333, 6889.5000, 8251.4833, 10368.9167, 10968.1833, 11581.9667, 12210.8833, 12855.5833, 13516.6500, 14194.6500, 14890.1667, 15603.7000, 16335.8167, 17086.9833, 17857.7167, 18648.5167, 19459.8167, 20292.1000, 21145.8167, 22021.4167, 22919.3167, 23839.9500, 24783.7333]},
	"reaper_coins": {
		"coins": [560000, 1100000, 2800000, 7750000, 19540000, 43580000, 87410000, 160910000, 276620000, 449930000, 699340000, 1050000000, 1520000000, 2140000000, 2950000000, 3980000000, 5270000000, 6880000000, 8840000000],
		"minutes": [1701.1500, 2213.1833, 2754.5500, 3349.3167, 4026.0833, 4817.2667, 5758.7333, 6889.5000, 8251.4833, 9889.3167, 11850.1500, 14183.6167, 16941.6167, 20178.2833, 23949.8500, 28314.6500, 33332.9500, 39066.9167, 45580.6167]},
	"reaper_cells": {
		"coins": [1500000000, 2250000000, 3380000000, 5060000000, 7590000000, 11390000000, 17090000000, 25630000000, 38440000000, 57670000000, 86500000000, 129750000000, 194620000000, 291930000000, 437890000000, 656840000000, 985260000000, 1480000000000, 2220000000000],
		"minutes": [5226.6500, 5853.8500, 6556.3167, 7343.0833, 8224.2500, 9211.1667, 10316.5000, 11554.4833, 12941.0333, 14493.9500, 16233.2167, 18181.2167, 20362.9667, 22806.5167, 25543.3000, 28608.5000, 32041.5167, 35886.5000, 40192.8833]},
	"reaper_amplify": {
		"coins": [150000000000, 225000000000, 337500000000, 506250000000, 759380000000, 1140000000000, 1710000000000, 2560000000000, 3840000000000, 5770000000000, 8650000000000, 12970000000000, 19460000000000, 29190000000000, 43790000000000, 65680000000000, 98530000000000, 147790000000000, 221680000000000, 332530000000000, 498790000000000, 748180000000000, 1120000000000000, 1680000000000000, 2530000000000000, 3790000000000000, 5680000000000000, 8520000000000000, 12780000000000000],
		"minutes": [13440, 15052.8000, 16859.1333, 18882.2167, 21148.1000, 23685.8667, 26528.1667, 29711.5500, 33276.9333, 37270.1667, 41742.5833, 46751.7000, 52361.9000, 58645.3333, 65682.7833, 73564.7167, 82392.4833, 92279.5833, 103353.1333, 115755.5167, 129646.1833, 145203.7167, 162628.1667, 182143.5500, 204000.7833, 228480.8667, 255898.5667, 286606.4167, 320999.1833]},
	"field_time": {
		"coins": [285000, 496980, 1450000, 4230000, 10500000, 22580000, 43470000, 76880000, 127310000, 200030000, 301120000, 437550000, 617110000, 848510000, 1140000000, 1510000000, 1950000000, 2500000000, 3150000000, 3930000000, 4850000000, 5920000000, 7170000000, 8610000000, 10260000000, 12150000000, 14290000000, 16700000000, 19420000000],
		"minutes": [1401, 1613, 1854, 2149, 2526, 3017, 3658, 4489, 5551, 6889, 8550, 10583, 13041, 15978, 19449, 23514, 28232, 33666, 39880, 46939, 54912, 63867, 73876, 85010, 97345, 110957, 125921, 142318, 160228]},
	"spark_jump": {
		"coins": [2100000000000000, 4200000000000000, 8600000000000000, 17700000000000000, 36200000000000000, 74200000000000000, 152200000000000000, 311900000000000000, 639400000000000000],
		"minutes": [48000, 72000, 96000, 120000, 144000, 168000, 192000, 216000, 240000]},
	"rush": {
		"coins": [1310000, 1850000, 3550000, 8500000, 20290000, 44330000, 88160000, 161660000, 277370000, 450680000, 700090000, 1050000000, 1520000000, 2140000000, 2950000000, 3980000000, 5270000000, 6880000000, 8840000000, 11220000000, 14080000000, 17480000000, 21490000000, 26190000000],
		"minutes": [2901, 3413, 3954, 4549, 5226, 6017, 6958, 8089, 9451, 11089, 13050, 15383, 18141, 21378, 25149, 29514, 34532, 40266, 46780, 54139, 62412, 71667, 81976, 93410]},
	"mire_rend": {
		"coins": [150000000000, 225000000000, 337500000000, 506250000000, 759380000000, 1140000000000, 1710000000000, 2560000000000, 3840000000000, 5770000000000, 8650000000000, 12970000000000, 19460000000000, 29190000000000, 43790000000000, 65680000000000, 98530000000000, 147790000000000, 221680000000000, 332530000000000, 498790000000000, 748180000000000, 1120000000000000, 1680000000000000, 2530000000000000, 3790000000000000, 5680000000000000, 8520000000000000, 12780000000000000],
		"minutes": [13439, 15052, 16859, 18882, 21148, 23685, 26528, 29711, 33276, 37270, 41742, 46751, 52361, 58645, 65682, 73564, 82392, 92279, 103353, 115755, 129646.1833, 145203, 162628, 182143, 204000, 228480, 255898, 286606.4167, 320999]},
	"mire_kinds": {
		"coins": [150000000000, 225000000000, 337500000000, 506250000000, 759380000000, 1140000000000, 1710000000000, 2560000000000, 10000000000000000, 1000000000000000000],
		"minutes": [13440, 15052, 16859, 18882, 21148, 23685, 26528, 29711, 60000, 120000]},
	"well_damage": {
		"coins": [20810000, 21850000, 24050000, 29500000, 41790000, 66330000, 110660000, 184660000, 300870000],
		"minutes": [2901, 3413, 3954, 4549, 5226, 6017, 6958, 8089, 9451]},
	"well_coins": {
		"coins": [21410000, 23120000, 26630000, 35837838, 58248649, 106162162, 197870270, 358875676, 623091892, 1030000000, 1640000000, 2520000000, 3750000000, 5410000000, 7630000000, 10520000000, 14240000000, 18940000000, 24800000000],
		"minutes": [2901, 3413, 3954, 4549, 5226, 6017, 6958, 8089, 9451, 11089, 13050, 15383, 18141, 21378, 25149, 29514, 34532, 40266, 46780]},
	"light_seekers": {
		"coins": [200313514, 200854054, 202551351, 207502703, 219286486, 243329730, 287156757, 360659459, 476367568, 649686486, 899091892, 1246380469, 1716892188, 2339679844, 3147731875, 4178160938, 5472394380],
		"minutes": [10101, 10613, 11154, 11749, 12426, 13217, 14158, 15289, 16651, 18289, 20250, 22583, 25341, 28578, 32349, 36714, 41732]},
	"bot_cooldown": {
		"coins": [60050000, 91600000, 132150000, 201200000, 336250000, 598800000, 1080000000, 1910000000, 3250000000, 5330000000, 8410000000, 12830000000, 18980000000, 27340000000, 38450000000, 52940000000, 71530000000, 95050000000, 124400000000, 160630000000, 204870000000, 258370000000, 322540000000, 398880000000],
		"minutes": [2834, 3347, 3894, 4504, 5216, 6071, 7119, 8413, 10011, 11977, 14379, 17286, 20777, 24929, 29826, 35555, 42206, 49874, 58656, 68652, 79966, 92705, 106979, 122902]},
	"bot_time": {
		"coins": [150000000000, 225000000000, 337500000000, 506250000000, 759380000000, 1140000000000, 1710000000000, 2560000000000, 3840000000000, 5770000000000, 8650000000000, 12970000000000, 19460000000000, 29190000000000, 43790000000000, 65680000000000, 98530000000000, 147790000000000, 221680000000000],
		"minutes": [13800, 15870, 18250, 20988, 24136, 27756, 31920, 36708, 42214, 48546, 55828, 64202, 73833, 84908, 97644, 112291, 129135, 148505, 170781]},
	"ember_stacks": {
		"coins": [64500000000000, 96750000000000, 145130000000000, 217690000000000],
		"minutes": [75555, 86888, 99921, 114909]},
	"presets": {"coins": [3500000], "minutes": [2880]},
	"mastery": {
		"coins": [1300000000000000, 2000000000000000, 3400000000000000, 5600000000000000, 7700000000000000, 9100000000000000, 9800000000000000, 10000000000000000],
		"minutes": [45000, 60000, 75000, 90000, 105000, 120000, 135000, 150000]},
	"leech_thorns": {
		"coins": [7100, 13300, 26700, 50900, 89500, 146100, 224300, 327700, 459900],
		"minutes": [1805, 2029, 2339, 2765, 3333, 4065, 4985, 6114, 7472]},
	"rend_max": {
		"coins": [
			240000000000, 280010000000, 320030000000, 360100000000, 400230000000, 440450000000, 480810000000, 521350000000, 562110000000, 603150000000, 644530000000, 686310000000, 728550000000, 771330000000,
			814730000000, 858820000000, 903700000000, 949440000000, 996160000000, 1040000000000, 1090000000000, 1140000000000, 1190000000000, 1250000000000, 1300000000000, 1360000000000, 1420000000000, 1480000000000,
			1540000000000],
		"minutes": [
			5834, 6672, 7513, 8357, 9206, 10060, 10917, 11779, 12646, 13518, 14394, 15276, 16162, 17054,
			17951, 18853, 19760, 20673, 21592, 22516, 23445, 24381, 25322, 26268, 27221, 28179, 29144, 30114,
			31090]},
	"super_factor": {
		"coins": [
			401000, 625990, 974770, 1680000, 3130000, 5940000, 10970000, 19360000, 32540000, 52320000, 80840000, 120670000, 174800000, 246670000,
			340200000, 459820000, 610490000, 797730000, 1030000000, 1310000000, 1640000000, 2040000000, 2520000000, 3070000000, 3720000000, 4480000000, 5340000000, 6340000000,
			7480000000, 8770000000, 10230000000, 11870000000, 13720000000, 15780000000, 18080000000, 20640000000, 23480000000, 26610000000, 30070000000],
		"minutes": [
			2501, 3351, 4261, 5298, 6562, 8178, 10301, 13111, 16821, 21666, 27914, 35858, 45821, 58151,
			73229, 91458, 113274, 139138, 169541, 204999, 246061, 293298, 347314, 408738, 478229, 556471, 644181, 742098,
			850994, 971666, 1104941, 1251671, 1412741, 1589058, 1781562, 1991218, 2219021, 2465991, 2733181]},
	"lab": {
		"coins": [
			83, 211, 522, 1120, 2100, 3580, 5670, 8470, 12120, 16710, 22360, 29200, 37340, 46910,
			58010, 70780, 85340, 101810, 120310, 140970, 163910, 189260, 217150, 247700, 281050, 317310, 356620, 399110,
			444900, 494140, 546930, 603430, 663760, 728050, 796430, 869040, 946010, 1030000, 1110000, 1200000, 1300000, 1400000,
			1510000, 1620000, 1730000, 1860000, 1990000, 2120000, 2260000, 2400000, 2560000, 2720000, 2880000, 3050000, 3230000, 3420000,
			3610000, 3810000, 4020000, 4230000, 4450000, 4680000, 4920000, 5170000, 5420000, 5680000, 5960000, 6240000, 6520000, 6820000,
			7130000, 7440000, 7770000, 8100000, 8450000, 8800000, 9170000, 9540000, 9920000, 10320000, 10720000, 11140000, 11570000, 12000000,
			12450000, 12910000, 13380000, 13870000, 14360000, 14870000, 15380000, 15910000, 16460000, 17010000, 17580000, 18160000, 18750000, 19360000],
		"minutes": [
			9, 23, 44, 73, 112, 162, 225, 301, 391, 497, 619, 759, 916, 1093,
			1289, 1506, 1743, 2003, 2285, 2591, 2920, 3274, 3654, 4059, 4491, 4949, 5436, 5951,
			6494, 7067, 7670, 8303, 8968, 9664, 10392, 11152, 11946, 12773, 13634, 14530, 15461, 16428,
			17431, 18470, 19546, 20659, 21810, 23000, 24229, 25496, 26803, 28151, 29539, 30968, 32438, 33950,
			35504, 37101, 38741, 40424, 42151, 43922, 45738, 47599, 49505, 51458, 53456, 55501, 57593, 59732,
			61919, 64154, 66438, 68770, 71152, 73583, 76064, 78595, 81177, 83810, 86494, 89230, 92018, 94858,
			97751, 100698, 103697, 106751, 109858, 113020, 116237, 119509, 122836, 126219, 129659, 133154, 136707, 140316]},
	"waves_required": {
		"coins": [
		220000, 940000, 5260000, 20980000, 63100000, 156220000, 336940000, 656260000, 1180000000, 2000000000, 3220000000, 4980000000, 7430000000, 10760000000,
		15190000000, 20970000000, 28400000000, 37790000000, 49520000000, 64000000000, 81680000000, 103070000000, 128370000000, 159250000000, 195320000000, 237630000000,
		286980000000, 344210000000, 410230000000, 486000000000, 572590000000, 671090000000, 782710000000, 908710000000, 1050000000000, 1210000000000, 1390000000000,
		1580000000000, 1800000000000, 2050000000000, 2320000000000, 2610000000000, 2940000000000, 3300000000000, 3690000000000, 4120000000000, 4590000000000,
		5100000000000, 5650000000000, 6250000000000, 6900000000000, 7600000000000, 8360000000000, 9180000000000, 10070000000000, 11010000000000, 12030000000000,
		13130000000000, 14300000000000, 15550000000000, 16890000000000, 18320000000000, 19850000000000, 21470000000000, 23210000000000, 25050000000000, 27000000000000,
		29080000000000, 31280000000000, 33610000000000, 36080000000000, 38700000000000, 41460000000000, 44380000000000, 47460000000000, 50710000000000, 54140000000000,
		57740000000000, 61540000000000, 65540000000000, 69740000000000, 74150000000000, 78780000000000, 83640000000000, 88740000000000, 94090000000000, 99680000000000,
		105550000000000, 111680000000000, 118100000000000, 124810000000000, 131820000000000, 139140000000000, 146780000000000, 154760000000000, 163070000000000,
		171750000000000, 180780000000000, 190200000000000],
		"minutes": [
		301, 513, 754, 1049, 1426, 1917, 2558, 3389, 4451, 5789, 7450, 9483, 11941, 14878, 18349, 22414, 27132, 32566, 38780, 45839, 53813, 62767, 72776, 83910,
		96245, 109857, 124821, 141218, 159128, 178632, 199814, 222757, 247549, 274276, 303027, 333891, 366961, 402329, 440088, 480333, 523161, 568669, 616955,
		668121, 722265, 779492, 839903, 903604, 970700, 1041297, 1115503, 1193428, 1275181, 1360872, 1450614, 1544521, 1642705, 1745283, 1852370, 1964083, 2080541,
		2201862, 2328167, 2459577, 2596213, 2738199, 2885640, 3038718, 3197500, 3362134, 3532746, 3709466, 3892423, 4081746, 4277520, 4480021, 4689237, 4905351,
		5128497, 5358811, 5596430, 5841491, 6094132, 6354492, 6619351, 6898800, 7178971, 7475935, 7776960, 8086650, 8405010, 8732231, 9068460, 9413845, 9768535,
		10132675, 10506419, 10889912, 11283313]},
	"perk_bonus": {
		"coins": [
		280000, 1360000, 7840000, 31420000, 94600000, 234280000, 505360000, 984340000, 1770000000, 3000000000, 4830000000, 7470000000, 11140000000, 16140000000,
		22780000000, 31460000000, 42600000000, 56690000000, 74290000000, 96000000000, 122530000000, 154610000000, 193090000000, 238880000000],
		"minutes": [
		334, 579, 854, 1182, 1592, 2117, 2792, 3656, 4751, 6122, 7816, 9883, 12374, 15344, 18849, 22947, 27699, 33166, 39413, 46506, 54512, 63500, 73542, 84710]},
	"first_perk": {
		"coins": [
		1000000000000, 1000000000000000],
		"minutes": [
		28800, 115200]},
	"improve_trades": {
		"coins": [
		700030000, 801180000, 910140000, 1050000000, 1250000000, 1600000000, 2200000000, 3230000000, 4920000000],
		"minutes": [
		2334, 3180, 4060, 5004, 6049, 7238, 8619, 10246, 12178]},
	"perk_options": {
		"coins": [
		2000000000],
		"minutes": [
		14666]},
	"ban_perks": {
		"coins": [
		100000000, 1000000000, 15000000000, 100000000000, 1000000000000, 100000000000000, 1000000000000000, 10000000000000000],
		"minutes": [
		6666, 13333, 29999, 60000, 120000, 240000, 480000, 960000]},
	"perk_ranking": {
		"coins": [
		180000, 878820, 4460000, 15660000, 42280000, 95640000, 191020000, 348060000, 591040000, 949280000, 1460000000, 2160000000, 3090000000, 4310000000, 5880000000,
		7870000000, 10330000000, 13360000000, 17040000000, 21470000000, 26740000000, 32960000000, 40260000000, 48760000000, 58600000000, 69910000000, 82840000000,
		97580000000, 114270000000, 133100000000, 154260000000],
		"minutes": [
		3201, 3558, 3987, 4571, 5420, 6672, 8494, 11078, 14644, 19438, 25732, 33822, 44032, 56708, 72224, 90978, 113390, 139909, 171003, 207169, 248925, 296813,
		351402, 413280, 483061, 561360, 648900, 746280, 854280, 973620, 1105020]},
	"unlock_perks": {
		"coins": [
		],
		"minutes": [
		]},
	"auto_perk": {
		"coins": [
		],
		"minutes": [
		]},
	"drop_common": {
		"coins": [
		52600000, 177000000, 421000000, 821000000, 1420000000, 2250000000, 3360000000, 4790000000, 6570000000],
		"minutes": [
		2283, 3616, 5150, 6900, 8833, 10933, 13216, 15633, 18166]},
	"reroll_shards": {
		"coins": [
		664000, 2740000, 7510000, 16400000, 31000000, 53200000, 84900000, 128000000, 185000000, 259000000, 351000000, 465000000, 602000000, 767000000, 961000000,
		1190000000, 1450000000, 1750000000, 2100000000, 2490000000, 2930000000, 3420000000, 3970000000, 4580000000, 5260000000, 6000000000, 6810000000, 7700000000,
		8670000000, 9730000000, 10900000000, 12100000000, 13400000000, 14900000000, 16400000000, 18100000000, 19800000000, 21700000000, 23700000000, 25900000000,
		28200000000, 30600000000, 33100000000, 35900000000, 38700000000, 41800000000, 44900000000, 48300000000, 51800000000, 55600000000, 59500000000, 63600000000,
		67900000000, 72400000000, 77100000000, 82000000000, 87200000000, 92500000000, 98100000000, 104000000000, 110000000000, 116000000000, 123000000000, 130000000000,
		137000000000, 144000000000, 152000000000, 160000000000, 168000000000, 177000000000, 186000000000, 195000000000, 204000000000, 214000000000, 224000000000,
		235000000000, 246000000000, 257000000000, 269000000000, 281000000000, 293000000000, 306000000000, 319000000000, 332000000000, 346000000000, 360000000000,
		375000000000, 390000000000, 406000000000, 422000000000, 438000000000, 455000000000, 472000000000, 490000000000, 508000000000, 527000000000, 547000000000,
		566000000000, 587000000000],
		"minutes": [
		63, 101, 144, 193, 246, 306, 370, 438, 510, 586, 666, 750, 838, 928, 1023, 1121, 1223, 1326, 1435, 1546, 1660, 1783, 1900, 2016, 2150, 2266, 2400, 2533,
		2683, 2816, 2950, 3100, 3250, 3400, 3550, 3700, 3866, 4016, 4183, 4350, 4516, 4683, 4866, 5033, 5216, 5383, 5566, 5750, 5933, 6116, 6316, 6500, 6700,
		6900, 7100, 7300, 7500, 7700, 7900, 8116, 8316, 8533, 8750, 8966, 9183, 9400, 9633, 9850, 10083, 10300, 10533, 10766, 11000, 11233, 11483, 11716, 11950,
		12200, 12450, 12683, 12933, 13183, 13450, 13700, 13950, 14216, 14466, 14733, 15000, 15250, 15516, 15783, 16066, 16333, 16600, 16833, 17166, 17500, 17666]},
	"mission_shards": {
		"coins": [
		10680000, 38390000, 95120000, 192300000, 364600000, 626300000, 1001000000, 1513000000, 2190000000, 2980000000, 3948000000, 5114000000, 6498000000, 8121000000,
		10000000000, 12170000000, 14640000000, 17440000000, 20580000000, 23990000000, 27760000000, 31920000000, 36480000000, 41470000000, 46810000000, 52600000000,
		58850000000, 65590000000, 72830000000, 80600000000, 88900000000, 97770000000, 107200000000, 117300000000, 127900000000, 139200000000, 151200000000, 163800000000,
		177100000000, 191200000000, 205900000000, 221500000000, 237800000000, 254900000000, 272800000000, 291500000000, 311100000000, 331500000000, 352900000000],
		"minutes": [
		2059, 2116, 2174, 2232, 2321, 2410, 2499, 2589, 2678, 2842, 3006, 3170, 3335, 3499, 3663, 3827, 3991, 4155, 4320, 4576, 4832, 5088, 5345, 5601, 6087,
		6572, 7058, 7543, 8029, 8515, 9000, 9486, 9971, 10457, 10942, 11428, 11913, 12399, 12885, 13370, 13856, 14341, 14827, 15312, 15798, 16284, 16769, 17255,
		17740]},
	"unmerge": {
		"coins": [
		],
		"minutes": [
		]},
	"module_shards": {
		"coins": [
		108000000, 547000000, 1730000000, 4220000000, 8750000000, 16200000000, 27700000000, 44300000000, 67500000000, 98900000000, 140000000000, 193000000000,
		259000000000, 342000000000, 442000000000, 564000000000, 709000000000, 880000000000, 1080000000000, 1310000000000, 1580000000000, 1890000000000, 2240000000000,
		2640000000000, 3090000000000, 3590000000000, 4150000000000, 4780000000000, 5470000000000],
		"minutes": [
		868, 1375, 1966, 2633, 3366, 4166, 5033, 5966, 6933, 7983, 9066, 10216, 11400, 12633, 13933, 15266, 16633, 18000, 19500, 21000, 22666, 24166, 25833,
		27500, 29166, 31000, 32666, 34500, 36500]},
	"module_coins": {
		"coins": [
		108000000, 547000000, 1730000000, 4220000000, 8760000000, 16200000000, 27700000000, 44300000000, 67600000000, 98900000000, 140000000000, 193000000000,
		260000000000, 342000000000, 443000000000, 564000000000, 709000000000, 880000000000, 1080000000000, 1310000000000, 1580000000000, 1890000000000, 2240000000000,
		2640000000000, 3090000000000, 3590000000000, 4150000000000, 4780000000000, 5470000000000],
		"minutes": [
		868, 1375, 1966, 2633, 3366, 4166, 5033, 5966, 6933, 7983, 9066, 10216, 11400, 12633, 13933, 15266, 16633, 18000, 19500, 21000, 22666, 24166, 25833,
		27500, 29166, 31000, 32666, 34500, 36500]},
	"drop_rare": {
		"coins": [
		18000000000, 90900000000, 287000000000, 701000000000, 1450000000000, 2690000000000, 4600000000000, 7360000000000, 11200000000000],
		"minutes": [
		4200, 6650, 9516, 12733, 16300, 20166, 24333, 28833, 33500]},
	"ban_cannon": {
		"coins": [
		50000000000000, 5000000000000000, 50000000000000000],
		"minutes": [
		132666, 210000, 300000]},
	"ban_armour": {
		"coins": [
		50000000000000, 5000000000000000, 50000000000000000],
		"minutes": [
		132666, 210000, 300000]},
	"ban_generator": {
		"coins": [
		500000000000000, 50000000000000000],
		"minutes": [
		198333, 315000]},
	"ban_core": {
		"coins": [
		10000000000000, 50000000000000, 500000000000000, 5000000000000000, 50000000000000000, 500000000000000000],
		"minutes": [
		76833, 121833, 173333, 233333, 298333, 370000]},
	"shatter": {
		"coins": [
		87000000000000, 229200000000000, 547400000000000, 1190000000000000],
		"minutes": [
		275327, 369302, 517449, 753494]},
	"assist": {
		"coins": [
		500000000000000000, 750000000000000000, 1000000000000000000, 1250000000000000000, 1500000000000000000, 1750000000000000000, 2000000000000000000, 2250000000000000000,
		2500000000000000000, 2750000000000000000, 3000000000000000000, 3250000000000000000, 3500000000000000000, 3750000000000000000, 4000000000000000000, 4250000000000000000,
		4500000000000000000, 4750000000000000000, 5000000000000000000, 5250000000000000000, 5500000000000000000, 5750000000000000000, 6000000000000000000, 6250000000000000000,
		6500000000000000000, 6750000000000000000, 7000000000000000000, 7250000000000000000, 7500000000000000000],
		"minutes": [
		31090, 46640, 62191, 77741, 93291, 108842, 124392, 139942, 155493, 171043, 186593, 202144, 217694, 233244, 248795, 264345, 279895, 295446, 310996, 326546,
		342097, 357647, 373197, 388748, 404298, 419848, 435399, 450949, 466500]},
	"primary": {
		"coins": [
		1270000000000000000, 1540000000000000000, 1810000000000000000, 2080000000000000000, 2350000000000000000, 2620000000000000000, 2890000000000000000, 3160000000000000000,
		3430000000000000000, 3700000000000000000, 3970000000000000000, 4240000000000000000, 4510000000000000000, 4780000000000000000, 5050000000000000000, 5320000000000000000,
		5590000000000000000, 5860000000000000000, 6130000000000000000, 6400000000000000000, 6670000000000000000, 6940000000000000000, 7210000000000000000, 7480000000000000000,
		7750000000000000000, 8020000000000000000, 8290000000000000000, 8560000000000000000, 8830000000000000000],
		"minutes": [
		21333, 34000, 48500, 64833, 83000, 102833, 124166, 147000, 171666, 196666, 223333, 251666, 281666, 311666, 343333, 376666, 410000, 445000, 481666, 518333,
		556666, 596666, 636666, 678333, 720000, 763333, 806666, 851666, 898333]},
}
const TOWER_RUSH := [[0.0, 1.0], [0.53, 5.0], [1.0, 7.5], [19.96, 136.0], [24.0, 163.0], [168.0, 1000.0], [720.0, 3550.0], [2160.0, 8000.0], [8640.0, 25000.0]] # [hours left, gems] to finish research now
# The Store. Everything in it is free, and there are no payments. Contents are
# from Ciaran's screenshot, with its medals swapped for gems and the pack that
# turned off adverts renamed. "limit" is how many times it can be claimed, and
# "coins" multiplies every coin earned from then on.
const TOWER_STORE_KEY := "tower_store"
const TOWER_VAULT_KEY := "tower_vault"
# The Vault: upgrades that change how things work (Harmony) and make the tower
# stronger (Power), bought with keys. Prices are from Ciaran's page. How many
# keys you get, and the milestone that opens it, are ours: change them here and
# saves follow, because keys are counted from the milestones you've claimed.
const TOWER_VAULT_MILESTONE := [5, 100] # tier and wave to claim
const TOWER_KEYS := {100: 5, 500: 5, 1000: 10, 2000: 15, 4500: 25} # by milestone wave...
const TOWER_KEY_TIERS := 3 # ...once more of them for every this many tiers
const TOWER_MISSION_KEYS := 10 # for each daily mission...
const TOWER_BOX_KEYS := 30 # and in each box of the weekly challenge, once the Vault is open
# Sections open with keys. Each upgrade has its price for each level.
# "choices" are [what it says, its number, the level it needs], and "start" is
# the one it has at first.
const TOWER_VAULT_TABS := {"harmony": "Harmony", "power": "Power", "enemies": "Enemies"}
const TOWER_VAULT_SECTIONS := {
	"gameplay": {"tab": "harmony", "name": "Gameplay", "keys": 0},
	"cards": {"tab": "harmony", "name": "Cards", "keys": 5},
	"weapons": {"tab": "harmony", "name": "Ultimate weapons", "keys": 5},
	"modules": {"tab": "harmony", "name": "Modules", "keys": 5},
	"bots": {"tab": "harmony", "name": "Bots", "keys": 10},
	"workshop": {"tab": "harmony", "name": "Workshop", "keys": 10},
	"attack": {"tab": "power", "name": "Attack", "keys": 25},
	"defence": {"tab": "power", "name": "Defence", "keys": 25},
	"utility": {"tab": "power", "name": "Utility", "keys": 25},
	"ultimate": {"tab": "power", "name": "Ultimate weapons", "keys": 25},
	"simple": {"tab": "enemies", "name": "Simple", "keys": 0},
	"advanced": {"tab": "enemies", "name": "Advanced", "keys": 50},
	"elites": {"tab": "enemies", "name": "Elites", "keys": 100},
	"fleets": {"tab": "enemies", "name": "Fleets", "keys": 150},
}
const TOWER_VAULT := {
	"auto_restart": {"section": "gameplay", "name": "Auto restart", "keys": [20], "choices": [["Off", 0], ["On", 1]], "tip": "Starts a new run by itself when the tower falls. Give up in the pause menu still stops."},
	"gem_stack": {"section": "gameplay", "name": "Gem stack", "keys": [10, 20, 40, 60], "tip": "Each level lets one more gem gift wait for you in a run. At the top, up to 5 can wait at once."},
	"damage_cap": {"section": "gameplay", "name": "Damage limit", "keys": [25], "choices": [["Off", 0], ["100%", 100], ["75%", 75], ["50%", 50], ["25%", 25], ["10%", 10], ["1%", 1]], "tip": "A bolt can't take more than this share of an enemy's full health. It lets orbs and other things finish them. Off during Intro sprint."},
	"loadouts": {"section": "gameplay", "name": "Loadouts", "keys": [20], "tip": "Three loadouts. Each remembers which set of cards, modules and perks you use, and switches to all of them at once."},
	"perk_sets": {"section": "gameplay", "name": "Perk sets", "keys": [20], "tip": "Three more sets of choices on the Perks screen."},
	"card_room": {"section": "cards", "name": "More card slots", "keys": [5, 10, 20, 40, 60, 80], "tip": "Each level lets you equip one more card, on top of the slots you buy with gems."},
	"hungry_berserker": {"section": "cards", "name": "Hungry Berserker", "keys": [5], "tip": "0.1% of the damage of every enemy you beat is added to Berserker, as if the tower had taken it."},
	"demon_auto": {"section": "cards", "name": "Automatic Demon mode", "keys": [10, 25], "choices": [["Off", 0], ["As soon as it can", 1], ["To save the tower", 2, 2]], "tip": "Uses Demon mode for you. Level 2 can wait for a hit that would destroy the tower, and leaves it at 1 health."},
	"nuke_auto": {"section": "cards", "name": "Automatic Nuke", "keys": [10, 25], "choices": [["Off", 0], ["As soon as it can", 1], ["To save the tower", 2, 2]], "tip": "Uses Nuke for you. Level 2 can wait for a hit that would destroy the tower, and leaves it at 1 health."},
	"soft_ray": {"section": "cards", "name": "Soft Death ray", "keys": [15], "choices": [["Destroys", 0], ["Takes 99%", 1]], "tip": "Death ray can take 99% of the health enemies have left, so something else gets to beat them."},
	"crowd_switch": {"section": "cards", "name": "Crowded waves switch", "keys": [20], "choices": [["On", 0], ["Off", 1]], "tip": "Switches off Crowded waves, the mastery of Wave accelerator."},
	"save_order": {"section": "cards", "name": "Order of rescues", "keys": [50], "tip": "Which of these gets the first try at saving the tower. Press one to move it to the top."},
	"careful_shield": {"section": "cards", "name": "Careful shield", "keys": [50], "choices": [["Any hit", 0], ["Deadly hits", 1]], "tip": "Energy shield can keep its block for a hit that would destroy the tower."},
	"barrage_auto": {"section": "weapons", "name": "Automatic barrage", "keys": [10, 25], "choices": [["Off", 0], ["As soon as it can", 1], ["When the tower is hit", 2, 2]], "tip": "Launches the Seeker barrage for you, once it's researched."},
	"well_size": {"section": "weapons", "name": "Gravity well size", "keys": [25], "choices": [["100%", 100], ["80%", 80], ["60%", 60], ["40%", 40], ["20%", 20]], "tip": "Makes Gravity wells smaller, if you want to pull fewer enemies in."},
	"mire_size": {"section": "weapons", "name": "Mire size", "keys": [25], "choices": [["100%", 100], ["80%", 80], ["60%", 60], ["40%", 40], ["20%", 20]], "tip": "Makes the Mire smaller, if you want enemies to come closer first."},
	"auto_shatter": {"section": "modules", "name": "Shatter Rares", "keys": [5], "choices": [["Off", 0], ["On", 1]], "tip": "Turns new Rare modules into shards as soon as you get them. You can't get them back."},
	"shard_kind": {"section": "modules", "name": "Mission shards", "keys": [10], "choices": [["Random", 0], ["Cannon", 1], ["Armour", 2], ["Generator", 3], ["Core", 4]], "tip": "Which kind of module shards daily missions pay."},
	"swap_missions": {"section": "modules", "name": "Swap missions", "keys": [15], "tip": "Swap daily missions for free, with no research needed."},
	"cheap_rerolls": {"section": "modules", "name": "Cheaper rerolls", "keys": [5, 10, 15, 20, 25, 30, 35, 40], "step": 0.025, "tip": "Each level takes 2.5% off the price of rerolling a module."},
	"module_sets": {"section": "modules", "name": "Module sets", "keys": [20], "tip": "Three more sets of equipped modules."},
	"bot_respec": {"section": "bots", "name": "Cheaper bot respecs", "keys": [5, 10, 15], "tip": "Getting your medals back from bots costs 201 gems, then 102, then nothing."},
	"bot_sets": {"section": "bots", "name": "Bot sets", "keys": [20], "tip": "Three more sets of bots, and no limit on how often you can get your medals back."},
	"bot_range": {"section": "bots", "name": "Bot range", "keys": [10, 20, 30, 40], "step": 2.0, "tip": "Each level makes every bot reach 2 m further."},
	"bot_slider": {"section": "bots", "name": "Bot cooldown sliders", "keys": [15], "tip": "Lets you make each bot's cooldown longer on the Bots screen, so that bots can start together."},
	"enhance_discount": {"section": "workshop", "name": "Cheaper Enhancements", "keys": [2, 4, 6, 8, 10, 12, 14, 16, 18], "step": 0.025, "tip": "Each level takes 2.5% off the price of Enhancements."},
	"orb_ring": {"section": "workshop", "name": "Orb adjuster", "keys": [15], "choices": [["60%", 60], ["80%", 80], ["100%", 100], ["120%", 120], ["140%", 140]], "start": 100, "tip": "How far from the tower the Workshop's orbs circle."},
}
# Power: "step" is what a level gives. "times" multiplies the upgrade's final
# value and "plus" adds to it. "keys" are the prices when they aren't the usual
# five, "values" the levels when the steps aren't even, and "format" how it's
# written when it isn't a percentage. Ones with a "name" aren't Workshop upgrades.
const TOWER_POWER_KEYS := [10, 20, 40, 70, 110]
const TOWER_POWER := {
	"damage": {"section": "attack", "step": 0.05, "how": "times"},
	"attack_speed": {"section": "attack", "step": 0.05, "how": "times"},
	"crit_chance": {"section": "attack", "step": 0.01, "how": "plus"},
	"crit_factor": {"section": "attack", "step": 0.05, "how": "times"},
	"damage_metre": {"section": "attack", "step": 0.05, "how": "times"},
	"multishot": {"section": "attack", "step": 0.04, "how": "plus"},
	"rapid_chance": {"section": "attack", "step": 0.04, "how": "plus"},
	"bounce_chance": {"section": "attack", "step": 0.04, "how": "plus"},
	"super_chance": {"section": "attack", "step": 0.02, "how": "plus"},
	"super_factor": {"section": "attack", "step": 0.05, "how": "times"},
	"rend_chance": {"section": "attack", "step": 0.04, "how": "plus"},
	"rend_factor": {"section": "attack", "step": 0.05, "how": "times"},
	"health": {"section": "defence", "step": 0.05, "how": "times"},
	"regen": {"section": "defence", "step": 0.05, "how": "times"},
	"defence": {"section": "defence", "step": 0.005, "how": "plus", "keys": [20, 40, 70]},
	"defence_flat": {"section": "defence", "step": 0.05, "how": "times"},
	"thorns": {"section": "defence", "step": 0.05, "how": "times"},
	"knockback": {"section": "defence", "step": 0.01, "how": "plus"},
	"knockback_force": {"section": "defence", "step": 0.05, "how": "times"},
	"orb_speed": {"section": "defence", "step": 0.05, "how": "times"},
	"orbs": {"section": "defence", "step": 1.0, "how": "plus", "keys": [20, 40], "format": "count"},
	"shock_size": {"section": "defence", "step": 0.05, "how": "times"},
	"shock_time": {"section": "defence", "step": -1.0, "how": "plus", "keys": [20, 40], "format": "seconds"},
	"defy": {"section": "defence", "step": 0.02, "how": "plus", "keys": [20, 40, 80, 140, 220]},
	"wall_health": {"section": "defence", "step": 0.05, "how": "times"},
	"wall_rebuild": {"section": "defence", "step": -20.0, "how": "plus", "keys": [20, 40, 80, 140, 220], "format": "seconds"},
	"cash_bonus": {"section": "utility", "step": 0.05, "how": "times"},
	"wave_cash": {"section": "utility", "step": 1.0, "how": "times"},
	"coin_bonus": {"section": "utility", "step": 0.05, "how": "times"},
	"wave_coins": {"section": "utility", "step": 1.0, "how": "times"},
	"free_attack": {"section": "utility", "step": 0.05, "how": "plus"},
	"free_defence": {"section": "utility", "step": 0.05, "how": "plus"},
	"free_utility": {"section": "utility", "step": 0.05, "how": "plus"},
	"interest": {"section": "utility", "step": 1.0, "how": "times"},
	"recovery": {"section": "utility", "step": 0.05, "how": "times"},
	"max_recovery": {"section": "utility", "step": 0.2, "how": "plus", "values": [0.2, 0.4, 0.8, 1.0, 1.2]},
	"skip_attack": {"section": "utility", "step": 0.005, "how": "plus", "keys": [20, 40, 80]},
	"skip_health": {"section": "utility", "step": 0.005, "how": "plus", "keys": [20, 40, 80]},
	"w_all": {"section": "ultimate", "step": 0.05, "how": "times", "keys": [5, 10, 20, 35, 55], "name": "Ultimate damage", "tip": "Damage of every ultimate weapon, on top of its own."},
	"w_arc": {"section": "ultimate", "step": 0.05, "how": "times", "name": "Storm arc damage", "tip": "Damage of Storm arc's lightning."},
	"w_seekers": {"section": "ultimate", "step": 0.05, "how": "times", "name": "Seeker damage", "tip": "Damage of Seekers."},
	"w_reaper": {"section": "ultimate", "step": 0.05, "how": "times", "name": "Reaper wave damage", "tip": "Damage of Reaper wave."},
	"w_mines": {"section": "ultimate", "step": 0.05, "how": "times", "name": "Spark mine damage", "tip": "Damage of Spark mines."},
	"w_gold": {"section": "ultimate", "step": 0.01, "how": "times", "name": "Gold rush bonus", "tip": "What Gold rush multiplies cash and coins by."},
	"w_mire": {"section": "ultimate", "step": 0.05, "how": "times", "name": "Mire damage", "tip": "Damage of the Mire."},
	"w_lights": {"section": "ultimate", "step": 0.05, "how": "times", "name": "Searchlight bonus", "tip": "How much more damage lit enemies take."},
	"w_well": {"section": "ultimate", "step": 0.05, "how": "times", "name": "Gravity well size", "tip": "How far from its middle a Gravity well reaches."},
}
# Enemies: three upgrades each, "kind/attack", "kind/health" and "kind/third",
# worth 1% a level unless "step" says otherwise.
const TOWER_FOE_KEYS := [25, 26, 28, 29, 30, 32, 34, 35, 37, 39, 41, 43, 45, 47, 49, 52, 55, 57, 60, 63, 66, 70, 73, 77, 81, 85, 89, 93, 98, 103]
const TOWER_FOES := {
	"drifter": {"section": "simple", "attack": ["attack", "Its hits do less damage."], "third": ["coins", "Every Drifter you beat pays this much more of a coin."], "step": 0.01, "format": "decimal"},
	"dart": {"section": "simple", "attack": ["attack", "Its hits do less damage."], "third": ["speed", "It moves slower."]},
	"brute": {"section": "simple", "attack": ["attack", "Its hits do less damage."], "third": ["mass", "Knockback pushes it further."]},
	"boss": {"section": "advanced", "attack": ["attack", "Its hits do less damage."], "third": ["drops", "Adds to the chance that it leaves a Common module."], "step": 0.001},
	"spitter": {"section": "advanced", "attack": ["attack", "Its shots do less damage."], "third": ["range", "It has to come closer before it shoots."]},
	"bulwark": {"section": "advanced", "attack": ["attack", "Its hits do less damage."], "third": ["mass", "Knockback pushes it further."]},
	"leech": {"section": "elites", "attack": ["attack", "Its beam drains less health."], "third": ["attack speed", "It waits longer between drains."]},
	"splitter": {"section": "elites", "attack": ["attack", "Its hits do less damage. So do its halves'."], "third": ["attack speed", "It waits longer between hits, and so do its halves."]},
	"lancer": {"section": "elites", "attack": ["attack", "Its beam does less damage."], "third": ["attack speed", "Its beam takes longer to charge."]},
	"gremlin": {"section": "fleets", "attack": ["attack speed", "It waits longer between tries at switching a weapon off."], "third": ["misses", "Chance that it fails to switch a weapon off."], "step": 0.01},
	"herald": {"section": "fleets", "attack": ["pulse", "Its pulses give enemies less extra health."], "third": ["pulse speed", "It waits longer between pulses."]},
	"dynamo": {"section": "fleets", "attack": ["attack", "Its hits do less damage."], "third": ["growth", "Its hits grow more slowly."]},
}
const TOWER_RESCUES := {"defy": "Defy death", "energy_shield": "Energy shield", "second_wind": "Second wind", "demon_mode": "Demon mode", "nuke": "Nuke"} # what can save the tower, in the usual order
const TOWER_LOADOUTS := 3
const TOWER_PERK_SETS := 3 # more of them, from the Vault
const TOWER_MORE_MODULE_SETS := 3
const TOWER_HUNGRY_SHARE := 0.001
const TOWER_SWAP_COST := 5 # gems to swap a daily mission
const TOWER_ASK_KEY := "tower_ask_first" # whether big purchases ask first, for the Settings window...
const TOWER_ASK_FROM := {"gems": 200, "stones": 100, "cells": 1000, "medals": 200} # ...from this price
# Gems during a run. The waits are in real time, whatever the game speed.
const TOWER_GEMS_EXTRA_KEY := "tower_gem_extras"
const TOWER_BLOCK_GEMS := 2 # for pressing a floating gem...
const TOWER_BLOCK_LIMIT := 10 # ...this many times a run
const TOWER_BLOCK_FIRST := [10, 660.0] # from this wave, and this many seconds since the last one you pressed
const TOWER_BLOCK_NEXT := [400, 1800.0] # waves and seconds between the others
const TOWER_GIFT_GEMS := 6 # for a gem gift...
const TOWER_GIFT_TIME := 600.0 # ...after this many seconds of play...
const TOWER_GIFT_LIMIT := 60 # ...this many times a day
# Events: two weeks of missions, from every other Monday at 00:00 on the
# player's clock. "count" is what the rules report, as for daily missions; with
# "best" the most at once counts, not the total. "always" ones come first in
# every event. The goals are from Ciaran's Events page, and the medals are its
# doubled ones: the paid Event boost is on for everyone.
const TOWER_EVENT_KEY := "tower_event"
const TOWER_EVENT_WAVE := 70 # claim this milestone on tier 1 to open them
const TOWER_EVENT_WEEKS := 2
const TOWER_EVENT_FIRST := 7 # missions on the first day...
const TOWER_EVENT_DAILY := 2 # ...and more on each...
const TOWER_EVENT_DAYS := 7 # ...of the next 7 days
const TOWER_EVENT_MEDALS := [20, 30, 40] # for each goal
const TOWER_EVENT_BARE_TIER := 14 # the mission without cards is 2 tiers below your highest, up to this one
const TOWER_EVENT_MISSIONS := {
	"login": {"text": "Play on %s days", "count": ["login"], "goals": [7, 10, 13], "icon": "clock", "always": true},
	"cards": {"text": "Buy %s cards", "count": ["card"], "goals": [20, 40, 80], "icon": "cards", "always": true, "done_when": "cards"},
	"daily_gems": {"text": "Claim the daily gems in the Store %s times", "count": ["daily_gems"], "goals": [7, 10, 13], "icon": "gem", "always": true},
	"research": {"text": "Finish %s days of research (rushed counts)", "count": ["research_time"], "goals": [1036800, 2592000, 7776000], "icon": "lab", "always": true, "done_when": "labs", "days": true},
	"drifters": {"text": "Beat %s Drifters", "count": ["drifter"], "goals": [50000, 200000, 900000], "icon": "sword"},
	"darts": {"text": "Beat %s Darts", "count": ["dart"], "goals": [6000, 20000, 150000], "icon": "fast"},
	"spitters": {"text": "Beat %s Spitters", "count": ["spitter"], "goals": [4000, 15000, 100000], "icon": "target"},
	"overlords": {"text": "Beat %s Overlords", "count": ["boss"], "goals": [150, 500, 2500], "icon": "demon"},
	"leeches": {"text": "Beat %s Leeches", "count": ["leech"], "goals": [150, 500, 2500], "icon": "demon"},
	"splitters": {"text": "Beat %s Splitters, or their pieces", "count": ["splitter", "shard"], "goals": [4500, 15000, 75000], "icon": "burst"},
	"lancers": {"text": "Beat %s Lancers", "count": ["lancer"], "goals": [150, 500, 2500], "icon": "ray"},
	"reach": {"text": "Reach wave %s on any tier", "count": ["reach"], "goals": [600, 2000, 3500], "icon": "wave", "best": true},
	"blocks": {"text": "Press %s floating gems", "count": ["block"], "goals": [12, 24, 50], "icon": "gem"},
	"workshop": {"text": "Buy %s Workshop upgrades", "count": ["workshop"], "goals": [50, 150, 400], "icon": "workshop", "done_when": "workshop"},
	"bare": {"text": "Reach wave %s with no cards, on tier %d or above", "count": [], "goals": [20, 40, 60], "icon": "tower"},
	"calm": {"text": "Take no damage for %s waves in a row", "count": ["calm"], "goals": [100, 250, 1200], "icon": "shield", "best": true},
	"far_bosses": {"text": "Beat %s Overlords outside your range", "count": ["far_boss"], "goals": [3, 8, 15], "icon": "target"},
	"modules": {"text": "Get %s modules (merging doesn't count)", "count": ["module"], "goals": [40, 80, 160], "icon": "module", "needs_modules": true},
	"merges": {"text": "Merge %s modules", "count": ["merge"], "goals": [10, 20, 40], "icon": "module", "needs_modules": true, "done_when": "shatter"},
	"rerolls": {"text": "Earn %s reroll shards", "count": ["rerolls"], "goals": [1000, 7500, 25000], "icon": "star", "needs_modules": true},
	"crits": {"text": "Land %s critical hits", "count": ["crit"], "goals": [15000, 400000, 30000000], "icon": "burst"},
	"free": {"text": "Get %s free upgrades", "count": ["free"], "goals": [3000, 6000, 15000], "icon": "up", "needs_unlock": "free"},
	"interest": {"text": "Get the most interest for %s waves in a row", "count": ["interest"], "goals": [60, 300, 500], "icon": "cash", "best": true, "needs_unlock": "interest"},
	"mine_hits": {"text": "Hit enemies with Land mines %s times", "count": ["mine_hit"], "goals": [3000, 10000, 40000], "icon": "mine", "needs_unlock": "land_mines"},
	"mine_kills": {"text": "Beat %s enemies with Land mines", "count": ["land_mine"], "goals": [750, 2500, 10000], "icon": "mine", "needs_unlock": "land_mines"},
	"orbs": {"text": "Beat %s enemies with orbs", "count": ["orb"], "goals": [1000, 4000, 40000], "icon": "orb", "needs_unlock": "orbs"},
	"packages": {"text": "Get %s recovery packages", "count": ["package"], "goals": [400, 2000, 6000], "icon": "parcel", "needs_unlock": "recovery"},
	"stuns": {"text": "Stun %s enemies with Mine stun", "count": ["stun"], "goals": [50000, 200000, 900000], "icon": "burst", "needs_card": ["mine_stun"], "needs_unlock": "land_mines"},
	"ray": {"text": "Beat %s enemies with Death ray", "count": ["ray"], "goals": [3000, 15000, 75000], "icon": "ray", "needs_card": ["death_ray"]},
	"nuke": {"text": "Beat %s enemies with Nuke", "count": ["nuke"], "goals": [100, 250, 2000], "icon": "nuke", "needs_card": ["nuke"]},
	"net": {"text": "Catch Overlords in Energy net %s times", "count": ["net"], "goals": [25, 80, 250], "icon": "net", "needs_card": ["energy_net"]},
	"shield": {"text": "Let Energy shield block %s hits", "count": ["shield"], "goals": [10, 30, 80], "icon": "bubble", "needs_card": ["energy_shield"]},
	"demon": {"text": "Beat %s enemies in Demon mode", "count": ["demon"], "goals": [300, 2000, 20000], "icon": "demon", "needs_card": ["demon_mode"]},
	"skips": {"text": "Skip %s waves, with Wave skip or Intro sprint", "count": ["wave_skip", "sprint_skip"], "goals": [30, 100, 500], "icon": "skip", "needs_card": ["wave_skip", "intro_sprint"]},
	"same_seekers": {"text": "Hit one enemy with %s Seekers", "count": ["seeker_hits"], "goals": [4, 10, 25], "icon": "seeker", "best": true, "needs_weapon": "seekers"},
	"seekers": {"text": "Beat %s enemies with Seekers", "count": ["seekers"], "goals": [250, 1000, 15000], "icon": "seeker", "needs_weapon": "seekers"},
	"lit": {"text": "Beat %s enemies in Searchlights", "count": ["lit"], "goals": [5000, 50000, 500000], "icon": "light", "needs_weapon": "lights"},
	"rush": {"text": "Beat %s enemies during Gold rush", "count": ["rush"], "goals": [4000, 25000, 250000], "icon": "coin", "needs_weapon": "goldrush"},
	"spark_kills": {"text": "Beat %s enemies with Spark mines", "count": ["spark_mine"], "goals": [30, 80, 250], "icon": "mine", "needs_weapon": "mines"},
	"spark_hits": {"text": "Hit enemies with Spark mines %s times", "count": ["spark_hit"], "goals": [75, 250, 1000], "icon": "mine", "needs_weapon": "mines"},
	"reaper_kills": {"text": "Beat %s enemies with Reaper wave", "count": ["reaper"], "goals": [250, 2500, 25000], "icon": "wave", "needs_weapon": "reaper"},
	"reaper_hits": {"text": "Hit enemies with Reaper wave %s times", "count": ["reaper_hit"], "goals": [2500, 25000, 250000], "icon": "wave", "needs_weapon": "reaper"},
	"slowed": {"text": "Beat %s enemies slowed by Time field", "count": ["slowed"], "goals": [2500, 20000, 120000], "icon": "clock", "needs_weapon": "slowfield"},
	"well": {"text": "Hold %s enemies in one Gravity well", "count": ["well"], "goals": [5, 13, 21], "icon": "well", "best": true, "needs_weapon": "well"},
	"mire": {"text": "Poison %s enemies with Mire", "count": ["mire"], "goals": [2000, 10000, 60000], "icon": "mire", "needs_weapon": "mire"},
	"arc": {"text": "Hit enemies with Storm arc %s times", "count": ["arc"], "goals": [3000, 20000, 400000], "icon": "arc", "needs_weapon": "arc"},
}
# Medals come from events and weekly boxes. Each trade in the Event shop gets
# dearer, until the prices start again with the next event.
const TOWER_MEDALS_KEY := "tower_medals"
const TOWER_TRADE_PRICES := [40, 65, 90, 130, 175, 230, 380] # medals for the 1st to 7th trade of a kind, and all after
const TOWER_TRADES := {
	"gems": {"name": "Gems", "icon": "gem", "amount": 150},
	"stones": {"name": "Stones", "icon": "stone", "amount": 15},
	"shards": {"name": "Module shards", "icon": "module", "amount": 250},
}
# Bots circle the tower and work by themselves. They cost medals: the 1st to 5th
# as in TOWER_BOT_PRICES, and every level 100 and then 40 more each time. Each
# part starts at "from" and changes by "step" a level. "lab" is research that
# adds to it. The numbers are from Ciaran's pages, except the Helper's steps,
# which are ours. Once you own all five, each can learn a "plus" for stones,
# raised with medals: its values and prices are in "values" and "medals".
const TOWER_BOTS_KEY := "tower_bots"

# Relics. The list is in tower_relic_list.gd. The names and marks here are its
# bonuses: ones with "how": "plus" are added (as points, metres or seconds), and
# the rest multiply. "unit" is for ones that aren't in %.
const TOWER_RELICS_KEY := "tower_relics"
const TOWER_RELIC_WAVE := 4500 # each tier's milestone that gives one
const TOWER_RELIC_FIRST_EVENT := 1487 # the event, as event_number() counts them, that is first in the list: 4 January 2027
const TOWER_RELIC_RARE := [350, 550, 200] # medals; the rest are epic
const TOWER_RELIC_PRICES := {"rare": {"medals": 200, "gems": 600}, "epic": {"medals": 500, "gems": 1200}}
const TOWER_RELIC_OFFERS := 4 # for gems, each week
const TOWER_RELIC_STATS := {
	"damage": {"name": "Damage"},
	"ultimate": {"name": "Ultimate weapon damage"},
	"attack_speed": {"name": "Attack speed"},
	"crit_chance": {"name": "Critical chance", "how": "plus"},
	"crit_factor": {"name": "Critical factor"},
	"damage_metre": {"name": "Damage / metre"},
	"super_chance": {"name": "Super critical chance", "how": "plus"},
	"super_factor": {"name": "Super critical factor"},
	"health": {"name": "Health"},
	"regen": {"name": "Health regen"},
	"defence": {"name": "Defence %", "how": "plus"},
	"defence_flat": {"name": "Defence absolute"},
	"thorns": {"name": "Thorn damage"},
	"knockback_force": {"name": "Knockback force"},
	"orb_speed": {"name": "Orb speed"},
	"wall_rebuild": {"name": "Wall rebuild", "how": "plus", "unit": " s"},
	"coins": {"name": "Coins"},
	"cash_bonus": {"name": "Cash bonus"},
	"free_attack": {"name": "Free attack upgrade"},
	"free_defence": {"name": "Free defence upgrade"},
	"free_utility": {"name": "Free utility upgrade"},
	"recovery": {"name": "Package repair"},
	"skip_attack": {"name": "Enemy attack level skip", "how": "plus"},
	"skip_health": {"name": "Enemy health level skip", "how": "plus"},
	"lab_speed": {"name": "Research speed"},
	"bot_range": {"name": "Bot range", "how": "plus", "unit": " m"},
}
const TOWER_BOT_PRICES := [150, 300, 600, 900, 1200]
const TOWER_BOT_LEVEL_PRICE := [100, 40]
const TOWER_BOT_PLUS_STONES := 1250
const TOWER_BOT_PATH_STONES := 1500 # opens 2 places on one path, and then one more each time
const TOWER_BOT_RESPEC := [300, 201, 102, 0] # gems, by level of the Vault's discount
const TOWER_BOT_SETS := [2, 3] # with the second level of Presets research, and more from the Vault
const TOWER_BOTS := {
	"ember": {"name": "Ember", "icon": "flame", "colour": Color("ff7a3c"), "tip": "Each time it starts, it sets the enemies near it on fire. Burning ones lose health every second, and hit less hard.", "parts": {
		"weaken": {"name": "Weaker hits", "format": "percent", "from": 0.2, "step": 0.03, "max": 25, "tip": "How much less damage burning enemies do."},
		"cooldown": {"name": "Cooldown", "format": "time", "from": 75.0, "step": -3.0, "max": 15, "lab": "ember_cooldown", "tip": "From one start to the next."},
		"damage": {"name": "Damage", "format": "times", "from": 50.0, "step": 8.0, "max": 30, "tip": "Each burn does this many times the tower's damage every second."},
		"range": {"name": "Range", "format": "metres", "from": 30.0, "step": 4.0, "max": 15, "tip": "How far it reaches. A longer tower Range makes it reach further too."}},
		"plus": {"name": "Wild fire", "format": "times", "from": 1.5, "step": 0.1, "max": 20, "tip": "Enemies it catches also take this many times the damage from everything, for a while. More Damage makes it last longer."}},
	"static": {"name": "Static", "icon": "arc", "colour": Color("6fd3ff"), "tip": "Each time it starts, it stuns the enemies near it. They're slow for a while afterwards. Overlords and elites only feel half of it.", "parts": {
		"duration": {"name": "Stun", "format": "time", "from": 5.0, "step": 0.5, "max": 20, "tip": "How long enemies stop for."},
		"cooldown": {"name": "Cooldown", "format": "time", "from": 120.0, "step": -3.0, "max": 15, "lab": "static_cooldown", "tip": "From one start to the next."},
		"linger": {"name": "Linger", "format": "percent", "from": 0.2, "step": 0.03, "max": 20, "tip": "How much slower enemies are once the stun is over."},
		"range": {"name": "Range", "format": "metres", "from": 25.0, "step": 3.0, "max": 15, "tip": "How far it reaches. A longer tower Range makes it reach further too."}},
		"plus": {"name": "Titan shock", "format": "percent", "from": 0.05, "step": 0.01, "max": 20, "tip": "Enemies it stuns wait longer between hits for good: this much slower for each digit of their mass, up to 80%."}},
	"midas": {"name": "Midas", "icon": "coin", "colour": Color("ffd84a"), "tip": "While it's on, enemies beaten near it drop more coins.", "parts": {
		"duration": {"name": "Duration", "format": "time", "from": 20.0, "step": 0.5, "max": 30, "lab": "midas_time", "tip": "How long it stays on."},
		"cooldown": {"name": "Cooldown", "format": "time", "from": 120.0, "step": -3.0, "max": 15, "lab": "midas_cooldown", "tip": "From one start to the next."},
		"bonus": {"name": "Bonus", "format": "times", "from": 2.0, "step": 0.2, "max": 30, "tip": "Multiplies the coins those enemies drop."},
		"range": {"name": "Range", "format": "metres", "from": 20.0, "step": 2.0, "max": 20, "tip": "How far it reaches. A longer tower Range makes it reach further too."}},
		"plus": {"name": "Bonus cells", "format": "times", "from": 1.25, "step": 0.05, "max": 25, "tip": "Elites beaten near it drop this many times the cells."}},
	"lens": {"name": "Lens", "icon": "light", "colour": Color("c9a2ff"), "tip": "While it's on, enemies near it take more damage from bolts and weapons.", "parts": {
		"duration": {"name": "Duration", "format": "time", "from": 20.0, "step": 0.5, "max": 30, "lab": "lens_time", "tip": "How long it stays on."},
		"cooldown": {"name": "Cooldown", "format": "time", "from": 120.0, "step": -3.0, "max": 15, "lab": "lens_cooldown", "tip": "From one start to the next."},
		"bonus": {"name": "Bonus", "format": "times", "from": 3.5, "step": 0.4, "max": 30, "tip": "Multiplies the damage they take."},
		"range": {"name": "Range", "format": "metres", "from": 25.0, "step": 2.0, "max": 18, "tip": "How far it reaches. A longer tower Range makes it reach further too."}},
		"plus": {"name": "Echo", "format": "count", "from": 3.0, "step": 1.0, "max": 9, "medals": [100, 300, 500, 700, 900, 1100, 1300, 1500, 1700], "tip": "Each bolt that hits an enemy near it counts as this many. Hits from ultimate weapons get a third of that."}},
	"helper": {"name": "Helper", "icon": "star", "colour": Color("7dff9b"), "tip": "While it's on, other bots near it work better: more damage, coins or stun.", "parts": {
		"duration": {"name": "Duration", "format": "time", "from": 20.0, "step": 0.5, "max": 30, "lab": "helper_time", "tip": "How long it stays on."},
		"cooldown": {"name": "Cooldown", "format": "time", "from": 120.0, "step": -3.0, "max": 15, "lab": "helper_cooldown", "tip": "From one start to the next."},
		"bonus": {"name": "Bonus", "format": "fine_times", "from": 1.05, "step": 0.015, "max": 30, "tip": "Multiplies Ember's Damage, Static's Stun, Midas's Bonus and Lens's Bonus."},
		"range": {"name": "Range", "format": "metres", "from": 25.0, "step": 2.0, "max": 18, "tip": "How far it reaches. A longer tower Range makes it reach further too."}},
		"plus": {"name": "Full power", "format": "times", "from": 1.25, "step": 0.05, "max": 20, "tip": "Multiplies what the other bots near it have learned, too."}},
}
const TOWER_BOT_BURN := 10.0 # seconds a burn lasts...
const TOWER_BOT_BURNS := 10 # ...and how many an enemy can have at once
const TOWER_BOT_WILD := 10.0 # Wild fire lasts Ember's Damage / this, in seconds
const TOWER_BOT_TITAN := 0.8 # the most Titan shock can slow hits
const TOWER_BOT_STEP := 5 # seconds the Vault's slider moves
const TOWER_BOT_TURN := 0.22 # how fast they go round, in radians a second
const TOWER_DAILY_GEMS := 50 # once a day, from 00:00 on the player's clock
const TOWER_STORE := {
	"holiday": {"name": "Holiday bundle", "icon": "gift", "colour": Color("ffd84d"), "limit": 2, "stones": 375, "gems": 375},
	"tickets": {"name": "Module tickets", "icon": "ticket", "colour": Color("ffb36b"), "limit": 1, "tickets": 10},
	"starter": {"name": "Starter pack", "icon": "coin", "colour": Color("4fe3d0"), "limit": 1, "coins": 2.0, "gems": 150},
	"epic": {"name": "Epic pack", "icon": "coin", "colour": Color("ff5fd2"), "limit": 1, "coins": 3.0, "gems": 750},
	"bonus": {"name": "Bonus pack", "icon": "coin", "colour": Color("9fb4ff"), "limit": 1, "coins": 1.5},
}
# Daily missions: TOWER_MISSION_BATCH new ones arrive at 00:00, 08:00 and 16:00
# on the player's own clock while there's room, and stay until you claim them.
# The goals, one of which is picked at random, and what each kind needs before
# it can arrive are from Ciaran's page. "count" is what tower_rules.gd,
# tower_weapons.gd or tower_progress.gd reports. "one" is the text for a goal of
# 1, and "old" is for missions in saves from when each kind had one goal. The
# last two kinds don't arrive any more, but a save can still hold them.
const TOWER_MISSIONS_KEY := "tower_missions"
const TOWER_MISSION_HOURS := 8
const TOWER_MISSION_BATCH := 2
const TOWER_MISSION_LIMIT := 8
const TOWER_MISSION_GEMS := 3
const TOWER_MISSION_RUNS := 3 # missions start once you have started this many runs on tier 1
const TOWER_MISSION_COINS := [25, 100, 1000, 10000, 25000, 80000, 250000, 500000, 1000000, 3000000, 5000000, 8000000,
	15000000, 30000000, 75000000, 150000000, 300000000, 500000000, 750000000, 1250000000, 2000000000, 10000000000, 50000000000, 100000000000] # by the highest tier you've opened
const TOWER_MISSIONS := {
	"overlords": {"text": "Beat %d Overlords", "one": "Beat 1 Overlord", "count": "boss", "goals": [1, 2, 3, 4, 5], "icon": "demon", "old": 3},
	"drifters": {"text": "Beat %d Drifters", "count": "drifter", "goals": [50, 75, 100, 150, 200], "icon": "sword"},
	"darts": {"text": "Beat %d Darts", "count": "dart", "goals": [20, 35, 50], "icon": "fast", "needs_tier": 2, "old": 35},
	"brutes": {"text": "Beat %d Brutes", "count": "brute", "goals": [20, 35, 50], "icon": "rage", "needs_tier": 3, "old": 20},
	"spitters": {"text": "Beat %d Spitters", "count": "spitter", "goals": [2, 4, 6], "icon": "target", "needs_tier": 4, "old": 20},
	"blocks": {"text": "Press %d floating gems", "one": "Press 1 floating gem", "count": "block", "goals": [1, 2, 3], "icon": "gem"},
	"waves": {"text": "Survive %d waves in total", "count": "waves", "goals": [30, 50, 70], "icon": "shield", "old": 30},
	"run": {"text": "Start %d runs", "one": "Start 1 run", "count": "run", "goals": [1], "icon": "swords"},
	"crits": {"text": "Land %d critical hits", "count": "crit", "goals": [100, 150, 200], "icon": "burst", "needs_tier": 4},
	"bounces": {"text": "Bounce %d shots", "count": "bounce", "goals": [100, 150, 200], "icon": "burst", "needs_unlock": "bounce"},
	"supers": {"text": "Land %d super critical hits", "count": "super", "goals": [10, 20, 30], "icon": "critcoin", "needs_unlock": "super"},
	"pushes": {"text": "Knock back enemies %d times", "count": "push", "goals": [40, 60, 80], "icon": "wind", "needs_unlock": "knockback"},
	"orbs": {"text": "Beat %d enemies with orbs", "count": "orb", "goals": [60, 80, 100, 120], "icon": "orb", "needs_unlock": "orbs"},
	"land_mines": {"text": "Beat %d enemies with Land mines", "count": "land_mine", "goals": [60, 80, 100, 120], "icon": "mine", "needs_unlock": "land_mines"},
	"level_skips": {"text": "Skip %d enemy levels", "count": "level_skip", "goals": [3, 5, 7, 10], "icon": "skip", "needs_unlock": "skips"},
	"workshop": {"text": "Buy %d Workshop upgrades", "one": "Buy 1 Workshop upgrade", "count": "workshop", "goals": [1], "icon": "workshop", "needs_left": "workshop", "old": 1},
	"battle": {"text": "Buy %d upgrades during runs", "count": "battle", "goals": [10, 20, 30], "icon": "cash", "needs_left": "workshop", "old": 10},
	"arc": {"text": "Hit enemies with Storm arc %d times", "count": "arc", "goals": [25, 40, 60, 80], "icon": "arc", "needs_weapon": "arc"},
	"reaper": {"text": "Beat %d enemies with Reaper wave", "count": "reaper", "goals": [15, 25, 35, 50], "icon": "wave", "needs_weapon": "reaper"},
	"mire": {"text": "Poison %d enemies with Mire", "count": "mire", "goals": [60, 100, 150, 200], "icon": "mire", "needs_weapon": "mire"},
	"seekers": {"text": "Beat %d enemies with Seekers", "count": "seekers", "goals": [25, 40, 60, 80], "icon": "seeker", "needs_weapon": "seekers"},
	"rush": {"text": "Beat %d enemies during Gold rush", "count": "rush", "goals": [50, 75, 100, 150], "icon": "coin", "needs_weapon": "goldrush"},
	"slowed": {"text": "Beat %d enemies slowed by Time field", "count": "slowed", "goals": [50, 75, 100, 150], "icon": "clock", "needs_weapon": "slowfield"},
	"spark_mines": {"text": "Beat %d enemies with Spark mines", "count": "spark_mine", "goals": [15, 25, 35, 50], "icon": "mine", "needs_weapon": "mines"},
	"lit": {"text": "Beat %d enemies in Searchlights", "count": "lit", "goals": [15, 25, 35, 50], "icon": "light", "needs_weapon": "lights"},
	"wave_skips": {"text": "Skip %d waves", "count": "wave_skip", "goals": [3, 5, 7, 10], "icon": "skip", "needs_card": "wave_skip"},
	"ray": {"text": "Beat %d enemies with Death ray", "count": "ray", "goals": [50, 75, 100, 150], "icon": "ray", "needs_card": "death_ray", "old": 150},
	"net": {"text": "Catch %d Overlords with Energy net", "one": "Catch 1 Overlord with Energy net", "count": "net", "goals": [1, 2, 3, 4, 5], "icon": "net", "needs_card": "energy_net", "old": 4},
	"demon": {"text": "Beat %d enemies in Demon mode", "count": "demon", "goals": [40, 60, 80, 100], "icon": "demon", "needs_card": "demon_mode"},
	"card": {"text": "Buy %d cards", "one": "Buy 1 card", "count": "card", "goals": [1], "icon": "cards", "needs_left": "cards", "old": 1},
	"enemies": {"text": "Beat %d enemies", "count": "enemies", "goals": [], "icon": "sword", "old": 300},
	"research": {"text": "Start %d pieces of research", "one": "Start 1 piece of research", "count": "research", "goals": [], "icon": "lab", "old": 1},
}
# The weekly challenge: a box opens at each of these numbers of claimed
# missions, then it starts again on Monday. "coins" multiplies the coins one
# mission pays.
const TOWER_BOXES := [
	{"missions": 5, "coins": 3, "gems": 10, "stones": 0, "medals": 0},
	{"missions": 10, "coins": 4, "gems": 15, "stones": 0, "medals": 10},
	{"missions": 15, "coins": 5, "gems": 20, "stones": 0, "medals": 15},
	{"missions": 20, "coins": 7, "gems": 25, "stones": 0, "medals": 20},
	{"missions": 25, "coins": 10, "gems": 30, "stones": 10, "medals": 25},
	{"missions": 30, "coins": 15, "gems": 35, "stones": 15, "medals": 30},
	{"missions": 35, "coins": 20, "gems": 50, "stones": 20, "medals": 35},
]
const TOWER_HISTORY_KEY := "tower_history"
const TOWER_HISTORY_LENGTH := 20
const TOWER_PRESETS := 5
const TOWER_PRESET_NAME := 12 # most letters in a set's name
# Gems come from Overlords and milestones, never from real money. They buy
# cards and card slots.
const TOWER_GEMS_KEY := "tower_gems"
const TOWER_BOSS_GEMS := 5 # from each Overlord
const TOWER_CARD_GEMS := 20 # for one random card
# Card mastery: a card at its top level can be mastered for these stones. That
# adds an effect while it's equipped, and opens research that makes it stronger
# ("m_" and the card's id in TOWER_LABS, whose level 0 is what you start with).
const TOWER_MASTERY := {"keen_edge": 750, "quick_hands": 750, "thick_walls": 750, "fresh_mortar": 750, "spyglass": 750, "deep_pockets": 500, "treasure_map": 1250, "cells": 1000, "cold_ring": 1000, "weak_spots": 750, "enemy_balance": 1000, "extra_defence": 1000, "fortress": 750, "free_upgrades": 500, "extra_orb": 750, "plasma_cannon": 1250, "critical_coin": 1000, "wave_skip": 1000, "intro_sprint": 1250, "mine_stun": 1000, "package_chance": 1000, "death_ray": 750, "energy_net": 750, "super_tower": 1000, "second_wind": 1000, "demon_mode": 1000, "energy_shield": 1000, "wave_accelerator": 1000, "berserker": 750, "ultimate_crit": 750, "nuke": 750, "area_of_effect": 1000}
const TOWER_MASTERY_MILESTONE := [16, 100] # tier and wave to claim first...
const TOWER_MASTERY_CARDS := 30 # ...and this many cards at the top level
const TOWER_MASTERY_TIMES := {"damage": "keen_edge", "attack_speed": "quick_hands", "health": "thick_walls", "regen": "fresh_mortar", "damage_metre": "spyglass", "coin_bonus": "treasure_map"}
const TOWER_MASTERY_WAVES := {"second_wind": 400, "demon_mode": 300, "nuke": 300} # how long these last
const TOWER_NET_AFTER := 10.0 # seconds that Live net goes on after the net
const TOWER_SUPER_SHARE := 0.35 # of Super tower's bonus that ultimate weapons get
const TOWER_FURY_LIMIT := 499.0 # Berserker's limit with Last fury: 500 times the Damage in all
const TOWER_CARD_RUNS := 2 # the Cards screen opens after this many runs...
const TOWER_CARD_GIFT := 40 # ...with this many gems
const TOWER_FIRST_CARDS := ["keen_edge", "quick_hands"] # the first card is one of these
const TOWER_CARD_PACK := 10 # cards in the big pack, at the same price each
# Cards: copies of the same card raise its level (its stars). Equipped cards
# work for a whole run. "changes" lists the upgrades a card affects: "times"
# cards multiply them and "plus" cards add to them. The rest are special, in
# tower_rules.gd. "values" are for levels 1 to 7. Attack speed, Coins, Cash,
# Extra orb and Critical chance are from Ciaran's screenshots; the others were
# looked up (sources in docs/TOWER_DESIGN.md). "needs_wave" and "needs_unlock"
# keep a card out of the draw until then.
const TOWER_CARD_SLOTS := [0, 50, 100, 200, 300, 400, 500, 600, 750, 1000, 1200, 1400, 1600, 1800, 2500, 3500, 4500, 5500, 6500, 7500, 8500, 10000] # gems for each card slot; the first is free
const TOWER_CARD_COPIES := [1, 3, 8, 16, 28, 48, 80] # copies needed for levels 1 to 7
const TOWER_CARD_OLD_COPIES := [1, 3, 6, 10, 15] # what older saves needed, so their cards keep their levels
const TOWER_CARD_RARITIES := {
	"common": {"name": "Common", "weight": 80.0, "colour": Color("a9b6ff")},
	"rare": {"name": "Rare", "weight": 17.0, "colour": Color("45dcf5")},
	"epic": {"name": "Epic", "weight": 3.0, "colour": Color("ffb03b")},
}
const TOWER_CARDS := {
	"keen_edge": {"name": "Damage", "icon": "sword", "rarity": "common", "changes": ["damage"], "how": "times", "values": [1.5, 2.0, 2.4, 2.8, 3.2, 3.6, 4.0], "tip": "Multiplies Damage."},
	"quick_hands": {"name": "Attack speed", "icon": "gauge", "rarity": "common", "changes": ["attack_speed"], "how": "times", "values": [1.25, 1.4, 1.55, 1.7, 1.85, 2.0, 2.15], "tip": "Multiplies Attack speed."},
	"thick_walls": {"name": "Health", "icon": "heart", "rarity": "common", "changes": ["health"], "how": "times", "values": [1.5, 2.0, 2.4, 2.8, 3.2, 3.6, 4.0], "tip": "Multiplies Health."},
	"fresh_mortar": {"name": "Health regen", "icon": "plus", "rarity": "common", "changes": ["regen"], "how": "times", "values": [1.4, 1.6, 1.8, 2.0, 2.2, 2.4, 2.6], "tip": "Multiplies Health regen."},
	"spyglass": {"name": "Range", "icon": "target", "rarity": "common", "changes": ["range"], "how": "times", "values": [1.15, 1.2, 1.25, 1.3, 1.35, 1.4, 1.45], "tip": "Multiplies Range."},
	"deep_pockets": {"name": "Cash", "icon": "cash", "rarity": "common", "changes": ["cash_bonus"], "how": "times", "values": [1.2, 1.4, 1.6, 1.8, 2.0, 2.2, 2.4], "tip": "Multiplies Cash bonus."},
	"treasure_map": {"name": "Coins", "icon": "coin", "rarity": "common", "changes": ["coin_bonus"], "how": "times", "values": [1.15, 1.2, 1.25, 1.3, 1.35, 1.4, 1.45], "tip": "Multiplies all the coins you earn."},
	"cold_ring": {"name": "Slow aura", "icon": "cold", "rarity": "common", "changes": [], "how": "percent", "values": [0.13, 0.16, 0.19, 0.22, 0.25, 0.28, 0.31], "tip": "Enemies inside the tower's range move this much slower."},
	"weak_spots": {"name": "Critical chance", "icon": "burst", "rarity": "common", "changes": ["crit_chance"], "how": "plus", "values": [0.05, 0.06, 0.07, 0.08, 0.09, 0.1, 0.11], "tip": "Adds to Critical chance."},
	"enemy_balance": {"name": "Enemy balance", "locked": true, "icon": "balance", "rarity": "common", "changes": [], "how": "times", "values": [1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9], "tip": "Each Drifter has an 80% chance to bring another, and enemies drop this much more cash."},
	"extra_defence": {"name": "Extra defence", "icon": "shield", "rarity": "common", "changes": ["defence"], "how": "plus", "values": [0.05, 0.06, 0.07, 0.08, 0.09, 0.1, 0.11], "tip": "Adds to Defence %."},
	"fortress": {"name": "Fortress", "icon": "keep", "rarity": "common", "changes": ["defence_flat"], "how": "times", "values": [1.3, 1.45, 1.6, 1.75, 1.9, 2.05, 2.2], "tip": "Multiplies Defence absolute."},
	"free_upgrades": {"name": "Free upgrades", "icon": "up", "rarity": "rare", "changes": ["free_attack", "free_defence", "free_utility"], "how": "plus", "values": [0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.1], "tip": "Adds to all three Free upgrade chances."},
	"extra_orb": {"name": "Extra orb", "icon": "orb", "rarity": "rare", "changes": [], "how": "speed", "values": [2.6, 3.0, 3.4, 3.9, 4.3, 4.7, 5.1], "tip": "An orb circles the tower the other way round from the Workshop's orbs. It makes this many turns a minute, plus Orb speed. It destroys ordinary enemies it touches, but not Overlords, elites or anything a Bulwark protects."},
	"plasma_cannon": {"name": "Plasma cannon", "locked": true, "icon": "cannon", "rarity": "rare", "changes": [], "how": "percent", "values": [0.3, 0.34, 0.38, 0.42, 0.46, 0.5, 0.54], "tip": "One big shot at each Overlord, just before it comes into range, takes off this share of its full health."},
	"critical_coin": {"name": "Critical coin", "icon": "critcoin", "rarity": "rare", "changes": [], "how": "percent", "values": [0.15, 0.18, 0.21, 0.24, 0.27, 0.3, 0.33], "tip": "This share of Drifters carry 1 extra coin."},
	"mine_stun": {"name": "Mine stun", "icon": "burst", "rarity": "rare", "changes": [], "how": "seconds", "needs_milestone": [7, 250], "values": [1.4, 1.8, 2.2, 2.6, 3.0, 3.4, 3.8], "tip": "Land mines have a 40% chance to stun an enemy for this long, but not Overlords. Fleets are stunned for half as long."},
	"cells": {"name": "Cells", "icon": "cell", "rarity": "rare", "changes": [], "how": "add", "needs_milestone": [4, 40], "values": [2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0], "tip": "Every elite you beat drops this many more cells, for Lab boosts."},
	"wave_skip": {"name": "Wave skip", "icon": "skip", "rarity": "rare", "changes": [], "how": "percent", "values": [0.09, 0.1, 0.11, 0.13, 0.15, 0.17, 0.19], "tip": "Chance after a wave to skip the next one. You're paid for it, plus 1.1 times what the last one earned, and it can happen again straight away. Overlord waves aren't skipped."},
	"intro_sprint": {"name": "Intro sprint", "locked": true, "icon": "sprint", "rarity": "rare", "changes": [], "how": "wave", "values": [20.0, 30.0, 40.0, 50.0, 60.0, 80.0, 100.0], "tip": "Jumps ahead 10 waves at a time, up to this wave or your best on this tier. Every wave on the way has an Overlord and pays no coins."},
	"package_chance": {"name": "Recovery package", "icon": "parcel", "rarity": "rare", "changes": ["package_chance"], "how": "plus", "needs_milestone": [2, 750], "values": [0.15, 0.18, 0.21, 0.24, 0.27, 0.3, 0.33], "tip": "Adds to Package chance."},
	"death_ray": {"name": "Death ray", "icon": "ray", "rarity": "epic", "changes": [], "how": "seconds", "values": [2.3, 2.7, 3.1, 3.5, 3.9, 4.4, 4.9], "tip": "Every 11 seconds, a beam sweeps a quarter circle for this long. It destroys ordinary enemies it touches, but not Overlords, elites or anything a Bulwark protects."},
	"energy_net": {"name": "Energy net", "locked": true, "icon": "net", "rarity": "epic", "changes": [], "how": "seconds", "values": [2.5, 2.8, 3.1, 3.4, 3.7, 4.0, 4.3], "tip": "Holds each Overlord still for this long when it comes into range."},
	"super_tower": {"name": "Super tower", "locked": true, "icon": "tower", "rarity": "epic", "changes": [], "how": "times", "values": [2.5, 2.9, 3.3, 3.7, 4.1, 4.5, 5.0], "tip": "Multiplies Damage for 15 seconds, after every 30 seconds of rest."},
	"second_wind": {"name": "Second wind", "locked": true, "icon": "wind", "rarity": "epic", "changes": [], "how": "seconds", "values": [10.0, 15.0, 20.0, 25.0, 30.0, 35.0, 40.0], "tip": "Once a run, when the tower would fall, it gets half its health back, the Wall is rebuilt, and it can't be hurt for this long."},
	"demon_mode": {"name": "Demon mode", "locked": true, "icon": "demon", "rarity": "epic", "changes": [], "how": "seconds", "values": [180.0, 200.0, 220.0, 240.0, 260.0, 280.0, 300.0], "tip": "Once a run, press its button (or F): the tower can't be hurt and its bolts do 300 times the damage for this long. Not during Intro sprint."},
	"energy_shield": {"name": "Energy shield", "locked": true, "icon": "bubble", "rarity": "epic", "changes": [], "how": "minutes", "values": [20.0, 18.0, 16.0, 14.0, 12.0, 10.0, 8.0], "tip": "Blocks one hit completely, then takes this long to recharge."},
	"wave_accelerator": {"name": "Wave accelerator", "locked": true, "icon": "fast", "rarity": "epic", "changes": [], "how": "percent", "values": [0.3, 0.34, 0.38, 0.42, 0.46, 0.5, 0.54], "tip": "Shortens the breather between waves by this much."},
	"berserker": {"name": "Berserker", "icon": "rage", "rarity": "epic", "changes": [], "how": "percent1", "values": [0.008, 0.009, 0.01, 0.011, 0.012, 0.013, 0.014], "tip": "This share of all the damage the tower has taken this run is added to its own, up to 7 times its Damage."},
	"ultimate_crit": {"name": "Ultimate crit", "icon": "critcoin", "rarity": "epic", "changes": [], "how": "percent2", "needs_milestone": [14, 50], "values": [0.01, 0.0133, 0.0166, 0.02, 0.0233, 0.0266, 0.03], "tip": "Chance for ultimate weapon hits to be critical: Storm arc, Seekers, Spark mines, Reaper wave and Mire."},
	"area_of_effect": {"name": "Area of effect", "icon": "nuke", "rarity": "epic", "changes": [], "how": "percent", "needs_milestone": [20, 80], "values": [0.05, 0.08, 0.11, 0.14, 0.17, 0.2, 0.25], "tip": "More damage from Seekers, Land mines, Spark mines, Mire and the Ember bot."},
	"nuke": {"name": "Nuke", "locked": true, "icon": "nuke", "rarity": "epic", "changes": [], "how": "percent", "needs_milestone": [11, 10], "values": [0.25, 0.35, 0.45, 0.55, 0.65, 0.8, 1.0], "tip": "Once a run, press its button (or G): destroys this share of the enemies on the field, except Overlords and anything a Bulwark protects. The tower can't be hurt for 15 seconds after. Not during Intro sprint."},
}
# Orbs make value("orb_speed") turns a minute. The Workshop's are 60 m out, plus
# this share of any Range past that (our guess: Ciaran's text only says it's
# less than all of it). The Extra orb card's are at the edge of Range, until the
# adjuster moves them.
const TOWER_ORB_REACH := 60.0 * TOWER_METRE
const TOWER_ORB_FOLLOW := 0.5
const TOWER_EXTRA_ORB_MOST := 1.3 # times Range
const TOWER_EXTRA_ORB_STEP := 0.05 # of Range, for each press
const TOWER_EXTRA_ORB_DRAG := 0.05 # slower for each piece of More Extra orbs
const TOWER_MOONLET_SPEED := 3.9 # radians a second
# Shockwave: it reaches Shockwave size x Range. The text has no units, so that
# and how far it pushes are our guess.
const TOWER_SHOCK_PUSH := 15.0 * TOWER_METRE
const TOWER_SHOCK_FASTEST := 7.0 # seconds, whatever is added up
# The Wall: how far it is from the tower is our guess.
const TOWER_WALL_REACH := 13.0 * TOWER_METRE
const TOWER_WALL_SOONEST := 150.0 # seconds, whatever is added up
# Land mines. How long they wait and what a radius of 1 means are our guess.
const TOWER_LAND_MINE_WAIT := 10.0 # seconds, before Land mine decay research
const TOWER_LAND_MINE_UNIT := 10.0 * TOWER_METRE
const TOWER_LAND_MINES_MOST := 60 # lying about at once
const TOWER_SHOCK_SHOWN := 0.5 # seconds the ring takes to spread
const TOWER_ORB_SIZE := 11.0
const TOWER_SKIP_PAY := 1.1 # share of the last wave's cash and coins paid for a skipped one
const TOWER_SPRINT_JUMP := 10
const TOWER_RAY_WAIT := 11.0 # seconds between Death rays
const TOWER_RAY_WIDTH := 7.0
const TOWER_SUPER_TIME := 15.0
const TOWER_SUPER_REST := 30.0
const TOWER_REVIVE_HEALTH := 0.5 # of full health, from Second wind
const TOWER_DEMON_DAMAGE := 300.0
const TOWER_NUKE_GUARD := 15.0 # seconds the tower can't be hurt after a Nuke
const TOWER_BALANCE_CHANCE := 0.8 # Enemy balance: that a Drifter brings another
const TOWER_PLASMA_REACH := 20.0 # pixels outside the range ring where Plasma cannon fires
const TOWER_BERSERK_LIMIT := 7.0
const TOWER_BOSS_THORNS := 0.5 # share of Thorn damage that Overlords take
# Enemies, from Ciaran's table and screenshots. health, damage and speed multiply
# the wave's numbers; "cash" multiplies tower_enemy_cash(); "coins" is what each
# one drops, before bonuses. "chance" is the share of each wave's enemies, in
# percent, as [wave, value] points; Drifters are whatever is left over. "mass"
# is how hard it is to push back. "stop" is how far from the tower it stops (0
# means it comes right up), and "hit_time" the seconds between its hits if it
# isn't TOWER_HIT_TIME. "group" is normal, boss, elite or fleet: each arrives
# in its own way (tower_rules.gd, _begin_wave).
const TOWER_LATE_WAVES := 3 # an enemy still there this many waves after its own...
const TOWER_LATE_COINS := 0.5 # ...gives this share of its coins
const TOWER_ENEMIES := {
	"drifter": {"name": "Drifter", "group": "normal", "chance": [], "health": 1.0, "damage": 1.0, "speed": 1.0, "mass": 1.05, "size": 10.0, "cash": 1.0, "coins": 0, "stop": 0.0},
	"dart": {"name": "Dart", "group": "normal", "chance": [[1, 0.0], [2, 6.0], [50, 8.0], [114, 10.0], [226, 11.0], [250, 12.0], [451, 13.0], [502, 13.0], [525, 13.0]], "health": 1.0, "damage": 1.0, "speed": 1.0, "fast": true, "mass": 1.05, "size": 9.0, "cash": 1.5, "coins": 2, "stop": 0.0},
	"brute": {"name": "Brute", "group": "normal", "chance": [[4, 0.0], [5, 4.0], [50, 7.0], [114, 10.0], [226, 13.0], [250, 14.0], [451, 16.0], [502, 16.0], [525, 16.0]], "health": 5.0, "damage": 1.0, "speed": 0.6, "mass": 5.1, "size": 16.0, "cash": 3.0, "coins": 4, "stop": 0.0},
	"spitter": {"name": "Spitter", "group": "normal", "chance": [[10, 0.0], [11, 3.0], [50, 3.0], [114, 6.0], [226, 7.0], [250, 7.0], [451, 9.0], [502, 9.0], [525, 9.0]], "health": 1.0, "damage": 1.0, "speed": 1.2, "mass": 1.05, "size": 11.0, "cash": 1.5, "coins": 2, "stop": 120.0},
	"bulwark": {"name": "Bulwark", "group": "normal", "chance": [[79, 0.0], [80, 1.0], [500, 4.0]], "from_tier": 2, "health": 0.6, "damage": 1.0, "speed": 0.4, "mass": 2.1, "size": 13.0, "cash": 1.5, "coins": 3, "stop": 0.0},
	"leech": {"name": "Leech", "group": "elite", "health": 2.0, "damage": 1.0, "speed": 0.4, "mass": 200.0, "size": 15.0, "cash": 3.0, "coins": 4, "stop": 110.0},
	"splitter": {"name": "Splitter", "group": "elite", "health": 2.0, "damage": 0.5, "speed": 0.6, "mass": 200.0, "size": 17.0, "cash": 3.0, "coins": 4, "stop": 0.0},
	"lancer": {"name": "Lancer", "group": "elite", "health": 1.0, "damage": 2.0, "speed": 0.4, "mass": 500.0, "size": 14.0, "cash": 3.0, "coins": 4, "stop": 140.0, "hit_time": 30.0},
	"shard": {"name": "Shard", "group": "elite", "health": 1.0, "damage": 0.5, "speed": 0.6, "mass": 200.0, "size": 14.0, "cash": 0.0, "coins": 0, "stop": 0.0},
	"gremlin": {"name": "Gremlin", "group": "fleet", "health": 20.0, "damage": 0.0, "speed": 1.0, "fast": true, "mass": 1000.0, "size": 18.0, "cash": 3.0, "coins": 4, "stop": 0.0, "hit_time": 2.0, "escort": "dart"},
	"herald": {"name": "Herald", "group": "fleet", "health": 20.0, "damage": 0.0, "speed": 0.2, "mass": 1000.0, "size": 22.0, "cash": 3.0, "coins": 4, "stop": 130.0, "hit_time": 5.0, "escort": "brute"},
	"dynamo": {"name": "Dynamo", "group": "fleet", "health": 20.0, "damage": 1.0, "speed": 0.2, "mass": 1000.0, "size": 22.0, "cash": 3.0, "coins": 4, "stop": 130.0, "hit_time": 4.0, "escort": "spitter"},
	"boss": {"name": "Overlord", "group": "boss", "health": 20.0, "damage": 1.0, "speed": 0.4, "mass": 13.0, "size": 30.0, "cash": 5.0, "coins": 5, "stop": 0.0},
}
# Bulwarks: at most one a wave, then a rest of this many waves, by tier.
const TOWER_BULWARK_REST := [[1, 10], [4, 9], [7, 8], [10, 7]]
const TOWER_BULWARK_REACH := 80.0 # pixels its field covers...
const TOWER_BULWARK_BLOCK := 0.4 # ...and the share of damage it takes away
const TOWER_BULWARK_THORNS := 0.6 # ...or of Thorn damage
# Elites: chance in percent of one in a wave, from each wave on, shared equally
# by the three kinds; then the same for a second. Waves are for tier 1; each
# tier brings them 10% sooner.
const TOWER_ELITES := [[500, 1], [1000, 4], [1500, 9], [2000, 16], [3000, 25], [4000, 36], [5000, 49], [6000, 64], [7000, 81], [8000, 100]]
const TOWER_SECOND_ELITES := [[8000, 1], [9000, 4], [10000, 9], [11000, 16], [12000, 25], [13000, 36], [14000, 49], [15000, 64], [16000, 81], [17000, 100]]
const TOWER_ELITE_TIER := 0.9
const TOWER_LEECH_DRAIN := 0.02 # share of the tower's full health a Leech takes each second
const TOWER_SPLITTER_SPLITS := 4 # times a Splitter and its Shards break in two. The Shards have 1, 1/4, 1/9 and 1/16 of a Drifter's health
# Fleets: one of the three kinds with some escorts.
const TOWER_FLEET_WAVE := 15000 # the first on tier 1...
const TOWER_FLEET_SOONER := 250 # ...this much sooner on each tier...
const TOWER_FLEET_EVERY := 100 # ...and then this often
const TOWER_FLEET_ESCORTS := [10, 15]
const TOWER_FLEET_THORNS := 0.15 # share of Thorn damage they take, and it's of the health they have left
const TOWER_HERALD_REACH := 130.0
const TOWER_HERALD_BOOST := 1.15 # times the health with each pulse...
const TOWER_HERALD_PULSES := 8 # ...up to this many
const TOWER_HEAT := 1.04 # every hit an enemy lands makes its next one this much harder, except a Dynamo's
const TOWER_DYNAMO_GROWTH := 1.4 # each hit is this many times the last
# Most of each on screen at once. TOWER_ENEMY_LIMIT is for the normal ones.
const TOWER_BOSS_LIMIT := 10
const TOWER_ELITE_LIMIT := 20
const TOWER_ELITE_KIND_LIMIT := 8
const TOWER_BULWARK_LIMIT := 10
const TOWER_TABS := {"attack": "Attack", "defence": "Defence", "utility": "Utility"}
# Upgrades. Value = base + step x level, or a curve in TOWER_VALUES below.
# "cost" is cash in a run, growing by "growth" with each level bought, or by
# "rise" x (levels bought)^TOWER_CASH_POWER, which fits the prices in Ciaran's
# screenshots. Workshop prices are in TOWER_PRICES. "unlock" is the group of TOWER_UNLOCKS it needs.
# "format" is how the value is written (tower_value_text).
const TOWER_CASH_POWER := 2.82
const TOWER_UPGRADES := {
	"damage": {"tab": "attack", "name": "Damage", "max": 6000, "cost": 8.0, "rise": 0.02984, "format": "number", "tip": "Health each bolt takes off an enemy."},
	"attack_speed": {"tab": "attack", "name": "Attack speed", "base": 1.0, "step": 0.05, "max": 99, "cost": 12.0, "rise": 0.07643, "format": "per_second", "tip": "Shots fired each second."},
	"crit_chance": {"tab": "attack", "name": "Critical chance", "base": 0.01, "step": 0.01, "max": 79, "cost": 15.0, "rise": 0.04792, "format": "percent", "tip": "Chance for a shot to be critical and hit much harder."},
	"crit_factor": {"tab": "attack", "name": "Critical factor", "base": 1.2, "step": 0.1, "max": 150, "cost": 12.0, "rise": 0.03232, "format": "times", "tip": "How much harder a critical shot hits."},
	"range": {"tab": "attack", "name": "Range", "base": 140.0, "step": TOWER_METRE * 0.5, "unlock": "range", "max": 79, "cost": 5.0, "growth": 1.068, "format": "range", "tip": "How far the tower can shoot. It's the ring round the tower."},
	"damage_metre": {"tab": "attack", "name": "Damage / metre", "unlock": "range", "max": 200, "cost": 5.0, "growth": 1.068, "format": "per_metre", "tip": "Bolts hit harder the further away an enemy is. This is the extra for each whole metre: ×0.01 is 1% more a metre."},
	"multishot": {"tab": "attack", "name": "Multishot chance", "base": 0.0, "step": 0.005, "unlock": "multishot", "max": 99, "cost": 7.0, "growth": 1.04, "format": "percent", "tip": "Chance to shoot at several enemies at once. Multishot targets says how many."},
	"multishot_targets": {"tab": "attack", "name": "Multishot targets", "base": 2.0, "step": 1.0, "unlock": "multishot", "max": 7, "cost": 50.0, "growth": 3.0, "format": "number", "tip": "How many enemies a multishot shoots at, if enough are in range."},
	"rapid_chance": {"tab": "attack", "name": "Rapid fire chance", "base": 0.0, "step": 0.004, "unlock": "rapid", "max": 85, "cost": 10.0, "growth": 1.058, "format": "percent", "tip": "Chance with each shot to start Rapid fire, which makes the tower shoot 4 times as fast for a moment."},
	"rapid_time": {"tab": "attack", "name": "Rapid fire duration", "base": 0.6, "step": 0.05, "unlock": "rapid", "max": 99, "cost": 10.0, "growth": 1.058, "format": "short_time", "tip": "How long Rapid fire lasts."},
	"bounce_chance": {"tab": "attack", "name": "Bounce shot chance", "base": 0.0, "step": 0.008, "unlock": "bounce", "max": 85, "cost": 10.0, "growth": 1.058, "format": "percent", "tip": "Chance for a bolt that hits an enemy to bounce on to others nearby."},
	"bounce_targets": {"tab": "attack", "name": "Bounce shot targets", "base": 1.0, "step": 1.0, "unlock": "bounce", "max": 7, "cost": 100.0, "growth": 3.0, "format": "number", "tip": "How many more enemies a bouncing bolt can hit, one after another."},
	"bounce_range": {"tab": "attack", "name": "Bounce shot range", "base": TOWER_METRE * 2.0, "step": TOWER_METRE * 0.1, "unlock": "bounce", "max": 60, "cost": 10.0, "growth": 1.058, "format": "range", "tip": "How far a bolt can bounce from one enemy to the next."},
	"super_chance": {"tab": "attack", "name": "Super critical chance", "base": 0.0, "step": 0.002, "unlock": "super", "max": 100, "cost": 50.0, "growth": 1.08, "format": "percent", "tip": "Chance for a critical shot to be super critical and hit harder still."},
	"super_factor": {"tab": "attack", "name": "Super critical factor", "base": 1.2, "step": 0.1, "unlock": "super", "max": 120, "cost": 50.0, "growth": 1.08, "format": "times", "tip": "How much harder a super critical shot hits, on top of Critical factor."},
	"rend_chance": {"tab": "attack", "name": "Rend armour chance", "base": 0.001, "step": 0.001, "unlock": "rend", "max": 299, "cost": 100.0, "growth": 1.05, "format": "percent", "tip": "Chance with each bolt that hits to weaken the enemy's armour for good."},
	"rend_factor": {"tab": "attack", "name": "Rend armour factor", "base": 0.001, "step": 0.001, "unlock": "rend", "max": 299, "cost": 100.0, "growth": 1.05, "format": "per_metre", "tip": "Each time armour is weakened, bolts do this much more of their damage to that enemy. It adds up, until they do 8 times as much."},
	"health": {"tab": "defence", "name": "Health", "max": 6000, "cost": 8.0, "growth": 1.11, "format": "number", "tip": "How much damage the tower can take. The run ends at 0."},
	"regen": {"tab": "defence", "name": "Health regen", "max": 6000, "cost": 8.0, "growth": 1.11, "format": "per_second", "tip": "Health the tower repairs each second."},
	"defence": {"tab": "defence", "name": "Defence %", "base": 0.0, "step": 0.005, "unlock": "defence", "max": 99, "cost": 15.0, "growth": 1.12, "format": "percent", "tip": "Share of every hit that the tower ignores."},
	"defence_flat": {"tab": "defence", "name": "Defence absolute", "unlock": "defence", "max": 5000, "cost": 10.0, "growth": 1.11, "format": "number", "tip": "Taken off every hit, after Defence %. Stops small hits completely."},
	"thorns": {"tab": "defence", "name": "Thorn damage", "unlock": "thorns", "base": 0.0, "step": 0.01, "max": 99, "cost": 10.0, "rise": 0.015264, "format": "percent", "tip": "An enemy loses this share of its full health with each hit it lands on the tower, from close up or far away. Overlords lose half as much."},
	"life_steal": {"tab": "defence", "name": "Life steal", "unlock": "life_steal", "max": 80, "cost": 12.0, "growth": 1.072, "format": "percent2", "tip": "Share of the damage your bolts do that repairs the tower, even when it's more than the enemy had left."},
	"knockback": {"tab": "defence", "name": "Knockback chance", "base": 0.0, "step": 0.01, "unlock": "knockback", "max": 80, "cost": 20.0, "growth": 1.15, "format": "percent", "tip": "Chance for a hit to push the enemy away from the tower. Fleets and Lancers never move."},
	"knockback_force": {"tab": "defence", "name": "Knockback force", "base": 0.4, "step": 0.142, "unlock": "knockback", "max": 40, "cost": 20.0, "growth": 1.15, "format": "decimal", "tip": "How far Knockback pushes. Heavy enemies move less, and enemies get heavier after wave 525."},
	"orb_speed": {"tab": "defence", "name": "Orb speed", "base": 0.4, "step": 0.15, "unlock": "orbs", "max": 38, "cost": 30.0, "growth": 1.2, "format": "decimal", "tip": "How many times a minute orbs go round the tower. The Extra orb card's go this much faster too."},
	"orbs": {"tab": "defence", "name": "Orbs", "base": 0.0, "step": 1.0, "unlock": "orbs", "max": 4, "cost": 500.0, "growth": 4.0, "format": "number", "tip": "Orbs circle the tower and destroy ordinary enemies they touch, but not Overlords, elites, fleets or anything a Bulwark protects."},
	"shock_size": {"tab": "defence", "name": "Shockwave size", "base": 0.6, "step": 0.05, "unlock": "shock", "max": 35, "cost": 40.0, "growth": 1.2, "format": "decimal", "tip": "Every so often, a wave pushes everything near the tower away, except Overlords. It reaches this many times your Range."},
	"shock_time": {"tab": "defence", "name": "Shockwave frequency", "base": 20.0, "step": -0.15, "unlock": "shock", "max": 40, "cost": 40.0, "growth": 1.2, "format": "short_time", "tip": "Seconds between shockwaves. Never less than 7, whatever you add."},
	"mine_chance": {"tab": "defence", "name": "Land mine chance", "base": 0.0, "step": 0.006, "unlock": "land_mines", "max": 50, "cost": 40.0, "growth": 1.15, "format": "percent2", "tip": "Chance for a beaten enemy to leave a Land mine. It blows up when another comes near, or after a while by itself."},
	"mine_damage": {"tab": "defence", "name": "Land mine damage", "base": 1.0, "step": 0.1, "unlock": "land_mines", "max": 200, "cost": 40.0, "growth": 1.08, "format": "percent", "tip": "What a Land mine does to everything it catches, as a share of Damage. Critical and Super critical shots are averaged in."},
	"mine_radius": {"tab": "defence", "name": "Land mine radius", "base": 0.5, "step": 0.02, "unlock": "land_mines", "max": 50, "cost": 40.0, "growth": 1.15, "format": "decimal", "tip": "How far a Land mine reaches. 1 is 10 m."},
	"defy": {"tab": "defence", "name": "Defy death", "base": 0.0, "step": 0.004, "unlock": "defy", "max": 75, "cost": 100.0, "growth": 1.15, "format": "percent", "tip": "Chance to ignore a hit that would destroy the tower. It's tried before Energy shield and Second wind."},
	"wall_health": {"tab": "defence", "name": "Wall health", "base": 0.2, "step": 0.001, "unlock": "wall", "max": 1800, "cost": 200.0, "growth": 1.02, "format": "percent", "tip": "A Wall round the tower holds enemies back until it breaks. Its health is this share of the tower's."},
	"wall_rebuild": {"tab": "defence", "name": "Wall rebuild", "base": 1200.0, "step": -2.0, "unlock": "wall", "max": 300, "cost": 200.0, "growth": 1.05, "format": "seconds", "tip": "How long a broken Wall takes to come back. Then it pushes everything inside out. Never less than 150 seconds."},
	"cash_bonus": {"tab": "utility", "name": "Cash bonus", "unlock": "cash", "base": 1.0, "step": 0.01, "max": 149, "cost": 7.0, "growth": 1.058, "format": "times", "tip": "Multiplies the cash enemies drop and Cash / wave, but not Interest."},
	"wave_cash": {"tab": "utility", "name": "Cash / wave", "unlock": "cash", "base": 0.0, "step": 4.0, "max": 149, "cost": 12.0, "growth": 1.12, "format": "cash", "tip": "Cash paid each time you survive a wave, times Cash bonus. It counts towards that wave's Interest."},
	"coin_bonus": {"tab": "utility", "name": "Coins / kill", "unlock": "coins", "base": 1.0, "step": 0.01, "max": 149, "cost": 30.0, "growth": 1.15, "format": "times", "tip": "Multiplies the coins you earn from destroying enemies. Coins are kept after the run."},
	"wave_coins": {"tab": "utility", "name": "Coins / wave", "unlock": "coins", "base": 1.0, "step": 1.0, "max": 149, "cost": 40.0, "growth": 1.2, "format": "number", "tip": "Coins paid each time you survive a wave. The Total coin bonus multiplies them."},
	"free_attack": {"tab": "utility", "name": "Free attack upgrade", "unlock": "free", "base": 0.0, "step": 0.005, "max": 99, "cost": 20.0, "rise": 0.03489, "format": "percent", "tip": "Chance after each wave of a random Attack upgrade for nothing, for this run. It never picks one that\'s maxed. Waves that Wave skip skips count too."},
	"free_defence": {"tab": "utility", "name": "Free defence upgrade", "unlock": "free", "base": 0.0, "step": 0.005, "max": 99, "cost": 20.0, "rise": 0.03489, "format": "percent", "tip": "Chance after each wave of a random Defence upgrade for nothing, for this run. It never picks one that\'s maxed. Waves that Wave skip skips count too."},
	"free_utility": {"tab": "utility", "name": "Free utility upgrade", "unlock": "free", "base": 0.0, "step": 0.005, "max": 99, "cost": 20.0, "rise": 0.03489, "format": "percent", "tip": "Chance after each wave of a random Utility upgrade for nothing, for this run. It never picks one that\'s maxed. Waves that Wave skip skips count too."},
	"interest": {"tab": "utility", "name": "Interest / wave", "unlock": "interest", "base": 0.0, "step": 0.0006, "max": 99, "cost": 53.0, "rise": 0.02719, "format": "fine_percent", "tip": "Extra cash after each wave, as a share of what you've saved up. One wave pays $50 at most, until you research Max interest. The $ at the top turns bright green when you've reached the most."},
	"package_chance": {"tab": "utility", "name": "Package chance", "base": 0.06, "step": 0.004, "unlock": "recovery", "max": 60, "cost": 15.0, "growth": 1.058, "format": "percent", "tip": "Chance after each wave of a recovery package, which repairs the tower."},
	"recovery": {"tab": "utility", "name": "Package repair", "base": 0.14, "step": 0.004, "unlock": "recovery", "max": 300, "cost": 15.0, "growth": 1.058, "format": "percent", "tip": "Share of full health that a recovery package repairs."},
	"max_recovery": {"tab": "utility", "name": "Max recovery", "base": 1.5, "step": 0.03, "unlock": "recovery", "max": 500, "cost": 15.0, "growth": 1.058, "format": "times", "tip": "How far recovery packages can lift health, as a share of full health. Health regen and Life steal stop at full health."},
	"skip_attack": {"tab": "utility", "name": "Enemy attack level skip", "base": 0.0005, "step": 0.0005, "unlock": "skips", "max": 699, "cost": 50.0, "growth": 1.05, "format": "fine_percent", "tip": "After a wave, enemies' attack can stay at the same level. There's no luck in it: the share adds up, and each 100% skips one level. 50% skips every other wave."},
	"skip_health": {"tab": "utility", "name": "Enemy health level skip", "base": 0.0005, "step": 0.0005, "unlock": "skips", "max": 699, "cost": 50.0, "growth": 1.05, "format": "fine_percent", "tip": "After a wave, enemies' health can stay at the same level. There's no luck in it: the share adds up, and each 100% skips one level. 50% skips every other wave."},
}
# Workshop numbers looked up on websites, which agree with Ciaran's
# screenshots (sources and estimates in docs/TOWER_DESIGN.md).
# TOWER_VALUES: these four grow faster and faster. Up to level "until" the value
# is base + step x level + extra x (level / 100)^power; past that, "points" take over.
# "rows" lists every level from 0, then "step" is added for each one after.
const TOWER_VALUES := {
	"damage_metre": {"rows": [0.00000, 0.00079, 0.00158, 0.00235, 0.00311, 0.00385, 0.00459, 0.00531, 0.00603, 0.00673, 0.00742, 0.00810, 0.00877, 0.00943, 0.01008, 0.01072,
		0.01135, 0.01196, 0.01257, 0.01317, 0.01376, 0.01434, 0.01491, 0.01547, 0.01602, 0.01656, 0.01709, 0.01761, 0.01813, 0.01863, 0.01913, 0.01962,
		0.02010, 0.02057, 0.02104, 0.02149, 0.02194, 0.02238, 0.02281, 0.02323, 0.02365, 0.02406, 0.02446, 0.02485, 0.02524, 0.02562, 0.02599, 0.02636,
		0.02671, 0.02707, 0.02741, 0.02775, 0.02808, 0.02840, 0.02872, 0.02903, 0.02934, 0.02964, 0.02993, 0.03022, 0.03050, 0.03078, 0.03105, 0.03131,
		0.03157, 0.03182, 0.03207, 0.03231, 0.03254, 0.03277, 0.03300], "step": 0.0002},
	"damage": {"base": 3.12, "step": 2.8, "extra": 770.0, "power": 2.0, "until": 1000, "points": [[1000, 79800.0], [1100, 97550.0], [1200, 119740.0], [1300, 146600.0], [1400, 178270.0], [1500, 214840.0], [1600, 257990.0], [1700, 309860.0], [1800, 370860.0], [1900, 441240.0],
		[2000, 521190.0], [2100, 613220.0], [2200, 720920.0], [2300, 845270.0], [2400, 986890.0], [2500, 1.15e6], [2600, 1.33e6], [2700, 1.53e6], [2800, 1.77e6], [2900, 2.04e6],
		[3000, 2.34e6], [3100, 2.68e6], [3200, 3.07e6], [3300, 3.52e6], [3400, 4.02e6], [3500, 4.59e6], [3600, 5.24e6], [3700, 5.97e6], [3800, 6.82e6], [3900, 7.77e6],
		[4000, 8.85e6], [4100, 1.005e7], [4200, 1.142e7], [4300, 1.295e7], [4400, 1.466e7], [4500, 1.655e7], [4600, 1.864e7], [4700, 2.093e7], [4800, 2.342e7], [4900, 2.613e7],
		[5000, 2.905e7], [5100, 3.219e7], [5200, 3.556e7], [5300, 3.916e7], [5400, 4.299e7], [5500, 4.706e7], [5600, 5.137e7], [5700, 5.593e7], [5800, 6.074e7], [5900, 6.58e7],
		[6000, 7.111e7]]},
	"health": {"base": 5.0, "step": 5.0, "extra": 21055.0, "power": 2.7, "until": 100, "points": [[100, 21560.0], [200, 143010.0], [300, 431240.0], [400, 943900.0], [500, 1730000.0], [600, 2850000.0], [700, 4330000.0], [800, 6230000.0], [900, 8590000.0], [1000, 11440000.0],
		[1100, 14830000.0], [1200, 18790000.0], [1300, 23360000.0], [1400, 28580000.0], [1500, 34480000.0], [1600, 41100000.0], [1700, 48480000.0], [1800, 56630000.0], [1900, 65610000.0], [2000, 75440000.0],
		[2100, 86150000.0], [2200, 97780000.0], [2300, 110350000.0], [2400, 123890000.0], [2500, 138450000.0], [2600, 154040000.0], [2700, 170700000.0], [2800, 188460000.0], [2900, 207340000.0], [3000, 227370000.0],
		[3100, 248590000.0], [3200, 271010000.0], [3300, 294680000.0], [3400, 319610000.0], [3500, 345840000.0], [3600, 373390000.0], [3700, 402290000.0], [3800, 432560000.0], [3900, 464240000.0], [4000, 497340000.0],
		[4100, 531900000.0], [4200, 567940000.0], [4300, 605490000.0], [4400, 644560000.0], [4500, 685200000.0], [4600, 727420000.0], [4700, 771250000.0], [4800, 816720000.0], [4900, 863840000.0], [5000, 912650000.0],
		[5100, 1120000000.0], [5200, 1370000000.0], [5300, 1680000000.0], [5400, 2050000000.0], [5500, 2500000000.0], [5600, 3050000000.0], [5700, 3720000000.0], [5800, 4530000000.0], [5900, 5520000000.0], [6000, 6710000000.0]]},
	"regen": {"base": 0.0, "step": 0.04, "extra": 265.0, "power": 2.4, "until": 100, "points": [[100, 269.0], [200, 1410.0], [300, 3870.0], [400, 9020.0], [500, 17680.0], [600, 40560.0], [700, 120370.0], [800, 300090.0], [900, 619260.0], [1000, 1120000.0],
		[1100, 1820000.0], [1200, 2780000.0], [1300, 4020000.0], [1400, 5580000.0], [1500, 7480000.0], [1600, 9760000.0], [1700, 12460000.0], [1800, 15590000.0], [1900, 19210000.0], [2000, 23320000.0],
		[2100, 27980000.0], [2200, 33190000.0], [2300, 39010000.0], [2400, 45440000.0], [2500, 52530000.0], [2600, 60300000.0], [2700, 68780000.0], [2800, 78000000.0], [2900, 87980000.0], [3000, 98770000.0],
		[3100, 110370000.0], [3200, 122820000.0], [3300, 136160000.0], [3400, 150400000.0], [3500, 165570000.0], [3600, 181700000.0], [3700, 198820000.0], [3800, 216950000.0], [3900, 236120000.0], [4000, 256360000.0],
		[4100, 277700000.0], [4200, 300150000.0], [4300, 323750000.0], [4400, 348530000.0], [4500, 374500000.0], [4600, 401690000.0], [4700, 430140000.0], [4800, 459860000.0], [4900, 490880000.0], [5000, 523230000.0],
		[5100, 707800000.0], [5200, 956200000.0], [5300, 1290000000.0], [5400, 1740000000.0], [5500, 2340000000.0], [5600, 3150000000.0], [5700, 4220000000.0], [5800, 5670000000.0], [5900, 7600000000.0], [6000, 10170000000.0]]},
	"defence_flat": {"base": 0.0, "step": 1.0, "extra": 920.0, "power": 2.861, "until": 100, "points": [[100, 1020.0], [200, 5990.0], [300, 17160.0], [400, 38390.0], [500, 74220.0], [600, 126840.0], [700, 198060.0], [800, 289480.0], [900, 402570.0], [1000, 538720.0],
		[1100, 699240.0], [1200, 885360.0], [1300, 1100000.0], [1400, 1340000.0], [1500, 1620000.0], [1600, 1940000.0], [1700, 2300000.0], [1800, 2700000.0], [1900, 3140000.0], [2000, 3650000.0],
		[2100, 4210000.0], [2200, 4840000.0], [2300, 5530000.0], [2400, 6290000.0], [2500, 7130000.0], [2600, 8040000.0], [2700, 9070000.0], [2800, 10220000.0], [2900, 11500000.0], [3000, 12920000.0],
		[3100, 14500000.0], [3200, 16230000.0], [3300, 18120000.0], [3400, 20190000.0], [3500, 22430000.0], [3600, 24850000.0], [3700, 27450000.0], [3800, 30250000.0], [3900, 33240000.0], [4000, 36440000.0],
		[4100, 39830000.0], [4200, 43430000.0], [4300, 47250000.0], [4400, 51280000.0], [4500, 55530000.0], [4600, 60010000.0], [4700, 64710000.0], [4800, 69640000.0], [4900, 74810000.0], [5000, 80210000.0]]},
	"life_steal": {"rows": [0.0, 0.0010, 0.0020, 0.0029, 0.0039, 0.0048, 0.0057, 0.0067, 0.0075, 0.0084, 0.0093, 0.0102, 0.0110, 0.0118, 0.0126, 0.0134, 0.0142, 0.0150, 0.0158, 0.0165,
		0.0173, 0.0180, 0.0187, 0.0194, 0.0201, 0.0208, 0.0215, 0.0222, 0.0228, 0.0235, 0.0241, 0.0247, 0.0253, 0.0259, 0.0265, 0.0271, 0.0277, 0.0282, 0.0288, 0.0293,
		0.0299, 0.0304, 0.0309, 0.0314, 0.0319, 0.0324, 0.0329, 0.0333, 0.0338, 0.0343, 0.0347, 0.0351, 0.0356, 0.0360, 0.0364, 0.0368, 0.0372, 0.0376, 0.0380, 0.0383,
		0.0387, 0.0391, 0.0394, 0.0398, 0.0401, 0.0404, 0.0408, 0.0411, 0.0414, 0.0417, 0.0420, 0.0423, 0.0426, 0.0428, 0.0431, 0.0434, 0.0436, 0.0439, 0.0441, 0.0444,
		0.0446], "step": 0.0},
}
# Coins for each level: [level, coins], with a smooth curve between. An "early"
# one starts at "first" and climbs by slope x (level - 1) + rise x (level - 1)^power
# up to level 100. Damage, Attack speed, Critical chance, Range, Multishot, Rapid fire, Bounce shot, Super critical chance, Defence %, Thorn damage, Life steal, Knockback, Orbs, Shockwave, Land mines and Defy death are every row of
# Ciaran's tables. His Critical factor table has every 10th; the rest fit its totals. So do those of Land mine damage past level 50, and the Wall's. The prices of Damage, Health and Health regen jump at the
# start of each hundred past 5000, which is what the running totals show.
const TOWER_PRICES := {
	"damage": {"first": 30.0, "slope": 23.1, "rise": 1.9, "power": 2.312865, "points": [[100, 80730.0], [200, 643070.0], [300, 1.59e6], [400, 3.03e6], [500, 5e6], [600, 7.52e6], [700, 1.061e7], [800, 1.432e7], [900, 1.864e7], [1000, 2.36e7],
		[1100, 2.921e7], [1200, 3.55e7], [1300, 4.247e7], [1400, 5.014e7], [1500, 5.853e7], [1600, 6.763e7], [1700, 7.747e7], [1800, 8.805e7], [1900, 9.939e7], [2000, 1.1149e8],
		[2100, 1.2436e8], [2200, 1.3802e8], [2300, 1.5248e8], [2400, 1.6773e8], [2500, 1.8379e8], [2600, 2.0067e8], [2700, 2.1837e8], [2800, 2.3691e8], [2900, 2.5628e8], [3000, 2.7651e8],
		[3100, 2.9758e8], [3200, 3.1952e8], [3300, 3.4232e8], [3400, 3.6599e8], [3500, 3.9055e8], [3600, 4.1599e8], [3700, 4.4232e8], [3800, 4.6955e8], [3900, 4.9769e8], [4000, 5.2673e8],
		[4100, 5.5669e8], [4200, 5.8756e8], [4300, 6.1937e8], [4400, 6.521e8], [4500, 6.8577e8], [4600, 7.2038e8], [4700, 7.5593e8], [4800, 7.9244e8], [4900, 8.299e8], [5000, 8.6832e8],
		[5001, 1.73664e9], [5100, 1.82e9], [5101, 3.64e9], [5200, 3.79e9], [5201, 7.58e9], [5300, 7.92e9], [5301, 1.584e10], [5400, 1.651e10], [5401, 4.1275e10], [5500, 4.3e10],
		[5501, 1.075e11], [5600, 1.1193e11], [5601, 2.79825e11], [5700, 2.9114e11], [5701, 7.2785e11], [5800, 7.5676e11], [5801, 1.8919e12], [5900, 1.97e12], [5901, 4.925e12], [6000, 5.1e12]]},
	"health": {"first": 30.0, "slope": 23.1, "rise": 1.9, "power": 2.302899, "points": [[100, 77220.0], [200, 610350.0], [300, 1500000.0], [400, 2860000.0], [500, 4700000.0], [600, 7050000.0], [700, 9940000.0], [800, 13390000.0], [900, 17410000.0], [1000, 22030000.0],
		[1100, 27240000.0], [1200, 33080000.0], [1300, 39540000.0], [1400, 46640000.0], [1500, 54400000.0], [1600, 62820000.0], [1700, 71920000.0], [1800, 81700000.0], [1900, 92170000.0], [2000, 103330000.0],
		[2100, 115210000.0], [2200, 127810000.0], [2300, 141130000.0], [2400, 155180000.0], [2500, 169970000.0], [2600, 185500000.0], [2700, 201790000.0], [2800, 218840000.0], [2900, 236660000.0], [3000, 255240000.0],
		[3100, 274610000.0], [3200, 294750000.0], [3300, 315690000.0], [3400, 337420000.0], [3500, 359960000.0], [3600, 383300000.0], [3700, 407450000.0], [3800, 432420000.0], [3900, 458200000.0], [4000, 484820000.0],
		[4100, 512270000.0], [4200, 540550000.0], [4300, 569670000.0], [4400, 599640000.0], [4500, 630460000.0], [4600, 662130000.0], [4700, 694660000.0], [4800, 728060000.0], [4900, 762320000.0], [5000, 797450000.0],
		[5001, 1594900000.0], [5100, 1670000000.0], [5101, 3340000000.0], [5200, 3480000000.0], [5201, 6960000000.0], [5300, 7260000000.0], [5301, 14520000000.0], [5400, 15150000000.0], [5401, 37875000000.0], [5500, 39450000000.0],
		[5501, 98625000000.0], [5600, 102670000000.0], [5601, 256675000000.0], [5700, 267020000000.0], [5701, 667550000000.0], [5800, 693950000000.0], [5801, 1734875000000.0], [5900, 1800000000000.0], [5901, 4500000000000.0], [6000, 4680000000000.0]]},
	"regen": {"first": 30.0, "slope": 23.1, "rise": 1.9, "power": 2.302899, "points": [[100, 77220], [200, 610350], [300, 1500000], [400, 2860000], [500, 4700000], [600, 7050000], [700, 9940000], [800, 13390000], [900, 17410000], [1000, 22030000],
		[1100, 27240000], [1200, 33080000], [1300, 39540000], [1400, 46640000], [1500, 54400000], [1600, 62820000], [1700, 71920000], [1800, 81700000], [1900, 92170000], [2000, 103330000],
		[2100, 115210000], [2200, 127810000], [2300, 141130000], [2400, 155180000], [2500, 169970000], [2600, 185500000], [2700, 201790000], [2800, 218840000], [2900, 236660000], [3000, 255240000],
		[3100, 274610000], [3200, 294750000], [3300, 315690000], [3400, 337420000], [3500, 359960000], [3600, 383300000], [3700, 407450000], [3800, 432420000], [3900, 458200000], [4000, 484820000],
		[4100, 512270000], [4200, 540550000], [4300, 569670000], [4400, 599640000], [4500, 630460000], [4600, 662130000], [4700, 694660000], [4800, 728060000], [4900, 762320000], [5000, 797450000],
		[5001, 1196175000], [5100, 1250000000], [5101, 1875000000], [5200, 1960000000], [5201, 2940000000], [5300, 3060000000], [5301, 4590000000], [5400, 4790000000], [5401, 9580000000], [5500, 9990000000],
		[5501, 19980000000], [5600, 20790000000], [5601, 41580000000], [5700, 43260000000], [5701, 86520000000], [5800, 89940000000], [5801, 179880000000], [5900, 186860000000], [5901, 373720000000], [6000, 388000000000]]},
	"defence_flat": {"first": 50.0, "rise": 2.4289, "power": 2.256, "points": [[100, 77240], [200, 610390], [300, 1500000], [400, 2860000], [500, 4700000], [600, 7050000], [700, 9940000], [800, 13390000], [900, 17410000], [1000, 22030000],
		[1100, 27240000], [1200, 33080000], [1300, 39540000], [1400, 46640000], [1500, 54400000], [1600, 62820000], [1700, 71920000], [1800, 81700000], [1900, 92170000], [2000, 103330000],
		[2100, 115210000], [2200, 127810000], [2300, 141130000], [2400, 155180000], [2500, 169970000], [2600, 185500000], [2700, 201790000], [2800, 218840000], [2900, 236660000], [3000, 255240000],
		[3100, 274610000], [3200, 294750000], [3300, 315690000], [3400, 337420000], [3500, 359960000], [3600, 383300000], [3700, 407450000], [3800, 432420000], [3900, 458200000], [4000, 484820000],
		[4100, 512270000], [4200, 540550000], [4300, 569670000], [4400, 599640000], [4500, 630460000], [4600, 662130000], [4700, 694660000], [4800, 728060000], [4900, 762320000], [5000, 797450000]]},
	"attack_speed": {"points": [[1, 30], [2, 56], [3, 92], [4, 140], [5, 200], [6, 274], [7, 363], [8, 467], [9, 588], [10, 725], [11, 879], [12, 1050], [13, 1240], [14, 1450], [15, 1680],
		[16, 1920], [17, 2190], [18, 2470], [19, 2780], [20, 3110], [21, 3450], [22, 3820], [23, 4210], [24, 4620], [25, 5060], [26, 5510], [27, 5990], [28, 6490], [29, 7010], [30, 7560],
		[31, 8130], [32, 8720], [33, 9340], [34, 9980], [35, 10640], [36, 11330], [37, 12050], [38, 12780], [39, 13550], [40, 14330], [41, 15150], [42, 15980], [43, 16850], [44, 17730], [45, 18650],
		[46, 19590], [47, 20560], [48, 21550], [49, 22570], [50, 23610], [51, 25430], [52, 26560], [53, 27720], [54, 28900], [55, 30120], [56, 31360], [57, 32630], [58, 33930], [59, 35260], [60, 36620],
		[61, 38010], [62, 39420], [63, 40870], [64, 42340], [65, 43840], [66, 45370], [67, 46940], [68, 48530], [69, 50150], [70, 51800], [71, 53480], [72, 55190], [73, 56930], [74, 58700], [75, 60500],
		[76, 65450], [77, 67410], [78, 69400], [79, 71420], [80, 73470], [81, 75560], [82, 77680], [83, 79830], [84, 82010], [85, 84230], [86, 86480], [87, 88760], [88, 91080], [89, 93430], [90, 95810],
		[91, 98230], [92, 100680], [93, 103170], [94, 105690], [95, 108240], [96, 110830], [97, 113450], [98, 116110], [99, 118800]]},
	"crit_chance": {"points": [[1, 50], [2, 76], [3, 109], [4, 153], [5, 206], [6, 271], [7, 349], [8, 439], [9, 542], [10, 659], [11, 790], [12, 935], [13, 1100], [14, 1270], [15, 1460],
		[16, 1670], [17, 1890], [18, 2130], [19, 2390], [20, 2660], [21, 2950], [22, 3260], [23, 3580], [24, 3930], [25, 4290], [26, 4670], [27, 5060], [28, 5480], [29, 5920], [30, 6370],
		[31, 6840], [32, 7330], [33, 7850], [34, 8380], [35, 8930], [36, 9500], [37, 10090], [38, 10700], [39, 11330], [40, 11990], [41, 12660], [42, 13350], [43, 14070], [44, 14810], [45, 15560],
		[46, 16340], [47, 17140], [48, 17960], [49, 18810], [50, 19670], [51, 21170], [52, 22110], [53, 23070], [54, 24050], [55, 25060], [56, 26080], [57, 27140], [58, 28210], [59, 29310], [60, 30430],
		[61, 31580], [62, 32750], [63, 33940], [64, 35160], [65, 36400], [66, 37660], [67, 38950], [68, 40270], [69, 41610], [70, 42970], [71, 44360], [72, 45770], [73, 47210], [74, 48670], [75, 50160],
		[76, 54260], [77, 55870], [78, 57520], [79, 59180]]},
	"crit_factor": {"points": [[1, 50], [2, 73], [3, 103], [4, 142], [5, 189], [6, 247], [7, 317], [8, 397], [9, 489], [10, 593], [11, 708], [12, 834], [13, 973], [14, 1125], [15, 1289],
		[16, 1458], [17, 1647], [18, 1841], [19, 2055], [20, 2280], [21, 2518], [22, 2776], [23, 3047], [24, 3331], [25, 3634], [26, 3943], [27, 4272], [28, 4613], [29, 4967], [30, 5340],
		[31, 5729], [32, 6132], [33, 6553], [34, 6988], [35, 7435], [36, 7901], [37, 8387], [38, 8879], [39, 9397], [40, 9920], [41, 10474], [42, 11033], [43, 11619], [44, 12211], [45, 12829],
		[46, 13460], [47, 14110], [48, 14773], [49, 15455], [50, 16150], [51, 17378], [52, 18132], [53, 18906], [54, 19692], [55, 20504], [56, 21329], [57, 22173], [58, 23036], [59, 23918], [60, 24820],
		[61, 25744], [62, 26681], [63, 27643], [64, 28618], [65, 29613], [66, 30627], [67, 31666], [68, 32718], [69, 33790], [70, 34880], [71, 35991], [72, 37121], [73, 38270], [74, 39439], [75, 40627],
		[76, 43928], [77, 45220], [78, 46531], [79, 47861], [80, 49210], [81, 50587], [82, 51983], [83, 53399], [84, 54833], [85, 56293], [86, 57772], [87, 59271], [88, 60795], [89, 62338], [90, 63900],
		[91, 65490], [92, 67100], [93, 68735], [94, 70390], [95, 72063], [96, 73763], [97, 75481], [98, 77225], [99, 78988], [100, 80750], [101, 534885], [110, 646850], [111, 5282051], [120, 6280000], [121, 67327524],
		[130, 88280000], [131, 1208404315], [140, 1410000000], [141, 22854243327], [150, 26240000000]]},
	"range": {"points": [[1, 50], [2, 78], [3, 114], [4, 160], [5, 217], [6, 285], [7, 366], [8, 461], [9, 569], [10, 691], [11, 828], [12, 980], [13, 1150], [14, 1330], [15, 1530],
		[16, 1740], [17, 1980], [18, 2230], [19, 2490], [20, 2780], [21, 3080], [22, 3400], [23, 3740], [24, 4090], [25, 4470], [26, 4860], [27, 5270], [28, 5710], [29, 6160], [30, 6630],
		[31, 7120], [32, 7630], [33, 8160], [34, 8710], [35, 9290], [36, 9880], [37, 10490], [38, 11130], [39, 11780], [40, 12460], [41, 13160], [42, 13880], [43, 14620], [44, 15380], [45, 16170],
		[46, 16980], [47, 17810], [48, 18660], [49, 19530], [50, 20430], [51, 21990], [52, 22960], [53, 23950], [54, 24970], [55, 26010], [56, 27080], [57, 28170], [58, 29280], [59, 30420], [60, 31590],
		[61, 32780], [62, 33990], [63, 35220], [64, 36490], [65, 37770], [66, 39090], [67, 40420], [68, 41790], [69, 43170], [70, 44590], [71, 46030], [72, 47490], [73, 48980], [74, 50500], [75, 52040],
		[76, 56290], [77, 57960], [78, 59670], [79, 61400]]},
	"damage_metre": {"points": [[1, 50], [2, 78], [3, 114], [4, 160], [5, 217], [6, 285], [7, 366], [8, 461], [9, 569], [10, 691], [11, 828], [12, 980], [13, 1150], [14, 1330], [15, 1530],
		[16, 1740], [17, 1980], [18, 2230], [19, 2490], [20, 2780], [21, 3080], [22, 3400], [23, 3740], [24, 4090], [25, 4470], [26, 4860], [27, 5270], [28, 5710], [29, 6160], [30, 6630],
		[31, 7120], [32, 7630], [33, 8160], [34, 8710], [35, 9290], [36, 9880], [37, 10490], [38, 11130], [39, 11780], [40, 12460], [41, 13160], [42, 13880], [43, 14620], [44, 15380], [45, 16170],
		[46, 16980], [47, 17810], [48, 18660], [49, 19530], [50, 20430], [51, 21990], [52, 22960], [53, 23950], [54, 24970], [55, 26010], [56, 27080], [57, 28170], [58, 29280], [59, 30420], [60, 31590],
		[61, 32780], [62, 33990], [63, 35220], [64, 36490], [65, 37770], [66, 39090], [67, 40420], [68, 41790], [69, 43170], [70, 44590], [71, 46030], [72, 47490], [73, 48980], [74, 50500], [75, 52040],
		[76, 56290], [77, 57960], [78, 59670], [79, 61400], [80, 63150], [90, 82270], [100, 104250], [101, 461400], [110, 558080], [111, 2852000], [120, 3390000], [121, 20790000], [130, 27320000], [131, 166800000], [140, 193700000],
		[141, 1178000000], [150, 1360000000], [151, 9594000000], [160, 10930000000], [161, 66510000000], [170, 75200000000], [171, 459800000000], [180, 621080000000], [181, 3774000000000], [190, 4210000000000], [191, 25560000000000], [200, 28360000000000]]},
	"multishot": {"points": [[1, 60], [2, 103], [3, 156], [4, 220], [5, 299], [6, 392], [7, 501], [8, 627], [9, 770], [10, 932], [11, 1110], [12, 1310], [13, 1540], [14, 1780], [15, 2040],
		[16, 2330], [17, 2640], [18, 2970], [19, 3320], [20, 3700], [21, 4100], [22, 4530], [23, 4980], [24, 5450], [25, 5960], [26, 6490], [27, 7040], [28, 7620], [29, 8230], [30, 8860],
		[31, 9530], [32, 10220], [33, 10940], [34, 11680], [35, 12460], [36, 13260], [37, 14100], [38, 14960], [39, 15850], [40, 16770], [41, 17730], [42, 18710], [43, 19720], [44, 20770], [45, 21840],
		[46, 22950], [47, 24090], [48, 25260], [49, 26460], [50, 27700], [51, 29830], [52, 31170], [53, 32540], [54, 33950], [55, 35390], [56, 36860], [57, 38370], [58, 39910], [59, 41490], [60, 43100],
		[61, 44750], [62, 46440], [63, 48160], [64, 49910], [65, 51710], [66, 53530], [67, 55400], [68, 57300], [69, 59240], [70, 61210], [71, 63220], [72, 65270], [73, 67360], [74, 69480], [75, 71650],
		[76, 77540], [77, 79890], [78, 82280], [79, 84710], [80, 87180], [81, 89690], [82, 92240], [83, 94830], [84, 97460], [85, 100140], [86, 102860], [87, 105610], [88, 108410], [89, 111250], [90, 114140],
		[91, 117060], [92, 120030], [93, 123040], [94, 126090], [95, 129190], [96, 132320], [97, 135510], [98, 138730], [99, 142000]]},
	"rapid_chance": {"points": [[1, 120], [2, 183], [3, 257], [4, 343], [5, 444], [6, 560], [7, 693], [8, 845], [9, 1010], [10, 1200], [11, 1410], [12, 1650], [13, 1900], [14, 2170], [15, 2470],
		[16, 2790], [17, 3140], [18, 3510], [19, 3900], [20, 4320], [21, 4760], [22, 5230], [23, 5730], [24, 6250], [25, 6810], [26, 7380], [27, 7990], [28, 8630], [29, 9290], [30, 9980],
		[31, 10700], [32, 11450], [33, 12240], [34, 13050], [35, 13890], [36, 14760], [37, 15660], [38, 16600], [39, 17560], [40, 18560], [41, 19590], [42, 20650], [43, 21750], [44, 22870], [45, 24030],
		[46, 25230], [47, 26460], [48, 27720], [49, 29010], [50, 30340], [51, 32650], [52, 34090], [53, 35570], [54, 37080], [55, 38630], [56, 40210], [57, 41830], [58, 43490], [59, 45190], [60, 46920],
		[61, 48690], [62, 50500], [63, 52340], [64, 54230], [65, 56150], [66, 58110], [67, 60110], [68, 62150], [69, 64220], [70, 66340], [71, 68500], [72, 70690], [73, 72930], [74, 75200], [75, 77520],
		[76, 83860], [77, 86380], [78, 88940], [79, 91540], [80, 94180], [81, 96870], [82, 99600], [83, 102370], [84, 105190], [85, 108050], [86, 110950], [87, 113900], [88, 116900], [89, 119930], [90, 123020],
		[91, 126140], [92, 129310], [93, 132530], [94, 135790], [95, 139100], [96, 142450], [97, 145850], [98, 149300], [99, 152790]]},
	"bounce_chance": {"points": [[1, 200], [2, 279], [3, 368], [4, 472], [5, 591], [6, 728], [7, 884], [8, 1060], [9, 1260], [10, 1480], [11, 1720], [12, 1990], [13, 2280], [14, 2590], [15, 2940],
		[16, 3310], [17, 3700], [18, 4130], [19, 4580], [20, 5060], [21, 5570], [22, 6110], [23, 6680], [24, 7290], [25, 7920], [26, 8580], [27, 9280], [28, 10010], [29, 10780], [30, 11570],
		[31, 12400], [32, 13270], [33, 14170], [34, 15100], [35, 16070], [36, 17080], [37, 18120], [38, 19200], [39, 20320], [40, 21470], [41, 22660], [42, 23890], [43, 25150], [44, 26450], [45, 27800],
		[46, 29180], [47, 30600], [48, 32060], [49, 33560], [50, 35100], [51, 37780], [52, 39450], [53, 41160], [54, 42910], [55, 44710], [56, 46550], [57, 48430], [58, 50350], [59, 52320], [60, 54330],
		[61, 56390], [62, 58490], [63, 60640], [64, 62830], [65, 65070], [66, 67350], [67, 69670], [68, 72050], [69, 74460], [70, 76930], [71, 79440], [72, 82000], [73, 84600], [74, 87260], [75, 89960],
		[76, 97340], [77, 100270], [78, 103260], [79, 106290], [80, 109380], [81, 112520], [82, 115700], [83, 118940], [84, 122240], [85, 125580]]},
	"bounce_targets": {"points": [[1, 700], [2, 3000], [3, 12000], [4, 25000], [5, 80000], [6, 200000], [7, 650000]]},
	"bounce_range": {"points": [[1, 200], [2, 279], [3, 368], [4, 472], [5, 591], [6, 728], [7, 884], [8, 1060], [9, 1260], [10, 1480], [11, 1720], [12, 1990], [13, 2280], [14, 2590], [15, 2940],
		[16, 3310], [17, 3700], [18, 4130], [19, 4580], [20, 5060], [21, 5570], [22, 6110], [23, 6680], [24, 7290], [25, 7920], [26, 8580], [27, 9280], [28, 10010], [29, 10780], [30, 11570],
		[31, 12400], [32, 13270], [33, 14170], [34, 15100], [35, 16070], [36, 17080], [37, 18120], [38, 19200], [39, 20320], [40, 21470], [41, 226580], [42, 238860], [43, 251510], [44, 2650000], [45, 2780000],
		[46, 2920000], [47, 33660000], [48, 35260000], [49, 36910000], [50, 424670000], [51, 457100000], [52, 477300000], [53, 5980000000], [54, 6230000000], [55, 77900000000], [56, 81100000000], [57, 84380000000], [58, 1140000000000], [59, 1190000000000], [60, 1230000000000]]},
	"super_chance": {"points": [[1, 50000], [2, 125010], [3, 200230], [4, 277070], [5, 359810], [6, 457720], [7, 587580], [8, 776320], [9, 1060000], [10, 1510000], [11, 2180000], [12, 3190000],
		[13, 4650000], [14, 6720000], [15, 9600000], [16, 13510000], [17, 18730000], [18, 25580000], [19, 34420000], [20, 45700000], [21, 59880000], [22, 77540000], [23, 99300000], [24, 125850000],
		[25, 157990000], [26, 196570000], [27, 242560000], [28, 297010000], [29, 361090000], [30, 436050000], [31, 523280000], [32, 624270000], [33, 740650000], [34, 874170000], [35, 1030000000], [36, 1200000000],
		[37, 1400000000], [38, 1620000000], [39, 1870000000], [40, 2150000000], [41, 2470000000], [42, 2820000000], [43, 3210000000], [44, 3640000000], [45, 4120000000], [46, 4660000000], [47, 5240000000], [48, 5890000000],
		[49, 6600000000], [50, 7370000000], [51, 8470000000], [52, 9420000000], [53, 10470000000], [54, 11600000000], [55, 12830000000], [56, 14170000000], [57, 15610000000], [58, 17180000000], [59, 18870000000], [60, 20700000000],
		[61, 22660000000], [62, 24780000000], [63, 27050000000], [64, 29490000000], [65, 32110000000], [66, 34910000000], [67, 37910000000], [68, 41120000000], [69, 44550000000], [70, 48200000000], [71, 52090000000], [72, 56240000000],
		[73, 60650000000], [74, 65340000000], [75, 70320000000], [76, 79390000000], [77, 85270000000], [78, 91510000000], [79, 98110000000], [80, 105100000000], [81, 112490000000], [82, 120290000000], [83, 128530000000], [84, 137220000000],
		[85, 146390000000], [86, 156050000000], [87, 166230000000], [88, 176930000000], [89, 188200000000], [90, 200040000000], [91, 212480000000], [92, 225540000000], [93, 239250000000], [94, 253640000000], [95, 268720000000], [96, 284520000000],
		[97, 301070000000], [98, 318400000000], [99, 336530000000], [100, 355490000000]]},
	"super_factor": {"points": [[1, 30000], [2, 78600], [3, 125800], [4, 174100], [5, 226200], [6, 287700], [7, 369300], [8, 487900], [9, 662300], [10, 847800], [11, 1113000], [12, 1556000],
		[13, 2184000], [14, 3051000], [15, 4227000], [16, 5779000], [17, 7793000], [18, 10360000], [19, 13590000], [20, 17600000], [21, 22510000], [22, 28660000], [23, 36150000], [24, 45170000],
		[25, 55940000], [26, 68700000], [27, 83710000], [28, 101200000], [29, 121600000], [30, 145090000], [31, 171600000], [32, 202500000], [33, 238000000], [34, 278400000], [35, 325300000], [36, 375800000],
		[37, 434900000], [38, 499400000], [39, 572000000], [40, 652710000], [41, 742600000], [42, 841300000], [43, 950900000], [44, 1071000000], [45, 1204000000], [46, 1354000000], [47, 1513000000], [48, 1690000000],
		[49, 1883000000], [50, 2090000000], [51, 2383000000], [52, 2633000000], [53, 2909000000], [54, 3205000000], [55, 3525000000], [56, 3872000000], [57, 4243000000], [58, 4645000000], [59, 5076000000], [60, 5540000000],
		[61, 6033000000], [62, 6566000000], [63, 7133000000], [64, 7740000000], [65, 8388000000], [66, 9077000000], [67, 9811000000], [68, 10590000000], [69, 11420000000], [70, 12300000000], [71, 13240000000], [72, 14230000000],
		[73, 15280000000], [74, 16400000000], [75, 17580000000], [76, 19770000000], [77, 21150000000], [78, 22610000000], [79, 24140000000], [80, 25760000000], [81, 30180000000], [82, 34270000000], [83, 38860000000], [84, 43990000000],
		[85, 49730000000], [86, 56130000000], [87, 63270000000], [88, 71220000000], [89, 80060000000], [90, 89880000000], [91, 210900000000], [92, 238900000000], [93, 270300000000], [94, 305400000000], [95, 344600000000], [96, 388300000000],
		[97, 437100000000], [98, 491400000000], [99, 551800000000], [100, 618840000000], [101, 1559000000000], [102, 1756000000000], [103, 1975000000000], [104, 2220000000000], [105, 2492000000000], [106, 2794000000000], [107, 3129000000000], [108, 3501000000000],
		[109, 3914000000000], [110, 4370000000000], [111, 10260000000000], [112, 11550000000000], [113, 12990000000000], [114, 14590000000000], [115, 16370000000000], [116, 18350000000000], [117, 20550000000000], [118, 22990000000000], [119, 25700000000000], [120, 28700000000000]]},
	"rend_chance": {"points": [[1, 600000000], [10, 627210000], [11, 627500000], [20, 664960000], [21, 665300000], [30, 748890000], [31, 749300000], [40, 977400000], [41, 1928000000], [50, 3070000000],
		[51, 3256000000], [60, 5600000000], [61, 5870000000], [70, 10200000000], [71, 10780000000], [80, 19090000000], [81, 40270000000], [90, 65350000000], [91, 68230000000], [100, 107130000000],
		[101, 122600000000], [110, 182160000000], [111, 189200000000], [120, 276670000000], [121, 864900000000], [130, 1370000000000], [131, 1419000000000], [140, 1960000000000], [141, 2027000000000], [150, 2740000000000],
		[151, 3274000000000], [160, 4350000000000], [161, 13440000000000], [170, 17500000000000], [171, 18160000000000], [180, 27970000000000], [181, 28730000000000], [190, 36390000000000], [191, 37250000000000], [200, 46700000000000],
		[201, 143200000000000], [210, 177670000000000], [211, 182200000000000], [220, 222820000000000], [221, 228400000000000], [230, 276640000000000], [231, 282900000000000], [240, 340310000000000], [241, 1388000000000000], [250, 1660000000000000],
		[251, 1692000000000000], [260, 2010000000000000], [261, 2053000000000000], [270, 2410000000000000], [271, 2460000000000000], [280, 2880000000000000], [281, 14670000000000000], [290, 17090000000000000], [291, 17380000000000000], [299, 19830000000000000]]},
	"multishot_targets": {"points": [[1, 450], [2, 2000], [3, 5000], [4, 12500], [5, 40000], [6, 120000], [7, 350000]]},
	"defence": {"points": [[1, 50], [2, 76], [3, 109], [4, 151], [5, 203], [6, 266], [7, 340], [8, 426], [9, 525], [10, 636], [11, 760], [12, 898], [13, 1050], [14, 1220], [15, 1400],
		[16, 1590], [17, 1800], [18, 2026], [19, 2270], [20, 2520], [21, 2790], [22, 3080], [23, 3390], [24, 3710], [25, 4040], [26, 4400], [27, 4770], [28, 5160], [29, 5560], [30, 5990],
		[31, 6430], [32, 6890], [33, 7360], [34, 7860], [35, 8370], [36, 8900], [37, 9450], [38, 10020], [39, 10600], [40, 11210], [41, 11830], [42, 12480], [43, 13140], [44, 13820], [45, 14530],
		[46, 15250], [47, 15990], [48, 16750], [49, 17530], [50, 18330], [51, 19720], [52, 20590], [53, 21480], [54, 22380], [55, 23310], [56, 24260], [57, 25240], [58, 26230], [59, 27240], [60, 28280],
		[61, 29340], [62, 30420], [63, 31520], [64, 32640], [65, 33790], [66, 34950], [67, 36140], [68, 37360], [69, 38590], [70, 39850], [71, 41130], [72, 42430], [73, 43750], [74, 45100], [75, 46470],
		[76, 50260], [77, 51740], [78, 53260], [79, 54790], [80, 56350], [81, 57930], [82, 59540], [83, 61180], [84, 62840], [85, 64520], [86, 66230], [87, 67960], [88, 69720], [89, 71500], [90, 73310],
		[91, 75140], [92, 77000], [93, 78890], [94, 80800], [95, 82730], [96, 84690], [97, 86680], [98, 88690], [99, 90730]]},
	"thorns": {"points": [[1, 60], [2, 85], [3, 117], [4, 157], [5, 206], [6, 264], [7, 331], [8, 409], [9, 497], [10, 596], [11, 706], [12, 828], [13, 961], [14, 1110], [15, 1260],
		[16, 1430], [17, 1620], [18, 1810], [19, 2020], [20, 2240], [21, 2470], [22, 2720], [23, 2980], [24, 3260], [25, 3540], [26, 3846], [27, 4160], [28, 4490], [29, 4840], [30, 5200],
		[31, 5570], [32, 5960], [33, 6360], [34, 6780], [35, 7220], [36, 7660], [37, 8130], [38, 8610], [39, 9100], [40, 9610], [41, 10140], [42, 10680], [43, 11240], [44, 11810], [45, 12400],
		[46, 13000], [47, 13620], [48, 14260], [49, 14920], [50, 15590], [51, 16760], [52, 17480], [53, 18220], [54, 18980], [55, 19760], [56, 20550], [57, 21360], [58, 22190], [59, 23040], [60, 23900],
		[61, 24780], [62, 25680], [63, 26590], [64, 27530], [65, 28480], [66, 29450], [67, 30440], [68, 31440], [69, 32470], [70, 33510], [71, 34570], [72, 35650], [73, 36750], [74, 37870], [75, 39000],
		[76, 42160], [77, 43390], [78, 44640], [79, 45920], [80, 47210], [81, 48520], [82, 49850], [83, 51190], [84, 52570], [85, 53950], [86, 55370], [87, 56790], [88, 58250], [89, 59720], [90, 61210],
		[91, 62720], [92, 64250], [93, 65800], [94, 67380], [95, 68970], [96, 70590], [97, 72220], [98, 73880], [99, 75550]]},
	"life_steal": {"points": [[1, 60], [2, 86], [3, 119], [4, 162], [5, 215], [6, 279], [7, 356], [8, 445], [9, 547], [10, 663], [11, 793], [12, 937], [13, 1100], [14, 1270], [15, 1460],
		[16, 1670], [17, 1890], [18, 2130], [19, 2380], [20, 2660], [21, 2950], [22, 3250], [23, 3580], [24, 3920], [25, 4280], [26, 4660], [27, 5060], [28, 5470], [29, 5910], [30, 6360],
		[31, 6840], [32, 7330], [33, 7840], [34, 8380], [35, 8930], [36, 9500], [37, 10100], [38, 10710], [39, 11350], [40, 12000], [41, 12680], [42, 13370], [43, 14090], [44, 14830], [45, 15590],
		[46, 16380], [47, 17180], [48, 18010], [49, 18860], [50, 19730], [51, 21240], [52, 22180], [53, 23150], [54, 24140], [55, 25150], [56, 26190], [57, 27250], [58, 28330], [59, 29440], [60, 30570],
		[61, 31730], [62, 32900], [63, 34110], [64, 35340], [65, 36590], [66, 37870], [67, 39170], [68, 40500], [69, 41850], [70, 43230], [71, 44630], [72, 46060], [73, 47510], [74, 48990], [75, 50500],
		[76, 54630], [77, 56260], [78, 57920], [79, 59610], [80, 61320]]},
	"knockback": {"points": [[1, 80], [2, 113], [3, 154], [4, 205], [5, 267], [6, 342], [7, 429], [8, 530], [9, 645], [10, 775], [11, 920], [12, 1080], [13, 1260], [14, 1450], [15, 1660],
		[16, 1890], [17, 2130], [18, 2390], [19, 2670], [20, 2970], [21, 3290], [22, 3620], [23, 3970], [24, 4350], [25, 4740], [26, 5150], [27, 5590], [28, 6040], [29, 6510], [30, 7000],
		[31, 7520], [32, 8050], [33, 8610], [34, 9190], [35, 9790], [36, 10410], [37, 11050], [38, 11720], [39, 12400], [40, 13110], [41, 13840], [42, 14600], [43, 15370], [44, 16170], [45, 17000],
		[46, 17840], [47, 18710], [48, 19610], [49, 20520], [50, 21460], [51, 23100], [52, 24120], [53, 25160], [54, 26230], [55, 27320], [56, 28440], [57, 29590], [58, 30750], [59, 31950], [60, 33170],
		[61, 34420], [62, 35690], [63, 36990], [64, 38310], [65, 39670], [66, 41040], [67, 42450], [68, 43880], [69, 45340], [70, 46820], [71, 48340], [72, 49870], [73, 51440], [74, 53030], [75, 54660],
		[76, 59120], [77, 60880], [78, 62670], [79, 64490], [80, 66330]]},
	"knockback_force": {"points": [[1, 80], [2, 113], [3, 154], [4, 206], [5, 269], [6, 346], [7, 436], [8, 540], [9, 659], [10, 794], [11, 945], [12, 1110], [13, 1300], [14, 1500], [15, 1720],
		[16, 1960], [17, 2220], [18, 2500], [19, 2790], [20, 3110], [21, 3450], [22, 3800], [23, 4180], [24, 4580], [25, 5000], [26, 5440], [27, 5900], [28, 6390], [29, 6900], [30, 7430],
		[31, 7980], [32, 8550], [33, 9150], [34, 9780], [35, 10420], [36, 11090], [37, 11790], [38, 12500], [39, 13250], [40, 14010]]},
	"orb_speed": {"points": [[1, 125], [2, 163], [3, 214], [4, 283], [5, 374], [6, 490], [7, 635], [8, 811], [9, 1020], [10, 1270], [11, 1550], [12, 1870], [13, 2240], [14, 2650], [15, 3110],
		[16, 3610], [17, 4170], [18, 4770], [19, 5430], [20, 6140], [21, 6910], [22, 7730], [23, 8610], [24, 9560], [25, 10560], [26, 11630], [27, 12760], [28, 13950], [29, 15210], [30, 16540],
		[31, 17930], [32, 19400], [33, 20940], [34, 22550], [35, 24230], [36, 25990], [37, 27820], [38, 29730]]},
	"orbs": {"points": [[1, 3000], [2, 20000], [3, 120000], [4, 350000]]},
	"shock_size": {"points": [[1, 250], [2, 314], [3, 397], [4, 512], [5, 667], [6, 874], [7, 1140], [8, 1470], [9, 1880], [10, 2370], [11, 2960], [12, 3630], [13, 4410], [14, 5310], [15, 6310],
		[16, 7440], [17, 8700], [18, 10090], [19, 11620], [20, 13300], [21, 15130], [22, 17110], [23, 19260], [24, 21580], [25, 24070], [26, 26740], [27, 29590], [28, 32630], [29, 35860], [30, 39290],
		[31, 42930], [32, 46770], [33, 50830], [34, 55100], [35, 59600]]},
	"shock_time": {"points": [[1, 250], [2, 314], [3, 397], [4, 512], [5, 667], [6, 874], [7, 1140], [8, 1470], [9, 1880], [10, 2370], [11, 2960], [12, 3630], [13, 4410], [14, 5310], [15, 6310],
		[16, 7440], [17, 8700], [18, 10090], [19, 11620], [20, 13300], [21, 15130], [22, 17110], [23, 19260], [24, 21580], [25, 24070], [26, 26740], [27, 29590], [28, 32630], [29, 35860], [30, 39290],
		[31, 42930], [32, 46770], [33, 50830], [34, 55100], [35, 59600], [36, 64330], [37, 69290], [38, 74480], [39, 79920], [40, 85600]]},
	"mine_chance": {"points": [[1, 500], [2, 755], [3, 1050], [4, 1410], [5, 1910], [6, 2590], [7, 3500], [8, 4710], [9, 6260], [10, 8240], [11, 10690], [12, 13680], [13, 17280], [14, 21550], [15, 26560],
		[16, 32380], [17, 39090], [18, 46740], [19, 55420], [20, 65190], [21, 76140], [22, 88320], [23, 101830], [24, 116730], [25, 133100], [26, 151010], [27, 170550], [28, 191800], [29, 214820], [30, 239710],
		[31, 266540], [32, 295390], [33, 326350], [34, 359490], [35, 394900], [36, 432660], [37, 472850], [38, 515560], [39, 560870], [40, 608870], [41, 659630], [42, 713260], [43, 769820], [44, 829420], [45, 892120],
		[46, 958040], [47, 1030000], [48, 1100000], [49, 1180000], [50, 1260000]]},
	"mine_damage": {"points": [[1, 500], [2, 755], [3, 1050], [4, 1410], [5, 1910], [6, 2590], [7, 3500], [8, 4710], [9, 6260], [10, 8240], [11, 10690], [12, 13680], [13, 17280], [14, 21550], [15, 26560],
		[16, 32380], [17, 39090], [18, 46740], [19, 55420], [20, 65190], [21, 76140], [22, 88320], [23, 101830], [24, 116730], [25, 133100], [26, 151010], [27, 170550], [28, 191800], [29, 214820], [30, 239710],
		[31, 266540], [32, 295390], [33, 326350], [34, 359490], [35, 394900], [36, 432660], [37, 472850], [38, 515560], [39, 560870], [40, 608870], [41, 659630], [42, 713260], [43, 769820], [44, 829420], [45, 892120],
		[46, 958040], [47, 1030000], [48, 1100000], [49, 1180000], [50, 1260000], [51, 1381000], [60, 2330000], [61, 2459000], [70, 3850000], [71, 4030000], [80, 6220000], [81, 6473000], [90, 9100000], [91, 18860000], [100, 25570000],
		[101, 71840000], [110, 93900000], [111, 289200000], [120, 372950000], [121, 1347000000], [130, 1890000000], [131, 7757000000], [140, 9610000000], [141, 39330000000], [150, 48000000000], [151, 228100000000], [160, 274160000000], [161, 1122000000000], [170, 1330000000000], [171, 5472000000000],
		[180, 7750000000000], [181, 31570000000000], [190, 36900000000000], [191, 188300000000000], [200, 217610000000000]]},
	"mine_radius": {"points": [[1, 500], [2, 805], [3, 1150], [4, 1600], [5, 2200], [6, 3050], [7, 4220], [8, 5800], [9, 7870], [10, 10530], [11, 13880], [12, 18010], [13, 23040], [14, 29060], [15, 36190],
		[16, 44550], [17, 54230], [18, 65370], [19, 78080], [20, 92480], [21, 108690], [22, 126840], [23, 147060], [24, 169470], [25, 194210], [26, 221410], [27, 251190], [28, 283710], [29, 319090], [30, 357470],
		[31, 399000], [32, 443810], [33, 492050], [34, 543860], [35, 599390], [36, 6590000], [37, 7220000], [38, 7900000], [39, 86160000], [40, 93800000], [41, 101900000], [42, 110470000], [43, 1200000000], [44, 1290000000], [45, 1390000000],
		[46, 1500000000], [47, 16110000000], [48, 17280000000], [49, 18520000000], [50, 19820000000]]},
	"defy": {"points": [[1, 1000], [2, 1510], [3, 2080], [4, 2900], [5, 4230], [6, 6430], [7, 9960], [8, 15370], [9, 23300], [10, 34470], [11, 49690], [12, 69860], [13, 95960], [14, 129050], [15, 170280],
		[16, 220880], [17, 282170], [18, 355530], [19, 442440], [20, 544450], [21, 663200], [22, 800390], [23, 957830], [24, 1140000], [25, 1340000], [26, 1570000], [27, 1830000], [28, 2120000], [29, 2440000], [30, 2790000],
		[31, 3190000], [32, 3620000], [33, 4100000], [34, 4620000], [35, 5180000], [36, 5800000], [37, 6470000], [38, 7200000], [39, 7990000], [40, 8840000], [41, 9760000], [42, 10740000], [43, 11800000], [44, 12930000], [45, 14140000],
		[46, 15440000], [47, 16820000], [48, 18290000], [49, 19850000], [50, 21510000], [51, 23970000], [52, 25890000], [53, 27930000], [54, 30080000], [55, 32350000], [56, 34750000], [57, 37280000], [58, 39940000], [59, 42740000], [60, 45690000],
		[61, 48780000], [62, 52030000], [63, 55440000], [64, 59000000], [65, 62740000], [66, 66650000], [67, 70740000], [68, 75010000], [69, 79470000], [70, 84120000], [71, 88970000], [72, 94030000], [73, 99300000], [74, 104790000], [75, 110500000]]},
	"wall_health": {"first": 8000000.0, "rise": 107773.2157, "power": 1.1756, "points": [[100, 31910000], [150, 62360000], [200, 111040000], [201, 214700000], [300, 398700000], [301, 398700000], [400, 665110000], [401, 1324000000], [500, 2090000000], [501, 2091000000], [600, 3140000000], [601, 6265000000], [700, 9020000000], [701, 9020000000], [800, 12520000000],
		[801, 25100000000], [900, 33730000000], [901, 33790000000], [1000, 44290000000], [1001, 88820000000], [1100, 113820000000], [1101, 114000000000], [1200, 143510000000], [1201, 287700000000], [1300, 356030000000], [1301, 356600000000], [1400, 435370000000], [1401, 1306000000000], [1500, 1580000000000], [1501, 1582000000000],
		[1600, 1880000000000], [1601, 5723000000000], [1700, 6680000000000], [1701, 19980000000000], [1800, 23480000000000]]},
	"wall_rebuild": {"points": [[1, 16000000], [2, 16770000], [3, 17550000], [4, 18350000], [5, 19150000], [6, 19960000], [7, 20770000], [8, 21580000], [9, 22390000], [10, 23210000], [11, 23690000], [20, 31370000], [21, 31970000], [30, 39980000], [31, 39980000],
		[40, 49450000], [41, 51510000], [50, 60280000], [51, 125600000], [60, 150510000], [61, 151900000], [70, 182210000], [71, 186900000], [80, 231800000], [81, 235300000], [90, 281180000], [91, 285400000], [100, 341300000], [101, 749500000], [110, 894470000],
		[111, 914200000], [120, 1080000000], [121, 1102000000], [130, 1470000000], [131, 1488000000], [140, 1770000000], [141, 1793000000], [150, 2120000000], [151, 7498000000], [160, 8790000000], [161, 8946000000], [170, 10440000000], [171, 10690000000], [180, 14930000000], [181, 15170000000],
		[190, 17560000000], [191, 17830000000], [200, 20540000000], [201, 62420000000], [210, 71710000000], [211, 73070000000], [220, 83060000000], [221, 84390000000], [230, 95760000000], [231, 96290000000], [240, 109900000000], [241, 112500000000], [250, 125590000000], [251, 509100000000], [260, 571700000000],
		[261, 578800000000], [270, 648060000000], [271, 655000000000], [280, 731870000000], [281, 741300000000], [290, 823550000000], [291, 833400000000], [300, 923560000000]]},
	"cash_bonus": {"points": [[1, 30], [2, 57], [3, 92], [4, 139], [5, 195], [6, 264], [7, 346], [8, 441], [9, 550], [10, 674], [11, 816], [20, 2880], [30, 7060], [40, 13470], [50, 22310],
		[51, 24030], [60, 34770], [61, 35470], [70, 49380], [71, 52180], [80, 70300], [81, 72400], [90, 91980], [91, 93450], [100, 117010], [101, 129300], [110, 157130], [111, 160700], [120, 191730], [121, 196000],
		[130, 257880], [131, 263000], [140, 305530], [141, 310300], [149, 352360]]},
	"coin_bonus": {"points": [[1, 50], [2, 84], [3, 126], [4, 183], [5, 252], [6, 336], [7, 437], [8, 553], [9, 687], [10, 838], [11, 1014], [20, 3580], [25, 5857], [30, 8841], [40, 17020], [50, 28410],
		[51, 30620], [60, 44560], [61, 46370], [70, 63660], [71, 65680], [80, 91100], [81, 94730], [90, 119750], [91, 121700], [100, 152970], [101, 168400], [110, 206190], [111, 212100], [120, 252450], [121, 257900],
		[130, 340640], [131, 346000], [140, 404780], [141, 412600], [149, 467980]]},
	"free_attack": {"points": [[1, 75], [2, 118], [3, 171], [4, 236], [5, 314], [6, 407], [7, 515], [8, 639], [9, 781], [10, 941], [11, 1117], [12, 1317], [13, 1532], [14, 1767], [15, 2027],
		[16, 2302], [17, 2602], [18, 2922], [19, 3267], [20, 3632], [21, 4022], [22, 4432], [23, 4867], [24, 5327], [25, 5812], [26, 6322], [27, 6852], [28, 7412], [29, 7997], [30, 8602],
		[31, 9237], [32, 9902], [33, 10587], [34, 11302], [35, 12042], [36, 12812], [37, 13607], [38, 14427], [39, 15277], [40, 16157], [41, 17067], [42, 17997], [43, 18962], [44, 19957], [45, 20977],
		[46, 22027], [47, 23112], [48, 24222], [49, 25357], [50, 26527], [51, 28562], [52, 29827], [53, 31127], [54, 32457], [55, 33817], [56, 35212], [57, 36637], [58, 38097], [59, 39587], [60, 41112],
		[61, 42667], [62, 44252], [63, 45877], [64, 47532], [65, 49222], [66, 50942], [67, 52697], [68, 54487], [69, 56312], [70, 58167], [71, 60062], [72, 61987], [73, 63947], [74, 65942], [75, 67972],
		[76, 73542], [77, 75747], [78, 77992], [79, 80272], [80, 82587], [81, 84942], [82, 87332], [83, 89762], [84, 92232], [85, 94737], [86, 97282], [87, 99862], [88, 102482], [89, 105142], [90, 107837],
		[91, 110572], [92, 113352], [93, 116162], [94, 119017], [95, 121912], [96, 124842], [97, 127812], [98, 130822], [99, 133872]]},
	"interest": {"points": [[1, 125], [2, 179], [3, 245], [4, 328], [5, 431], [6, 556], [7, 705], [8, 881], [9, 1080], [10, 1320], [11, 1580], [12, 1880], [13, 2200], [14, 2570], [15, 2970],
		[16, 3400], [17, 3870], [18, 4390], [19, 4940], [20, 5530], [21, 6160], [22, 6840], [23, 7560], [24, 8320], [25, 9130], [26, 9980], [27, 10880], [28, 11830], [29, 12820], [30, 13870],
		[31, 14960], [32, 16100], [33, 17290], [34, 18530], [35, 19830], [36, 21180], [37, 22580], [38, 24030], [39, 25540], [40, 27100], [41, 28720], [42, 30390], [43, 32120], [44, 33910], [45, 35750],
		[46, 37650], [47, 39610], [48, 41630], [49, 43710], [50, 45850], [51, 49490], [52, 51820], [53, 54210], [54, 56670], [55, 59190], [56, 61780], [57, 64430], [58, 67140], [59, 69930], [60, 72780],
		[61, 75690], [62, 78680], [63, 81730], [64, 84850], [65, 88040], [66, 91300], [67, 94630], [68, 98030], [69, 101500], [70, 105040], [71, 108650], [72, 112340], [73, 116100], [74, 119920], [75, 123830],
		[76, 134190], [77, 138450], [78, 142780], [79, 147190], [80, 151680], [81, 156250], [82, 160890], [83, 165620], [84, 170430], [85, 175320], [86, 180290], [87, 185340], [88, 190470], [89, 195690], [90, 200990],
		[91, 206370], [92, 211840], [93, 217390], [94, 223020], [95, 228740], [96, 234540], [97, 240430], [98, 246410], [99, 252470]]},
	"recovery": {"points": [[1, 1000], [2, 1060], [3, 1160], [4, 1450], [5, 2090], [6, 3330], [7, 5470], [8, 8830], [9, 13830], [10, 20900], [11, 30520], [12, 43240], [13, 59630], [14, 80310], [15, 105940],
		[16, 137240], [17, 174950], [18, 219850], [19, 272790], [20, 334630], [21, 406270], [22, 488670], [23, 582820], [24, 689730], [25, 810480], [26, 946160], [27, 1100000], [28, 1270000], [29, 1450000], [30, 1660000],
		[31, 1890000], [32, 2140000], [33, 2410000], [34, 2710000], [35, 3040000], [36, 3390000], [37, 3780000], [38, 4190000], [39, 4640000], [40, 5120000], [41, 5630000], [42, 6190000], [43, 6780000], [44, 7420000], [45, 8090000],
		[46, 8810000], [47, 9580000], [48, 10400000], [49, 11260000], [50, 12180000], [51, 13550000], [52, 14600000], [53, 15720000], [54, 16900000], [55, 18150000], [56, 19460000], [57, 20830000], [58, 22280000], [59, 23810000], [60, 25400000],
		[61, 27090000], [70, 46050000], [71, 48680000], [80, 80870000], [81, 84690000], [90, 127200000], [91, 133600000], [100, 190640000], [101, 214100000], [110, 296780000], [111, 307200000], [120, 414280000], [121, 428900000], [130, 630480000], [131, 648000000],
		[140, 837310000], [141, 861900000], [150, 1090000000], [151, 1296000000], [160, 1620000000], [161, 1659000000], [170, 2040000000], [171, 2104000000], [180, 3070000000], [181, 3137000000], [190, 3780000000], [191, 3849000000], [200, 4600000000], [201, 4682000000], [210, 5540000000],
		[211, 5639000000], [220, 6610000000], [221, 6722000000], [230, 7840000000], [231, 7965000000], [240, 9220000000], [241, 9363000000], [250, 10770000000], [251, 10940000000], [260, 12510000000], [261, 12680000000], [270, 14450000000], [271, 14660000000], [280, 16590000000], [281, 17470000000],
		[290, 18970000000], [291, 18970000000], [300, 21590000000], [301, 21590000000], [310, 24460000000], [311, 24460000000], [320, 27610000000], [321, 28410000000], [330, 31050000000], [331, 31250000000], [340, 34790000000], [341, 35190000000], [350, 38850000000], [351, 38850000000], [360, 43250000000],
		[361, 43980000000], [370, 48010000000], [371, 48890000000], [380, 53150000000], [381, 53380000000], [390, 58680000000], [391, 59430000000], [400, 64620000000], [401, 65060000000], [410, 70990000000], [411, 72230000000], [420, 77820000000], [421, 77820000000], [430, 85120000000], [431, 86280000000],
		[440, 92900000000], [441, 92900000000], [450, 101210000000], [451, 102000000000], [460, 110040000000], [461, 110600000000], [470, 119430000000], [471, 120700000000], [480, 129400000000], [481, 130100000000], [490, 139970000000], [491, 142900000000], [500, 151170000000]]},
	"skip_attack": {"points": [[1, 300000000], [2, 316001111], [3, 332002222], [4, 348003333], [5, 364004444], [6, 380005556], [7, 396006667], [8, 412007778], [9, 428008889], [10, 444010000], [11, 453000000], [20, 604080000], [21, 616600000], [30, 764320000], [31, 779300000], [40, 924860000], [41, 1882000000], [50, 2170000000], [51, 2266000000], [60, 2570000000], [61, 2607000000], [70, 2900000000], [71, 2937000000],
		[80, 3400000000], [81, 6871000000], [90, 7520000000], [91, 7591000000], [100, 8230000000], [101, 8973000000], [110, 9670000000], [111, 9747000000], [120, 10470000000], [121, 21110000000], [130, 25230000000], [131, 25410000000], [140, 27050000000], [141, 27660000000], [150, 28890000000],
		[151, 32340000000], [160, 35680000000], [161, 72240000000], [170, 75760000000], [171, 77410000000], [180, 97100000000], [181, 97380000000], [190, 102620000000], [191, 103700000000], [200, 108260000000], [201, 216000000000], [210, 228030000000], [211, 230200000000], [220, 239790000000], [221, 240200000000],
		[230, 251820000000], [231, 253900000000], [240, 264130000000], [241, 530500000000], [250, 553480000000], [251, 556700000000], [260, 579340000000], [261, 582200000000], [270, 605870000000], [271, 606900000000], [280, 633110000000], [281, 1912000000000], [290, 1980000000000], [291, 1990000000000], [300, 2070000000000],
		[301, 2076000000000], [310, 2160000000000], [311, 2166000000000], [320, 2250000000000], [321, 6777000000000], [330, 7030000000000], [331, 7058000000000], [340, 7320000000000], [341, 7349000000000], [350, 7620000000000], [351, 7646000000000], [360, 7930000000000], [361, 23870000000000], [370, 24730000000000], [371, 24830000000000],
		[380, 25710000000000], [381, 25710000000000], [390, 26720000000000], [391, 27710000000000], [400, 27770000000000], [401, 83480000000000], [410, 86520000000000], [411, 86520000000000], [420, 89850000000000], [421, 90380000000000], [430, 93270000000000], [431, 93270000000000], [440, 96810000000000], [441, 290600000000000], [450, 301370000000000],
		[451, 303300000000000], [460, 312650000000000], [461, 313800000000000], [470, 324290000000000], [471, 325700000000000], [480, 336280000000000], [481, 1354000000000000], [490, 1390000000000000], [491, 1396000000000000], [500, 1450000000000000], [501, 1450000000000000], [510, 1500000000000000], [511, 1504000000000000], [520, 1550000000000000], [521, 6235000000000000],
		[530, 6430000000000000], [531, 6460000000000000], [540, 6660000000000000], [541, 6687000000000000], [550, 6900000000000000], [551, 6922000000000000], [560, 7150000000000000], [561, 28680000000000000], [570, 29590000000000000], [571, 29690000000000000], [580, 30630000000000000], [581, 31160000000000000], [590, 31700000000000000], [591, 31700000000000000], [600, 32800000000000000],
		[601, 131800000000000000], [610, 135720000000000000], [611, 135720000000000000], [620, 140380000000000000], [621, 140800000000000000], [630, 145180000000000000], [631, 145800000000000000], [640, 150120000000000000], [641, 752100000000000000], [650, 775990000000000000], [651, 780000000000000000], [660, 802090000000000000], [661, 805100000000000000], [670, 828940000000000000], [671, 831500000000000000],
		[680, 856530000000000000], [681, 4300000000000000000], [690, 4420000000000000000], [691, 4434000000000000000], [699, 4560000000000000000]]},
}
# These cost the same as another upgrade, plus this many coins.
const TOWER_SAME_PRICE := {"rend_factor": ["rend_chance", 0], "rapid_time": ["rapid_chance", 0], "wave_cash": ["cash_bonus", 0], "wave_coins": ["coin_bonus", 0], "free_defence": ["free_attack", 0], "free_utility": ["free_attack", 25], "max_recovery": ["recovery", 0], "package_chance": ["recovery", 0], "skip_health": ["skip_attack", 0]}
# Some upgrades have to be opened in the Workshop first. Each tab offers one
# at a time, in this order. Range, Life steal and Recovery prices are from
# Ciaran's screenshots; the other two were looked up.
const TOWER_UNLOCKS := {
	"range": {"tab": "attack", "name": "Range upgrades", "coins": 50},
	"multishot": {"tab": "attack", "name": "Multishot upgrades", "coins": 400},
	"rapid": {"tab": "attack", "name": "Rapid fire upgrades", "coins": 1500},
	"bounce": {"tab": "attack", "name": "Bounce shot upgrades", "coins": 10000},
	"super": {"tab": "attack", "name": "Super critical upgrades", "coins": 100000000},
	"rend": {"tab": "attack", "name": "Rend armour upgrades", "coins": 500000000000},
	"defence": {"tab": "defence", "name": "Defence upgrades", "coins": 75},
	"thorns": {"tab": "defence", "name": "Thorn upgrades", "coins": 500},
	"life_steal": {"tab": "defence", "name": "Life steal upgrades", "coins": 2000},
	"knockback": {"tab": "defence", "name": "Knockback upgrades", "coins": 5000},
	"orbs": {"tab": "defence", "name": "Orb upgrades", "coins": 15000},
	"shock": {"tab": "defence", "name": "Shockwave upgrades", "coins": 100000},
	"land_mines": {"tab": "defence", "name": "Land mine upgrades", "coins": 400000},
	"defy": {"tab": "defence", "name": "Defy death", "coins": 1500000},
	"wall": {"tab": "defence", "name": "Wall upgrades", "coins": 500000000},
	"cash": {"tab": "utility", "name": "Cash upgrades", "coins": 40},
	"coins": {"tab": "utility", "name": "Coin upgrades", "coins": 100},
	"free": {"tab": "utility", "name": "Free upgrades", "coins": 800},
	"interest": {"tab": "utility", "name": "Interest", "coins": 5000},
	"recovery": {"tab": "utility", "name": "Recovery package", "coins": 1500000},
	"skips": {"tab": "utility", "name": "Enemy level skips", "coins": 1000000000},
}
# Ultimate weapons: bought and upgraded with stones in the Workshop. They work
# by themselves. The starting values and first upgrade prices are from
# Ciaran's screenshot; the rest is ours.
const TOWER_STONES_KEY := "tower_stones"
const TOWER_UNLOCKS_KEY := "tower_unlocks"
const TOWER_ULTIMATES_KEY := "tower_ultimates"
# Ultimate weapons, from Ciaran's list, with our own names. "values" are for
# level 0 upwards and "stones" what each next level costs. They were looked up;
# what's estimated is in docs/TOWER_DESIGN.md.
const TOWER_WEAPON_PRICES := [5, 50, 150, 300, 800, 1250, 1750, 2400, 3000, 3650] # stones, by how many you have
const TOWER_WEAPON_CHOICES := 3 # offered at a time
# "plus" is one more thing to raise, open once you own every weapon.
const TOWER_PLUS_STONES := [300, 375, 475, 600, 725, 925, 1150, 1450, 1800, 2200, 2650]
const TOWER_ULTIMATES := {
	"arc": {"name": "Storm arc", "icon": "arc", "tip": "A bolt that hits can set off lightning, which leaps to the nearest enemies.", "parts": {
		"damage": {"name": "Damage", "format": "times", "tip": "Each strike does this many times the tower's damage.",
			"values": [2, 3, 5, 9, 14, 22, 32, 46, 63, 85, 113, 148, 191, 244, 309, 387, 482, 596, 733, 898, 1094, 1328, 1607, 1937, 2329, 2794, 3342, 3990, 4755, 5655, 6715, 7961],
			"stones": [5, 11, 17, 23, 29, 35, 41, 47, 53, 61, 71, 84, 100, 120, 144, 174, 210, 252, 302, 362, 434, 525, 636, 767, 923, 1109, 1295, 1521, 1787, 2103, 2469]},
		"quantity": {"name": "Strikes", "format": "count", "tip": "How many enemies the lightning strikes.",
			"values": [1, 2, 3, 4, 5],
			"stones": [30, 75, 150, 400]},
		"chance": {"name": "Chance", "format": "percent", "tip": "Chance with each bolt that hits.",
			"values": [0.05, 0.065, 0.08, 0.095, 0.11, 0.125, 0.14, 0.155, 0.17, 0.185, 0.2, 0.215, 0.23, 0.245, 0.26, 0.275],
			"stones": [8, 26, 44, 62, 80, 98, 116, 134, 152, 170, 188, 206, 224, 242, 260]},
	}, "plus": {"name": "Thunderclap", "format": "tiny_times", "tip": "Each strike has another go at Chance. If it works, it also does this many times the wave's enemy health in damage, up to 100 times to each enemy.",
		"values": [0.0005, 0.001, 0.0015, 0.002, 0.0025, 0.003, 0.0035, 0.004, 0.0045, 0.005, 0.0055, 0.006], "stones": TOWER_PLUS_STONES}},
	"seekers": {"name": "Seekers", "icon": "seeker", "tip": "Launches missiles that chase enemies.", "parts": {
		"damage": {"name": "Damage", "format": "times", "tip": "Each blast does this many times the tower's damage.",
			"values": [10, 11, 13, 16, 20, 26, 34, 43, 55, 69, 87, 108, 134, 164, 200, 243, 293, 352, 421, 502, 597, 708, 838, 989, 1165, 1370, 1608, 1886, 2209, 2585, 3021, 3776, 4720, 5900, 7375, 9219],
			"stones": [5, 11, 17, 23, 29, 35, 41, 47, 53, 61, 71, 84, 100, 120, 144, 174, 210, 252, 302, 362, 432, 528, 654, 810, 996, 1222, 1488, 1804, 2180, 2636, 2742, 2848, 2954, 3060, 3166]},
		"quantity": {"name": "Missiles", "format": "count", "tip": "Missiles in each launch.",
			"values": [5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
			"stones": [4, 12, 35, 70, 120, 180, 275, 350, 420, 500, 600, 750, 950, 1200, 1500]},
		"cooldown": {"name": "Cooldown", "format": "time", "tip": "Time between launches.",
			"values": [180, 170, 160, 150, 140, 130, 120, 110, 100, 90, 80, 70, 60, 50, 40, 30, 20],
			"stones": [8, 24, 40, 56, 72, 88, 104, 120, 136, 152, 168, 184, 200, 216, 232, 750]},
	}, "plus": {"name": "Cover fire", "format": "seconds", "tip": "Launches one more Seeker each time this many seconds pass.",
		"values": [13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2], "stones": TOWER_PLUS_STONES}},
	"reaper": {"name": "Reaper wave", "icon": "wave", "tip": "Sends out marking waves, then a wave of damage that keeps going until it's spent. Marked enemies take far more damage from it, drop more coins, and each one you beat adds 0.05% to your health for the run.", "parts": {
		"damage": {"name": "Damage", "format": "times", "tip": "The last wave holds this many times the tower's damage, shared by everything it hits.",
			"values": [2, 3, 5, 9, 14, 22, 32, 46, 63, 85, 113, 148, 191, 244, 309, 387, 482, 596, 723, 877, 1064, 1290, 1569, 1916, 2356, 2919, 3637, 4544, 5678, 7078, 9119],
			"stones": [5, 11, 17, 23, 29, 35, 41, 47, 53, 61, 71, 84, 100, 120, 144, 174, 210, 254, 308, 374, 452, 558, 694, 880, 1126, 1432, 1813, 2269, 2800, 3406]},
		"quantity": {"name": "Marking waves", "format": "count", "tip": "Marking waves before it, 4 seconds apart.",
			"values": [1, 2, 3, 4, 5],
			"stones": [200, 500, 850, 1400]},
		"cooldown": {"name": "Cooldown", "format": "time", "tip": "Time between uses.",
			"values": [300, 290, 280, 270, 260, 250, 240, 230, 220, 210, 200, 190, 180, 170, 160, 150, 140, 130, 120, 110, 100, 90, 80, 70, 60, 50],
			"stones": [8, 24, 40, 56, 72, 88, 104, 120, 136, 152, 168, 184, 200, 216, 232, 248, 264, 280, 346, 512, 688, 874, 1070, 1276, 1492]},
	}, "plus": {"name": "Gathering wave", "format": "plus_times", "tip": "Each enemy that a marking wave hits adds this many times the weapon's damage to the last wave.",
		"values": [3, 4, 6, 9, 13, 18, 24, 31, 39, 48, 58, 69, 81, 94, 108], "stones": [400, 500, 610, 730, 860, 1000, 1150, 1300, 1500, 1700, 1950, 2200, 2450, 2700]}},
	"slowfield": {"name": "Time field", "icon": "clock", "tip": "Slows every enemy inside the tower's range.", "parts": {
		"duration": {"name": "Duration", "format": "seconds", "tip": "How long the field lasts.",
			"values": [5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40],
			"stones": [5, 14, 23, 32, 41, 50, 59, 68, 77, 86, 95, 104, 113, 122, 131, 140, 149, 158, 167, 176, 185, 194, 203, 212, 221, 230, 239, 248, 257, 266, 275, 284, 293, 302, 311]},
		"slow": {"name": "Slow", "format": "percent", "tip": "How much slower enemies move. Fleets are slowed half as much.",
			"values": [0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6, 0.65, 0.7, 0.75],
			"stones": [15, 25, 40, 60, 120, 150, 200, 300, 450, 650, 900]},
		"cooldown": {"name": "Cooldown", "format": "time", "tip": "Time between uses.",
			"values": [180, 170, 160, 150, 140, 130, 120, 110, 100, 90, 80, 70, 60],
			"stones": [10, 31, 52, 73, 94, 115, 136, 157, 178, 199, 220, 241]},
	}, "plus": {"name": "Merry-go-round", "format": "turn", "tip": "Enemies in the field circle the tower, and come in more slowly still. This is how long a full turn takes.",
		"values": [0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6, 0.65, 0.7, 0.75], "stones": [400, 500, 610, 730, 860, 1000, 1150, 1300, 1500, 1700, 1950, 2200, 2450]}},
	"mines": {"name": "Spark mines", "icon": "mine", "tip": "Lays mines that circle close round the tower. They blow up when touched, and hurt everything near them.", "parts": {
		"damage": {"name": "Damage", "format": "times", "tip": "Each blast does this many times the tower's damage.",
			"values": [10, 11, 13, 16, 20, 26, 34, 43, 55, 69, 87, 108, 134, 164, 200, 243, 293, 352, 421, 502, 597, 708, 838, 989, 1165, 1370, 1608, 1886, 2209, 2585, 3021, 3776, 4720, 5900, 7375, 9219],
			"stones": [5, 11, 17, 23, 29, 35, 41, 47, 53, 61, 71, 84, 100, 120, 144, 174, 210, 254, 308, 374, 454, 540, 632, 730, 834, 944, 1060, 1182, 1312, 1448, 1592, 1742, 1898, 2060, 2228]},
		"quantity": {"name": "Mines", "format": "count", "tip": "Mines laid each time.",
			"values": [3, 4, 5, 6],
			"stones": [50, 125, 250]},
		"cooldown": {"name": "Cooldown", "format": "time", "tip": "Time between uses.",
			"values": [200, 190, 180, 170, 160, 150, 140, 130, 120, 110, 100, 90, 80, 70, 60, 50],
			"stones": [8, 24, 40, 56, 72, 88, 104, 120, 136, 152, 168, 184, 200, 216, 232]},
	}, "plus": {"name": "Slow charge", "format": "charge", "tip": "Each mine gets stronger every second until it blows up. This is how many times the weapon's damage it adds a second.",
		"values": [0.5, 1.5, 2.9, 4.7, 6.9, 9.5, 12.5, 15.9, 19.7, 23.9, 28.5, 33.5, 38.9, 44.7, 50.9], "stones": [300, 360, 430, 510, 620, 750, 900, 1100, 1350, 1650, 2050, 2600, 3300, 4150]}},
	"goldrush": {"name": "Gold rush", "icon": "coin", "tip": "The tower turns gold, and every enemy it beats pays far more cash and coins.", "parts": {
		"bonus": {"name": "Bonus", "format": "times", "tip": "Multiplies the cash and coins enemies drop.",
			"values": [5, 5.8, 6.6, 7.4, 8.2, 9.0, 9.8, 10.6, 11.4, 12.2, 13.0, 13.8, 14.6, 15.4, 16.2, 17.0, 17.8, 18.6, 19.4, 20.2, 21.0],
			"stones": [5, 13, 22, 32, 43, 55, 68, 82, 98, 116, 138, 162, 250, 350, 500, 700, 950, 1250, 1600, 2000]},
		"duration": {"name": "Duration", "format": "seconds", "tip": "How long it lasts.",
			"values": [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53],
			"stones": [5, 14, 23, 32, 41, 50, 59, 68, 77, 87, 98, 110, 123, 137, 152, 168, 185, 203, 222, 242, 263, 285, 308, 332, 356, 380, 404, 428, 452, 476, 530, 614, 728, 872, 1046, 1250, 1484, 1748]},
		"cooldown": {"name": "Cooldown", "format": "time", "tip": "Time between uses.",
			"values": [300, 290, 280, 270, 260, 250, 240, 230, 220, 210, 200, 190, 180, 170, 160, 150, 140, 130, 120, 110, 100],
			"stones": [10, 28, 46, 64, 82, 100, 118, 136, 154, 172, 190, 208, 226, 244, 262, 300, 368, 476, 644, 872]},
	}, "plus": {"name": "Gold streak", "format": "fine_percent", "tip": "When Gold rush ends, you get a bonus on the cash and coins it earned. It grows by this much, on top of itself, for each enemy beaten that arrived during it.",
		"values": [0.0003, 0.0006, 0.0009, 0.0012, 0.0015, 0.0018, 0.0021, 0.0024, 0.0027, 0.0030, 0.0033, 0.0036, 0.0039, 0.0042, 0.0045], "stones": [300, 360, 430, 510, 620, 750, 900, 1100, 1350, 1650, 2050, 2600, 3300, 4150]}},
	"mire": {"name": "Mire", "icon": "mire", "tip": "A swamp round the tower hurts everything in it, more every second, and slows it by 25%.", "parts": {
		"damage": {"name": "Damage", "format": "times", "tip": "Each second it does this many times the tower's damage.",
			"values": [10, 11, 13, 16, 20, 26, 34, 43, 55, 69, 87, 108, 134, 164, 200, 243, 293, 352, 421, 502, 597, 708, 838, 989, 1165, 1370, 1608, 1886, 2209, 2585, 3021, 3776, 4720, 5900, 7375, 9219],
			"stones": [5, 11, 17, 23, 29, 35, 41, 47, 53, 61, 71, 84, 100, 120, 144, 174, 210, 252, 302, 362, 434, 525, 636, 772, 938, 1134, 1360, 1616, 1902, 2228, 2594, 2800, 3006, 3212, 3418]},
		"duration": {"name": "Duration", "format": "seconds", "tip": "How long the swamp stays.",
			"values": [30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100],
			"stones": [10, 20, 35, 55, 100, 120, 150, 200, 260, 330, 410, 500, 600, 710]},
		"cooldown": {"name": "Cooldown", "format": "time", "tip": "Time between uses.",
			"values": [125, 120, 115, 110, 105, 100, 95, 90, 85, 80, 75, 70, 65, 60, 55, 50],
			"stones": [8, 26, 44, 62, 80, 98, 116, 134, 152, 170, 188, 206, 224, 242, 260]},
	}, "plus": {"name": "Rising bog", "format": "percent", "tip": "How much faster the Mire's damage grows with each second an enemy spends in it. It's 50% without this.",
		"values": [1.2, 1.9, 2.6, 3.3, 4.0, 4.7, 5.4, 6.1, 6.8, 7.5, 8.2, 8.9, 9.6, 10.3, 11.1], "stones": [300, 375, 475, 600, 725, 925, 1150, 1450, 1800, 2200, 2650, 3150, 3700, 4300]}},
	"well": {"name": "Gravity well", "icon": "well", "tip": "Opens near the tower and drags ordinary enemies in, out of reach of the tower.", "parts": {
		"size": {"name": "Size", "format": "metres", "tip": "How far its pull reaches.",
			"values": [30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50, 52, 54, 56, 58, 60, 62, 64, 66, 68, 70],
			"stones": [5, 12, 19, 26, 34, 43, 53, 64, 76, 89, 103, 118, 134, 151, 169, 189, 211, 236, 264, 295]},
		"duration": {"name": "Duration", "format": "seconds", "tip": "How long it lasts.",
			"values": [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38],
			"stones": [5, 14, 23, 32, 41, 50, 59, 68, 77, 86, 95, 104, 113, 122, 131, 165, 224, 308, 417, 551, 710, 894, 1103]},
		"cooldown": {"name": "Cooldown", "format": "time", "tip": "Time between uses.",
			"values": [200, 190, 180, 170, 160, 150, 140, 130, 120, 110, 100, 90, 80, 70, 60, 50],
			"stones": [10, 28, 46, 64, 82, 100, 118, 136, 154, 172, 190, 208, 226, 244, 262]},
	}, "plus": {"name": "Last gulp", "format": "exact_times", "tip": "When a well closes, everything it's holding takes this many times the health of the wave's enemies as damage. Wells also pull faster.",
		"values": [0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75], "stones": [400, 500, 610, 730, 860, 1000, 1150, 1300, 1500, 1700, 1950, 2200, 2450, 2700]}},
	"lights": {"name": "Searchlights", "icon": "light", "tip": "Lights turn round the tower. Enemies in them take more damage from bolts and weapons.", "parts": {
		"bonus": {"name": "Bonus", "format": "times", "tip": "Multiplies the damage they take.",
			"values": [8, 9.4, 10.8, 12.2, 13.6, 15.0, 16.4, 17.8, 19.2, 20.6, 22.0, 23.4, 24.8, 26.2, 27.6, 29.0, 30.4, 31.8, 33.2, 34.6, 36.0, 37.4, 38.8, 40.2, 41.6, 43.0, 44.4, 45.8, 47.2, 48.6, 50.0],
			"stones": [5, 13, 21, 30, 40, 52, 65, 80, 95, 112, 133, 150, 180, 220, 280, 320, 360, 420, 500, 600, 720, 850, 1000, 1175, 1400, 1650, 1925, 2225, 2550, 2900]},
		"angle": {"name": "Angle", "format": "degrees", "tip": "How wide each light is.",
			"values": [30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90],
			"stones": [5, 16, 27, 38, 49, 60, 71, 82, 93, 104, 115, 126, 137, 148, 159, 170, 181, 192, 203, 214, 225, 236, 247, 258, 269, 280, 291, 302, 313, 324, 337, 352, 369, 388, 409, 432, 457, 484, 513, 544, 577, 612, 649, 688, 729, 772, 817, 864, 913, 964, 1017, 1072, 1129, 1188, 1249, 1312, 1377, 1444, 1513, 1584]},
		"quantity": {"name": "Lights", "format": "count", "tip": "How many lights there are.",
			"values": [1, 2, 3, 4],
			"stones": [375, 850, 2500]},
	}, "plus": {"name": "Long beam", "format": "exact_times", "tip": "The Bonus also grows with distance, by this share of your Damage / metre for each whole metre to the enemy.",
		"values": [0.01, 0.02, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10, 0.11, 0.12, 0.13, 0.14, 0.15], "stones": [400, 500, 610, 730, 860, 1000, 1150, 1300, 1500, 1700, 1950, 2200, 2450, 2700]}},
	"aegis": {"name": "Aegis", "icon": "shield", "tip": "Blocks part of every hit. It gets stronger with time, until a hit does damage.", "parts": {
		"block": {"name": "Block", "format": "percent", "tip": "Share of every hit it stops, before Defence.",
			"values": [0.25, 0.28, 0.31, 0.34, 0.37, 0.4, 0.42, 0.44, 0.46, 0.48, 0.5, 0.52, 0.54, 0.56, 0.58, 0.6, 0.61, 0.62, 0.63, 0.64, 0.65, 0.66, 0.67, 0.68, 0.69, 0.7, 0.71, 0.72, 0.73, 0.74, 0.75, 0.76, 0.77, 0.78, 0.79, 0.8],
			"stones": [10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140, 150, 160, 170, 180, 190, 200, 210, 220, 230, 240, 250, 260, 270, 280, 290, 300, 310, 320, 330, 340, 350]},
		"amplify": {"name": "Amplification", "format": "percent", "tip": "Each time it gets stronger, it stops this share of what's left.",
			"values": [0.01, 0.02, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.1, 0.11, 0.12, 0.13, 0.14, 0.15, 0.16, 0.17, 0.18, 0.19, 0.2],
			"stones": [30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330, 360, 390, 420, 450, 480, 510, 540, 570]},
		"cooldown": {"name": "Cooldown", "format": "time", "tip": "Time until it gets stronger again.",
			"values": [300, 290, 280, 270, 260, 250, 240, 230, 220, 210, 200, 190, 180, 170, 160, 150, 140, 130, 120, 110, 100, 90, 80, 70, 60, 50],
			"stones": [20, 40, 60, 80, 100, 120, 140, 160, 180, 200, 220, 240, 260, 280, 300, 320, 340, 360, 380, 400, 450, 500, 550, 600, 650]},
	}},
}
const TOWER_ARC_REACH := 170.0 # pixels lightning can leap
const TOWER_ARC_WEAKEN := [0.06, 0.1] # share of health lost to Storm arc, and how much less hard the enemy hits
const TOWER_THUNDERCLAPS := 100 # most for each enemy
const TOWER_SEEKER_TIME := 5.0 # seconds before one fizzles out
const TOWER_BARRAGE_WAVES := [0, 1500, 1250, 1000, 750, 500, 350, 200] # before it can be used again; 0 is never
const TOWER_SEEKER_SPEED := 330.0
const TOWER_BLAST := 55.0 # pixels round a Spark mine that blows up
const TOWER_MINE_REACH := 62.0 # pixels from the tower to the mines
const TOWER_MINE_SPIN := 4.0 # degrees a second that they circle it, before research
const TOWER_MINE_HOLD := 2.4 # seconds their stun lasts
const TOWER_MIRE_REACH := 125.0
const TOWER_MIRE_GROWTH := 0.5 # how fast its damage grows, without the fourth upgrade
const TOWER_MIRE_SLOW := 0.25
const TOWER_MIRE_KINDS := ["drifter", "spitter", "dart", "brute", "bulwark", "boss", "leech", "splitter", "lancer", "gremlin", "herald", "dynamo"] # in the order that Mire rend reaches them
const TOWER_MARK_GAP := 4.0 # seconds between marking waves
const TOWER_MARK_HEALTH := 0.0005 # share of health that each marked enemy you beat adds
const TOWER_REAPER_SPEED := 170.0
const TOWER_WELL_METRE := 2.5 # pixels: a well's size is its width
const TOWER_WELL_PULL := 150.0
const TOWER_WELL_HASTE := 1.5 # times that with Last gulp
const TOWER_WELL_STRETCH := 0.1 # how much faster than the range its distance grows
const TOWER_LIGHT_TURN := 0.5 # radians a second
const TOWER_LIGHT_SEEKER := 14.0 # times the damage that a Searchlight Seeker does if you don't own Seekers
const TOWER_STUN_CHANCE := 0.4 # for the Mine stun card
const TOWER_AEGIS_LEAST := 0.0001 # share of a hit that always gets through


## The same without noughts on the end, for prizes: 100K, 2.5K.
static func tower_short(value: float) -> String:
	var text := tower_number(value)
	var digits := text.rstrip("KMBTqQsSONDabcdefghij")
	return (digits.rstrip("0").trim_suffix(".") if digits.contains(".") else digits) + text.substr(digits.length())


## The Tower's numbers: whole up to 999, then 1.23K, 12.17K, 5.51M and so on.
static func tower_number(value: float) -> String:
	if absf(value) < 999.5:
		return str(roundi(value))
	if absf(value) < 999995.0:
		return "%.2fK" % (value / 1000.0)
	var units := ["M", "B", "T", "q", "Q", "s", "S", "O", "N", "D", "aa", "ab", "ac", "ad", "ae", "af", "ag", "ah", "ai", "aj"]
	var scaled := value / 1e6
	var unit := 0
	while unit < units.size() - 1 and absf(scaled) >= 999.995:
		scaled /= 1000.0
		unit += 1
	return "%.2f%s" % [scaled, units[unit]]


static func tower_value(id: String, level: int) -> float:
	if TOWER_VALUES.has(id):
		var curve: Dictionary = TOWER_VALUES[id]
		if curve.has("rows"):
			var last: int = curve["rows"].size() - 1
			return curve["rows"][mini(level, last)] + curve["step"] * maxi(0, level - last)
		if level > curve["until"]:
			return tower_curve(curve["points"], level, true)
		return curve["base"] + curve["step"] * level + curve["extra"] * pow(level / 100.0, curve["power"])
	return TOWER_UPGRADES[id]["base"] + TOWER_UPGRADES[id]["step"] * level


## Cash for the next level, after buying this many in the run.
static func tower_cash_cost(id: String, bought: int) -> int:
	if TOWER_UPGRADES[id].has("rise"):
		return ceili(TOWER_UPGRADES[id]["cost"] + TOWER_UPGRADES[id]["rise"] * pow(bought, TOWER_CASH_POWER))
	return ceili(TOWER_UPGRADES[id]["cost"] * pow(TOWER_UPGRADES[id]["growth"], bought))


## Coins for the next Workshop level, after buying this many there.
static func tower_coin_cost(id: String, bought: int) -> int:
	if TOWER_SAME_PRICE.has(id):
		return tower_coin_cost(TOWER_SAME_PRICE[id][0], bought) + TOWER_SAME_PRICE[id][1]
	var prices: Dictionary = TOWER_PRICES[id]
	if prices.has("first") and bought < 100:
		return roundi(prices["first"] + prices.get("slope", 0.0) * bought + prices["rise"] * pow(bought, prices["power"]))
	return roundi(tower_curve(prices["points"], bought + 1, true))


## What an Enhancement multiplies by at a level.
static func tower_enhance_times(id: String, level: int) -> float:
	return 1.0 + TOWER_ENHANCE[id]["step"] * level


## Coins for an Enhancement's next level, before the Vault's discount.
static func tower_enhance_cost(id: String, level: int) -> int:
	return int(minf(TOWER_ENHANCE_MOST, roundf(tower_curve(TOWER_ENHANCE_PRICES[TOWER_ENHANCE[id]["curve"]], level + 1, true))))


## An ultimate weapon's part, such as aegis and block: its value, and the
## stones for the next level.
static func tower_ultimate_value(weapon: String, part: String, level: int) -> float:
	return tower_ultimate_part(weapon, part)["values"][level]


## What a bot's part, or "plus", is at a level, before research and the Vault.
static func tower_bot_value(bot: String, part: String, level: int) -> float:
	var info := tower_bot_part(bot, part)
	return info["from"] + info["step"] * level


static func tower_bot_part(bot: String, part: String) -> Dictionary:
	return TOWER_BOTS[bot]["plus"] if part == "plus" else TOWER_BOTS[bot]["parts"][part]


## Medals for the next level of a bot's part or "plus".
static func tower_bot_cost(bot: String, part: String, level: int) -> int:
	var info := tower_bot_part(bot, part)
	if info.has("medals"):
		return info["medals"][level]
	return 100 + 50 * level if part == "plus" else TOWER_BOT_LEVEL_PRICE[0] + TOWER_BOT_LEVEL_PRICE[1] * level


static func tower_bot_text(bot: String, part: String, amount: float) -> String:
	match tower_bot_part(bot, part)["format"]:
		"percent":
			return "%d%%" % roundi(amount * 100.0)
		"time":
			return ("%.1f s" % amount).replace(".0 ", " ")
		"times":
			return "×" + ("%.2f" % amount).trim_suffix("0").trim_suffix(".0")
		"fine_times":
			return "×%.3f" % amount
		"metres":
			return "%d m" % roundi(amount)
	return str(roundi(amount))


static func tower_ultimate_part(weapon: String, part: String) -> Dictionary:
	return TOWER_ULTIMATES[weapon]["plus"] if part == "plus" else TOWER_ULTIMATES[weapon]["parts"][part]


static func tower_ultimate_cost(weapon: String, part: String, level: int) -> int:
	return tower_ultimate_part(weapon, part)["stones"][level]


static func tower_ultimate_max(weapon: String, part: String) -> int:
	return tower_ultimate_part(weapon, part)["stones"].size()


## Writes a value the way an upgrade shows it: "15", "1.08/s", "5%", "×1.20" or "$9".
static func tower_format(value: float, format: String) -> String:
	match format:
		"per_second":
			return ("%.2f/s" % value) if value < 100.0 else tower_number(value) + "/s"
		"percent":
			if value > 0.0 and value < 0.01 - 0.00001:
				return "%.2f%%" % (value * 100.0)
			return ("%.1f" % (value * 100.0)).trim_suffix(".0") + "%"
		"exact_times":
			return "×%.2f" % value
		"charge":
			return "+×%.1f/s" % value
		"turn": # radians in 2 seconds, as seconds for a full turn
			return "%.1f s" % (TAU / value * 2.0)
		"plus_times":
			return "+×%d" % roundi(value)
		"tiny_times":
			return "×%.4f" % value
		"fine_percent": # for upgrades with very small steps
			return "%.2f%%" % (value * 100.0)
		"time":
			return "%dm %ds" % [int(value) / 60, int(value) % 60]
		"times":
			return "×%.2f" % value if value < 1000.0 else "×" + tower_number(value)
		"seconds":
			return "%d s" % value
		"percent2":
			return "%.2f%%" % (value * 100.0)
		"short_time":
			return "%.2f s" % value
		"metres":
			return "%d m" % value
		"decimal":
			return "%.2f" % value
		"per_metre":
			return "×" + (("%.5f" % value).rstrip("0").trim_suffix(".") if value >= 0.000005 else "0")
		"range": # pixels
			return ("%.1f" % (value / TOWER_METRE)).trim_suffix(".0") + " m"
		"degrees":
			return "%d°" % value
		"cash":
			return "$" + tower_number(value)
	return tower_number(value)


static func tower_value_text(id: String, level: int) -> String:
	return tower_format(tower_value(id, level), TOWER_UPGRADES[id]["format"])


## Coins for the next level of some research, with this many levels of discount.
static func tower_mission_text(id: String, target: int) -> String:
	var info: Dictionary = TOWER_MISSIONS[id]
	return info["one"] if target == 1 and info.has("one") else info["text"] % target


static func tower_lab_cost(id: String, level: int, discount := 0) -> int:
	return maxi(1, roundi(_lab_curve(id, level + 1, "coins") * (1.0 - TOWER_LABS["lab_discount"]["step"] * discount)))


## How many waves perk number `number` (from 1) takes after the one before,
## with no research or perks.
static func tower_perk_wait(number: int) -> int:
	var waves := 0
	for step: Array in TOWER_PERK_WAITS:
		if number > step[0]:
			waves = step[1]
	return waves


## Reroll shards from a fleet that drops them.
static func tower_fleet_rerolls(tier: int) -> int:
	for row: Array in TOWER_FLEET_REROLLS[1]:
		if tier <= row[0]:
			return row[1]
	return 0


## [shards, coins] to bring a module slot to this level.
static func tower_module_cost(level: int) -> Array:
	var from := level - 1
	if from > 240:
		return [20000 + 500 * (from - 240), ((from - 240) * (from - 239) / 4.0 + 1.0) * 1e18]
	if from == 240:
		return [20000, 1e18]
	if from > 200:
		return [10000 + 250 * (from - 200), ((from - 200) * (from - 199) / 4.0 + 1.0) * 2.5e15]
	if from == 200:
		return [10000, 2.5e15]
	if from >= 160:
		return [5000 + 125 * (from - 160), 1e13 + 5e13 * (from - 160)]
	var steps := [[0, 7, 1e4], [5, 12, 2.5e4], [10, 20, 4.5e4], [15, 25, 6e4], [20, 40, 1.2e5], [25, 50, 1.8e5], [30, 75, 3.5e5], [35, 90, 5e5], [40, 120, 1e6], [50, 180, 3e6], [60, 250, 2.5e7],
		[70, 350, 1e8], [80, 500, 3.5e8], [90, 700, 3.5e8], [100, 1000, 8e9], [110, 1300, 8e9], [120, 1800, 3.2e10], [130, 2500, 3.2e10], [140, 3000, 5e11], [150, 4000, 5e11]]
	var cost: Array = []
	for step: Array in steps:
		if from >= step[0]:
			cost = [step[1], step[2]]
	return cost


## What a module's main effect multiplies by, with its slot at this level.
static func tower_module_main(kind: String, rarity: int, level: int) -> float:
	var info: Dictionary = TOWER_MODULE_RARITIES[rarity]
	level = mini(level, info["level"])
	var growth := tower_curve(TOWER_MODULE_GROWTH, level, false, true)
	if kind == "generator":
		growth = 1.0 + (growth - 1.0) * TOWER_MODULE_COIN_SHARE
	var base: float = info["core"] if kind == "core" else info["coins"] if kind == "generator" else info["main"]
	return 1.0 + base * float(info.get("stars", 1.0)) * growth


## Seconds the next level takes, with this many levels of Lab speed.
static func tower_lab_time(id: String, level: int, lab_speed: int) -> float:
	return _lab_curve(id, level + 1, "time") / (1.0 + TOWER_LABS["lab_speed"]["step"] * lab_speed)


static func _lab_curve(id: String, level: int, part: String) -> float:
	if level <= 1:
		return TOWER_LABS[id]["first"][0 if part == "coins" else 1]
	var table: Dictionary = TOWER_LAB_TABLES[TOWER_LABS[id]["curve"]]
	return table["coins"][level - 2] if part == "coins" else table["minutes"][level - 2] * 60.0


static func tower_lab_amount(id: String, level: int) -> float:
	if TOWER_LABS[id].has("values"):
		return TOWER_LABS[id]["values"][level]
	return TOWER_LABS[id].get("from", 0.0) + TOWER_LABS[id]["step"] * level


static func tower_lab_text(id: String, level: int) -> String:
	var amount := tower_lab_amount(id, level)
	match TOWER_LABS[id]["format"]:
		"plain_times":
			return "×%.2f" % amount
		"metres":
			return "%.1f m" % amount
		"every":
			return "%d s" % roundi(amount) if level > 0 else "Never"
		"long_seconds":
			return "%.1f s" % amount
		"mire_kinds":
			return "%ss" % TOWER_ENEMIES[TOWER_MIRE_KINDS[level]]["name"].replace("Leech", "Leeche")
		"turn_speed":
			return "+%.1f° a second" % amount
		"recharge":
			return "%s waves" % format_number(TOWER_BARRAGE_WAVES[level]) if level > 0 else "Once a run"
		"cash":
			return "+$%d" % roundi(amount)
		"percent":
			return "%.1f%%" % (amount * 100.0)
		"unlock":
			return "Open" if level > 0 else "Not yet"
		"sets":
			return ["None", "Cards and modules", "Bots too"][level]
		"waves":
			return "%d waves" % -roundi(amount)
		"count":
			return str(roundi(amount))
		"plus":
			return "+%.2f" % amount
		"seconds":
			return "+%.1f s" % amount
		"sooner":
			return "%d s" % roundi(amount)
		"most_interest":
			return "$" + format_number(TOWER_INTEREST_MOST[level])
		"rend":
			return "%d%%" % roundi((TOWER_REND_MOST + amount) * 100.0)
	return "×%.2f" % (1.0 + amount)


## Gems to finish research with this many seconds left.
static func tower_rush_cost(seconds: float) -> int:
	var hours := seconds / 3600.0
	for i in range(1, TOWER_RUSH.size()):
		if hours <= TOWER_RUSH[i][0] or i == TOWER_RUSH.size() - 1:
			return maxi(1, floori(minf(TOWER_RUSH[i][1], remap(hours, TOWER_RUSH[i - 1][0], TOWER_RUSH[i][0], TOWER_RUSH[i - 1][1], TOWER_RUSH[i][1]))))
	return 1


## Card level from the number of copies found; 0 means not found yet.
static func tower_card_level(copies: int) -> int:
	return TOWER_CARD_COPIES.filter(func(needed: int) -> bool: return copies >= needed).size()


static func tower_card_value(id: String, level: int) -> float:
	return TOWER_CARDS[id]["values"][level - 1]


static func tower_card_text(id: String, level: int) -> String:
	var value := tower_card_value(id, level)
	match TOWER_CARDS[id]["how"]:
		"times":
			return "×%.2f" % value
		"plus":
			return "+%d%%" % roundi(value * 100.0)
		"percent2":
			return "%.2f%%" % (value * 100.0)
		"percent1":
			return "%.1f%%" % (value * 100.0)
		"speed":
			return "%.1f" % value
		"wave":
			return "Wave %d" % value
		"seconds":
			return "%s s" % str(value).trim_suffix(".0")
		"minutes":
			return "%d min" % value
		"add":
			return "+%d" % value
	return "%d%%" % roundi(value * 100.0)


## An event mission with one of its three goals.
static func tower_event_text(id: String, goal: int, tier: int) -> String:
	var info: Dictionary = TOWER_EVENT_MISSIONS[id]
	var text: String = info["text"].replace("%s", tower_event_amount(id, info["goals"][clampi(goal, 0, 2)]))
	return text.replace("%d", str(tier))


static func tower_event_amount(id: String, amount: int) -> String:
	return str(floori(amount / 86400.0)) if TOWER_EVENT_MISSIONS[id].has("days") else tower_short(amount) if amount >= 10000 else str(amount)


## The least and most cells an elite drops on a tier.
static func tower_elite_cells(tier: int) -> Array:
	return [1, tier] if tier < 14 else TOWER_CELL_TIERS[mini(tier - 14, TOWER_CELL_TIERS.size() - 1)]


## "4:05", "1h 20m" or "3d 4h".
static func tower_time_text(seconds: float) -> String:
	var whole := ceili(maxf(0.0, seconds))
	if whole < 3600:
		return "%d:%02d" % [whole / 60, whole % 60]
	if whole < 86400:
		return "%dh %02dm" % [whole / 3600, whole % 3600 / 60]
	return "%dd %dh" % [whole / 86400, whole % 86400 / 3600]


## Reads a [wave, value] list. Between two points it follows a straight line,
## or for "growing" lists (health and damage, which grow by thousands of
## times) a smooth power curve. After the last point, growing lists carry on
## along the curve, `carry_on` lists along the line, and others stay put.
static func tower_curve(points: Array, wave: int, growing := false, carry_on := false) -> float:
	if wave <= points[0][0]:
		return points[0][1]
	var i := 1
	while i < points.size() - 1 and wave > points[i][0]:
		i += 1
	var from: Array = points[i - 1]
	var to: Array = points[i]
	if growing:
		if wave == to[0]:
			return to[1] # exactly, however big
		var power := log(float(wave) / from[0]) / log(float(to[0]) / from[0])
		return from[1] * pow(float(to[1]) / from[1], power)
	var share: float = float(wave - from[0]) / (to[0] - from[0])
	return lerpf(from[1], to[1], share if carry_on else minf(1.0, share))


## What a milestone (an entry of TOWER_MILESTONES) gives on a tier. `column` is
## free or bonus.
static func tower_milestone_reward(milestone: Dictionary, column: String, tier: int) -> Dictionary:
	if tier == 1:
		return milestone[column]
	if tier == TOWER_ASSIST_TIER and milestone["wave"] == TOWER_ASSIST_WAVE and column == "free":
		return {"opens": "assist"}
	if column == "free" and [tier, milestone["wave"]] == TOWER_MASTERY_MILESTONE:
		return {"opens": "mastery"}
	if column == "free":
		for id: String in TOWER_CARDS:
			if TOWER_CARDS[id].get("needs_milestone") == [tier, milestone["wave"]]:
				return {"opens": id}
	var listed: int = mini(tier, TOWER_TIER_MILESTONES.keys().max())
	var row: PackedStringArray = TOWER_TIER_MILESTONES[listed].split(" ")
	var cell := row[TOWER_MILESTONES.find(milestone)].split("/")[0 if column == "free" else 1]
	if cell == "T" and tier < TOWER_TIERS.size():
		return {"opens": "tier"}
	if cell[0] == "@":
		return {"opens": cell.substr(1)}
	if cell in ["-", "T"]:
		return {"gems": mini(TOWER_SWAP_GEMS[0] + TOWER_SWAP_GEMS[1] * tier, TOWER_SWAP_GEMS[2])}
	var amount: float = cell.substr(1).to_float() * {"k": 1e3, "m": 1e6, "b": 1e9}.get(cell.right(1), 1.0)
	if cell[0] == "c":
		return {"coins": roundi(amount * pow(TOWER_MILESTONE_COINS, tier - listed))}
	return {("gems" if cell[0] == "g" else "stones"): int(amount)}


## The wave to reach on the tier before to open this one.
static func tower_unlock_wave(tier: int) -> int:
	return TOWER_LATE_TIER_WAVE if tier >= TOWER_LATE_TIER else TOWER_TIER_WAVE


static func tower_boss_every(tier: int) -> int:
	return _tier_step(TOWER_BOSS_EVERY, tier)


static func _tier_step(steps: Array, tier: int) -> int:
	var found := 0
	for step: Array in steps:
		if tier >= step[0]:
			found = step[1]
	return found


static func tower_reward_text(reward: Dictionary, tier: int) -> String:
	if reward.has("coins"):
		return "%s coins" % tower_short(reward["coins"]) + (". " + reward["also"] if reward.has("also") else "")
	if reward.has("gems"):
		return "%d gems" % reward["gems"]
	if reward.has("stones"):
		return "%d stones" % reward["stones"]
	if TOWER_LABS.has(reward["opens"]):
		var lab: Dictionary = TOWER_LABS[reward["opens"]]
		var more := TOWER_LABS.keys().filter(func(id: String) -> bool:
			return id != reward["opens"] and TOWER_LABS[id].get("needs_wave", 0) == lab.get("needs_wave", 0) and TOWER_LABS[id].get("needs_tier", 1) == lab.get("needs_tier", 1)).size()
		return "%s research%s" % [lab["name"], " and %d more" % more if more > 0 else ""]
	if TOWER_CARDS.has(reward["opens"]):
		return "%s card joins the draw" % TOWER_CARDS[reward["opens"]]["name"]
	if reward["opens"] == "mastery":
		return "Opens Card mastery"
	if reward["opens"] == "modules":
		return "Opens Modules"
	if reward["opens"] == "assist":
		return "Opens assist slots"
	return "Opens the Lab" if reward["opens"] == "lab" else "Opens tier %d" % (tier + 1)


## Keys for claiming the milestone at this wave.
static func tower_milestone_keys(wave: int, tier: int) -> int:
	return TOWER_KEYS.get(wave, 0) * ceili(float(tier) / TOWER_KEY_TIERS)


## Power and Enemies upgrades in the Vault: their ids, and what TOWER_POWER says
## of one, or the same made from TOWER_FOES.
static func tower_power_ids() -> Array:
	var ids := TOWER_POWER.keys()
	for kind: String in TOWER_FOES:
		for what in ["attack", "health", "third"]:
			ids.append("%s/%s" % [kind, what])
	return ids


static func tower_is_power(id: String) -> bool:
	return TOWER_POWER.has(id) or id.contains("/")


static func tower_power_info(id: String) -> Dictionary:
	if TOWER_POWER.has(id):
		return TOWER_POWER[id]
	var kind := id.get_slice("/", 0)
	var what := id.get_slice("/", 1)
	var foe: Dictionary = TOWER_FOES[kind]
	var words: Array = ["health", "It has less health."] if what == "health" else foe[what]
	return {"section": foe["section"], "name": "%s %s" % [TOWER_ENEMIES[kind]["name"], words[0]], "tip": words[1], "keys": TOWER_FOE_KEYS, "how": "times",
		"step": foe.get("step", -0.01) if what == "third" else -0.01, "format": foe.get("format", "percent") if what == "third" else "percent"}


static func tower_power_amount(id: String, level: int) -> float:
	var info := tower_power_info(id)
	if info.has("values"):
		return info["values"][level - 1] if level > 0 else 0.0
	return info["step"] * level


static func tower_power_text(id: String, level: int) -> String:
	var amount := tower_power_amount(id, level)
	match tower_power_info(id).get("format", "percent"):
		"decimal":
			return "+%.2f" % amount
		"count":
			return "+%d" % roundi(amount)
		"seconds":
			return "%d s" % roundi(amount)
	return "%s%s%%" % ["+" if amount > 0.0 else "", str(snappedf(amount * 100.0, 0.1)).trim_suffix(".0")]


## The prices in keys of each level of a Vault upgrade, Harmony or Power.
static func tower_vault_keys(id: String) -> Array:
	return tower_power_info(id).get("keys", TOWER_POWER_KEYS) if tower_is_power(id) else TOWER_VAULT[id]["keys"]


static func tower_wave_enemies(wave: int) -> int:
	return roundi(tower_curve(TOWER_ENEMY_COUNT, wave))


static func tower_enemy_health(wave: int) -> float:
	return tower_curve(TOWER_ENEMY_HEALTH, wave, true)


## Cash for beating a Drifter: $1, then $1 more every 10 waves until wave 200
## and every 20 waves after.
static func tower_enemy_cash(wave: int) -> float:
	return 1.0 + floorf(wave / 10.0) if wave < 200 else 10.0 + floorf(wave / 20.0)


static func tower_enemy_damage(wave: int) -> float:
	return tower_curve(TOWER_ENEMY_DAMAGE, wave, true)


## Pixels a second.
static func tower_enemy_speed(kind: String, wave: int) -> float:
	var info: Dictionary = TOWER_ENEMIES[kind]
	var pace := tower_curve(TOWER_ENEMY_SPEED, wave, false, true)
	if info.has("fast"):
		var last: int = TOWER_DART_SPEED.back()[0]
		if wave <= last:
			pace = tower_curve(TOWER_DART_SPEED, wave)
		else:
			var times: float = TOWER_DART_SPEED.back()[1] / TOWER_ENEMY_SPEED.back()[1]
			pace *= lerpf(times, TOWER_DART_TOP[1], minf(1.0, float(wave - last) / (TOWER_DART_TOP[0] - last)))
	return pace * info["speed"] * TOWER_SPEED_UNIT


## How hard an enemy is to push back.
static func tower_enemy_mass(kind: String, wave: int) -> float:
	return TOWER_ENEMIES[kind]["mass"] * (1.0 + TOWER_MASS_GROWTH * maxi(0, wave - TOWER_MASS_FROM))


## Percent of a wave's normal enemies that are this kind. They add up to 100.
static func tower_enemy_chance(kind: String, wave: int, tier := 1) -> float:
	if kind != "drifter":
		var info: Dictionary = TOWER_ENEMIES[kind]
		return tower_curve(info["chance"], wave) if tier >= info.get("from_tier", 1) else 0.0
	var left := 100.0
	for other in TOWER_ENEMIES:
		if other != "drifter" and TOWER_ENEMIES[other]["group"] == "normal":
			left -= tower_enemy_chance(other, wave, tier)
	return left


## Percent chance of an elite in this wave. `steps` is TOWER_ELITES or
## TOWER_SECOND_ELITES. Each of the three kinds has a third of it.
static func tower_elite_chance(steps: Array, wave: int, tier: int) -> int:
	var chance := 0
	for step: Array in steps:
		if wave >= roundi(step[0] * pow(TOWER_ELITE_TIER, tier - 1)):
			chance = step[1]
	return chance


static func tower_is_fleet_wave(wave: int, tier: int) -> bool:
	var first := TOWER_FLEET_WAVE - TOWER_FLEET_SOONER * (tier - 1)
	return wave >= first and (wave - first) % TOWER_FLEET_EVERY == 0


## Waves between Bulwarks.
static func tower_bulwark_rest(tier: int) -> int:
	return _tier_step(TOWER_BULWARK_REST, tier)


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

# --- Equipment (gear). Monsters sometimes drop an item; the hero wears one
# item per slot. Each item adds Power or Health, worked out when it drops:
#   amount = base × weight × rarity multiplier × growth^(wave − 1), rounded
# so gear from later waves is better. The 15 slots, in the order the
# equipment menu shows them. "type" says which items fit: both ring slots
# take "ring" items; every other slot takes its own type.
const GEAR_SLOTS := {
	"main_weapon": {"name": "Main weapon", "type": "main_weapon"},
	"offhand": {"name": "Offhand", "type": "offhand"},
	"helm": {"name": "Helm", "type": "helm"},
	"shoulder": {"name": "Shoulder", "type": "shoulder"},
	"chest": {"name": "Chest", "type": "chest"},
	"bracers": {"name": "Bracers", "type": "bracers"},
	"gloves": {"name": "Gloves", "type": "gloves"},
	"belt": {"name": "Belt", "type": "belt"},
	"pants": {"name": "Pants", "type": "pants"},
	"boots": {"name": "Boots", "type": "boots"},
	"cape": {"name": "Cape", "type": "cape"},
	"ring1": {"name": "Ring 1", "type": "ring"},
	"ring2": {"name": "Ring 2", "type": "ring"},
	"amulet": {"name": "Amulet", "type": "amulet"},
	"trinket": {"name": "Trinket", "type": "trinket"},
}
# What each type of item gives. Weapons, gloves and jewellery add Power;
# armour adds Health. "weight" makes some slots matter more (main weapon,
# chest). "names" are picked at random for a dropped item.
const GEAR_TYPES := {
	"main_weapon": {"stat": "power", "weight": 3.0, "names": ["Sword", "Axe", "Bow", "Staff", "Mace"]},
	"offhand": {"stat": "power", "weight": 1.5, "names": ["Shield", "Dagger", "Tome", "Lantern"]},
	"helm": {"stat": "health", "weight": 1.0, "names": ["Helm", "Hood", "Cap"]},
	"shoulder": {"stat": "health", "weight": 1.0, "names": ["Pauldrons", "Mantle", "Spaulders"]},
	"chest": {"stat": "health", "weight": 2.0, "names": ["Breastplate", "Tunic", "Robe", "Mail shirt"]},
	"bracers": {"stat": "health", "weight": 1.0, "names": ["Bracers", "Wristguards"]},
	"gloves": {"stat": "power", "weight": 1.0, "names": ["Gauntlets", "Gloves", "Grips"]},
	"belt": {"stat": "health", "weight": 1.0, "names": ["Belt", "Sash", "Girdle"]},
	"pants": {"stat": "health", "weight": 1.5, "names": ["Leggings", "Trousers", "Greaves"]},
	"boots": {"stat": "health", "weight": 1.0, "names": ["Boots", "Sabatons", "Shoes"]},
	"cape": {"stat": "health", "weight": 1.0, "names": ["Cape", "Cloak"]},
	"ring": {"stat": "power", "weight": 1.0, "names": ["Ring", "Band", "Signet"]},
	"amulet": {"stat": "power", "weight": 1.0, "names": ["Amulet", "Pendant", "Necklace"]},
	"trinket": {"stat": "power", "weight": 1.0, "names": ["Charm", "Idol", "Lucky stone"]},
}
const GEAR_POWER_BASE := 3.7 # a wave 1 common ring gives +4 Power (was 1.0, × 3.7 with class Power in balance pass 2)
const GEAR_HEALTH_BASE := 6.0 # a wave 1 common helm gives +6 Health
const GEAR_GROWTH := 1.1 # per wave
# Rarities, from most to least common. "chance" values add up to 1.
# "attributes" is how many extra random attributes an item of that rarity gets.
# Colours: Common grey, Uncommon green, Rare blue, Epic purple, Legendary
# orange, Mythical red. Saves from before Uncommon and Mythical (version 2
# and older) are moved up by SAVE_RARITY_V2 when loaded.
const GEAR_RARITIES := [
	{"name": "Common", "multiplier": 1.0, "chance": 0.60, "attributes": 0, "colour": Color(0.72, 0.72, 0.72)},
	{"name": "Uncommon", "multiplier": 1.25, "chance": 0.25, "attributes": 1, "colour": Color(0.3, 0.8, 0.35)},
	{"name": "Rare", "multiplier": 1.5, "chance": 0.10, "attributes": 2, "colour": Color(0.3, 0.55, 1.0)},
	{"name": "Epic", "multiplier": 2.25, "chance": 0.035, "attributes": 3, "colour": Color(0.7, 0.4, 0.95)},
	{"name": "Legendary", "multiplier": 3.0, "chance": 0.012, "attributes": 4, "colour": Color(1.0, 0.55, 0.15)},
	{"name": "Mythical", "multiplier": 4.0, "chance": 0.003, "attributes": 5, "colour": Color(0.95, 0.22, 0.22)},
]
# Old rarity number (index) → new one, for saves made before Uncommon and
# Mythical: Common, Rare, Epic, Legendary.
const SAVE_RARITY_V2 := [0, 2, 3, 4]
const GEAR_DROP_CHANCE := 0.15 # per normal monster; bosses always drop
const GEAR_BOSS_MIN_RARITY := 2 # boss drops are at least Rare
# Extra attributes ("mods"). Each rolls a tier from 1 to 10 (shown as
# "[4/10]"); its value is per_tier × tier, and "flat" ones also grow with the
# item's wave like the main stat (× GEAR_GROWTH^(wave − 1)). "text" shows the
# value; "help" explains it on the Character screen.
# "chance" is how likely it is to be picked compared with the others (default
# 1.0). "drops": false means it no longer drops, but items that already have
# it keep working (the ones from before the full list of mods).
# How the damage ones add up for one normal hit:
#   hit = (Power × skill share + elemental) × (1 + Damage% + style Damage%
#          + 0.5% per point of the class's main attribute)
#   elemental = (Fire + Cold + Lightning) × (1 + Elemental damage%)
# "Style" is the class's way of fighting (CLASS_STYLES): Knight melee,
# Ranger ranged, Alchemist magic. The other styles' mods do nothing for it.
const GEAR_ATTRIBUTES := {
	# Offence
	"damage": {"text": "+%s%% Damage", "per_tier": 1.5, "flat": false,
		"help": "More damage from every hit and special power."},
	"attack_speed": {"text": "+%s%% Attack speed", "per_tier": 0.5, "flat": false,
		"help": "Attacks more often."},
	"melee_damage": {"text": "+%s%% Melee damage", "per_tier": 2.5, "flat": false,
		"help": "More damage while your hero fights in melee (Knight)."},
	"ranged_damage": {"text": "+%s%% Ranged damage", "per_tier": 2.5, "flat": false,
		"help": "More damage while your hero fights at range (Ranger)."},
	"magic_damage": {"text": "+%s%% Magic damage", "per_tier": 2.5, "flat": false,
		"help": "More damage while your hero fights with magic (Alchemist)."},
	"elemental_damage": {"text": "+%s%% Elemental damage", "per_tier": 3.0, "flat": false,
		"help": "More Fire, Cold and Lightning damage."},
	"fire_damage": {"text": "Adds %s Fire damage", "per_tier": 1.2, "flat": true,
		"help": "Added to each normal hit as Fire damage."},
	"cold_damage": {"text": "Adds %s Cold damage", "per_tier": 1.2, "flat": true,
		"help": "Added to each normal hit as Cold damage."},
	"lightning_damage": {"text": "Adds %s Lightning damage", "per_tier": 1.2, "flat": true,
		"help": "Added to each normal hit as Lightning damage."},
	"damage_over_time": {"text": "+%s%% Damage over time", "per_tier": 2.0, "flat": false,
		"help": "Each normal hit also deals this share of its damage again, spread over 3 s."},
	"crit_chance": {"text": "+%s%% Critical chance", "per_tier": 0.5, "flat": false,
		"help": "Chance for a hit to be critical."},
	"crit_damage": {"text": "+%s%% Critical damage", "per_tier": 5.0, "flat": false,
		"help": "Critical hits do more (normally 200% of a hit)."},
	"accuracy": {"text": "+%s Accuracy", "per_tier": 5.0, "flat": false,
		"help": "Monsters dodge fewer of your hits. 100 Accuracy means they never dodge."},
	"life_steal": {"text": "+%s%% Life steal", "per_tier": 0.3, "flat": false,
		"help": "Heals your hero by this share of the damage of each normal hit."},
	# Defence
	"health": {"text": "+%s Health", "per_tier": 2.5, "flat": true,
		"help": "More Health."},
	"hp_regen": {"text": "+%s Health per second", "per_tier": 0.2, "flat": true,
		"help": "Heals your hero every second during fights."},
	"evasion": {"text": "+%s Evasion", "per_tier": 0.6, "flat": true,
		"help": "Added to Evasion from armour: a chance to dodge monster hits."},
	"energy_shield": {"text": "+%s Energy shield", "per_tier": 1.2, "flat": true,
		"help": "Added to Energy shield from armour: soaks up damage before Health."},
	"thorns": {"text": "+%s Thorns", "per_tier": 0.5, "flat": true,
		"help": "Each monster hit that lands deals this much damage back to the monster."},
	# Main attributes (see MAIN_ATTRIBUTES)
	"strength": {"text": "+%s Strength", "per_tier": 2.0, "flat": false,
		"help": "Each point: +0.5% Health, and +0.5% damage for melee heroes (Knight)."},
	"dexterity": {"text": "+%s Dexterity", "per_tier": 2.0, "flat": false,
		"help": "Each point: +0.5% Evasion, and +0.5% damage for ranged heroes (Ranger)."},
	"intelligence": {"text": "+%s Intelligence", "per_tier": 2.0, "flat": false,
		"help": "Each point: +0.5% Energy shield, and +0.5% damage for magic heroes (Alchemist)."},
	# Skills
	"skill_level": {"text": "+%s Skill level", "per_tier": 0.0, "flat": false, "chance": 0.3,
		"help": "Every special power you've unlocked works as if it were this many levels higher (+2 at tier 10)."},
	# Old mods: no longer drop, but still work on items that have them.
	"power": {"text": "+%s Power", "per_tier": 1.5, "flat": true, "drops": false,
		"help": "More Power."}, # was 0.4 before balance pass 2
	"power_pct": {"text": "+%s%% Power", "per_tier": 1.0, "flat": false, "drops": false,
		"help": "More Power, as a share."},
	"health_pct": {"text": "+%s%% Health", "per_tier": 1.5, "flat": false, "drops": false,
		"help": "More Health, as a share."},
	"coin_pct": {"text": "+%s%% Coins", "per_tier": 1.0, "flat": false, "drops": false,
		"help": "More coins from monsters."},
}
const GEAR_MAX_TIER := 10

# --- Armour weights. Each armour piece (the types in ARMOUR_TYPES) drops as
# light, medium or heavy, and adds defences on top of its main stat:
#   light:  a little Armour + Energy shield
#   medium: some Armour + Evasion
#   heavy:  lots of Armour
# Each defence = DEFENCE_BASES[defence] × slot weight (from GEAR_TYPES) ×
# the weight's share below × rarity multiplier × GEAR_GROWTH^(wave − 1).
# A wave 1 common heavy chest gives +6 Armour.
const ARMOUR_TYPES := ["helm", "shoulder", "chest", "bracers", "gloves", "pants", "boots"]
const ARMOUR_WEIGHTS := {
	"light": {"name": "Light", "armour": 0.3, "energy_shield": 1.0},
	"medium": {"name": "Medium", "armour": 0.6, "evasion": 1.0},
	"heavy": {"name": "Heavy", "armour": 1.0},
}
const DEFENCE_BASES := {"armour": 3.0, "evasion": 1.8, "energy_shield": 4.5}
const DEFENCE_NAMES := {"armour": "Armour", "evasion": "Evasion", "energy_shield": "Energy shield"}
# Item names for each armour type and weight (replace GEAR_TYPES names).
const ARMOUR_NAMES := {
	"helm": {"light": ["Hood", "Circlet"], "medium": ["Leather cap", "Hide hood"], "heavy": ["Iron helm", "Great helm"]},
	"shoulder": {"light": ["Mantle", "Silk shawl"], "medium": ["Leather spaulders", "Hide mantle"], "heavy": ["Pauldrons", "Plate shoulders"]},
	"chest": {"light": ["Robe", "Cloth robes"], "medium": ["Tunic", "Leather jerkin"], "heavy": ["Breastplate", "Mail shirt"]},
	"bracers": {"light": ["Wraps", "Silk cuffs"], "medium": ["Leather bracers", "Hide wristguards"], "heavy": ["Iron vambraces", "Steel bracers"]},
	"gloves": {"light": ["Gloves", "Silk gloves"], "medium": ["Grips", "Leather gloves"], "heavy": ["Gauntlets", "Iron gauntlets"]},
	"pants": {"light": ["Trousers", "Cloth leggings"], "medium": ["Leather leggings", "Hide trousers"], "heavy": ["Greaves", "Plate legs"]},
	"boots": {"light": ["Shoes", "Slippers"], "medium": ["Boots", "Leather boots"], "heavy": ["Sabatons", "Iron boots"]},
}
# How defences work in a fight. "hit" is the monster's hit before armour.
#   Armour: each hit is cut by armour / (armour + ARMOUR_SCALE × hit),
#           at most MAX_ARMOUR_REDUCTION. Big hits (bosses) are cut less.
#   Evasion: chance to dodge a hit completely =
#           evasion / (evasion + EVASION_SCALE × hit), at most MAX_EVADE_CHANCE.
#   Energy shield: soaks up damage before health. It's full at the start of
#           every fight and, after SHIELD_RECHARGE_DELAY seconds without being
#           hit, refills by SHIELD_RECHARGE_RATE of its size each second.
const ARMOUR_SCALE := 10.0
const MAX_ARMOUR_REDUCTION := 0.75
const EVASION_SCALE := 20.0
const MAX_EVADE_CHANCE := 0.5
const SHIELD_RECHARGE_DELAY := 2.0
const SHIELD_RECHARGE_RATE := 0.2
# A critical hit does this many times the normal damage. Crit chance is capped.
const CRIT_MULTIPLIER := 2.0
const MAX_CRIT_CHANCE := 0.5

# --- How some mods work in a fight (see GEAR_ATTRIBUTES).
# Each class fights in one style; the matching "... damage" mods and main
# attribute boost it.
const CLASS_STYLES := {"knight": "melee", "ranger": "ranged", "alchemist": "magic"}
const STYLE_NAMES := {"melee": "Melee", "ranged": "Ranged", "magic": "Magic"}
# Main attributes: which style each boosts and which defence it raises.
# Each point gives MAIN_ATTRIBUTE_DAMAGE % damage (matching style only) and
# MAIN_ATTRIBUTE_DEFENCE % of that defence.
const MAIN_ATTRIBUTES := {
	"strength": {"style": "melee", "defence": "health"},
	"dexterity": {"style": "ranged", "defence": "evasion"},
	"intelligence": {"style": "magic", "defence": "energy_shield"},
}
const MAIN_ATTRIBUTE_DAMAGE := 0.5 # % per point
const MAIN_ATTRIBUTE_DEFENCE := 0.5 # % per point
# Monsters dodge this share of the hero's normal hits ("Missed").
# Accuracy cuts it: dodge = base × (1 − accuracy / 100), so 100 means never.
const MONSTER_DODGE_CHANCE := 0.05
const BOSS_DODGE_CHANCE := 0.10
const DOT_DURATION := 3.0 # seconds a damage-over-time effect lasts
const DOT_TICK := 0.5 # seconds between its ticks
const MAX_LIFE_STEAL := 0.2 # at most 20% of a hit is healed
# For comparing gear: healing (regen, life steal) counts as this many
# seconds' worth of extra health.
const EXPECTED_FIGHT_TIME := 10.0

# --- Inventory bags. The hero has BAG_SLOTS places for bags; the first
# comes with the game, the rest are bought with coins. Items that don't fit
# are sold at once. Bag n (counting the free one as 0) costs
# BAG_BASE_COST × BAG_COST_GROWTH^(n − 1).
const BAG_SLOTS := 10
const STARTING_BAG_SIZE := 20
const BAG_SIZE := 10
const BAG_BASE_COST := 500.0
const BAG_COST_GROWTH := 3.0
# An item sells for what a monster from its wave drops, × this × (rarity + 1).
const GEAR_SELL_MULTIPLIER := 2.0

# --- Hero levels. Each class has its own level, from 1 to MAX_HERO_LEVEL.
# Beating a monster gives XP equal to its wave number (a boss gives
# BOSS_XP_MULTIPLIER times that). Going from level L to L+1 needs
# XP_BASE × XP_GROWTH^(L − 1) XP, rounded. Levels don't change stats yet:
# they show on the character screen and are ready for class passives and
# more attack slots later.
const MAX_HERO_LEVEL := 100
const XP_BASE := 20.0
const XP_GROWTH := 1.12
const BOSS_XP_MULTIPLIER := 10

# --- Side menu, top to bottom. "screen" is what the button opens; "" means
# it's not in the game yet and shows as locked ("coming soon").
const MENU_ITEMS := [
	{"id": "combat", "name": "Combat", "screen": "combat", "tip": "Back to the fight."},
	{"id": "character", "name": "Character", "screen": "character", "tip": "Your hero's stats, level and skills."},
	{"id": "equipment", "name": "Equipment", "screen": "equipment", "tip": "Worn gear, bags and inventory."},
	{"id": "class", "name": "Class", "screen": "class", "tip": "Switch class (happens when the wave ends)."},
	{"id": "mission", "name": "Missions", "screen": "", "tip": "Missions: coming soon."},
	{"id": "blacksmith", "name": "Blacksmith", "screen": "", "tip": "Blacksmith: coming soon."},
	{"id": "professions", "name": "Professions", "screen": "", "tip": "Professions: coming soon."},
	{"id": "achievements", "name": "Achievements", "screen": "", "tip": "Achievements: coming soon."},
	{"id": "glossary", "name": "Glossary", "screen": "", "tip": "Glossary: coming soon."},
	{"id": "settings", "name": "Settings", "screen": "settings", "tip": "Sound and quit (pauses the game)."},
]

# --- Saving and offline earnings (Milestones 3 and 4) ---
const SAVE_PATH := "user://save.json"
# Save slots for New game / Load game. Slot 1 uses SAVE_PATH (so saves from
# before slots existed carry on); slot 2 is save_2.json and so on.
const SAVE_SLOTS := 3
## Settings that belong to the player, not to one save (scripts/prefs.gd):
## last slot played, volumes, screen size, full screen, key bindings.
const SETTINGS_PATH := "user://settings.cfg"
const SAVE_VERSION := 3 # bump if the save format changes (3: Uncommon and Mythical rarities)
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


## XP needed to go from this level to the next.
static func xp_to_next_level(level: int) -> int:
	return roundi(XP_BASE * pow(XP_GROWTH, level - 1))


## XP for beating one monster of this wave.
static func enemy_xp(wave: int) -> int:
	return wave * (BOSS_XP_MULTIPLIER if is_boss_wave(wave) else 1)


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
	var suffixes := ["M", "B", "T", "q", "Q", "s", "S", "O", "N", "D", "aa", "ab", "ac", "ad", "ae", "af", "ag", "ah", "ai", "aj"]
	var scaled := n / 1e6
	var unit := 0
	while unit < suffixes.size() - 1 and snappedf(scaled, 0.1) >= 1000.0:
		scaled /= 1000.0
		unit += 1
	return sign + "%.1f%s" % [scaled, suffixes[unit]]


## The value of an attribute at a tier, for an item from this wave.
static func attribute_value(id: String, tier: int, wave: int) -> float:
	var info: Dictionary = GEAR_ATTRIBUTES[id]
	if id == "skill_level":
		return 2.0 if tier >= GEAR_MAX_TIER else 1.0
	var value: float = info["per_tier"] * tier
	if info["flat"]:
		return maxf(1.0, roundf(value * pow(GEAR_GROWTH, wave - 1)))
	return snappedf(value, 0.1)


## The mods that can drop, and how likely each is (see GEAR_ATTRIBUTES).
static func droppable_attributes() -> Dictionary:
	var chances := {}
	for id in GEAR_ATTRIBUTES:
		var info: Dictionary = GEAR_ATTRIBUTES[id]
		if info.get("drops", true):
			chances[id] = info.get("chance", 1.0)
	return chances


## Chance a monster of this wave dodges a normal hit, with this much Accuracy.
static func monster_dodge_chance(wave: int, accuracy: float) -> float:
	var base := BOSS_DODGE_CHANCE if is_boss_wave(wave) else MONSTER_DODGE_CHANCE
	return base * clampf(1.0 - accuracy / 100.0, 0.0, 1.0)


static func bag_cost(bags_owned: int) -> int:
	return roundi(BAG_BASE_COST * pow(BAG_COST_GROWTH, bags_owned - 1))


## How much Power or Health an item of this type, rarity and wave gives.
static func gear_amount(type: String, rarity: int, wave: int) -> int:
	var info: Dictionary = GEAR_TYPES[type]
	var base := GEAR_POWER_BASE if info["stat"] == "power" else GEAR_HEALTH_BASE
	var value: float = base * info["weight"] * GEAR_RARITIES[rarity]["multiplier"] * pow(GEAR_GROWTH, wave - 1)
	return maxi(1, roundi(value))


static func is_armour(type: String) -> bool:
	return type in ARMOUR_TYPES


## The defences an armour piece of this weight gives, e.g. {"armour": 2, "energy_shield": 9}.
static func armour_defences(type: String, weight: String, rarity: int, wave: int) -> Dictionary:
	var defences := {}
	var shares: Dictionary = ARMOUR_WEIGHTS[weight]
	for defence in DEFENCE_BASES:
		if shares.has(defence):
			var value: float = DEFENCE_BASES[defence] * GEAR_TYPES[type]["weight"] * shares[defence] \
				* GEAR_RARITIES[rarity]["multiplier"] * pow(GEAR_GROWTH, wave - 1)
			defences[defence] = maxi(1, roundi(value))
	return defences


## Share of a monster's hit that armour takes away (0 to MAX_ARMOUR_REDUCTION).
static func armour_reduction(armour: float, hit: float) -> float:
	if armour <= 0.0:
		return 0.0
	return minf(MAX_ARMOUR_REDUCTION, armour / (armour + ARMOUR_SCALE * maxf(1.0, hit)))


## Chance to dodge a monster's hit completely (0 to MAX_EVADE_CHANCE).
static func evade_chance(evasion: float, hit: float) -> float:
	if evasion <= 0.0:
		return 0.0
	return minf(MAX_EVADE_CHANCE, evasion / (evasion + EVASION_SCALE * maxf(1.0, hit)))


static func gear_icon(type: String) -> String:
	return "res://assets/images/items/gear_%s.png" % type


## "Ring" for rings, otherwise the slot's name ("Main weapon").
static func gear_type_name(type: String) -> String:
	return "Ring" if type == "ring" else GEAR_SLOTS[type]["name"]


## "+2.5% Critical chance", "+40 Health".
static func attribute_text(id: String, value: float) -> String:
	var number := format_number(value) if GEAR_ATTRIBUTES[id]["flat"] else ("%.1f" % value).trim_suffix(".0")
	return GEAR_ATTRIBUTES[id]["text"] % number


## An item sells for what a monster from its wave drops, × GEAR_SELL_MULTIPLIER × (rarity + 1).
static func sell_price(item: Dictionary) -> int:
	return roundi(enemy_coins(item["wave"]) * GEAR_SELL_MULTIPLIER * (item["rarity"] + 1))


# --- Game 6: Polyglow (docs/POLYGLOW_DESIGN.md). Swap two neon shapes to
# line up three or more. The levels are in scripts/polyglow_levels.gd.
const POLYGLOW_SIZE := 8 # squares each way, unless a level has its own shape
const POLYGLOW_CELL := 74 # pixels per square at most; smaller if the board needs it
const POLYGLOW_POINTS := 10 # per piece cleared, times the chain
const POLYGLOW_COMET_POINTS := 100 # for each comet brought down
const POLYGLOW_MOVE_POINTS := 100 # for each move left over when a level is finished
const POLYGLOW_STAR_POINTS := 130 # for each move the Daily challenge has: the score for 3 stars
const POLYGLOW_SWAP_TIME := 0.16 # seconds for two pieces to change places
const POLYGLOW_CLEAR_TIME := 0.24 # seconds for matched pieces to burst
const POLYGLOW_FALL_TIME := 0.15 # seconds to fall one row; four rows take twice as long
const POLYGLOW_SHUFFLE_TIME := 1.1 # seconds the "No moves" note shows
const POLYGLOW_HINT_AFTER := 8.0 # seconds without a press before a swap wiggles
const POLYGLOW_REPEAT_DELAY := 0.3 # seconds a direction is held before the cursor repeats...
const POLYGLOW_REPEAT := 0.11 # ...then a square every this many seconds
const POLYGLOW_FAST := 1.6 # how much quicker everything moves on Fast
# Endless: a full charge is a new stage and more moves. Each stage needs more.
const POLYGLOW_ENDLESS_MOVES := 20
const POLYGLOW_STAGE_MOVES := 10
const POLYGLOW_CHARGE_START := 50 # pieces to clear for stage 2...
const POLYGLOW_CHARGE_STEP := 6 # ...and this many more for each stage after
# Lumens, Polyglow's coins. They're only ever earned by playing. The prices
# are our own guesses.
const POLYGLOW_LUMEN_GIFT := 50 # the first time the game is opened
const POLYGLOW_LUMENS_STAR := 2 # for each star a level hadn't given before
const POLYGLOW_LUMENS_DAILY := 5 # for finishing the day's challenge
# The boosters: the level that brings each one in, how many you get free, what
# one more costs in Lumens, and where how many you have is saved.
const POLYGLOW_BOOSTERS := {
	"zap": {"level": 7, "gift": 3, "price": 10, "key": "polyglow_zaps"},
	"nudge": {"level": 43, "gift": 3, "price": 10, "key": "polyglow_nudges"},
	"paint": {"level": 58, "gift": 1, "price": 15, "key": "polyglow_brushes"},
}
const POLYGLOW_MORE_MOVES := 5 # to carry on with a level when the moves run out
const POLYGLOW_MOVES_PRICE := 10
# Where things are kept in settings.cfg.
const POLYGLOW_STARS_KEY := "polyglow_stars"
const POLYGLOW_ENDLESS_KEY := "polyglow_endless"
const POLYGLOW_DAILY_KEY := "polyglow_daily"
const POLYGLOW_LUMENS_KEY := "polyglow_lumens"
const POLYGLOW_LIGHTS_KEY := "polyglow_lights" # the Daily Lights cards (scripts/polyglow_lights.gd)
const POLYGLOW_RACE_KEY := "polyglow_race" # the Circuit Race (scripts/polyglow_race.gd)
const POLYGLOW_DIAL_KEY := "polyglow_dial" # the Daily Dial (scripts/polyglow_dial.gd)
const POLYGLOW_PINS_KEY := "polyglow_pins" # the pins (scripts/polyglow_pins.gd)
# The "How they work" cards that have been shown.
const POLYGLOW_CARD_KEYS := {"locks": "polyglow_locks_seen", "portals": "polyglow_portals_seen", "vortexes": "polyglow_vortexes_seen", "bulbs": "polyglow_bulbs_seen", "clamps": "polyglow_clamps_seen", "comets": "polyglow_comets_seen",
	"covers": "polyglow_covers_seen", "generators": "polyglow_generators_seen"}
const POLYGLOW_HINTS_KEY := "polyglow_hints"
const POLYGLOW_FAST_KEY := "polyglow_fast"
const POLYGLOW_MUSIC_KEY := "polyglow_music" # these four are on unless they're turned off
const POLYGLOW_SOUNDS_KEY := "polyglow_sounds"
const POLYGLOW_VIBRATE_KEY := "polyglow_vibrate"
const POLYGLOW_FLASH_KEY := "polyglow_flash"
const POLYGLOW_PLAIN_KEY := "polyglow_plain" # a plain grey board


## Endless: pieces to clear to finish this stage.
static func polyglow_charge(stage: int) -> int:
	return POLYGLOW_CHARGE_START + POLYGLOW_CHARGE_STEP * (stage - 1)


## Endless: shapes in play at this stage. The hexagon joins at stage 4
## and the septagon at stage 8.
static func polyglow_endless_kinds(stage: int) -> int:
	return 5 if stage < 4 else 6 if stage < 8 else 7


## Endless: the chance that a piece falling in is a steel block. None before
## stage 3, then a little more each stage.
static func polyglow_block_chance(stage: int) -> float:
	return clampf((stage - 2) * 0.01, 0.0, 0.08)


## Moves for a Daily challenge with this much to do: about a fifth more than
## tests/polyglow_balance.gd usually needs. Extra shapes make it all slower.
static func polyglow_daily_moves(kinds: int, layers: int, blocks: int, gather: int) -> int:
	var extra := kinds - 5
	var need := gather * (0.19 + 0.18 * extra)
	if layers > 0:
		need += 10.4 + layers * (0.27 + 0.24 * extra)
	if blocks > 0:
		need += 4.4 + blocks * (0.17 + 0.33 * extra)
	return maxi(12, roundi(need * 1.2))


# --- Game 7: Lanternmoor (docs/RPG_DESIGN.md). A top-down RPG: walk round a
# town, talk to people, and fight monsters on the moor in turn-based battles.
# The maps are in scripts/rpg_maps.gd and the talking in scripts/rpg_story.gd.
const RPG_SAVE_PATH := "user://rpg_save.json"
const RPG_CELL := 48 # pixels per map square
const RPG_WALK_SPEED := 215.0 # pixels a second
const RPG_DASH_SPEED := 345.0 # holding the dash key, or with "Always dash" on
const RPG_SAVE_FILES := 5 # files to save to by hand, besides the autosave
const RPG_REACH := 66.0 # how close (pixels) you must be to talk to someone
const RPG_HERO_NAME := "Maren"
const RPG_START_COINS := 30
const RPG_START_ITEMS := {"tonic": 2, "moonwater": 1, "repair_kit": 0}
# The hero at level 1, before equipment, and what each level adds.
const RPG_BASE := {"hp": 120, "mp": 30, "attack": 10, "defence": 4, "agility": 8, "magic": 14, "magic_defence": 4}
const RPG_PER_LEVEL := {"hp": 14, "mp": 4, "attack": 3, "defence": 2, "agility": 1, "magic": 3, "magic_defence": 2}
const RPG_STATS := {"attack": "Attack", "defence": "Defence", "agility": "Agility", "magic": "Magic attack", "magic_defence": "Magic defence"}
# Each point of agility above the monster's is a chance to dodge, up to a limit,
# and makes running away more likely.
const RPG_DODGE_PER_POINT := 0.01
const RPG_DODGE_MAX := 0.25
# Equipment: one weapon, one suit of armour and three accessories at a time.
const RPG_SLOTS := {"weapon": "Weapon", "armour": "Armour", "charm1": "Accessory", "charm2": "Accessory", "charm3": "Accessory"}
const RPG_START_EQUIPMENT := {"weapon": "wardens_blade", "armour": "wardens_leathers", "charm1": "", "charm2": "", "charm3": ""}
# "kind" is which slots it fits. "sold" is who sells it (an id in rpg_story.gd);
# without it, it can only be earned.
const RPG_EQUIPMENT := {
	"wardens_blade": {"name": "Warden's Blade", "kind": "weapon", "attack": 4, "about": "Plain steel, honestly made. Every warden is given one."},
	"moor_falchion": {"name": "Moor Falchion", "kind": "weapon", "attack": 8, "agility": -1, "cost": 70, "sold": "smith", "about": "A broad, heavy blade for broad, heavy monsters."},
	"lantern_steel": {"name": "Lantern Steel", "kind": "weapon", "attack": 7, "magic": 6, "cost": 130, "sold": "smith", "about": "Forged beside the First Lantern. It never quite stops glowing."},
	"wardens_leathers": {"name": "Warden's Leathers", "kind": "armour", "defence": 2, "magic_defence": 1, "about": "Light travelling leathers, soft with use."},
	"studded_leathers": {"name": "Studded Leathers", "kind": "armour", "defence": 6, "magic_defence": 1, "agility": -1, "cost": 60, "sold": "smith", "about": "Steel studs turn a bite into a bruise."},
	"waxed_coat": {"name": "Waxed Coat", "kind": "armour", "defence": 4, "magic_defence": 6, "agility": 1, "cost": 95, "sold": "smith", "about": "Keeps out the rain, and the spores."},
	"swift_ribbon": {"name": "Swift Ribbon", "kind": "charm", "agility": 5, "cost": 40, "sold": "merchant", "about": "Tie it on and your feet feel lighter."},
	"ember_ring": {"name": "Ember Ring", "kind": "charm", "magic": 4, "cost": 50, "sold": "merchant", "about": "Warm to the touch, even in the rain."},
	"moss_ward": {"name": "Moss Ward", "kind": "charm", "magic_defence": 5, "cost": 35, "sold": "merchant", "about": "A pressed leaf that gloomcaps seem to respect."},
	"iron_band": {"name": "Iron Band", "kind": "charm", "defence": 2, "cost": 45, "sold": "merchant", "about": "Heavy, ugly and very hard to dent."},
	"tusk_charm": {"name": "Tusk Charm", "kind": "charm", "attack": 3, "defence": 2, "about": "A chip of Old Thornhide's tusk. Lanternmoor's thanks."},
}
# TP ("technique points") fill up as you fight and pay for the strongest blow.
const RPG_TP_MAX := 100
const RPG_TP_ATTACK := 12 # gained by attacking
const RPG_TP_HURT := 18 # gained by being hit
const RPG_TP_GUARD := 20 # gained by guarding
const RPG_MP_GUARD := 4
const RPG_GUARD_CUT := 0.5 # guarding halves a hit
const RPG_RUN_CHANCE := 0.7
const RPG_COINS_LOST := 0.1 # share of your coins lost when you are beaten
# Gear wears out as you fight. Worn gear makes attack and defence weaker.
const RPG_GEAR_MAX := 100
const RPG_WEAR_ATTACK := 1
const RPG_WEAR_HURT := 2
const RPG_GEAR_WORN := 30 # at or below this, gear is "worn"...
const RPG_WORN_POWER := 0.8 # ...and works this well
const RPG_BROKEN_POWER := 0.55 # with no durability left
const RPG_REPAIR_COST := 0.4 # coins per point at the smithy
const RPG_INN_COST := 10
# "power" multiplies attack, or magic attack for "light", which ignores defence.
const RPG_SKILLS := {
	"flare": {"name": "Lantern Flare", "mp": 8, "power": 1.6, "light": true, "about": "A burst of lantern light. Ignores defence; boglings hate it."},
	"mend": {"name": "Mend", "mp": 10, "heal": 0.45, "about": "Heals 45% of your HP."},
	"sunder": {"name": "Sundering Blow", "tp": 40, "power": 2.4, "about": "A huge sword blow. Costs TP, which fill up as you fight."},
}
const RPG_ITEMS := {
	"tonic": {"name": "Red Tonic", "cost": 12, "hp": 60, "about": "Heals 60 HP."},
	"moonwater": {"name": "Moonwater", "cost": 18, "mp": 20, "about": "Gives back 20 MP."},
	"repair_kit": {"name": "Repair Kit", "cost": 15, "gear": 40, "about": "Mends 40 points of gear."},
}
const RPG_MONSTERS := {
	"bogling": {"name": "Bogling", "hp": 42, "attack": 15, "defence": 3, "agility": 8, "xp": 16, "coins": 8, "light_weak": 1.5},
	"gloomcap": {"name": "Gloomcap", "hp": 56, "attack": 18, "defence": 5, "agility": 5, "xp": 24, "coins": 12, "spores": 0.3},
	"thornhide": {"name": "Old Thornhide", "hp": 340, "attack": 34, "defence": 8, "agility": 7, "xp": 120, "coins": 100, "charge_every": 3},
}
const RPG_SPORES_MP := 6 # MP lost to a Gloomcap's spores
const RPG_CHARGE_POWER := 2.0 # Old Thornhide's charge, the turn after it paws the ground
const RPG_QUEST_KILLS := 3 # monsters to beat for the first notice
const RPG_REWARD_FIRST := 60
const RPG_REWARD_BOSS := 150


## XP needed to go from this level to the next.
static func rpg_xp_needed(level: int) -> int:
	return roundi(40.0 * pow(level, 1.4))

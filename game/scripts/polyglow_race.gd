class_name PolyglowRace
extends RefCounted
## The Circuit Race: be first of five to clear 15 different Campaign levels.
## The four rivals are the computer's: each one's finishing time is settled
## when the race starts, and they keep going while the game is closed.
## Three wins in a row open one Champions Race, with quicker rivals. This only
## counts and pays; the page is in polyglow_events.gd. Times are in seconds, as
## Time.get_unix_time_from_system() gives them. Every number is our guess.

const STEPS := 15
const HOUR := 3600.0
const TROPHIES := 3 # wins in a row for a Champions Race
const QUICK := 2.0 * HOUR # win before this for a few more Lumens...
const QUICK_LUMENS := [5, 7] # ...in a normal race and a Champions Race
## How long each rival takes, in hours: a random time from the first to the second.
const HOURS := [[4.0, 9.0], [8.0, 18.0], [14.0, 32.0], [22.0, 48.0]]
const CHAMPION_SPEED := 0.5 # their times are cut to this
## For 1st, 2nd and 3rd (see PolyglowLevels.give).
const PRIZES := [
	{"lumens": 25, "zap": 1, "nudge": 1, "paint": 1, "pins": 6},
	{"lumens": 12, "zap": 1, "pins": 4},
	{"lumens": 6, "pins": 2},
]
## The rivals' names and shapes. The player is the circle.
const RIVALS := [["Ember", "lens"], ["Volt", "triangle"], ["Moss", "square"], ["Drift", "pentagon"], ["Dusk", "hexagon"], ["Viola", "septagon"]]


## {"start" (0: no race on), "champions", "rivals", "cleared" (level numbers),
## "finished" (when the player got there, or 0), "wins" (in a row)}
static func state() -> Dictionary:
	var saved: Dictionary = Prefs.get_value(GameSettings.POLYGLOW_RACE_KEY, {}).duplicate(true)
	return {"start": 0.0, "champions": false, "rivals": [], "cleared": [], "finished": 0.0, "wins": 0}.merged(saved, true)


static func running() -> bool:
	return state()["start"] > 0.0


## Whether the next race is a Champions Race.
static func champions_next() -> bool:
	return state()["wins"] >= TROPHIES


static func join(now: float, rng := RandomNumberGenerator.new()) -> void:
	var race := state()
	if race["start"] > 0.0:
		return
	race["champions"] = race["wins"] >= TROPHIES
	race["start"] = now
	race["cleared"] = []
	race["finished"] = 0.0
	var spare := range(RIVALS.size())
	race["rivals"] = []
	for hours: Array in HOURS:
		var who: Array = RIVALS[spare.pop_at(rng.randi_range(0, spare.size() - 1))]
		var time := rng.randf_range(hours[0], hours[1]) * HOUR * (CHAMPION_SPEED if race["champions"] else 1.0)
		# `bend` makes some start fast and tire, and others the other way round.
		race["rivals"].append({"name": who[0], "kind": who[1], "time": time, "bend": rng.randf_range(0.75, 1.3)})
	Prefs.set_value(GameSettings.POLYGLOW_RACE_KEY, race)


## Counts a Campaign level the player cleared. False if it doesn't move them
## on: no race, the race is over, or the level has counted in this race already.
static func step(level: int, now: float) -> bool:
	var race := state()
	if race["start"] <= 0.0 or is_over(now) or level in race["cleared"]:
		return false
	race["cleared"].append(level)
	if race["cleared"].size() >= STEPS:
		race["finished"] = maxf(now, race["start"])
	Prefs.set_value(GameSettings.POLYGLOW_RACE_KEY, race)
	return true


## How many levels a rival has cleared.
static func rival_steps(rival: Dictionary, race: Dictionary, now: float) -> int:
	var part := clampf((now - race["start"]) / rival["time"], 0.0, 1.0)
	return STEPS if part >= 1.0 else mini(STEPS - 1, int(pow(part, rival["bend"]) * STEPS))


## Over when the player finishes, or three rivals have.
static func is_over(now: float) -> bool:
	var race := state()
	return race["start"] > 0.0 and (race["finished"] > 0.0 or _home(race, now) >= PRIZES.size())


## The player's place, from 1 to 5. A draw goes to the player.
static func place(now: float) -> int:
	var race := state()
	if race["finished"] > 0.0:
		return 1 + _home(race, race["finished"])
	var mine: int = race["cleared"].size()
	var ahead := 0
	for rival: Dictionary in race["rivals"]:
		if rival_steps(rival, race, now) > mine:
			ahead += 1
	return 1 + ahead


## Seconds left to win in for the quick finish bonus, or 0.
static func quick_left(now: float) -> float:
	var race := state()
	return 0.0 if race["start"] <= 0.0 or is_over(now) else clampf(QUICK - (now - race["start"]), 0.0, QUICK)


## What the player gets for a race that's over, {} for nothing.
static func prize(now: float) -> Dictionary:
	var race := state()
	if not is_over(now) or race["finished"] <= 0.0 or place(now) > PRIZES.size():
		return {}
	var won: Dictionary = PRIZES[place(now) - 1].duplicate()
	if place(now) == 1:
		if race["champions"]:
			won["lumens"] *= 2
		if race["finished"] - race["start"] <= QUICK:
			won["lumens"] += QUICK_LUMENS[int(race["champions"])]
	return won


## Ends a race that's over: counts the win, or sets the row back to none, and
## pays. Returns what was given.
static func collect(now: float) -> Dictionary:
	if not is_over(now):
		return {}
	var race := state()
	var won := prize(now)
	var first: bool = race["finished"] > 0.0 and place(now) == 1
	Prefs.set_value(GameSettings.POLYGLOW_RACE_KEY, {"wins": race["wins"] + 1 if first and not race["champions"] else 0})
	return PolyglowLevels.give(won)


# How many rivals had finished by a time.
static func _home(race: Dictionary, by: float) -> int:
	return race["rivals"].filter(func(rival: Dictionary) -> bool: return by - race["start"] >= rival["time"]).size()

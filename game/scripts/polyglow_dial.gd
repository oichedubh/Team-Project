class_name PolyglowDial
extends RefCounted
## The Daily Dial: one free booster a day, picked at random. Each day also
## turns the dial one step, from 1 to Max. At Max every day has a chance of
## the jackpot, which sets the dial back. Missing a day loses nothing. This
## only counts and pays; the page is in polyglow_events.gd. Dates are like
## "2026-12-30".

const MAX := 7
const CHANCE := 0.34 # of the jackpot, each day at Max
const JACKPOT := {"lumens": 40, "zap": 1, "nudge": 1, "paint": 1, "pins": 6}
const NO_BOOSTER := {"lumens": 10} # until the first booster has come in


static func step() -> int:
	return Prefs.get_value(GameSettings.POLYGLOW_DIAL_KEY, {}).get("step", 0)


static func ready(date: String) -> bool:
	return Prefs.get_value(GameSettings.POLYGLOW_DIAL_KEY, {}).get("day", "") != date


## Takes the day's treat: {"jackpot": true or false, "prize": what was given},
## or {} if it's been taken.
static func turn(date: String, rng := RandomNumberGenerator.new()) -> Dictionary:
	if not ready(date):
		return {}
	var now := mini(MAX, step() + 1)
	var jackpot := now == MAX and rng.randf() < CHANCE
	var prize := JACKPOT
	if not jackpot:
		var known := GameSettings.POLYGLOW_BOOSTERS.keys().filter(func(what: String) -> bool: return PolyglowLevels.boosters(what) >= 0)
		prize = NO_BOOSTER if known.is_empty() else {known[rng.randi_range(0, known.size() - 1)]: 1}
	Prefs.set_value(GameSettings.POLYGLOW_DIAL_KEY, {"day": date, "step": 0 if jackpot else now})
	return {"jackpot": jackpot, "prize": PolyglowLevels.give(prize)}

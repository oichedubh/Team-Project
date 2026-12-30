class_name PolyglowLights
extends RefCounted
## Daily Lights: three cards with six lamps each. Every card has a task each
## day, and finishing it lights one lamp, at most one a day. A card with all
## its lamps lit gives a chest of Lumens, Zaps and pins. An unfinished card starts
## again after two weeks. What's here only counts and pays; the page is in
## polyglow_events.gd, and polyglow_game.gd reports what the player does. It's
## kept in settings.cfg through Prefs. Dates are like "2026-12-30".

const LAMPS := 6
const DAYS := 14 # to fill a card
## Harder cards have better chests. Each day has one task from the list:
## [what to do, how many]. What can be "wins", "made" (special pieces),
## "pieces" (cleared), "prisms" (made) or "daily".
const CARDS := [
	{"name": "Starter", "lumens": 15, "zaps": 1, "pins": 2, "tasks": [["wins", 1], ["made", 8], ["pieces", 200]]},
	{"name": "Bright", "lumens": 30, "zaps": 2, "pins": 3, "tasks": [["made", 25], ["pieces", 600], ["wins", 3]]},
	{"name": "Brilliant", "lumens": 60, "zaps": 3, "pins": 5, "tasks": [["wins", 6], ["daily", 1], ["prisms", 4]]},
]
const WORDS := {
	"wins": ["Clear a level", "Clear %d levels"],
	"made": ["Make a special piece", "Make %d special pieces"],
	"pieces": ["Clear a piece", "Clear %d pieces"],
	"prisms": ["Make a Prism", "Make %d Prisms"],
	"daily": ["Finish the Daily challenge", "Finish %d Daily challenges"],
}


## Today's task on a card: [what, how many].
static func task(card: int, date: String) -> Array:
	var list: Array = CARDS[card]["tasks"]
	return list[posmod(_day_number(date), list.size())]


static func task_words(card: int, date: String) -> String:
	var job := task(card, date)
	return WORDS[job[0]][0] if job[1] == 1 else WORDS[job[0]][1] % job[1]


## Everything as it stands on a date: "day", "counts" (what's been done that
## day) and "cards", each {"start", "lit" (lamps), "last" (the day of the last one)}.
static func state(date: String) -> Dictionary:
	var saved: Dictionary = Prefs.get_value(GameSettings.POLYGLOW_LIGHTS_KEY, {}).duplicate(true)
	if saved.get("day", "") != date:
		saved["day"] = date
		saved["counts"] = {}
	var cards: Array = saved.get("cards", [])
	while cards.size() < CARDS.size():
		cards.append({"start": date, "lit": 0, "last": ""})
	for card: Dictionary in cards:
		var age := _day_number(date) - _day_number(card["start"])
		if card["lit"] < LAMPS and (age >= DAYS or age < 0): # out of time, or the clock went back
			card["start"] = date
			card["lit"] = 0
	saved["cards"] = cards
	return saved


## Days left on a card, counting today.
static func days_left(card: int, date: String) -> int:
	return DAYS - (_day_number(date) - _day_number(state(date)["cards"][card]["start"]))


static func is_full(card: int, date: String) -> bool:
	return state(date)["cards"][card]["lit"] >= LAMPS


static func any_full(date: String) -> bool:
	return range(CARDS.size()).any(func(card: int) -> bool: return is_full(card, date))


## Adds to the day's counts ({"pieces": 12, "made": 1}). Returns the names of
## the cards that got a lamp for it.
static func add(counts: Dictionary, date: String) -> Array:
	var now := state(date)
	for what: String in counts:
		now["counts"][what] = now["counts"].get(what, 0) + counts[what]
	var lit := []
	for i in CARDS.size():
		var card: Dictionary = now["cards"][i]
		var job := task(i, date)
		if card["last"] != date and card["lit"] < LAMPS and now["counts"].get(job[0], 0) >= job[1]:
			card["lit"] += 1
			card["last"] = date
			lit.append(CARDS[i]["name"])
	Prefs.set_value(GameSettings.POLYGLOW_LIGHTS_KEY, now)
	return lit


## What a card's chest holds: [Lumens, Zaps]. Before the Zap has come in
## (level 7), its worth in Lumens instead. There's a pack of pins too.
static func prize(card: int) -> Array:
	var chest: Dictionary = CARDS[card]
	if PolyglowLevels.boosters("zap") < 0:
		return [chest["lumens"] + chest["zaps"] * GameSettings.POLYGLOW_BOOSTERS["zap"]["price"], 0]
	return [chest["lumens"], chest["zaps"]]


## Pays out a full card and starts it afresh. Its next lamp waits until
## tomorrow if today's is used. False if it isn't full.
static func open_chest(card: int, date: String) -> bool:
	if not is_full(card, date):
		return false
	var now := state(date)
	now["cards"][card] = {"start": date, "lit": 0, "last": now["cards"][card]["last"]}
	Prefs.set_value(GameSettings.POLYGLOW_LIGHTS_KEY, now)
	var paid := prize(card)
	PolyglowLevels.earn(paid[0])
	if paid[1] > 0:
		PolyglowLevels.add_boosters("zap", paid[1])
	PolyglowPins.add_pack(CARDS[card]["pins"])
	return true


static func _day_number(date: String) -> int:
	return Time.get_unix_time_from_datetime_string(date) / 86400

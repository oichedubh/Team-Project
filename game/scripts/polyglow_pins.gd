class_name PolyglowPins
extends RefCounted
## Pins to collect: three sets of nine, in packs that the events give. A full
## set gives a booster, and all 27 give a bigger prize and the award pin. One
## you have already is worth a Lumen. This only counts and pays; the page is
## in polyglow_events.gd and the pictures are in polyglow_pin.gd. Our own designs.

## Each set: its name, what it gives when it's full, and its pins, as
## [name, picture (PolyglowIcon), how rare: 0 common, 1 rare, 2 brilliant].
const SETS := [
	{"name": "Shapes", "prize": {"zap": 1}, "pins": [
		["Red Circle", "circle", 0], ["Orange Lens", "lens", 0], ["Yellow Triangle", "triangle", 0],
		["Green Square", "square", 0], ["Blue Pentagon", "pentagon", 0], ["Indigo Hexagon", "hexagon", 1],
		["Violet Septagon", "septagon", 1], ["Lumen", "lumen", 1], ["All Seven", "shapes", 2]]},
	{"name": "Sparks", "prize": {"nudge": 1}, "pins": [
		["Wide Beam", "row", 0], ["Tall Beam", "column", 0], ["Dart", "dart", 0],
		["Nudge", "nudge", 0], ["Spark", "sparks", 0], ["Nova", "nova", 1],
		["Brush", "paint", 1], ["Comet", "comets", 1], ["Prism", "prism", 2]]},
	{"name": "Machines", "prize": {"paint": 1}, "pins": [
		["Static", "static", 0], ["Barrier", "barriers", 0], ["Glass", "covers", 0],
		["Lock", "locks", 0], ["Bulb", "bulbs", 0], ["Generator", "generators", 1],
		["Portal", "portals", 1], ["Vortex", "vortexes", 1], ["Lockbox", "lockbox", 2]]},
]
const EACH := 9
const ALL_PRIZE := {"lumens": 60, "zap": 1, "nudge": 1, "paint": 1}
const AGAIN := 1 # Lumens for a pin you have
const CHANCES := [0.72, 0.23, 0.05] # of each rarity, for every pin in a pack
const BIG_PACK := 4 # a pack this size or bigger has at least one rare pin


## {"owned" (pin numbers, counted through all the sets), "packs" (sizes waiting
## to be opened), "award" (all 27 found)}
static func state() -> Dictionary:
	var saved: Dictionary = Prefs.get_value(GameSettings.POLYGLOW_PINS_KEY, {}).duplicate(true)
	return {"owned": [], "packs": [], "award": false}.merged(saved, true)


static func pin(number: int) -> Array:
	return SETS[number / EACH]["pins"][number % EACH]


static func total() -> int:
	return SETS.size() * EACH


static func packs() -> int:
	return state()["packs"].size()


static func add_pack(size: int) -> void:
	var now := state()
	now["packs"].append(size)
	Prefs.set_value(GameSettings.POLYGLOW_PINS_KEY, now)


## Opens the pack that's waited longest: {"pins": [[number, is it new], ...],
## "sets" (names of the sets it filled), "all" (it was the last of the 27),
## "lumens" (for the ones you had)}. {} if there's none.
static func open_pack(rng := RandomNumberGenerator.new()) -> Dictionary:
	var now := state()
	if now["packs"].is_empty():
		return {}
	var size: int = now["packs"].pop_front()
	var got := {"pins": [], "sets": [], "all": false, "lumens": 0}
	var best := 0
	for i in size:
		var rarity := 0
		var roll := rng.randf()
		while rarity < CHANCES.size() - 1 and roll >= CHANCES[rarity]:
			roll -= CHANCES[rarity]
			rarity += 1
		if i == size - 1 and size >= BIG_PACK and best == 0:
			rarity = maxi(1, rarity)
		best = maxi(best, rarity)
		var choices := range(total()).filter(func(number: int) -> bool: return pin(number)[2] == rarity)
		var number: int = choices[rng.randi_range(0, choices.size() - 1)]
		var is_new: bool = number not in now["owned"]
		got["pins"].append([number, is_new])
		if not is_new:
			got["lumens"] += AGAIN
			continue
		now["owned"].append(number)
		if owned_in(number / EACH, now) == EACH:
			got["sets"].append(number / EACH)
	if now["owned"].size() == total() and not now["award"]:
		now["award"] = true
		got["all"] = true
	Prefs.set_value(GameSettings.POLYGLOW_PINS_KEY, now)
	PolyglowLevels.earn(got["lumens"])
	for which: int in got["sets"]:
		PolyglowLevels.give(SETS[which]["prize"])
	if got["all"]:
		PolyglowLevels.give(ALL_PRIZE)
	return got


static func owned_in(which: int, now := state()) -> int:
	return now["owned"].filter(func(number: int) -> bool: return number / EACH == which).size()

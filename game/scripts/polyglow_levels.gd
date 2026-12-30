class_name PolyglowLevels
extends RefCounted
## What there is to play in Polyglow and how the player has done: the
## Campaign's levels, the Endless set-up, the Daily challenge made from the
## date, and the stars and bests (kept in settings.cfg through Prefs).
##
## To add a level, add a line to LEVELS:
##   name    what it's called
##   moves   swaps you get (tests/polyglow_balance.gd helps to set these)
##   kinds   the shapes in play: a list of names, or how many to take from
##           the start of PolyglowRules.KINDS (4 is easy, 7 hard)
##   goals   what to clear: a shape from PolyglowRules.KINDS and how many.
##           "static", "blocks", "barriers", "bulbs" and "comets" mean all of them; the number
##           is counted from the layout.
##   stars   the score for three stars; two thirds of it is two stars
##   layout  (optional) rows of the same length, up to 9 across and 9 down:
##             .  any shape          0 to 6  that shape from KINDS
##             s  static             S  thick static (two layers)
##             b  steel block, falls
##             w  barrier, stays put W, X, Y, Z  with two to five layers
##             r, R  a barrier with one or two layers and a clamp, which is one more
##             c  a comet
##             h, i, j, k, l  a bulb with one to five layers
##             A to G  a Nova of that shape from KINDS     P  a Prism
##             _  starts empty       (space)  not part of the board
##   static  (optional) rows of digits, the layers of static on each square,
##           when the layout is already using that square for something
##   beams   (optional) square -> "row" or "column", to start as a Beam
##   exits   (optional) true: comets go home from the foot of every column
##   lockbox (optional) true: a box under the board, which opens when all the
##           barriers are gone (only for show: the goal is the barriers)
##   dispensers  (optional) column -> ["beam", "nova" or "prism", n]: one in every n
##           pieces that come in at the top of that column is special

const FOUR := ["lens", "square", "pentagon", "septagon"]
const RED_FOUR := ["circle", "square", "pentagon", "septagon"]
const FIVE := ["circle", "lens", "square", "pentagon", "septagon"]

const LEVELS := [
	{"name": "Blue Signal", "moves": 28, "stars": 11300, "kinds": FOUR, "goals": {"pentagon": 40}},
	{"name": "Breakthrough", "moves": 25, "stars": 12700, "kinds": FOUR, "goals": {"barriers": 0}, "dispensers": {1: ["beam", 4], 7: ["beam", 4]}, "layout": [
		"     ...", "     ...", " .......", " ..wwwww", "...wwwww", " ..wwwww", " ..wwwww", " ..wwwww"]},
	{"name": "Spire", "moves": 25, "stars": 8800, "kinds": FOUR, "goals": {"barriers": 0}, "layout": [
		"  w4w  ", "  434  ", " WW4WW ", " WW4WW ", "BW4w6WB", "WW6W4WW", "wWWwWWw", " wWBWw "]},
	{"name": "Powerhouse", "moves": 25, "stars": 19200, "kinds": FOUR, "goals": {"barriers": 0, "square": 50}, "dispensers": {4: ["prism", 6]}, "layout": [
		" w44344w ", " www4www ", " w3w3w3w ", "wwwwwwwww", "3w3w3w3w3", "3WWWWWWW3", "WWWW3WWWW", "3W3WWW3W3"]},
	{"name": "Porthole", "moves": 15, "stars": 3700, "kinds": FOUR, "goals": {"static": 0}, "layout": [
		"  343  ", " 41614 ", "3141413", "4614164", "3141413", " 41614 ", "  343  "], "static": [
		"0000000", "0011100", "0111110", "0111110", "0111110", "0011100", "0000000"]},
	{"name": "Diamond", "moves": 25, "stars": 10500, "kinds": RED_FOUR, "goals": {"static": 0}, "layout": [
		"   404   ", "  43634  ", " 4340434 ", "434363434", "060606060", "434363434", " 4340434 ", "  43634  ", "   404   "], "static": [
		"000000000", "000111000", "001111100", "022222220", "022222220", "022222220", "001111100", "000111000", "000000000"]},
	{"name": "The Vault", "moves": 25, "stars": 40000, "kinds": RED_FOUR, "goals": {"static": 0}, "dispensers": {2: ["beam", 4], 6: ["beam", 4]}, "layout": [
		"   363   ", "  36063  ", " 3604063 ", "360434063", "60wwwww06", "0ww___ww0", "ww_____ww", "w_______w", "w_______w"], "static": [
		"000000000", "000000000", "000000000", "000000000", "000000000", "000111000", "001111100", "011111110", "011111110"]},
	{"name": "Strongboxes", "moves": 30, "stars": 7000, "kinds": FIVE, "goals": {"barriers": 0, "pentagon": 40}, "layout": [
		"........", "........", "..Z..Z..", "..Z..Z..", "........", "..Z..Z..", "..Z..Z..", "........", "........"]},
	{"name": "Undercover", "moves": 25, "stars": 3900, "kinds": RED_FOUR, "goals": {"static": 0}, "layout": [
		" 434 434 ", "w44w w44w", "wwwwwwwww", "wwwwwwwww", "wwwwwwwww"], "static": [
		"000000000", "000101000", "011111110", "011111110", "011111110"]},
	{"name": "Bedrock", "moves": 27, "stars": 20000, "kinds": RED_FOUR, "goals": {"barriers": 0}, "layout": [
		"404   404", "0404P4040", "wwwwwwwww", "wEwEwEwEw", "WWWWWWWWW", "WWWWWWWWW", "WAXAXAXAW", "WXXXXXXXW"]},
	{"name": "Pedestal", "moves": 27, "stars": 15500, "kinds": RED_FOUR, "goals": {"bulbs": 0, "barriers": 0}, "layout": [
		"  36363  ", "  63636  ", "  wwhww  ", "  wwwww  ", " whwhwhw ", "WWWWWWWWW", "iWiWiWiWi", "WWWWWWWWW", "iWiWiWiWi"]},
	{"name": "Light Bulbs", "moves": 25, "stars": 8300, "kinds": FIVE, "goals": {"static": 0}, "layout": [
		"1h161h1", "61i1i16", "h61h16h", "4i616i4", "34i0i43", "i34i43i", "6j343j6", "16j3j61", "i16j61i"], "static": [
		"1111111", "1111111", "1111111", "1111111", "1111111", "1111111", "1111111", "1111111", "1111111"]},
	{"name": "Keystone", "moves": 30, "stars": 18900, "kinds": RED_FOUR, "goals": {"static": 0, "barriers": 0, "bulbs": 0}, "layout": [
		"wh34343hw", "jw43434wj", "kwh434hwk", "Wjw343wjW", "Wkwh3hwkW", " Wjw4wjW ", " WkwhwkW ", "  WjWjW  ", "  WkWkW  "], "static": [
		"111111111", "111111111", "111111111", "111111111", "011111110", "011111110", "011111110", "001111100", "000000000"]},
	{"name": "Heartbeat", "moves": 25, "stars": 22000, "kinds": FIVE, "goals": {"barriers": 0, "circle": 45}, "dispensers": {2: ["nova", 4], 4: ["nova", 4], 6: ["nova", 4]}, "layout": [
		" 634 436 ", "644141446", "3BWWBWWB3", "1WW0W0WW1", " WAW0WAW ", "  W0W0W  ", "   W0W   ", "    W    "]},
	{"name": "Deep Static", "moves": 25, "stars": 12400, "kinds": FIVE, "goals": {"static": 0}, "dispensers": {1: ["beam", 4], 5: ["beam", 4]}, "beams": {Vector2i(1, 0): "column", Vector2i(5, 0): "column"}, "layout": [
		"6460646", "4343434", "0w030w0", "0w060w0", "hwWWWwh", "WWWWWWW", "whwWwhw", "wwwWwww", "BwwWwwB"], "static": [
		"0000000", "1111111", "1122211", "1122211", "1111111", "1212121", "1212121", "1212121", "1111111"]},
	{"name": "Chandelier", "moves": 25, "stars": 9200, "kinds": FIVE, "goals": {"static": 0, "bulbs": 0}, "layout": [
		"   303   ", "  63600  ", " 3466310 ", " 411h341 ", "i6i616i3i", "364h4h643", "j0j364j6j", " 13h4h14 ", " 6k030k1 "], "static": [
		"000000000", "000020000", "000222000", "022222220", "121222121", "222121222", "121222121", "022121220", "021222120"]},
	{"name": "Landslide", "moves": 27, "stars": 19400, "kinds": ["circle", "lens", "pentagon", "septagon"], "goals": {"barriers": 0}, "layout": [
		"160  1061", "Y4w  6106", "wYwwwE610", "wwY4wPE61", "wwwYwww  ", "Z4wwY4w  ", "WZwwwYww0", " WZ4wwY46", "  WZwwwY1"]},
	{"name": "Butterfly", "moves": 30, "stars": 12400, "kinds": FIVE, "goals": {"static": 0}, "dispensers": {4: ["prism", 6]}, "layout": [
		"h0j   j0h", "0k41 16k6", "k034i306k", "i43i6i04i", "j0j606j0j", "i14i6i61i", "k361i664k", "1k43 31k6", "h0k   k1h"], "static": [
		"122000221", "220000022", "200202002", "102020201", "100222001", "102020201", "200202002", "220000022", "122000221"]},
	{"name": "Lantern", "moves": 27, "stars": 5600, "kinds": FIVE, "goals": {"static": 0, "barriers": 0}, "beams": {Vector2i(4, 1): "row"}, "layout": [
		"    P    ", "   646   ", "  13131  ", " 6060606 ", "3W3W3W3W3", "W1W1W1W1W", " X4X4X4X ", " 4X4X4X4 ", "  1X4X1  "], "static": [
		"000000000", "000010000", "000111000", "001111100", "012121210", "021212120", "002121200", "011212110", "001111100"]},
	{"name": "Lockbox", "moves": 23, "stars": 28100, "kinds": RED_FOUR, "goals": {"barriers": 0}, "lockbox": true, "layout": [
		"303030330", "330www033", "003www300", "330www033", "wwwWWWwww", "wwwWWWwww", "WWRRRRRWW", "WWRRRRRWW"]},
	{"name": "Comet Fall", "moves": 15, "stars": 7500, "kinds": FOUR, "goals": {"comets": 0}, "exits": true, "beams": {Vector2i(4, 1): "column"}, "layout": [
		"  c4c4c  ", "  61416  ", "  36363  ", "  14341  ", "141161141", "164363461", " 1631361 ", "  46364  ", "   131   "]},
	{"name": "First Light", "moves": 24, "stars": 2500, "kinds": 7, "goals": {"circle": 12, "septagon": 12}},
	{"name": "Indigo Shift", "moves": 22, "stars": 2900, "kinds": 6, "goals": {"hexagon": 18, "circle": 18}},
	{"name": "Corner Noise", "moves": 26, "stars": 5400, "kinds": 5, "goals": {"static": 0}, "layout": [
		"sss..sss", "ss....ss", "s......s", "........", "........", "s......s", "ss....ss", "sss..sss"]},
	{"name": "Traffic Lights", "moves": 20, "stars": 2900, "kinds": 6, "goals": {"circle": 16, "lens": 16, "square": 16}},
	{"name": "Foundation", "moves": 27, "stars": 6200, "kinds": 5, "goals": {"blocks": 0, "square": 20}, "layout": [
		"........", "........", "........", "........", "........", "bb....bb", "bb....bb", "bbbbbbbb"]},
	{"name": "Dense Static", "moves": 24, "stars": 4700, "kinds": 5, "goals": {"static": 0}, "layout": [
		"........", "...SS...", "...SS...", ".SS..SS.", ".SS..SS.", "...SS...", "...SS...", "........"]},
	{"name": "Blue Rush", "moves": 25, "stars": 3000, "kinds": 6, "goals": {"pentagon": 26}},
	{"name": "Seventh Side", "moves": 25, "stars": 2400, "kinds": 7, "goals": {"septagon": 18}},
	{"name": "Checkerboard", "moves": 24, "stars": 6000, "kinds": 5, "goals": {"static": 0, "circle": 25}, "layout": [
		"s.s.s.s.", ".s.s.s.s", "s.s.s.s.", ".s.s.s.s", "s.s.s.s.", ".s.s.s.s", "s.s.s.s.", ".s.s.s.s"]},
	{"name": "Four Winds", "moves": 20, "stars": 2900, "kinds": 6, "goals": {"lens": 15, "square": 15, "pentagon": 15, "hexagon": 15}},
	{"name": "Pillars", "moves": 30, "stars": 3500, "kinds": 6, "goals": {"blocks": 0}, "layout": [
		"........", "b......b", "b......b", "b..bb..b", "b..bb..b", "b......b", "b......b", "........"]},
	{"name": "Clean Sweep", "moves": 25, "stars": 5000, "kinds": 5, "goals": {"static": 0, "blocks": 0}, "layout": [
		"ssssssss", "ssssssss", "........", "........", "..bbbb..", "........", "........", "bb....bb"]},
	{"name": "Heat Haze", "moves": 32, "stars": 2800, "kinds": 7, "goals": {"circle": 18, "lens": 18, "triangle": 18}},
	{"name": "Lighthouse", "moves": 28, "stars": 3300, "kinds": 6, "goals": {"static": 0}, "layout": [
		"........", ".ssssss.", ".s....s.", ".s.SS.s.", ".s.SS.s.", ".s....s.", ".ssssss.", "........"]},
	{"name": "Studs", "moves": 29, "stars": 3500, "kinds": 6, "goals": {"triangle": 20, "hexagon": 20, "blocks": 0}, "layout": [
		"........", "........", "........", "b.b..b.b", "........", "........", "b.b..b.b", "........"]},
	{"name": "Double Locked", "moves": 29, "stars": 4100, "kinds": 6, "goals": {"blocks": 0, "square": 20}, "layout": [
		"........", "........", "........", "bbbbbbbb", "........", "........", "bbbbbbbb", "........"]},
	{"name": "Halo", "moves": 46, "stars": 4500, "kinds": 7, "goals": {"septagon": 16, "static": 0}, "layout": [
		"..ssss..", ".s....s.", "s......s", "s......s", "s......s", "s......s", ".s....s.", "..ssss.."]},
	{"name": "Undergrowth", "moves": 43, "stars": 6300, "kinds": 6, "goals": {"static": 0, "blocks": 0}, "layout": [
		"........", ".SS..SS.", ".SS..SS.", "........", "...bb...", "s..bb..s", "ss....ss", "ssssssss"]},
	{"name": "Full Spectrum", "moves": 29, "stars": 2500, "kinds": 7, "goals": {"circle": 12, "triangle": 12, "pentagon": 12, "septagon": 12, "static": 0}, "layout": [
		"........", "..ssss..", "..sSSs..", "..sSSs..", "..ssss..", "........", "........", "........"]},
]


## Stars for finishing a level with this score: 1 to 3.
static func stars(level: Dictionary, score: int) -> int:
	var share := float(score) / star_score(level)
	return 3 if share >= 1.0 else 2 if share >= 2.0 / 3.0 else 1


## The score that fills the star bar.
static func star_score(level: Dictionary) -> int:
	return level.get("stars", level["moves"] * GameSettings.POLYGLOW_STAR_POINTS)


## The stars won on each level so far (0 for not finished).
static func saved_stars() -> Array:
	var saved: Array = Prefs.get_value(GameSettings.POLYGLOW_STARS_KEY, [])
	var result := []
	for i in LEVELS.size():
		result.append(int(saved[i]) if i < saved.size() else 0)
	return result


## Keeps the best result for a level (0 is the first).
static func save_stars(index: int, count: int) -> void:
	var all := saved_stars()
	if count > all[index]:
		all[index] = count
		Prefs.set_value(GameSettings.POLYGLOW_STARS_KEY, all)


## How many levels can be played: each one opens when the one before is done.
static func unlocked() -> int:
	var all := saved_stars()
	var open := 1
	while open < LEVELS.size() and all[open - 1] > 0:
		open += 1
	return open


# --- Lumens and the Zap booster ---

static func lumens() -> int:
	return Prefs.get_value(GameSettings.POLYGLOW_LUMENS_KEY, 0)


static func earn(count: int) -> void:
	if count > 0:
		Prefs.set_value(GameSettings.POLYGLOW_LUMENS_KEY, lumens() + count)


## Pays, if there are enough. False if not.
static func spend(price: int) -> bool:
	if lumens() < price:
		return false
	Prefs.set_value(GameSettings.POLYGLOW_LUMENS_KEY, lumens() - price)
	return true


## The welcome gift: true the first time only.
static func take_gift() -> bool:
	if Prefs.get_value(GameSettings.POLYGLOW_LUMENS_KEY, -1) >= 0:
		return false
	Prefs.set_value(GameSettings.POLYGLOW_LUMENS_KEY, GameSettings.POLYGLOW_LUMEN_GIFT)
	return true


## How many Zaps are left, or -1 before level 7 brings them in.
static func zaps() -> int:
	return Prefs.get_value(GameSettings.POLYGLOW_ZAPS_KEY, -1)


static func add_zaps(count: int) -> void:
	Prefs.set_value(GameSettings.POLYGLOW_ZAPS_KEY, maxi(0, zaps()) + count)


# --- Endless ---

## The board Endless starts on: no goals, just a charge to keep filling.
static func endless() -> Dictionary:
	return {"name": "Endless", "moves": GameSettings.POLYGLOW_ENDLESS_MOVES, "kinds": GameSettings.polyglow_endless_kinds(1), "goals": {}, "endless": true}


static func best_endless() -> Dictionary:
	return Prefs.get_value(GameSettings.POLYGLOW_ENDLESS_KEY, {"score": 0, "stage": 1})


## Keeps the best Endless score and stage. True if the score is a new best.
static func save_endless(score: int, stage: int) -> bool:
	var best := best_endless()
	var better: bool = score > best["score"]
	Prefs.set_value(GameSettings.POLYGLOW_ENDLESS_KEY, {"score": maxi(score, best["score"]), "stage": maxi(stage, best["stage"])})
	return better


# --- The Daily challenge ---

## Today by the computer's own clock, like "2026-12-30".
static func today() -> String:
	return Time.get_date_string_from_system()


## The puzzle for a date. The date is the seed, so a day always has the same
## goals, the same board and the same shapes falling in.
static func daily(date: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("polyglow " + date)
	var kinds := rng.randi_range(5, 7)
	var goals := {}
	var layout := []
	# Half the days have static to clear, half have blocks, some both or neither.
	var static_chance := 0.35 if rng.randf() < 0.5 else 0.0
	var block_chance := 0.3 if rng.randf() < 0.5 else 0.0
	var rows := []
	for y in 8:
		rows.append(".".repeat(8))
	# One quarter is made up and mirrored, so every board looks designed.
	for y in 4:
		for x in 4:
			var mark := "."
			if y >= 2 and rng.randf() < block_chance:
				mark = "b"
			elif rng.randf() < static_chance:
				mark = "S" if rng.randf() < 0.15 else "s"
			for spot: Vector2i in [Vector2i(x, y), Vector2i(7 - x, y), Vector2i(x, 7 - y), Vector2i(7 - x, 7 - y)]:
				rows[spot.y][spot.x] = mark
	layout.assign(rows)
	var all := "".join(rows)
	var layers := all.count("s") + 2 * all.count("S")
	var blocks := all.count("b")
	if layers > 0:
		goals["static"] = 0
	if blocks > 0:
		goals["blocks"] = 0
	# One shape to gather beside those, or three on a plain board.
	var shapes := range(kinds)
	var gather := 0
	for i in (1 if goals.size() > 0 else 3):
		var pick: int = shapes.pop_at(rng.randi() % shapes.size())
		var wanted := rng.randi_range(14, 22)
		goals[PolyglowRules.KINDS[pick]] = wanted
		gather += wanted
	var moves := GameSettings.polyglow_daily_moves(kinds, layers, blocks, gather)
	return {"name": "Daily challenge", "moves": moves, "kinds": kinds, "goals": goals, "layout": layout, "seed": rng.seed}


## How the player has done: "last" (the last date finished), "streak" (days
## in a row up to then), "score" and "stars" (the best on that date).
static func daily_record() -> Dictionary:
	return Prefs.get_value(GameSettings.POLYGLOW_DAILY_KEY, {"last": "", "streak": 0, "score": 0, "stars": 0})


static func daily_done(date: String) -> bool:
	return daily_record()["last"] == date


## Days in a row, counting up to `date`. A missed day starts again at 0;
## today not being done yet doesn't.
static func streak(date: String) -> int:
	var record := daily_record()
	return record["streak"] if record["last"] in [date, _day_before(date)] else 0


static func save_daily(date: String, score: int, stars_won: int) -> void:
	var record := daily_record()
	if record["last"] == date:
		record = {"last": date, "streak": record["streak"], "score": maxi(score, record["score"]), "stars": maxi(stars_won, record["stars"])}
	else:
		record = {"last": date, "streak": streak(date) + 1, "score": score, "stars": stars_won}
	Prefs.set_value(GameSettings.POLYGLOW_DAILY_KEY, record)


static func _day_before(date: String) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(date) - 86400)

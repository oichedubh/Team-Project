extends SceneTree
## Checks for game 6, Polyglow: the rules, the levels and saved results, then
## the real screen with keys and the mouse, its menu, and its box on the start
## menu. Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/polyglow_tests.gd
## Prints PASS/FAIL lines and exits with code 1 on any failure.

const NONE := PolyglowRules.Special.NONE
const ROW := PolyglowRules.Special.ROW
const COLUMN := PolyglowRules.Special.COLUMN
const NOVA := PolyglowRules.Special.NOVA
const DART := PolyglowRules.Special.DART
const PRISM := PolyglowRules.Special.PRISM

var failures := 0
var levels: GDScript # loaded when it runs, because it needs the Prefs autoload
var prefs: Node


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, what: String) -> void:
	if condition:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func _run() -> void:
	prefs = root.get_node("Prefs")
	prefs.path = "user://test_settings.cfg"
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()
	levels = load("res://scripts/polyglow_levels.gd")

	_match_checks()
	_special_checks()
	_goal_checks()
	_level_checks()
	_daily_checks()
	_light_checks()
	_event_checks()
	await _screen_checks()
	await _menu_checks()
	await _start_menu_checks()

	DirAccess.remove_absolute(prefs.path)
	print("\n", "ALL PASSED: " if failures == 0 else "SOME FAILED: ", failures, " failed")
	quit(1 if failures > 0 else 0)


## A board with no lines and no swaps that match, except for what `rows`
## puts in its top left: a digit is a shape, "b" a block, "." left alone.
func with(rows: Array, goals := {}) -> PolyglowRules:
	var rules := PolyglowRules.new()
	rules.rng.seed = 1
	rules.start({"moves": 10, "kinds": 7, "goals": goals})
	fill(rules, rows)
	return rules


func fill(rules: PolyglowRules, rows: Array) -> void:
	for y in rules.rows:
		for x in rules.columns:
			# Shapes 3 to 6 in a pattern where like ones are never close enough.
			rules.grid[y][x] = PolyglowRules.Piece.new(3 + (x + 2 * y) % 4)
			if y < rows.size() and x < rows[y].length() and rows[y][x] != ".":
				rules.grid[y][x].kind = PolyglowRules.BLOCK if rows[y][x] == "b" else int(rows[y][x])


## A little board set out from its own layout. The pieces in it aren't dealt.
func shaped(layout: Array, dispensers := {}) -> PolyglowRules:
	var rules := PolyglowRules.new()
	rules.rng.seed = 1
	rules.start({"moves": 10, "kinds": 7, "goals": {}, "layout": layout, "dispensers": dispensers})
	return rules


func settle(rules: PolyglowRules) -> void:
	while not rules.resolve_step().is_empty():
		rules.drop()


# --- Swapping and matching ---

func _match_checks() -> void:
	var rules := with([])
	check(rules.possible_swaps().is_empty() and rules.resolve_step().is_empty(), "a board with nothing to match has no lines and no swaps")
	rules.shuffle()
	check(not rules.possible_swaps().is_empty() and rules._groups().is_empty(), "mixing up gives a board with a swap to make and no lines ready made")

	rules = with(["0010", "...0"])
	check(not rules.can_swap(Vector2i(0, 0), Vector2i(1, 0)), "swapping two alike does nothing, so it's refused")
	check(not rules.can_swap(Vector2i(0, 0), Vector2i(2, 0)), "pieces that aren't neighbours can't swap")
	check(not rules.swap(Vector2i(4, 4), Vector2i(5, 4)) and rules.moves_left == 10, "a swap that matches nothing costs no move")
	check(rules.swap(Vector2i(3, 0), Vector2i(2, 0)) and rules.moves_left == 9, "a swap that makes three in a line costs one move")
	var step := rules.resolve_step()
	check(step["cleared"].size() == 3 and step["made"].is_empty(), "three in a line clear and leave nothing special")
	check(rules.score == 3 * GameSettings.POLYGLOW_POINTS, "three pieces score 30")
	check(rules.grid[0][0] == null and rules.grid[0][1] == null and rules.grid[0][2] == null, "their squares are empty")
	var paths := rules.drop()
	check(paths.size() == 3 and rules.grid.all(func(row: Array) -> bool: return not row.has(null)), "new pieces fill the gaps")

	rules = with(["1..", "0..", "0..", "0.."])
	var top: PolyglowRules.Piece = rules.grid[0][0]
	rules.resolve_step()
	rules.drop()
	check(rules.grid[3][0] == top, "pieces above fall into the gap")

	rules = with(["b0", "00", ".."])
	check(not rules.can_swap(Vector2i(0, 0), Vector2i(1, 0)), "a steel block can't be swapped")

	# The second match from one swap scores double.
	rules = with(["000"])
	rules.resolve_step()
	rules.score = 0
	fill(rules, ["111"])
	rules.resolve_step()
	check(rules.chain == 2 and rules.score == 60, "the second match in a chain scores double")


# --- Special pieces ---

func _special_checks() -> void:
	var rules := with(["0010", "..0."])
	rules.swap(Vector2i(2, 1), Vector2i(2, 0))
	var step := rules.resolve_step()
	check(rules.at(Vector2i(2, 0)).special == COLUMN and rules.at(Vector2i(2, 0)).kind == 0, "four in a line makes a Beam where you moved to, pointing the way you swapped")
	check(step["made"].size() == 1, "one special piece is made")
	rules = with(["0.", "10", "0.", "0."])
	rules.swap(Vector2i(1, 1), Vector2i(0, 1))
	rules.resolve_step()
	check(rules.at(Vector2i(0, 1)).special == ROW, "swapping sideways makes one that fires across")
	var ways := {}
	for i in 20:
		rules = with(["0", "0", "0", "0"])
		rules.rng.seed = i
		rules.resolve_step()
		ways[rules.at(Vector2i(0, 2)).special] = true
	check(ways.size() == 2 and ways.has(ROW) and ways.has(COLUMN), "one made by things falling can point either way")
	rules = with(["000", "0..", "0.."])
	rules.resolve_step()
	check(rules.at(Vector2i(0, 0)).special == NOVA, "an L makes a Nova at its corner")
	rules = with(["000", ".0.", ".0."])
	rules.resolve_step()
	check(rules.at(Vector2i(1, 0)).special == NOVA, "a T makes a Nova")
	rules = with(["00000"])
	rules.resolve_step()
	check(rules.at(Vector2i(2, 0)).special == PRISM, "five in a line makes a Prism")
	rules = with(["00000", "0....", "0...."])
	rules.resolve_step()
	check(rules.at(Vector2i(2, 0)).special == PRISM and rules._all_of(0).is_empty(), "even when it crosses another line")
	rules = with(["0010", "..0."])
	rules.grid[1][2].special = COLUMN
	rules.swap(Vector2i(2, 1), Vector2i(2, 0))
	step = rules.resolve_step()
	check(step["blasts"].size() == 1 and step["made"].size() == 1 and step["made"][0][0] != Vector2i(2, 0), "a special piece used in the match goes off, and the new one appears beside it")

	rules = with(["000"])
	rules.grid[0][1].special = ROW
	check(rules.resolve_step()["cleared"].size() == 8, "a Beam in a match clears its whole row")
	rules = with(["000"])
	rules.grid[0][1].special = COLUMN
	check(rules.resolve_step()["cleared"].size() == 10, "a Beam pointing down clears its column as well as the match")
	rules = with(["...", "000"])
	rules.grid[1][1].special = NOVA
	var nova := rules.at(Vector2i(1, 1))
	step = rules.resolve_step()
	check(step["cleared"].size() == 8 and step["primed"] == [Vector2i(1, 1)] and rules.at(Vector2i(1, 1)) == nova, "a Nova clears the 8 pieces round it and stays")
	rules.drop()
	step = rules.resolve_step()
	check(rules.at(Vector2i(1, 2)) == null and step["cleared"].any(func(entry: Array) -> bool: return entry[1] == nova), "once things have fallen it goes off again, where it landed, and is gone")
	rules = with(["000"])
	rules.grid[0][1].special = ROW
	rules.grid[0][7].special = COLUMN
	check(rules.resolve_step()["cleared"].size() == 15, "a Beam sets off another Beam that it hits")

	rules = with([".1", "..", "1."])
	rules.grid[0][0] = PolyglowRules.Piece.new(PolyglowRules.NO_KIND, PRISM)
	check(rules.swap(Vector2i(0, 0), Vector2i(1, 0)), "a Prism can swap with any shape")
	step = rules.resolve_step()
	check(step["cleared"].size() == 3 and rules.at(Vector2i(0, 2)) == null, "a Prism clears every piece of the shape it's swapped with")
	rules = with([])
	for x in 2:
		rules.grid[0][x] = PolyglowRules.Piece.new(PolyglowRules.NO_KIND, PRISM)
	rules.swap(Vector2i(0, 0), Vector2i(1, 0))
	check(rules.resolve_step()["cleared"].size() == 64, "two Prisms clear the whole board")
	rules = with([])
	rules.grid[3][3].special = ROW
	rules.grid[3][4].special = ROW
	rules.swap(Vector2i(3, 3), Vector2i(4, 3))
	step = rules.resolve_step()
	check(step["cleared"].size() == 15 and rules._area(Vector2i(4, 3), 0, 8).all(func(p: Vector2i) -> bool: return rules.at(p) == null), "two Beams swapped together clear a cross, centred where the swap ended")
	rules = with([])
	rules.grid[3][3].special = NOVA
	rules.grid[3][4].special = NOVA
	rules.swap(Vector2i(3, 3), Vector2i(4, 3))
	check(rules.resolve_step()["cleared"].size() == 30, "two Novas swapped together clear 5 by 5 round each of them")
	rules = with([])
	rules.grid[3][3].special = ROW
	rules.grid[3][4].special = NOVA
	rules.swap(Vector2i(3, 3), Vector2i(4, 3))
	check(rules.resolve_step()["cleared"].size() == 39, "a Beam and a Nova clear a cross three wide")
	rules = with(["01", "..", "1."])
	rules.grid[0][0] = PolyglowRules.Piece.new(PolyglowRules.NO_KIND, PRISM)
	rules.grid[0][1].special = ROW
	rules.swap(Vector2i(0, 0), Vector2i(1, 0))
	step = rules.resolve_step()
	check(step["cleared"].size() >= 15 and step["blasts"].size() == 3, "a Prism with a Beam turns that whole shape into Beams and fires them")
	# Darts.
	rules = with(["00.", "10.", "0.."])
	check(rules.swap(Vector2i(0, 2), Vector2i(0, 1)), "a swap that only makes a 2 by 2 square is allowed")
	step = rules.resolve_step()
	check(step["cleared"].size() == 4 and rules.at(Vector2i(0, 1)).special == DART, "it makes a Dart where you swapped to")
	for shape: Array in [[["0000", "00.."], [ROW, COLUMN]], [["00000", "00..."], [PRISM]], [["000", "00.", "0.."], [NOVA]], [["000", "000"], [DART]]]:
		rules = with(shape[0])
		step = rules.resolve_step()
		check(step["made"].size() == 1 and step["made"][0][1].special in shape[1], "%s beats or makes a Dart, and leaves one piece" % " / ".join(shape[0]))
	rules = with(["000"])
	rules.grid[0][1].special = DART
	rules.static_layers[6][6] = 1
	step = rules.resolve_step()
	check(step["blasts"] == [[Vector2i(1, 0), DART, Vector2i(6, 6)]] and step["cleared"].size() == 4 and rules.static_layers[6][6] == 0, "a Dart flies to one square, and picks static first")
	rules = with(["000"])
	rules.grid[0][1].special = DART
	rules.grid[7][7] = PolyglowRules.Piece.new(PolyglowRules.BARRIER)
	rules.goals = {"barriers": 1}
	rules.done = {"barriers": 0}
	rules.resolve_step()
	check(rules.won(), "with no static it picks what a goal needs")
	for pair: Array in [[DART, 5], [ROW, 10], [COLUMN, 10], [NOVA, 27]]:
		rules = with([])
		rules.grid[0][0].special = DART
		rules.grid[0][1].special = pair[0]
		rules.static_layers[4][4] = 1
		rules.swap(Vector2i(0, 0), Vector2i(1, 0))
		step = rules.resolve_step()
		check(step["cleared"].size() == pair[1] and rules.at(Vector2i(4, 4)) == null, "a Dart with special %d clears %d" % [pair[0], pair[1]])
	rules = with(["01", "..", "1."])
	rules.grid[0][0] = PolyglowRules.Piece.new(PolyglowRules.NO_KIND, PRISM)
	rules.grid[0][1].special = DART
	rules.swap(Vector2i(0, 0), Vector2i(1, 0))
	step = rules.resolve_step()
	check(step["blasts"].filter(func(blast: Array) -> bool: return blast[1] == DART).size() == 2, "a Prism with a Dart turns that whole shape into Darts")
	rules = with(["01", "..", "1."])
	rules.grid[0][0] = PolyglowRules.Piece.new(PolyglowRules.NO_KIND, PRISM)
	rules.grid[0][1].special = NOVA
	rules.grid[2][0].special = ROW
	rules.swap(Vector2i(0, 0), Vector2i(1, 0))
	step = rules.resolve_step()
	check(step["primed"].size() == 2, "a Prism with a Nova turns that whole shape into Novas, special ones too, which go off twice")
	rules = with(["000", ".1."])
	rules.grid[0][0].special = COLUMN
	rules.grid[4][0] = PolyglowRules.Piece.new(PolyglowRules.NO_KIND, PRISM)
	var common := rules._commonest()
	step = rules.resolve_step()
	check(step["blasts"].size() == 2 and rules._all_of(common).is_empty(), "a Prism that's hit by a blast clears one shape")


# --- Goals, static, blocks and moves ---

func _goal_checks() -> void:
	var rules := with(["000"], {"circle": 5})
	rules.resolve_step()
	check(rules.done["circle"] == 3 and not rules.won(), "cleared circles count towards a circle goal")
	fill(rules, ["000"])
	rules.resolve_step()
	check(rules.done["circle"] == 5 and rules.won(), "the goal is met, and never counts past what's wanted")

	rules = PolyglowRules.new()
	var layout := ["ssS.....", "........", "........", "........", "........", "........", "........", "b......."]
	rules.start({"moves": 1, "kinds": 7, "goals": {"static": 0, "blocks": 0}, "layout": layout})
	check(rules.goals == {"static": 4, "blocks": 1}, "static and block goals are counted from the layout, thick static twice")
	fill(rules, ["000"])
	var step := rules.resolve_step()
	check(step["static"].size() == 3 and rules.static_layers[0] == [0, 0, 1, 0, 0, 0, 0, 0], "a match takes one layer of static from behind it")
	fill(rules, ["b000", ".b"])
	rules.resolve_step()
	check(rules.at(Vector2i(0, 0)) == null and rules.at(Vector2i(1, 1)) == null and rules.done["blocks"] == 1, "a match breaks the blocks beside it")
	rules.moves_left = 0
	rules.done["static"] = 0
	check(rules.lost() and not rules.won(), "no moves left with goals to do is a loss")
	rules.done = rules.goals.duplicate()
	check(rules.won() and not rules.lost(), "finishing on the last move still wins")

	# Shaped boards, barriers and dispensers.
	rules = shaped(["  0", "   ", "000", "100"])
	check(rules.columns == 3 and rules.rows == 4 and not rules.inside(Vector2i(0, 0)) and rules.at(Vector2i(0, 0)) == null and rules.top_of(0) == 2, "a level can have its own shape")
	rules = shaped(["345", "W00", "w65"])
	rules.grid[1][0] = PolyglowRules.Piece.new(0)
	rules.grid[2][0].layers = 2
	rules.goals = {"barriers": 2}
	rules.done = {"barriers": 0}
	step = rules.resolve_step()
	check(step["chipped"] == [Vector2i(0, 2)] and rules.at(Vector2i(0, 2)).layers == 1 and rules.done["barriers"] == 1, "a match takes one layer off a thick barrier beside it")
	rules = shaped(["345", "w00", "456"])
	rules.goals = {"barriers": 1}
	rules.done = {"barriers": 0}
	rules.grid[0][1].kind = 0
	rules.grid[2][1].kind = 0
	step = rules.resolve_step()
	check(rules.at(Vector2i(0, 1)) == null and rules.won(), "and breaks a thin one")
	check(not shaped(["w3", "44"]).can_swap(Vector2i(0, 0), Vector2i(1, 0)), "a barrier can't be swapped")
	rules = shaped(["34", "w5", "66"])
	var barrier := rules.at(Vector2i(0, 1))
	var above := rules.at(Vector2i(1, 1))
	rules.grid[2][0] = null
	var slid := rules.drop()
	check(rules.at(Vector2i(0, 1)) == barrier and rules.at(Vector2i(0, 2)) == above and slid[above] == [Vector2(1, 1), Vector2(0, 2)], "barriers stay put, and pieces slide in underneath them")
	check(rules.grid.all(func(row: Array) -> bool: return not row.has(null)), "so the squares under a barrier fill up")
	rules = shaped(["34", "ww", "66"])
	rules.grid[2][0] = null
	rules.drop()
	check(rules.at(Vector2i(0, 2)) == null and rules.possible_swaps() is Array, "a square nothing can reach stays empty")
	rules.shuffle()
	rules = shaped(["343", "434"], {0: ["prism", 2], 2: ["beam", 1]})
	for x: int in [0, 2]:
		for y in 2:
			rules.grid[y][x] = null
	rules.drop()
	check(rules.at(Vector2i(0, 1)).special == PRISM and rules.at(Vector2i(0, 0)).special == NONE and rules.at(Vector2i(2, 0)).special in [ROW, COLUMN], "dispensers drop a special piece every so many")

	rules = shaped(["_3", "44"])
	check(rules.at(Vector2i(0, 0)) == null and rules.inside(Vector2i(0, 0)), "a square can start empty")
	rules = shaped(["E3P", "44X"])
	check(rules.at(Vector2i(0, 0)).kind == 4 and rules.at(Vector2i(0, 0)).special == NOVA and rules.at(Vector2i(2, 0)).special == PRISM and rules.at(Vector2i(2, 1)).layers == 3, "a level can start with Novas, Prisms and thicker barriers")

	# Bulbs.
	rules = shaped(["3435", "4i46", "0003", "5656"])
	rules.goals = {"bulbs": 2}
	rules.done = {"bulbs": 0}
	step = rules.resolve_step()
	check(step["chipped"] == [Vector2i(1, 1)] and rules.done["bulbs"] == 1 and step["blasts"].is_empty(), "a match beside a bulb takes one layer off it")
	check(shaped(["34", "l5"]).count_left("bulbs") == 5, "bulbs go up to five layers")
	rules = shaped(["3435", "4h46", "0003", "5656"])
	step = rules.resolve_step()
	check(step["cleared"].size() == 9 and step["blasts"].size() == 1 and rules.at(Vector2i(3, 0)) != null, "breaking its last layer clears the 3 by 3 round it")
	rules = shaped(["34355", "4h4i6", "000h6", "56565"])
	check(rules.resolve_step()["blasts"].size() == 2 and rules.at(Vector2i(3, 1)).layers == 1, "a bursting bulb hits the bulbs beside it, and can set them off")
	rules = shaped(["34", "j5", "66"])
	rules.grid[2][0] = null
	rules.drop()
	check(rules.at(Vector2i(0, 1)).kind == PolyglowRules.BULB and rules.at(Vector2i(0, 2)) != null, "bulbs stay put, and pieces slide in underneath")
	rules = shaped(["343", "434"], {1: ["nova", 1]})
	rules.grid[0][1] = null
	rules.drop()
	check(rules.at(Vector2i(1, 0)).special == NOVA, "a dispenser can drop Novas")

	# Clamps.
	rules = shaped(["3435", "4R46", "0003", "5656"])
	rules.goals = {"barriers": rules.count_left("barriers")}
	rules.done = {"barriers": 0}
	step = rules.resolve_step()
	var held := rules.at(Vector2i(1, 1))
	check(rules.goals["barriers"] == 3 and step["chipped"] == [Vector2i(1, 1)] and held.layers == 2 and not held.clamped and rules.done["barriers"] == 1, "a clamp is one more layer, and comes off first")

	# Comets.
	rules = shaped(["3c5", "4P6", "343", "006"])
	check(not rules.can_swap(Vector2i(1, 0), Vector2i(1, 1)) and not rules.zap(Vector2i(1, 0)), "a Prism or a Zap does nothing to a comet")
	rules = shaped(["34c", "003", "430"])
	rules.exits = true
	rules.goals = {"comets": 1}
	rules.done = {"comets": 0}
	check(rules.resolve_step().is_empty() and rules.can_swap(Vector2i(2, 1), Vector2i(2, 2)), "a comet waits until it's at the foot of its column")
	rules.swap(Vector2i(2, 1), Vector2i(2, 2))
	step = rules.resolve_step()
	rules.drop()
	check(rules.at(Vector2i(2, 1)).kind == PolyglowRules.COMET, "it falls when what's under it goes")
	rules._exchange(Vector2i(2, 1), Vector2i(2, 2))
	step = rules.resolve_step()
	check(step["home"] == [Vector2i(2, 2)] and rules.won(), "and goes home from there")
	rules = shaped(["343", "c00", "404"])
	rules.grid[0][0] = PolyglowRules.Piece.new(0, NOVA)
	rules.zap(Vector2i(0, 0))
	rules.resolve_step()
	check(rules.at(Vector2i(0, 1)).kind == PolyglowRules.COMET and rules.at(Vector2i(1, 1)) == null, "blasts go round a comet")
	rules.shuffle()
	check(rules.at(Vector2i(0, 1)).kind == PolyglowRules.COMET, "and so does mixing up the shapes")

	rules = shaped(["33c", "43 ", "c 4"])
	rules.exits = true
	check(rules.resolve_step()["home"].size() == 2, "a comet can go home part way up a column, where the board ends under it")

	# Glass.
	rules = PolyglowRules.new()
	rules.rng.seed = 1
	rules.start({"moves": 10, "kinds": 7, "goals": {}, "layout": ["343", "030", "505", "656"], "covers": ["000", "010", "000", "000"]})
	check(not rules.can_swap(Vector2i(1, 1), Vector2i(0, 1)) and rules.at(Vector2i(1, 1)).stays_put(), "a piece in glass can't be swapped, and doesn't fall")
	rules = shaped(["343", "000", "565"])
	rules.at(Vector2i(1, 1)).covered = true
	step = rules.resolve_step()
	check(step["cleared"].size() == 2 and step["opened"] == [Vector2i(1, 1)] and rules.at(Vector2i(1, 1)).kind == 0, "it can be matched where it is, which only breaks the glass")
	rules = shaped(["343", "000", "565"])
	for x in 3:
		rules.at(Vector2i(x, 1)).covered = true
	check(rules.resolve_step()["opened"].size() == 3 and rules.resolve_step()["cleared"].size() == 3, "three in glass in a line open, then clear")
	rules = shaped(["3435", "0000", "5656"])
	for x: int in [1, 2]:
		rules.at(Vector2i(x, 1)).covered = true
	step = rules.resolve_step()
	check(step["made"].size() == 1 and step["made"][0][0].x in [0, 3] and step["opened"].size() == 2, "a special piece isn't made where glass was")
	rules = shaped(["343", "0E0", "000", "565"])
	rules.grid[1] = [PolyglowRules.Piece.new(5), PolyglowRules.Piece.new(4, NOVA), PolyglowRules.Piece.new(5)]
	rules.at(Vector2i(1, 1)).covered = true
	held = rules.at(Vector2i(1, 1))
	step = rules.resolve_step()
	check(step["opened"] == [Vector2i(1, 1)] and step["blasts"].is_empty() and rules.at(Vector2i(1, 1)) == held and not held.covered, "a match beside glass breaks it, and leaves what's inside alone")
	rules = shaped(["343", "Z43", "565"])
	rules.at(Vector2i(0, 1)).covered = true
	rules.zap(Vector2i(0, 1))
	rules.resolve_step()
	check(rules.at(Vector2i(0, 1)).layers == 5 and not rules.at(Vector2i(0, 1)).covered, "glass over a barrier takes the first hit")
	rules = shaped(["343", "4c3", "565"])
	rules.exits = true
	rules.at(Vector2i(1, 1)).covered = true
	check(rules.zap(Vector2i(1, 1)), "glass over a comet can be broken")

	# Generators.
	rules = shaped(["3435", "4M46", "0003", "5656"])
	rules.goals = {"sparks": 2}
	rules.done = {"sparks": 0}
	step = rules.resolve_step()
	check(step["sparks"] == [Vector2i(1, 1)] and rules.done["sparks"] == 1 and rules.at(Vector2i(1, 1)).kind == PolyglowRules.GENERATOR, "a match beside a generator gives a spark, and the generator stays")
	rules.zap(Vector2i(1, 1))
	step = rules.resolve_step()
	check(rules.won() and rules.at(Vector2i(1, 1)) == null and step["cleared"].size() == 1, "once every spark is given it switches off and goes")
	rules = shaped(["343", "434"], {0: ["row", 1], 2: ["column", 1]})
	for x: int in [0, 2]:
		rules.grid[0][x] = null
	rules.drop()
	check(rules.at(Vector2i(0, 0)).special == ROW and rules.at(Vector2i(2, 0)).special == COLUMN, "a dispenser can drop Beams that all point one way")
	var spot := rules.add_prism()
	check(rules.at(spot).special == PRISM, "a bonus Prism takes the place of a plain shape")

	# Locks.
	rules = shaped(["343", "000", "565"])
	rules.at(Vector2i(1, 1)).locked = true
	check(not rules.can_swap(Vector2i(1, 1), Vector2i(1, 0)) and rules.at(Vector2i(1, 1)).stays_put(), "a locked piece can't be swapped, and doesn't fall")
	step = rules.resolve_step()
	check(step["cleared"].size() == 2 and step["unlocked"] == [Vector2i(1, 1)] and rules.at(Vector2i(1, 1)).kind == 0 and not rules.at(Vector2i(1, 1)).locked, "matching it opens the lock and leaves the piece")
	rules = shaped(["3435", "4w46", "0003", "5656"])
	rules.at(Vector2i(1, 1)).locked = true
	step = rules.resolve_step()
	check(rules.at(Vector2i(1, 1)).locked and step["chipped"].is_empty(), "a match beside a lock does nothing to it")
	rules.zap(Vector2i(1, 1))
	step = rules.resolve_step()
	check(step["unlocked"] == [Vector2i(1, 1)] and rules.at(Vector2i(1, 1)).layers == 1, "a hit opens it, and the barrier inside is untouched")

	# Vortexes.
	rules = shaped(["3435", "4o46", "0003", "5656"])
	rules.goals = {"vortexes": 1}
	rules.done = {"vortexes": 0}
	rules.resolve_step()
	check(rules.won() and rules.at(Vector2i(1, 1)) == null, "a match beside a vortex clears it")
	rules = shaped(["34o56", "o4364", "45653"])
	rules.at(Vector2i(4, 1)).special = ROW
	rules.zap(Vector2i(4, 1))
	step = rules.resolve_step()
	check(step["cleared"].size() == 5, "a Beam clears the pieces up to a vortex, and the vortex")
	rules = shaped(["3o4o56", "456345"])
	rules.at(Vector2i(4, 0)).special = ROW
	rules.zap(Vector2i(4, 0))
	rules.resolve_step()
	check(rules.at(Vector2i(3, 0)) == null and rules.at(Vector2i(2, 0)) != null and rules.at(Vector2i(1, 0)) != null, "nothing past the vortex is hit")
	check(not shaped(["oP3", "454"]).can_swap(Vector2i(0, 0), Vector2i(1, 0)) and shaped(["o0", "05", "03"]).can_swap(Vector2i(0, 0), Vector2i(1, 0)), "it can be swapped if the other piece matches, but not with a Prism")
	rules = shaped(["o3", "45"])
	rules.grid[1][0] = null
	rules.drop()
	check(rules.at(Vector2i(0, 1)).kind == PolyglowRules.VORTEX, "it falls")

	# Closed boards and portals.
	rules = PolyglowRules.new()
	rules.rng.seed = 1
	rules.start({"moves": 10, "kinds": 7, "goals": {}, "closed": true, "layout": ["34", "  ", "56", "65"]})
	rules.grid[2][0] = null
	rules.drop()
	check(rules.at(Vector2i(0, 2)) == null and rules.at(Vector2i(0, 0)).kind == 3, "on a closed board nothing falls over a gap")
	rules.static_layers[2][0] = 1
	rules.at(Vector2i(1, 2)).special = ROW
	rules.zap(Vector2i(1, 2))
	check(rules.resolve_step()["static"] == [Vector2i(0, 2)], "a blast there clears the static of an empty square")
	rules.start({"moves": 10, "kinds": 7, "goals": {}, "closed": true, "portals": {Vector2i(0, 0): Vector2i(1, 2)}, "layout": ["34", "  ", "56", "65"]})
	above = rules.at(Vector2i(0, 0))
	rules.grid[3][1] = null
	slid = rules.drop()
	check(rules.at(Vector2i(1, 2)) == above and rules.at(Vector2i(1, 3)).kind == 6 and rules.at(Vector2i(0, 0)) != null, "pieces fall through a portal, and new ones follow")
	check(slid[above] == [Vector2(0, 0), Vector2(0, 1), PolyglowRules.JUMP, Vector2(1, 1), Vector2(1, 2)], "the path says where it jumps")
	rules.start({"moves": 10, "kinds": 7, "goals": {}, "closed": true, "dispensers": {Vector2i(0, 2): ["dart", 1], 1: [["row", "vortex"], 1]}, "layout": ["34", "  ", "56", "65"]})
	rules.grid[2][0] = null
	rules.grid[0][1] = null
	rules.drop()
	check(rules.at(Vector2i(0, 2)).special == PolyglowRules.Special.DART and (rules.at(Vector2i(1, 0)).special == ROW or rules.at(Vector2i(1, 0)).kind == PolyglowRules.VORTEX), "a dispenser can be over a gap, and can drop Darts or a mix")
	rules.start({"moves": 10, "kinds": 7, "goals": {"comets": 1}, "exits": [Vector2i(0, 1)], "dispensers": {0: ["comet", 1]}, "layout": ["34", "56"]})
	for turn in 2:
		rules.grid[0][0] = null
		rules.drop()
	check(rules._all_of(PolyglowRules.COMET).size() == 1 and rules.goals["comets"] == 1, "a dispenser drops only as many comets as the goal needs")
	check(rules.is_exit(Vector2i(0, 1)) and not rules.is_exit(Vector2i(1, 1)), "a level can say which squares are exits")

	# The Nudge and the Brush.
	rules = shaped(["34w", "56c"])
	check(rules.nudge(Vector2i(0, 0), Vector2i(1, 0)) and rules.at(Vector2i(0, 0)).kind == 4 and rules.moves_left == 10 and rules.resolve_step().is_empty(), "a Nudge swaps two that don't match, and costs no move")
	check(not rules.nudge(Vector2i(1, 0), Vector2i(2, 0)) and not rules.nudge(Vector2i(0, 0), Vector2i(1, 1)), "but not a barrier, or two that aren't neighbours")
	check(rules.paint(Vector2i(0, 0), COLUMN) and rules.at(Vector2i(0, 0)).special == COLUMN and not rules.paint(Vector2i(0, 0), ROW) and not rules.paint(Vector2i(2, 1), ROW), "the Brush makes a plain shape a Beam, and nothing else")

	# The Zap booster.
	rules = with([])
	check(rules.zap(Vector2i(2, 2)) and rules.moves_left == 10, "a Zap costs no move")
	step = rules.resolve_step()
	check(step["cleared"].size() == 1 and rules.at(Vector2i(2, 2)) == null and rules.resolve_step().is_empty(), "it clears just the one piece")
	rules.drop()
	rules.grid[4][4].special = ROW
	rules.zap(Vector2i(4, 4))
	check(rules.resolve_step()["cleared"].size() == 8, "a zapped Beam goes off")
	rules = shaped(["345", "Z34"])
	rules.zap(Vector2i(0, 1))
	check(rules.resolve_step()["chipped"].size() == 1 and rules.at(Vector2i(0, 1)).layers == 4, "a Zap takes one layer off a barrier")

	# Endless: a full charge is a new stage with more moves.
	rules = PolyglowRules.new()
	rules.start(levels.endless())
	check(not rules.won() and rules.moves_left == GameSettings.POLYGLOW_ENDLESS_MOVES, "Endless has no goal to finish")
	check(rules.take_charge() == 0, "nothing happens until the charge is full")
	rules.charge = GameSettings.polyglow_charge(1) + 4
	check(rules.take_charge() == GameSettings.POLYGLOW_STAGE_MOVES and rules.stage == 2 and rules.charge == 4, "a full charge gives moves and keeps what's left over")
	check(GameSettings.polyglow_endless_kinds(1) == 5 and GameSettings.polyglow_endless_kinds(4) == 6 and GameSettings.polyglow_endless_kinds(8) == 7, "Endless brings in the hexagon at stage 4 and the septagon at stage 8")
	check(GameSettings.polyglow_block_chance(2) == 0.0 and GameSettings.polyglow_block_chance(50) < 0.1, "blocks fall in from stage 3, but never many")


# --- Levels, stars and saving ---

func _level_checks() -> void:
	var wanted := [[8, 8, 28, {"pentagon": 40}], [8, 8, 25, {"barriers": 25}], [7, 8, 25, {"barriers": 50}], [9, 8, 25, {"barriers": 65, "square": 50}], [7, 7, 15, {"static": 21}],
			[9, 9, 25, {"static": 58}], [9, 9, 25, {"static": 22}], [8, 9, 30, {"barriers": 40, "pentagon": 40}], [9, 5, 25, {"static": 23}], [9, 8, 27, {"barriers": 88}]]
	wanted.append([9, 9, 27, {"bulbs": 24, "barriers": 65}])
	wanted.append_array([[7, 9, 25, {"static": 63}], [9, 9, 30, {"static": 62, "barriers": 42, "bulbs": 63}], [9, 8, 25, {"barriers": 38, "circle": 45}], [7, 9, 25, {"static": 71}], [9, 9, 25, {"static": 90, "bulbs": 33}]])
	wanted.append_array([[9, 9, 27, {"barriers": 85}], [9, 9, 30, {"static": 76}], [9, 9, 27, {"static": 52, "barriers": 45}], [9, 8, 23, {"barriers": 79}], [9, 9, 15, {"comets": 3}]])
	wanted.append_array([[7, 9, 25, {"comets": 3}], [], [9, 9, 25, {"bulbs": 20, "barriers": 86, "circle": 40}], [9, 9, 25, {"comets": 2, "barriers": 41}], [9, 9, 25, {"static": 81}], [9, 9, 23, {"comets": 22}],
			[9, 9, 30, {"static": 86, "barriers": 64}], [7, 8, 20, {"static": 38}], [9, 7, 20, {"barriers": 25, "bulbs": 25}], [6, 9, 20, {"comets": 14}], [], [], [9, 8, 29, {"comets": 12, "barriers": 58}],
			[9, 11, 23, {"barriers": 64}], [8, 6, 25, {"sparks": 50}], [7, 7, 28, {"static": 58, "sparks": 20}], [7, 9, 23, {"comets": 3, "sparks": 22, "barriers": 22}], [9, 9, 32, {"static": 67, "bulbs": 52, "barriers": 59}]])
	var shapes := [4, 4, 4, 4, 4, 4, 4, 5, 4, 4, 4, 5, 4, 5, 5, 5, 4, 5, 5, 4, 4, 4, 0, 5, 4, 5, 4, 5, 4, 4, 4, 0, 0, 5, 4, 4, 5, 4, 4]
	wanted.append_array([[9, 8, 25, {"bulbs": 20, "sparks": 45, "pentagon": 45}], [7, 9, 30, {"static": 60, "comets": 4}], [7, 8, 26, {"sparks": 75, "barriers": 50}], [8, 9, 30, {"static": 20}], [9, 9, 32, {"static": 28}], [],
			[7, 8, 25, {"static": 102}], [9, 9, 30, {"static": 64}], [9, 9, 24, {"barriers": 38, "bulbs": 30}], [7, 7, 28, {"static": 52, "sparks": 15}], [9, 11, 24, {"barriers": 61, "bulbs": 4}], [7, 9, 23, {"barriers": 23}],
			[9, 7, 30, {"comets": 2}], [7, 9, 21, {"static": 54}], [7, 9, 21, {"static": 76, "comets": 3}], [8, 9, 20, {"barriers": 56, "vortexes": 22}], [9, 9, 27, {"comets": 3}], [9, 9, 29, {"comets": 8}],
			[7, 9, 25, {"comets": 4}], [9, 9, 21, {"static": 134}], [9, 9, 33, {"vortexes": 26, "barriers": 24}], [9, 9, 30, {"static": 59, "barriers": 36}], [9, 9, 25, {"barriers": 83}], [9, 9, 28, {"static": 108}],
			[9, 9, 18, {"comets": 17}], [], [9, 8, 26, {"static": 84}], [9, 9, 30, {"comets": 3}]])
	shapes.append_array([4, 5, 4, 4, 4, 0, 4, 5, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 5, 5, 4, 4, 4, 0, 4, 4])
	for i in wanted.size():
		if wanted[i].is_empty(): # one of our own, not from a picture
			continue
		var first := PolyglowRules.new()
		first.start(levels.LEVELS[i])
		check([first.columns, first.rows, first.moves_left, first.goals] == wanted[i] and first.kinds.size() == shapes[i], "level %d has the right size, moves, goals and shapes" % (i + 1))
	var good := true
	for level: Dictionary in levels.LEVELS:
		var layout: Array = level.get("layout", [])
		good = good and (layout.is_empty() or (layout.size() <= 11 and layout[0].length() <= 9 and layout.all(func(row: String) -> bool: return row.length() == layout[0].length())))
		for key: String in level["goals"]:
			if key not in ["static", "blocks", "barriers", "bulbs", "comets", "sparks", "vortexes"]:
				good = good and PolyglowRules.kinds_of(level).has(PolyglowRules.KINDS.find(key))
		var static_map: Array = level.get("static", [])
		good = good and (static_map.is_empty() or (static_map.size() == layout.size() and static_map.all(func(row: String) -> bool: return row.length() == layout[0].length())))
		var rules := PolyglowRules.new()
		rules.start(level)
		good = good and rules._groups().is_empty() and not rules.possible_swaps().is_empty() and rules.goals.values().all(func(count: int) -> bool: return count > 0)
		if not good:
			print("      problem with ", level["name"])
			break
	check(good, "all %d levels can be set out, and ask only for shapes that are in play" % levels.LEVELS.size())
	check(levels.stars({"moves": 20, "stars": 3000}, 10) == 1 and levels.stars({"moves": 20, "stars": 3000}, 2000) == 2 and levels.stars({"moves": 20, "stars": 3000}, 3000) == 3, "stars go by the score")
	check(levels.unlocked() == 1, "only level 1 is open at first")
	levels.save_stars(0, 2)
	levels.save_stars(0, 1)
	check(levels.unlocked() == 2 and levels.saved_stars()[0] == 2, "clearing it opens level 2, and a worse go doesn't lose stars")
	check(levels.take_gift() and levels.lumens() == 50 and not levels.take_gift(), "50 Lumens are a gift, once")
	check(levels.spend(30) and not levels.spend(30) and levels.lumens() == 20, "you can't spend more Lumens than you have")
	levels.spend(20)
	check(not levels.take_gift(), "spending them all doesn't bring the gift back")
	check(levels.save_endless(500, 3) and not levels.save_endless(400, 4), "Endless knows a new best score")
	check(levels.best_endless() == {"score": 500, "stage": 4}, "and keeps the best score and stage")


func _daily_checks() -> void:
	var one: Dictionary = levels.daily("2026-12-30")
	check(one == levels.daily("2026-12-30"), "a date always gives the same Daily challenge")
	check(one["seed"] != levels.daily("2026-12-31")["seed"], "the next day's is different")
	var boards := []
	for go in 2:
		var rules := PolyglowRules.new()
		rules.rng.seed = one["seed"]
		rules.start(one)
		rules.swap.callv(rules.possible_swaps()[0])
		settle(rules)
		boards.append(rules.grid.map(func(row: Array) -> Array: return row.map(func(p: PolyglowRules.Piece) -> int: return p.kind)))
	check(boards[0] == boards[1], "and the same shapes fall in each time you try it")
	var good := true
	for d in 366:
		var level: Dictionary = levels.daily(Time.get_date_string_from_unix_time(1798675200 + d * 86400))
		var rules := PolyglowRules.new()
		rules.start(level)
		good = good and level["moves"] >= 12 and level["moves"] <= 90 and not rules.goals.is_empty() \
			and rules.goals.values().all(func(count: int) -> bool: return count > 0) and not rules.possible_swaps().is_empty()
	check(good, "a whole year of Daily challenges can be set out, with something to clear")
	levels.save_daily("2026-12-30", 900, 2)
	levels.save_daily("2026-12-30", 700, 3)
	check(levels.daily_record() == {"last": "2026-12-30", "streak": 1, "score": 900, "stars": 3}, "a second go the same day keeps the best and isn't another day")
	levels.save_daily("2026-12-31", 100, 1)
	levels.save_daily("2027-01-01", 100, 1)
	check(levels.streak("2027-01-01") == 3 and levels.streak("2027-01-02") == 3, "days in a row count up, over the new year too")
	check(levels.streak("2027-01-03") == 0, "a missed day starts again")


func _light_checks() -> void:
	var days := range(40).map(func(d: int) -> String: return Time.get_date_string_from_unix_time(1798675200 + d * 86400))
	var lights: GDScript = load("res://scripts/polyglow_lights.gd")
	var do_task := func(card: int, date: String) -> Array:
		var job: Array = lights.task(card, date)
		return lights.add({job[0]: job[1]}, date)
	check(lights.days_left(0, days[0]) == 14 and not lights.any_full(days[0]), "a new lights card has 14 days")
	var job: Array = lights.task(1, days[0])
	lights.add({job[0]: job[1] - 1}, days[0])
	check(not lights.add({}, days[0]).has("Bright"), "a task that isn't finished lights nothing")
	check(lights.add({job[0]: 1}, days[0]).has("Bright"), "finishing it lights a lamp")
	check(not do_task.call(1, days[0]).has("Bright"), "but only one a day on each card")
	check(lights.state(days[1])["counts"].is_empty(), "the next day starts counting again")
	for d in range(1, 6):
		do_task.call(1, days[d])
	check(lights.is_full(1, days[5]) and lights.is_full(1, days[30]), "six lamps fill a card, and it waits for you to open it")
	prefs.set_value(GameSettings.POLYGLOW_BOOSTERS["zap"]["key"], -1)
	var before: int = levels.lumens()
	check(lights.open_chest(1, days[5]) and levels.lumens() == before + 50 and levels.boosters("zap") == -1, "before the Zap comes in, a chest gives only Lumens")
	check(not lights.open_chest(1, days[5]) and not do_task.call(1, days[5]).has("Bright") and do_task.call(1, days[6]).has("Bright"), "a new card starts, with its first lamp the next day")
	check(lights.state(days[19])["cards"][1]["lit"] == 0 and lights.days_left(1, days[19]) == 14, "a card that isn't full in 14 days starts again")
	levels.add_boosters("zap", 1)
	for d in range(20, 26):
		do_task.call(2, days[d])
	before = levels.lumens()
	check(lights.open_chest(2, days[25]) and levels.lumens() == before + 60 and levels.boosters("zap") == 4, "the hardest card's chest gives 60 Lumens and 3 Zaps")
	prefs.set_value(GameSettings.POLYGLOW_BOOSTERS["zap"]["key"], -1)
	prefs.set_value(GameSettings.POLYGLOW_LIGHTS_KEY, {})


func _event_checks() -> void:
	# The race.
	var race: GDScript = load("res://scripts/polyglow_race.gd")
	var pins: GDScript = load("res://scripts/polyglow_pins.gd")
	var dial: GDScript = load("res://scripts/polyglow_dial.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for booster in ["zap", "nudge", "paint"]:
		levels.add_boosters(booster, 1)
	var before: int = levels.lumens()
	var pins_waiting: int = pins.packs()
	check(not race.running() and not race.step(0, 1000.0), "nothing counts before a race starts")
	race.join(1000.0, rng)
	var kinds: Array = race.state()["rivals"].map(func(rival: Dictionary) -> String: return rival["kind"])
	check(kinds.size() == 4 and kinds.all(func(kind: String) -> bool: return kinds.count(kind) == 1 and kind != "circle"), "a race has four different rivals")
	check(race.step(3, 1100.0) and not race.step(3, 1200.0) and race.state()["cleared"].size() == 1 and race.place(1200.0) == 1, "each level counts once in a race")
	var steady := true
	for rival: Dictionary in race.state()["rivals"]:
		var steps := range(0, 60).map(func(hour: int) -> int: return race.rival_steps(rival, race.state(), 1000.0 + hour * 3600.0))
		steady = steady and steps[0] == 0 and steps[-1] == 15 and range(1, 60).all(func(i: int) -> bool: return steps[i] >= steps[i - 1])
	check(steady, "rivals only go forwards, and all get there in the end")
	check(race.place(1000.0 + 13 * 3600.0) > 1 and race.quick_left(1000.0 + 3 * 3600.0) == 0.0, "and pass you if you stop")
	check(race.is_over(1000.0 + 50 * 3600.0) and race.prize(1000.0 + 50 * 3600.0).is_empty() and not race.step(4, 1000.0 + 50 * 3600.0), "three rivals home ends the race with no prize")
	race.collect(1000.0 + 50 * 3600.0)
	check(not race.running() and levels.lumens() == before, "and it pays nothing")
	for win in 4:
		race.join(5000.0, rng)
		if win == 3:
			check(race.state()["champions"] and race.state()["rivals"].all(func(rival: Dictionary) -> bool: return rival["time"] <= 24 * 3600.0), "three wins in a row open a Champions Race with faster rivals")
		for level in 15:
			race.step(level, 5000.0 + (level + 1) * (60.0 if win == 0 else 600.0))
		check(race.is_over(9e9) and race.place(9e9) == 1, "win %d: first home stays first, however late you look" % (win + 1))
		var got: Dictionary = race.collect(9e9)
		check(got["lumens"] == [30, 25, 25, 50][win] and got["zap"] == 1 and got["pins"] == 6, "and gives the right prize")
	check(race.state()["wins"] == 0 and levels.lumens() == before + 130 and pins.packs() == pins_waiting + 4, "after the Champions Race the trophies start again")
	race.join(5000.0, rng)
	for level in 15:
		race.step(level, 5000.0 + (3600.0 * 10 if level == 14 else 1.0))
	check(race.place(9e9) in [2, 3] and race.prize(9e9)["lumens"] in [12, 6], "second and third get smaller chests")
	race.collect(9e9)

	# The dial.
	var jackpots := 0
	var most := 0
	var right := true
	for d in 200:
		var date := Time.get_date_string_from_unix_time(1798675200 + d * 86400)
		var was: int = dial.step()
		var got: Dictionary = dial.turn(date, rng)
		right = right and not got.is_empty() and dial.turn(date, rng).is_empty()
		if got["jackpot"]:
			jackpots += 1
			right = right and was >= 6 and dial.step() == 0 and got["prize"]["pins"] == 6
		else:
			right = right and dial.step() == mini(7, was + 1) and got["prize"].size() == 1 and got["prize"].values() == [1]
		most = maxi(most, dial.step())
	check(right and most == 7 and jackpots > 10, "the dial gives one booster a day, and a jackpot only at Max")

	# Pins.
	var names := {}
	for number in pins.total():
		names[pins.pin(number)[0]] = true
	check(pins.total() == 27 and names.size() == 27, "there are 27 different pins")
	prefs.set_value(GameSettings.POLYGLOW_PINS_KEY, {})
	check(pins.open_pack(rng).is_empty(), "no pack, no pins")
	pins.add_pack(2)
	pins.add_pack(6)
	var first: Dictionary = pins.open_pack(rng)
	var second: Dictionary = pins.open_pack(rng)
	check(first["pins"].size() == 2 and second["pins"].size() == 6 and second["pins"].any(func(entry: Array) -> bool: return pins.pin(entry[0])[2] > 0), "packs give their number of pins, and a big one has a rare")
	before = levels.lumens()
	var zaps: int = levels.boosters("zap")
	var repeats := 0
	var full := 0
	var opened := 0
	while not pins.state()["award"] and opened < 500:
		pins.add_pack(5)
		var got: Dictionary = pins.open_pack(rng)
		repeats += got["lumens"]
		full += got["sets"].size()
		opened += 1
	check(full == 3 and pins.state()["owned"].size() == 27 and levels.lumens() == before + repeats + 60 and levels.boosters("zap") == zaps + 2, "each full set gives a booster, and all 27 give the big prize (%d packs of 5)" % opened)
	check(levels.prize_words({"lumens": 1, "paint": 2, "pins": 6}) == "1 Lumen, 2 Brushes and a pack of 6 pins", "prizes read well")
	for booster in ["zap", "nudge", "paint"]:
		prefs.set_value(GameSettings.POLYGLOW_BOOSTERS[booster]["key"], -1)
	check(levels.as_given({"lumens": 5, "zap": 1, "paint": 1}) == {"lumens": 30}, "boosters that haven't come in yet are paid in Lumens")
	for key in [GameSettings.POLYGLOW_RACE_KEY, GameSettings.POLYGLOW_DIAL_KEY, GameSettings.POLYGLOW_PINS_KEY]:
		prefs.set_value(key, {})
	prefs.set_value(GameSettings.POLYGLOW_LUMENS_KEY, -1)


## The event pages, with real buttons.
func _event_page_checks(game: Control) -> void:
	var menu: Control = game.menu
	menu.pad_back()
	check(menu.page == "events", "Back from an event goes to the list")
	for entry: Array in [["CircuitRace", "race"], ["DailyDial", "dial"], ["Pins", "pins"]]:
		menu.find_child(entry[0], true, false).find_child("Go", true, false).pressed.emit()
		check(menu.page == entry[1], "Events opens the %s page" % entry[1])
		menu.pad_back()
	menu.open("race")
	menu.find_child("Start", true, false).pressed.emit()
	check(menu.find_child("Tracks", true, false).racers.size() == 5, "starting a race shows five racers")
	game.play_level(0)
	game.rules.done = game.rules.goals.duplicate()
	game._settled()
	await until_idle(game)
	check(game.won_box.get_node("%Text").text.contains("Race: 1 of 15, 1st place"), "clearing a level says how the race stands")
	var race: Dictionary = load("res://scripts/polyglow_race.gd").state()
	race["cleared"] = range(15)
	race["finished"] = race["start"] + 60.0
	prefs.set_value(GameSettings.POLYGLOW_RACE_KEY, race)
	game.show_menu("race")
	menu.find_child("Collect", true, false).pressed.emit()
	check(menu.find_child("Start", true, false) != null, "collecting the prize makes room for the next race")
	menu.open("dial")
	menu.find_child("Collect", true, false).pressed.emit()
	check(menu.find_child("Collect", true, false) == null and menu.find_child("Says", true, false).text.contains("You got"), "the dial gives one treat and waits for tomorrow")
	menu.open("pins")
	menu.find_child("OpenPack", true, false).pressed.emit()
	check(menu.find_child("Pack", true, false) != null and menu.find_child("Got", true, false).get_child_count() > 0, "opening a pack shows its pins")
	menu.find_child("Pack", true, false).get_node("%CarryOn").pressed.emit()
	check(menu.find_child("Pack", true, false) == null and menu.page == "pins", "and Carry on goes back to the collection")
	menu.open("main")


# --- The real screen ---

func press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


func pad_press(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


func mouse(game: Control, pressed: bool, square: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = square * game.board.cell
	game.board._gui_input(event)


func until_idle(game: Control) -> void:
	for i in 1200:
		await process_frame
		if game.phase == game.Phase.IDLE:
			return
	check(false, "the board settles in good time")


func _screen_checks() -> void:
	var pad: Node = root.get_node("Pad")
	prefs.set_value(GameSettings.POLYGLOW_LUMENS_KEY, -1)
	var game: Control = load("res://scenes/polyglow.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	check(game.gift_box.visible and levels.lumens() == 50, "the first time, a welcome gift shows")
	await press(KEY_ENTER)
	check(not game.gift_box.visible and game.state == game.State.MENU, "and Enter closes it")
	check(game.state == game.State.MENU and game.menu.visible and pad.enabled, "the game opens on its own menu")
	check(root.get_node("Sound")._music_track == "polyglow", "Polyglow plays its own music")
	game.play_level(0)
	check(game.state == game.State.PLAYING and not pad.enabled and game.goal_labels.size() == 1 and game.level_label.text == "Level 1", "a level starts, with its goal above the board")
	check(game.slots.size() == 5 and game.bar.show_stars, "there are five booster places along the bottom, and a star bar on top")

	# Keys: show the cursor, move it, pick a piece and swap it.
	var rules: PolyglowRules = game.rules
	fill(rules, ["0010", "..0."])
	await press(KEY_RIGHT)
	check(game.board.show_cursor and game.board.cursor == Vector2i(3, 3), "the first arrow press shows the cursor")
	for key: Key in [KEY_UP, KEY_UP, KEY_A]:
		await press(key)
	check(game.board.cursor == Vector2i(2, 1), "arrows and WASD move the cursor")
	await press(KEY_SPACE)
	check(game.board.picked == Vector2i(2, 1), "Space picks up the piece")
	await press(KEY_UP)
	check(rules.moves_left == 27 and game.phase == game.Phase.SWAP, "then a direction swaps it that way")
	check(game.board.cursor == Vector2i(2, 1), "without moving the cursor")
	await until_idle(game)
	check(rules.score >= 40 and game.score_label.text == str(rules.score), "the match clears and the score goes up")

	# A swap that matches nothing slips back.
	fill(rules, ["0010", "..0."])
	var moves := rules.moves_left
	game._on_swap_asked(Vector2i(4, 4), Vector2i(5, 4))
	check(rules.moves_left == moves and game.phase == game.Phase.IDLE, "a swap that matches nothing costs no move")

	# Mouse or touch: drag, then press one and press its neighbour.
	mouse(game, true, Vector2(2.5, 1.5))
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(2.5, 0.9) * game.board.cell
	game.board._gui_input(drag)
	check(rules.moves_left == moves - 1, "dragging a piece swaps it")
	mouse(game, false, Vector2(2.5, 0.9))
	await until_idle(game)
	fill(rules, ["0010", "..0."])
	for square: Vector2 in [Vector2(2.5, 1.5), Vector2(2.5, 0.5)]:
		mouse(game, true, square)
		mouse(game, false, square)
	check(rules.moves_left == moves - 2, "pressing two neighbours in turn swaps them")
	await until_idle(game)

	# Controller.
	fill(rules, ["0010", "..0."])
	game.board.show_cursor = true
	game.board.cursor = Vector2i(2, 2)
	await pad_press(JOY_BUTTON_DPAD_UP)
	await pad_press(JOY_BUTTON_A)
	check(game.board.picked == Vector2i(2, 1), "the d-pad moves the cursor and A picks")
	await pad_press(JOY_BUTTON_B)
	check(game.board.picked == Vector2i(-1, -1), "B lets go")
	await pad_press(JOY_BUTTON_X)
	check(game.board.hint.size() == 2, "X shows a hint")
	await pad_press(JOY_BUTTON_A)
	await pad_press(JOY_BUTTON_DPAD_UP)
	check(rules.moves_left == moves - 3 and game.board.hint.is_empty(), "A then a direction swaps, and hides the hint")
	await until_idle(game)

	# No swaps left: the board is mixed up.
	fill(rules, ["0010", "..0."])
	rules.done["circle"] = 0
	game._settled()
	fill(rules, [])
	game._settled()
	check(game.phase == game.Phase.SHUFFLE and game.note_label.visible and not rules.possible_swaps().is_empty(), "with no moves to make, the board is mixed up")
	await until_idle(game)

	game.settings_button.pressed.emit()
	check(game.state == game.State.PAUSED, "the settings button pauses")
	game.pause_box.get_node("%Settings").pressed.emit()
	await process_frame
	await press(KEY_ESCAPE)
	await process_frame
	check(not is_instance_valid(game._settings) and game.state == game.State.PAUSED, "Settings opens from there, and Esc closes only that")
	game._resume()
	await press(KEY_ESCAPE)
	check(game.state == game.State.PAUSED and game.pause_box.visible and pad.enabled, "Esc pauses")
	await press(KEY_ESCAPE)
	check(game.state == game.State.PLAYING, "Esc again carries on")

	# Winning.
	rules.done = rules.goals.duplicate()
	rules.moves_left = 10
	rules.score = 12000
	game._settled()
	await until_idle(game)
	check(game.state == game.State.OVER and game.won_box.visible and game.stars_won == 3, "meeting the goals shows the cleared box with stars")
	check(rules.score == 12000 + 10 * GameSettings.POLYGLOW_MOVE_POINTS, "moves left over are worth 100 each")
	check(levels.saved_stars()[0] == 3, "the stars are saved")
	var counted: Dictionary = load("res://scripts/polyglow_lights.gd").state(levels.today())["counts"]
	check(counted["wins"] == 1 and counted["pieces"] > 0 and game.won_box.get_node("%Text").text.contains("Lamp lit") == (load("res://scripts/polyglow_lights.gd").task(0, levels.today())[0] == "wins"), "what you do counts towards the Daily Lights, and the box says when a lamp is lit")
	check(levels.lumens() == 52, "one more star than before earns 2 Lumens")
	game.won_box.get_node("%NextLevel").pressed.emit()
	check(game.level_index == 1 and game.state == game.State.PLAYING and rules.score == 0, "Next level starts level 2")
	rules.moves_left = 0
	game._settled()
	await until_idle(game)
	check(game.lost_box.visible and game.lost_box.get_node("%Text").text.contains("25 barriers"), "running out of moves says what was left")
	game.lost_box.get_node("%MoreMoves").pressed.emit()
	check(game.state == game.State.PLAYING and rules.moves_left == 5 and levels.lumens() == 42 and rules._all_of(PolyglowRules.NO_KIND).size() == 1, "10 Lumens buy 5 more moves on the same board, and a Prism")
	rules.moves_left = 0
	game._settled()
	await until_idle(game)
	levels.spend(40)
	game._show_end()
	check(game.lost_box.get_node("%MoreMoves").disabled, "but not without enough Lumens")
	levels.earn(40)
	game.pad_back()
	check(game.state == game.State.MENU and game.menu.page == "levels", "B goes back to the levels")

	# The Zap booster.
	game.play_level(5)
	check(not game.booster_buttons["zap"].visible and game.slots[2].get_node("Lock").visible, "the Zap is locked before level 7")
	game._press_booster("zap")
	check(not game.board.aiming, "and does nothing")
	game.play_level(6)
	check(game.booster_box.visible and levels.boosters("zap") == 3 and not game.booster_box.get_node("%Buy").visible, "level 7 brings it in with 3 free")
	game.pad_back()
	check(game.state == game.State.PLAYING and game.booster_buttons["zap"].visible, "then the level starts")
	rules.goals["static"] = 999 # so that a lucky chain can't finish it
	await press(KEY_Z)
	check(game.board.aiming and game.aim_label.visible, "Z aims the Zap")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check(not game.board.aiming, "pausing puts it away")
	game.booster_buttons["zap"].pressed.emit()
	mouse(game, true, Vector2(2.5, 4.5))
	check(rules.at(Vector2i(2, 4)) == null and rules.moves_left == 25 and levels.boosters("zap") == 2 and not game.board.aiming, "pressing a barrier zaps it without using a move")
	await until_idle(game)
	game.board.show_cursor = true
	game.board.cursor = Vector2i(4, 4)
	await pad_press(JOY_BUTTON_Y)
	await pad_press(JOY_BUTTON_A)
	check(levels.boosters("zap") == 1, "Y then A zaps with a controller")
	await until_idle(game)
	levels.add_boosters("zap", -1)
	game._press_booster("zap")
	check(game.booster_box.visible and game.booster_box.get_node("%Buy").visible, "with none left, it offers one for Lumens")
	game.booster_box.get_node("%Buy").pressed.emit()
	check(levels.boosters("zap") == 1 and levels.lumens() == 32 and game.board.aiming, "buying one costs 10 Lumens and aims it")
	game.play_endless()
	check(not game.booster_buttons["zap"].visible, "Zaps are only for the Campaign")

	game.play_level(10)
	check(game.cards["bulbs"].visible and not game.pause_box.visible, "the first level with bulbs shows how they work")
	game.cards["bulbs"].get_node("%CarryOn").pressed.emit()
	check(game.state == game.State.PLAYING, "then the level starts")
	game.play_level(11)
	check(game.state == game.State.PLAYING and game.goal_labels.size() == 1, "only once")
	game.play_level(19)
	check(game.cards["clamps"].visible and rules.lockbox, "level 20 shows how the lockbox works")
	game.pad_back()
	game.play_level(20)
	check(game.cards["comets"].visible and not game.cards["clamps"].visible, "level 21 shows how comets work")
	game.pad_back()
	check(game.state == game.State.PLAYING, "then it starts")
	game.play_level(28)
	check(game.cards["covers"].visible, "level 29 shows how glass works")
	game.pad_back()
	game.play_level(35)
	check(game.cards["generators"].visible, "level 36 shows how generators work")
	game.pad_back()

	game.play_level(42)
	check(game.booster_box.visible and levels.boosters("nudge") == 3, "level 43 brings in the Nudge with 3 free")
	game.pad_back()
	await press(KEY_N)
	check(game.in_hand == "nudge" and game.aim_label.visible, "N takes it in hand")
	var pair := [Vector2i(3, 5), Vector2i(3, 6)]
	var kinds := [rules.at(pair[0]).kind, rules.at(pair[1]).kind]
	game._on_swap_asked(pair[0], pair[1])
	check(rules.at(pair[0]).kind == kinds[1] and rules.moves_left == 30 and levels.boosters("nudge") == 2 and game.in_hand == "", "it swaps two that don't match without using a move")
	await until_idle(game)
	game.play_level(57)
	check(game.booster_box.visible and levels.boosters("paint") == 1, "level 58 brings in the Brush with 1 free")
	game.pad_back()
	game.booster_buttons["paint"].pressed.emit()
	game.booster_buttons["paint"].pressed.emit()
	mouse(game, true, Vector2(0.5, 1.5))
	check(rules.at(Vector2i(0, 1)).special == PolyglowRules.Special.COLUMN and rules.moves_left == 25 and levels.boosters("paint") == 0, "pressing it twice paints a Beam that points up and down")
	for entry: Array in [[50, "locks"], [52, "portals"], [54, "vortexes"]]:
		game.play_level(entry[0])
		check(game.cards[entry[1]].visible, "level %d shows how %s work" % [entry[0] + 1, entry[1]])
		game.pad_back()
	check(game.level_label.text == "55 · Hard", "a hard level says so")
	game.play_level(0)
	check(game.level_label.text == "Level 1", "and the others don't")

	# The screen fits any window, and every board fits the screen.
	var window := root.size
	for shape: Vector2i in [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1080, 2340), Vector2i(720, 960), Vector2i(1920, 1080)]:
		root.size = shape
		for i in 3:
			await process_frame
		var fits: bool = game.is_tall() == (shape.y > shape.x)
		for i in 67:
			game.play_level(i)
			var space := Rect2(0, game.top_bar.position.y + game.top_bar.size.y, game.size.x, game.bottom_bar.position.y - game.top_bar.size.y - game.top_bar.position.y)
			fits = fits and space.encloses(Rect2(game.board.position, game.board.size)) and (not rules.lockbox or space.encloses(Rect2(game.board.position + game.board.box_rect().position, game.board.box_rect().size))) and Rect2(Vector2.ZERO, game.size).encloses(Rect2(game.bottom_bar.position, game.bottom_bar.size)) \
				and game.goals_panel.size.x <= game.size.x - 250.0
		check(fits, "every part fits a %d by %d window" % [shape.x, shape.y])
	root.size = window
	await process_frame

	# The cursor jumps gaps in the board and stays on it.
	game.play_level(1)
	game.board.show_cursor = true
	game.board.cursor = Vector2i(0, 4)
	game._move_cursor(Vector2i.UP)
	check(game.board.cursor == Vector2i(0, 4), "the cursor stays on the board")
	game.pad_back()

	# Endless.
	game.play_endless()
	check(game.charge_label.visible and not game.bar.show_stars and game.goal_labels.is_empty(), "Endless shows its charge and best score")
	rules.score = 9000
	game._pause()
	game.pause_box.get_node("%MainMenu").pressed.emit()
	check(levels.best_endless()["score"] == 9000, "leaving an Endless run part way still saves its score")
	game.play_endless()
	rules.moves_left = 0
	game._settled()
	await until_idle(game)
	check(game.lost_box.visible and not game.lost_box.get_node("%Levels").visible, "an Endless run ends when the moves run out")

	# The Daily challenge.
	game.play_daily()
	check(game.day == levels.today() and rules.moves_left == levels.daily(levels.today())["moves"], "the Daily challenge is today's")
	rules.done = rules.goals.duplicate()
	game._settled()
	await until_idle(game)
	check(levels.lumens() == 37, "the first finish of the day earns 5 Lumens")
	check(levels.daily_done(levels.today()) and not game.won_box.get_node("%NextLevel").visible, "finishing it marks today as done")
	game.queue_free()
	await process_frame
	check(root.content_scale_size == GameSettings.WINDOW_SIZE and root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP, "leaving puts the window's shape back for the other games")
	check(pad.enabled, "leaving the game leaves the controller menu frame on")


func _menu_checks() -> void:
	var game: Control = load("res://scenes/polyglow.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var menu: Control = game.menu
	var names := menu.find_children("*", "Button", true, false).map(func(b: Button) -> String: return String(b.name))
	check(names == ["Campaign", "Endless", "DailyChallenge", "Options", "Quit", "Events"], "the menu has Campaign, Endless, Daily challenge, Options and Quit, with Events in the corner")
	menu.find_child("Campaign", true, false).pressed.emit()
	var buttons: Array = menu.find_child("Levels", true, false).get_children()
	check(buttons.size() == levels.LEVELS.size() and not buttons[1].disabled and buttons[2].disabled, "Campaign lists the levels, locked past the next one")
	await press(KEY_ESCAPE)
	check(menu.page == "main", "Esc goes back to the menu")
	var today: String = levels.today()
	prefs.set_value(GameSettings.POLYGLOW_LIGHTS_KEY, {"day": today, "counts": {}, "cards": [{"start": today, "lit": 6, "last": today}]})
	menu.find_child("Events", true, false).pressed.emit()
	menu.find_child("DailyLights", true, false).find_child("Go", true, false).pressed.emit()
	var cards: Array = menu.find_child("Cards", true, false).get_children()
	check(cards.size() == 3 and cards[0].find_child("OpenChest", true, false) != null, "Daily Lights shows three cards, and a full one can be opened")
	var had: int = levels.lumens()
	cards[0].find_child("OpenChest", true, false).pressed.emit()
	check(levels.lumens() == had + 15 and menu.find_child("OpenChest", true, false) == null, "opening it pays out and starts a new card")
	await _event_page_checks(game)
	menu.find_child("Options", true, false).pressed.emit()
	var hints: Button = menu.find_child("Hints", true, false)
	check(hints.text == "Hints:  On", "hints are on to start with")
	hints.pressed.emit()
	check(hints.text == "Hints:  Off" and prefs.get_value(GameSettings.POLYGLOW_HINTS_KEY, true) == false, "and can be turned off")
	var music := AudioServer.get_bus_index("Music")
	menu.find_child("Music", true, false).pressed.emit()
	check(AudioServer.is_bus_mute(music) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")), "the music can be turned off by itself")
	menu.find_child("FlashingEffects", true, false).pressed.emit()
	menu.find_child("PlainGreyBoard", true, false).pressed.emit()
	check(game.board.calm and game.board.plain, "flashing can be turned off, and the board made plain")
	menu.find_child("Settings", true, false).pressed.emit()
	await process_frame
	check(is_instance_valid(menu._settings), "Options opens the sound and screen settings")
	await press(KEY_ESCAPE)
	await process_frame
	check(not is_instance_valid(menu._settings) and menu.page == "options", "Esc closes only those")
	menu.pad_back()
	check(menu.page == "main", "B goes back too")
	game.queue_free()
	await process_frame
	check(not AudioServer.is_bus_mute(music), "leaving Polyglow brings the other games' music back")


# --- Box 6 on the start menu ---

func _start_menu_checks() -> void:
	var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var grid: GridContainer = menu.get_node("Grid")
	var box_6: Button = grid.get_child(5)
	check(not box_6.disabled and box_6.tooltip_text == "Play Polyglow", "box 6 on the start menu is Polyglow, and unlocked")
	check(range(7, 9).all(func(i: int) -> bool: return grid.get_child(i).disabled), "boxes 8 and 9 are still locked")
	menu.queue_free()
	await process_frame

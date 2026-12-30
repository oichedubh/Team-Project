extends SceneTree
## Not a pass/fail test: plays every Polyglow level many times with a simple
## robot player and prints how often it wins, to help set the moves in
## scripts/polyglow_levels.gd. The robot looks one swap ahead and takes the
## one that helps the goals most, but now and then (like a person) misses it.
## Run from the repository root with:
##   godot --headless --path game -s res://tests/polyglow_balance.gd
## Add "-- hundred 7" to play level 7 a hundred times with its real moves.
## It takes a few minutes. Add "-- 0 4", "-- 1 4", "-- 2 4" and "-- 3 4" to run
## it as four parts side by side.

const GAMES := 20
const MISSES := 0.35 # how often it just plays any swap


# Loaded when it runs, because it needs the Prefs autoload.
var levels_script: GDScript
var _far := {} # the distances worked out last


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	levels_script = load("res://scripts/polyglow_levels.gd")
	var part := OS.get_cmdline_user_args()
	if part.size() == 2 and part[0] == "hundred":
		_hundred(int(part[1]) - 1)
		return
	print("campaign                   moves  won  2+ stars  3 stars  usual moves needed")
	var levels := []
	for level: Dictionary in levels_script.LEVELS:
		levels.append(level)
	for day in 16:
		var daily: Dictionary = levels_script.daily("2027-01-%02d" % (day + 1))
		daily["name"] = " ".join(daily["goals"].keys())
		levels.append(daily)
	for i in levels.size():
		if part.size() == 2 and i % int(part[1]) != int(part[0]):
			continue
		var level: Dictionary = levels[i]
		var won := [0, 0, 0, 0]
		var needed := []
		var totals := []
		for game in GAMES:
			# Play with plenty of moves, so we see how many it takes.
			var roomy := level.duplicate()
			roomy["moves"] = 150
			var rules := PolyglowRules.new()
			rules.rng.seed = game * 1000 + i
			rules.start(roomy)
			while not rules.won() and rules.moves_left > 0:
				_play_one(rules)
			var used: int = 150 - rules.moves_left
			needed.append(used)
			if used <= level["moves"]:
				var total: int = rules.score + (level["moves"] - used) * GameSettings.POLYGLOW_MOVE_POINTS
				totals.append(total)
				for star in range(1, levels_script.stars(level, total) + 1):
					won[star] += 1
		needed.sort()
		totals.sort()
		print("%2d %-22s %5d %4d%% %7d%% %7d%%   %d (quick %d, slow %d)   score %s" % [i + 1, level["name"], level["moves"],
			won[1] * 100 / GAMES, won[2] * 100 / GAMES, won[3] * 100 / GAMES,
			needed[GAMES / 2], needed[GAMES / 10], needed[GAMES * 9 / 10],
			"%d, best fifth %d" % [totals[totals.size() / 2], totals[totals.size() * 4 / 5]] if not totals.is_empty() else "-"])
	if part.size() == 2 and part[0] != "0":
		quit()
		return
	var scores := []
	var stages := []
	var used := []
	for game in GAMES:
		var rules := PolyglowRules.new()
		rules.rng.seed = game
		rules.start(levels_script.endless())
		while rules.moves_left > 0:
			_play_one(rules)
			rules.take_charge()
		scores.append(rules.score)
		stages.append(rules.stage)
		used.append(rules.moves_made)
	for list: Array in [scores, stages, used]:
		list.sort()
	for run in [["quick", GAMES / 10], ["usual", GAMES / 2], ["long", GAMES * 9 / 10]]:
		print("endless, %s run: score %d, stage %d, %d moves" % [run[0], scores[run[1]], stages[run[1]], used[run[1]]])
	quit()


# One level, a hundred times: how often it's won and how many moves are left.
func _hundred(index: int) -> void:
	var level: Dictionary = levels_script.LEVELS[index]
	var left := []
	var totals := []
	var short := []
	for game in 100:
		var rules := PolyglowRules.new()
		rules.rng.seed = 50000 + game * 100 + index
		rules.start(level)
		while not rules.won() and rules.moves_left > 0:
			_play_one(rules)
		if rules.won():
			left.append(rules.moves_left)
			totals.append(rules.score + rules.moves_left * GameSettings.POLYGLOW_MOVE_POINTS)
		else:
			short.append(rules.goals.values().reduce(func(sum: int, want: int) -> int: return sum + want, 0) - rules.done.values().reduce(func(sum: int, got: int) -> int: return sum + got, 0))
	left.sort()
	totals.sort()
	short.sort()
	print("%d %s: won %d of 100, %.1f moves left on average in the wins (from %s to %s), scores %s, best fifth %s; the losses were short by %s" % [index + 1, level["name"], left.size(),
			float(left.reduce(func(sum: int, count: int) -> int: return sum + count, 0)) / maxi(1, left.size()), left[0] if left else "-", left[-1] if left else "-", totals[totals.size() / 2] if totals else "-", totals[totals.size() * 4 / 5] if totals else "-", short])
	quit()


func _play_one(rules: PolyglowRules) -> void:
	var swaps := rules.possible_swaps()
	if swaps.is_empty():
		rules.shuffle()
		return
	var pick: Array = swaps[rules.rng.randi() % swaps.size()]
	if rules.rng.randf() > MISSES:
		var best := -1.0
		for swap: Array in swaps:
			var worth := _worth(rules, swap)
			if worth > best:
				best = worth
				pick = swap
	rules.swap(pick[0], pick[1])
	while not rules.resolve_step().is_empty():
		rules.drop()


# How much a swap helps straight away, not counting what falls in.
func _worth(rules: PolyglowRules, swap: Array) -> float:
	var copy := PolyglowRules.new()
	copy.kinds = rules.kinds
	copy.moves_left = 1
	copy.goals = rules.goals
	copy.done = rules.done.duplicate()
	copy.columns = rules.columns
	copy.rows = rules.rows
	copy.holes = rules.holes
	copy.exits = rules.exits
	copy.closed = rules.closed
	copy.portals = rules.portals
	copy._chains = rules._chains
	copy._chain_of = rules._chain_of
	copy.rng.seed = 1
	for y in rules.rows:
		copy.grid.append(rules.grid[y].map(func(p: PolyglowRules.Piece) -> PolyglowRules.Piece:
			if p == null:
				return null
			var twin := PolyglowRules.Piece.new(p.kind, p.special)
			twin.layers = p.layers
			twin.clamped = p.clamped
			twin.covered = p.covered
			twin.locked = p.locked
			twin.primed = p.primed
			return twin))
		copy.static_layers.append(rules.static_layers[y].duplicate())
	copy.swap(swap[0], swap[1])
	var step := copy.resolve_step()
	var worth: float = 0.1 * step["cleared"].size() + 2.0 * step["made"].size() + 0.05 * swap[0].y
	for key: String in copy.done:
		worth += copy.done[key] - rules.done[key]
	worth += 0.8 * (rules.count_left("covers") - copy.count_left("covers") + rules.count_left("locks") - copy.count_left("locks"))
	if copy.goals.has("static"):
		# Barriers and bulbs are in the way of the static, so breaking them helps too.
		for key in ["barriers", "bulbs"]:
			if not copy.goals.has(key):
				worth += 0.7 * (rules.count_left(key) - copy.count_left(key))
	if copy.goals.has("comets"):
		# Bringing a comet nearer its exit helps, a row at a time.
		if rules.closed or rules.exits is Array:
			for key in ["barriers", "bulbs", "vortexes"]:
				if not copy.goals.has(key):
					worth += 0.7 * (rules.count_left(key) - copy.count_left(key))
		copy.drop()
		worth += _rows_to_go(rules) - _rows_to_go(copy)
	return worth


# On a closed board: from each square, how many steps to the nearest exit, going
# down (or through a portal), down and across, or sideways with a swap.
func _distances(rules: PolyglowRules) -> Dictionary:
	if _far.has(rules.portals) and _far["for"] == rules.exits:
		return _far[rules.portals]
	var far := {}
	var squares := rules._area(Vector2i.ZERO, rules.columns, rules.rows)
	for p in squares:
		if rules.is_exit(p):
			far[p] = 0
	var grew := true
	while grew:
		grew = false
		for p in squares:
			var ways := {rules.portals.get(p, p + Vector2i.DOWN): 1, p + Vector2i(1, 1): 2, p + Vector2i(-1, 1): 2, p + Vector2i.LEFT: 4, p + Vector2i.RIGHT: 4}
			for q: Vector2i in ways:
				if far.has(q) and far[q] + ways[q] < far.get(p, 1000):
					far[p] = far[q] + ways[q]
					grew = true
	_far = {rules.portals: far, "for": rules.exits}
	return far


# How far all the comets have left to fall.
func _rows_to_go(rules: PolyglowRules) -> int:
	var total := 0
	if rules.closed or rules.exits is Array:
		var far := _distances(rules)
		for p in rules._all_of(PolyglowRules.COMET):
			total += far.get(p, 20)
		return total
	for x in rules.columns:
		for y in rules.rows:
			if rules.at(Vector2i(x, y)) and rules.at(Vector2i(x, y)).kind == PolyglowRules.COMET:
				while not rules.is_exit(Vector2i(x, y)) and y < rules.rows:
					y += 1
					total += 1
	return total

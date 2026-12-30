class_name PolyglowRules
extends RefCounted
## The rules of Polyglow (game 6, docs/POLYGLOW_DESIGN.md) with no drawing
## or timing: the board of shapes, swapping, matching, the special pieces,
## static, blocks, barriers, bulbs, goals and moves. polyglow_game.gd runs it one
## step at a time so the board can animate each one:
##
##   swap(a, b)          spend a move (or refuse)
##   resolve_step()      clear everything that matches now; empty when settled
##   drop()              let pieces fall and new ones come in, then resolve again
##
## Positions are Vector2i(column, row) with row 0 at the top.

enum Special { NONE, ROW, COLUMN, NOVA, PRISM }

## The shapes, by kind number.
const KINDS := ["circle", "lens", "triangle", "square", "pentagon", "hexagon", "septagon"]
const BLOCK := 100 # a piece's kind when it's a steel block, which falls
const BARRIER := 101 # and when it's a barrier, which stays put
const BULB := 102 # stays put too, and goes off when its last layer breaks
const NO_KIND := -1 # a Prism has no kind of its own
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


## One thing on the board. The board follows each piece as it moves, so a
## piece stays the same object from when it arrives until it's cleared.
class Piece extends RefCounted:
	var kind := 0
	var special := Special.NONE
	var layers := 1 # hits a barrier or a bulb takes

	func _init(piece_kind: int, piece_special := Special.NONE) -> void:
		kind = piece_kind
		special = piece_special

	## In the way: can't be swapped or matched, and breaks when hit.
	func is_block() -> bool:
		return kind >= BLOCK

	func is_barrier() -> bool:
		return kind == BARRIER

	## Barriers and bulbs don't fall.
	func stays_put() -> bool:
		return kind == BARRIER or kind == BULB


var columns := GameSettings.POLYGLOW_SIZE
var rows := GameSettings.POLYGLOW_SIZE
var holes := {} # places in the grid that aren't part of the board, used as a set
var dispensers := {} # column -> [what it drops, one in how many]
# grid[row][column] is a Piece. It's null in a hole, while things are falling,
# and where barriers keep everything out.
var grid: Array = []
var static_layers: Array = [] # static_layers[row][column]: layers of static behind the piece
var kinds: Array = [] # the numbers of the shapes in play
var moves_left := 0
var score := 0
var chain := 0 # matches in a row from one swap: 1, 2, 3...
var moves_made := 0
# Endless only: clearing pieces fills the charge, and a full charge is a new
# stage with more moves.
var endless := false
var stage := 1
var charge := 0
var goals := {} # "circle", "static", "blocks", "barriers" or "bulbs" -> how many are wanted
var done := {} # the same keys -> how many so far
var rng := RandomNumberGenerator.new()

var _swapped: Array[Vector2i] = [] # the two squares just swapped, until the first step
var _combo := false # the swap joined a Prism or two specials
var _zapped := Vector2i(-1, -1) # the square the Zap booster hits next
var _dropped := {} # column -> pieces its dispenser has let in


## Sets out a level from PolyglowLevels.LEVELS.
func start(level: Dictionary) -> void:
	kinds = kinds_of(level)
	moves_left = level["moves"]
	score = 0
	chain = 0
	moves_made = 0
	endless = level.get("endless", false)
	stage = 1
	charge = 0
	_swapped.clear()
	_combo = false
	_zapped = Vector2i(-1, -1)
	_dropped.clear()
	dispensers = level.get("dispensers", {})
	_set_out(level.get("layout", []), level.get("static", []))
	var beams: Dictionary = level.get("beams", {})
	for p: Vector2i in beams:
		at(p).special = Special.ROW if beams[p] == "row" else Special.COLUMN
	var given := {} # shapes the layout chose, which aren't dealt again
	for p in _area(Vector2i.ZERO, columns, rows):
		if at(p) and at(p).kind != NO_KIND:
			given[p] = true
	goals = level["goals"].duplicate()
	# "Clear all of these" goals count the layout themselves.
	for key in ["static", "blocks", "barriers", "bulbs"]:
		if goals.has(key):
			goals[key] = count_left(key)
	done.clear()
	for key in goals:
		done[key] = 0
	_deal(given)


# Fills the grid from a layout (the marks are listed in polyglow_levels.gd).
func _set_out(layout: Array, static_map: Array) -> void:
	columns = layout[0].length() if not layout.is_empty() else GameSettings.POLYGLOW_SIZE
	rows = layout.size() if not layout.is_empty() else GameSettings.POLYGLOW_SIZE
	grid.clear()
	static_layers.clear()
	holes.clear()
	for y in rows:
		var row := []
		var static_row := []
		for x in columns:
			var mark: String = layout[y][x] if not layout.is_empty() else "."
			static_row.append(int(static_map[y][x]) if not static_map.is_empty() else {"s": 1, "S": 2}.get(mark, 0))
			var piece := Piece.new(NO_KIND)
			match mark:
				" ":
					holes[Vector2i(x, y)] = true
					piece = null
				"_":
					piece = null
				"b":
					piece.kind = BLOCK
				"w", "W", "X", "Z":
					piece.kind = BARRIER
					piece.layers = {"w": 1, "W": 2, "X": 3, "Z": 5}[mark]
				"h", "i", "j", "k":
					piece.kind = BULB
					piece.layers = "hijk".find(mark) + 1
				"P":
					piece.special = Special.PRISM
				_:
					if mark.is_valid_int():
						piece.kind = int(mark)
					elif mark >= "A" and mark <= "G":
						piece = Piece.new("ABCDEFG".find(mark), Special.NOVA)
			row.append(piece)
		grid.append(row)
		static_layers.append(static_row)


## The numbers of a level's shapes: "kinds" is a list of names, or how many
## to take from the start of KINDS.
static func kinds_of(level: Dictionary) -> Array:
	if level["kinds"] is int:
		return range(level["kinds"])
	return level["kinds"].map(func(shape: String) -> int: return KINDS.find(shape))


## Layers of static, barrier or bulb, or blocks, still on the board.
func count_left(what: String) -> int:
	var total := 0
	for p in _area(Vector2i.ZERO, columns, rows):
		if what == "static":
			total += static_layers[p.y][p.x]
		elif at(p) and at(p).kind == {"barriers": BARRIER, "bulbs": BULB, "blocks": BLOCK}[what]:
			total += at(p).layers
	return total


func at(p: Vector2i) -> Piece:
	return grid[p.y][p.x] if inside(p) else null


## Is this one of the board's squares?
func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < columns and p.y < rows and not holes.has(p)


## The highest square of a column.
func top_of(x: int) -> int:
	for y in rows:
		if not holes.has(Vector2i(x, y)):
			return y
	return rows


func won() -> bool:
	return not endless and goals.keys().all(func(key: String) -> bool: return done[key] >= goals[key])


func lost() -> bool:
	return moves_left <= 0 and not won()


## Endless: call when everything has settled. Moves on a stage if the charge
## is full, and returns the moves that earned (0 if it isn't full yet).
func take_charge() -> int:
	if not endless or charge < GameSettings.polyglow_charge(stage):
		return 0
	charge -= GameSettings.polyglow_charge(stage)
	stage += 1
	kinds = range(GameSettings.polyglow_endless_kinds(stage))
	moves_left += GameSettings.POLYGLOW_STAGE_MOVES
	return GameSettings.POLYGLOW_STAGE_MOVES


# --- Swapping ---

## Would swapping these two neighbours do anything?
func can_swap(a: Vector2i, b: Vector2i) -> bool:
	if not inside(a) or not inside(b) or absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return false
	var first := at(a)
	var second := at(b)
	if first == null or second == null or first.is_block() or second.is_block():
		return false
	if _is_combo(first, second):
		return true
	_exchange(a, b)
	var matches := _makes_line(a) or _makes_line(b)
	_exchange(a, b)
	return matches


## Swaps two neighbours and spends a move. False (and nothing changes) if it
## wouldn't match anything.
func swap(a: Vector2i, b: Vector2i) -> bool:
	if moves_left <= 0 or not can_swap(a, b):
		return false
	_combo = _is_combo(at(a), at(b))
	_exchange(a, b)
	_swapped = [b, a] # the piece the player moved is now at b
	moves_left -= 1
	moves_made += 1
	chain = 0
	return true


## The Zap booster: the next resolve_step() hits this one square, without
## spending a move. False if there's nothing there.
func zap(p: Vector2i) -> bool:
	if at(p) == null:
		return false
	_zapped = p
	chain = 0
	return true


## Every swap that would do something, as [a, b] pairs.
func possible_swaps() -> Array:
	var found := []
	for p in _area(Vector2i.ZERO, columns, rows):
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if can_swap(p, p + side):
				found.append([p, p + side])
	return found


func _is_combo(a: Piece, b: Piece) -> bool:
	return a.special == Special.PRISM or b.special == Special.PRISM \
		or (a.special != Special.NONE and b.special != Special.NONE)


func _exchange(a: Vector2i, b: Vector2i) -> void:
	var held: Piece = grid[a.y][a.x]
	grid[a.y][a.x] = grid[b.y][b.x]
	grid[b.y][b.x] = held


# Is the piece here part of three or more in a line?
func _makes_line(p: Vector2i) -> bool:
	var piece := at(p)
	if piece == null or piece.is_block() or piece.kind == NO_KIND:
		return false
	for axis: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		if 1 + _run(p, axis, piece.kind) + _run(p, -axis, piece.kind) >= 3:
			return true
	return false


func _run(from: Vector2i, way: Vector2i, kind: int) -> int:
	var length := 0
	var p := from + way
	while at(p) != null and at(p).kind == kind:
		length += 1
		p += way
	return length


# --- Clearing ---

## Clears everything that matches now. Returns {} when nothing does, or:
##   "cleared"  [[square, piece], ...] pieces that go
##   "made"     [[square, piece], ...] special pieces left behind
##   "blasts"   [[square, special], ...] special pieces that went off
##   "chipped"  squares whose barrier or bulb lost a layer but still stands
##   "static"   squares that lost a layer of static
##   "points"   how much was scored
func resolve_step() -> Dictionary:
	var hit := {} # squares to clear, used as a set
	var matched := {} # the ones in a line: these also break blocks beside them
	var makes := {} # square -> Piece to leave there
	var blasts := []
	var fired := {}
	if _combo:
		_set_off_combo(hit, blasts, fired)
	else:
		for group: Dictionary in _groups():
			for p: Vector2i in group["squares"]:
				hit[p] = true
				matched[p] = true
			if group["special"] != Special.NONE:
				var kind: int = NO_KIND if group["special"] == Special.PRISM else group["kind"]
				makes[group["home"]] = Piece.new(kind, group["special"])
	if inside(_zapped):
		hit[_zapped] = true
	_zapped = Vector2i(-1, -1)
	_combo = false
	_swapped.clear()
	if hit.is_empty():
		return {}
	chain += 1

	for p: Vector2i in matched:
		for side in SIDES:
			if at(p + side) and at(p + side).is_block():
				hit[p + side] = true

	# Special pieces that are hit go off, and so do bulbs on their last layer, which can hit more of them.
	var queue := hit.keys()
	while not queue.is_empty():
		var p: Vector2i = queue.pop_back()
		var piece := at(p)
		if piece == null or fired.has(p):
			continue
		var effect: Special = Special.NOVA if piece.kind == BULB and piece.layers <= 1 else piece.special
		if effect == Special.NONE:
			continue
		fired[p] = true
		blasts.append([p, effect])
		for q in _blast_squares(p, effect):
			if not hit.has(q):
				hit[q] = true
				queue.append(q)

	var result := {"cleared": [], "made": [], "blasts": blasts, "chipped": [], "static": []}
	for p: Vector2i in hit:
		var piece := at(p)
		if piece == null:
			continue
		piece.layers -= 1
		if piece.stays_put():
			_count("barriers" if piece.is_barrier() else "bulbs")
			if piece.layers > 0:
				result["chipped"].append(p)
				continue
		result["cleared"].append([p, piece])
		grid[p.y][p.x] = null
		if piece.kind == BLOCK:
			_count("blocks")
		elif piece.kind >= 0 and not piece.is_block():
			_count(KINDS[piece.kind])
		if static_layers[p.y][p.x] > 0:
			static_layers[p.y][p.x] -= 1
			result["static"].append(p)
			_count("static")
	for p: Vector2i in makes:
		grid[p.y][p.x] = makes[p]
		result["made"].append([p, makes[p]])
	result["points"] = (result["cleared"].size() + result["chipped"].size()) * GameSettings.POLYGLOW_POINTS * chain
	score += result["points"]
	charge += result["cleared"].size()
	return result


func _count(key: String) -> void:
	if done.has(key):
		done[key] = mini(done[key] + 1, goals[key])


# Finds the lines of three or more. Lines of the same shape that cross
# or share a square count as one group. Each group is {"kind", "squares",
# "special" (what it leaves behind) and "home" (where)}.
func _groups() -> Array:
	var lines := []
	for axis: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		for p in _area(Vector2i.ZERO, columns, rows):
			var piece := at(p)
			if piece == null or piece.is_block() or piece.kind == NO_KIND:
				continue
			if at(p - axis) != null and at(p - axis).kind == piece.kind:
				continue # not the start of the line
			var length := 1 + _run(p, axis, piece.kind)
			if length >= 3:
				var squares: Array[Vector2i] = []
				for i in length:
					squares.append(p + axis * i)
				lines.append({"kind": piece.kind, "squares": squares, "axis": axis})
	var groups := []
	while not lines.is_empty():
		var group := [lines.pop_back()]
		var grew := true
		while grew:
			grew = false
			for line in lines:
				if group.any(func(other: Dictionary) -> bool: return _cross(line, other)):
					group.append(line)
					lines.erase(line)
					grew = true
					break
		groups.append(_describe(group))
	return groups


func _cross(a: Dictionary, b: Dictionary) -> bool:
	return a["squares"].any(func(p: Vector2i) -> bool: return b["squares"].has(p))


# What a group of joined lines leaves behind: five in a line a Prism,
# crossing lines a Nova, four in a line a Beam.
func _describe(lines: Array) -> Dictionary:
	var longest: Dictionary = lines[0]
	var squares := {}
	var crossing := Vector2i(-1, -1)
	for line: Dictionary in lines:
		if line["squares"].size() > longest["squares"].size():
			longest = line
		for p: Vector2i in line["squares"]:
			if squares.has(p):
				crossing = p
			squares[p] = true
	var special := Special.NONE
	var length: int = longest["squares"].size()
	var home: Vector2i = longest["squares"][length / 2]
	if length >= 5:
		special = Special.PRISM
	elif lines.size() > 1:
		special = Special.NOVA
		home = crossing
	elif length == 4:
		special = Special.ROW if longest["axis"] == Vector2i.RIGHT else Special.COLUMN
	# The new piece appears where the player moved to, if that's in the group.
	for p in _swapped:
		if squares.has(p):
			home = p
			break
	return {"kind": longest["kind"], "squares": squares.keys(), "special": special, "home": home}


func _blast_squares(p: Vector2i, special: Special) -> Array[Vector2i]:
	match special:
		Special.ROW:
			return _area(p, columns, 0)
		Special.COLUMN:
			return _area(p, 0, rows)
		Special.NOVA:
			return _area(p, 1, 1)
		Special.PRISM:
			return _all_of(_commonest())
	return []


# Every square of the board within `across` columns and `down` rows of p.
func _area(p: Vector2i, across: int, down: int) -> Array[Vector2i]:
	var squares: Array[Vector2i] = []
	for y in range(maxi(0, p.y - down), mini(rows, p.y + down + 1)):
		for x in range(maxi(0, p.x - across), mini(columns, p.x + across + 1)):
			if not holes.has(Vector2i(x, y)):
				squares.append(Vector2i(x, y))
	return squares


func _all_of(kind: int) -> Array[Vector2i]:
	var squares: Array[Vector2i] = []
	for p in _area(Vector2i.ZERO, columns, rows):
		if at(p) and at(p).kind == kind:
			squares.append(p)
	return squares


# The shape there's most of (what a Prism takes if a blast hits it).
func _commonest() -> int:
	var best: int = kinds[0]
	for kind: int in kinds:
		if _all_of(kind).size() > _all_of(best).size():
			best = kind
	return best


# The player swapped a Prism with something, or two specials together.
# Marks what goes, and marks the two swapped pieces as already gone off.
func _set_off_combo(hit: Dictionary, blasts: Array, fired: Dictionary) -> void:
	var a := _swapped[0]
	var b := _swapped[1]
	var squares: Array[Vector2i] = [a, b]
	var first := at(a).special
	var second := at(b).special
	fired[a] = true
	fired[b] = true
	if first == Special.PRISM and second == Special.PRISM:
		squares.append_array(_area(a, columns, rows)) # the whole board
		blasts.append([a, Special.PRISM])
	elif first == Special.PRISM or second == Special.PRISM:
		var prism := a if first == Special.PRISM else b
		var other := b if first == Special.PRISM else a
		var same := _all_of(at(other).kind)
		blasts.append([prism, Special.PRISM])
		if at(other).special != Special.NONE:
			# Every one of that shape turns into the same special and goes off.
			fired.erase(other)
			for p in same:
				if at(p).special == Special.NONE:
					at(p).special = at(other).special
					if at(p).special != Special.NOVA:
						at(p).special = [Special.ROW, Special.COLUMN][rng.randi() % 2]
		squares.append_array(same)
	elif first == Special.NOVA and second == Special.NOVA:
		squares.append_array(_area(a, 2, 2))
		blasts.append([a, Special.NOVA])
	else:
		# Two Beams: a cross. A Beam and a Nova: a cross three wide.
		var wide := 1 if first == Special.NOVA or second == Special.NOVA else 0
		squares.append_array(_area(a, columns, wide))
		squares.append_array(_area(a, wide, rows))
		blasts.append([a, Special.ROW])
		blasts.append([a, Special.COLUMN])
	for p in squares:
		hit[p] = true


# --- Falling, dealing and shuffling ---

## Drops pieces into the gaps and brings new ones in at the top of each
## column. Barriers and bulbs stay put, and pieces slide in diagonally underneath them.
## Returns {Piece: the places it goes through, from start to end} for
## everything that moves. New pieces start above the board.
func drop() -> Dictionary:
	var paths := {}
	var entered := {} # column -> how many have come in at its top
	for x in columns:
		_fall(x, paths, entered)
	var moved := _slide_under(paths)
	while not moved.is_empty():
		for x: int in moved:
			_fall(x, paths, entered)
		moved = _slide_under(paths)
	return paths


# Everything in a column falls straight down as far as it can.
func _fall(x: int, paths: Dictionary, entered: Dictionary) -> void:
	var gaps: Array[int] = [] # empty rows with a clear way down, lowest first
	for y in range(rows - 1, -1, -1):
		if holes.has(Vector2i(x, y)):
			continue
		var piece: Piece = grid[y][x]
		if piece == null:
			gaps.append(y)
		elif piece.stays_put():
			gaps.clear()
		elif not gaps.is_empty():
			_move(piece, Vector2i(x, y), Vector2i(x, gaps.pop_front()), paths)
			gaps.append(y)
	for y in gaps:
		var piece := _new_piece(x)
		entered[x] = entered.get(x, 0) + 1
		paths[piece] = [Vector2(x, top_of(x) - entered[x]), Vector2(x, y)]
		grid[y][x] = piece


# Moves one piece diagonally into a square that nothing can fall straight
# into. Returns the two columns that changed, or nothing.
func _slide_under(paths: Dictionary) -> Array:
	for p in _area(Vector2i.ZERO, columns, rows):
		if at(p) != null:
			continue
		var side := 1 if (p.x + p.y) % 2 == 0 else -1
		for x: int in [p.x + side, p.x - side]:
			var from := Vector2i(x, p.y - 1)
			if at(from) and not at(from).stays_put():
				_move(at(from), from, p, paths)
				return [x, p.x]
	return []


func _move(piece: Piece, from: Vector2i, to: Vector2i, paths: Dictionary) -> void:
	grid[from.y][from.x] = null
	grid[to.y][to.x] = piece
	if not paths.has(piece):
		paths[piece] = [Vector2(from)]
	paths[piece].append(Vector2(to))


# What comes in at the top of a column: any shape, or now and then something
# special from its dispenser, or a steel block in Endless.
func _new_piece(x: int) -> Piece:
	var piece := Piece.new(kinds[rng.randi() % kinds.size()])
	if endless and rng.randf() < GameSettings.polyglow_block_chance(stage):
		piece.kind = BLOCK
	if dispensers.has(x):
		_dropped[x] = _dropped.get(x, 0) + 1
		if (_dropped[x] - 1) % int(dispensers[x][1]) == 0:
			if dispensers[x][0] == "prism":
				piece = Piece.new(NO_KIND, Special.PRISM)
			elif dispensers[x][0] == "nova":
				piece.special = Special.NOVA
			else:
				piece.special = [Special.ROW, Special.COLUMN][rng.randi() % 2]
	return piece


## Mixes up the shapes when no swap would match anything. Special
## pieces and blocks stay where they are.
func shuffle() -> void:
	_deal()


# Gives every plain shape a new kind, with no lines already made and at
# least one swap that works. The squares in `keep` stay as they are.
func _deal(keep := {}) -> void:
	var plain: Array[Vector2i] = []
	for p in _area(Vector2i.ZERO, columns, rows):
		if at(p) and not at(p).is_block() and at(p).special == Special.NONE and not keep.has(p):
			plain.append(p)
	for attempt in 200:
		for p in plain:
			at(p).kind = NO_KIND
		for p in plain:
			var first := rng.randi() % kinds.size()
			for i in kinds.size():
				at(p).kind = kinds[(first + i) % kinds.size()]
				if not _makes_line(p):
					break
		if _groups().is_empty() and not possible_swaps().is_empty():
			return
	# Hardly ever: a board so full that nothing fits. A Prism can be
	# swapped with any shape beside it.
	for p in plain:
		for side in SIDES:
			if at(p + side) and not at(p + side).is_block():
				grid[p.y][p.x] = Piece.new(NO_KIND, Special.PRISM)
				return

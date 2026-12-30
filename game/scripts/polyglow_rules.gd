class_name PolyglowRules
extends RefCounted
## The rules of Polyglow (game 6, docs/POLYGLOW_DESIGN.md) with no drawing
## or timing: the board of shapes, swapping, matching, the special pieces,
## static, blocks, goals and moves. polyglow_game.gd runs it one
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
const BLOCK := 100 # a piece's kind when it's a steel block
const NO_KIND := -1 # a Prism has no kind of its own
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


## One thing on the board. The board follows each piece as it moves, so a
## piece stays the same object from when it arrives until it's cleared.
class Piece extends RefCounted:
	var kind := 0
	var special := Special.NONE

	func _init(piece_kind: int, piece_special := Special.NONE) -> void:
		kind = piece_kind
		special = piece_special

	func is_block() -> bool:
		return kind == BLOCK


var size := GameSettings.POLYGLOW_SIZE
var grid: Array = [] # grid[row][column] is a Piece, or null while things are falling
var static_layers: Array = [] # static_layers[row][column]: layers of static behind the piece
var kinds := 5 # how many shapes are in play
var moves_left := 0
var score := 0
var chain := 0 # matches in a row from one swap: 1, 2, 3...
var moves_made := 0
# Endless only: clearing pieces fills the charge, and a full charge is a new
# stage with more moves.
var endless := false
var stage := 1
var charge := 0
var goals := {} # "mint", "static" or "blocks" -> how many are wanted
var done := {} # the same keys -> how many so far
var rng := RandomNumberGenerator.new()

var _swapped: Array[Vector2i] = [] # the two squares just swapped, until the first step
var _combo := false # the swap joined a Prism or two specials


## Sets out a level from PolyglowLevels.LEVELS.
func start(level: Dictionary) -> void:
	kinds = level["kinds"]
	moves_left = level["moves"]
	score = 0
	chain = 0
	moves_made = 0
	endless = level.get("endless", false)
	stage = 1
	charge = 0
	_swapped.clear()
	_combo = false
	grid.clear()
	static_layers.clear()
	var layout: Array = level.get("layout", [])
	for y in size:
		var row := []
		var static_row := []
		for x in size:
			var mark: String = layout[y][x] if not layout.is_empty() else "."
			static_row.append({"s": 1, "S": 2}.get(mark, 0))
			row.append(Piece.new(BLOCK) if mark == "b" else Piece.new(0))
		grid.append(row)
		static_layers.append(static_row)
	goals = level["goals"].duplicate()
	# "Clear all the static" and "break every block" count the layout themselves.
	for key in ["static", "blocks"]:
		if goals.has(key):
			goals[key] = count_left(key)
	done.clear()
	for key in goals:
		done[key] = 0
	_deal()


## Static layers or blocks still on the board.
func count_left(what: String) -> int:
	var total := 0
	for y in size:
		for x in size:
			if what == "static":
				total += static_layers[y][x]
			elif grid[y][x] and grid[y][x].is_block():
				total += 1
	return total


func at(p: Vector2i) -> Piece:
	return grid[p.y][p.x] if inside(p) else null


func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < size and p.y < size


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
	kinds = GameSettings.polyglow_endless_kinds(stage)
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


## Every swap that would do something, as [a, b] pairs.
func possible_swaps() -> Array:
	var found := []
	for y in size:
		for x in size:
			var p := Vector2i(x, y)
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
##   "static"     squares that lost a layer of static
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
	_combo = false
	_swapped.clear()
	if hit.is_empty():
		return {}
	chain += 1

	for p: Vector2i in matched:
		for side in SIDES:
			if at(p + side) and at(p + side).is_block():
				hit[p + side] = true

	# Special pieces that are hit go off, which can hit more of them.
	var queue := hit.keys()
	while not queue.is_empty():
		var p: Vector2i = queue.pop_back()
		var piece := at(p)
		if piece == null or piece.special == Special.NONE or fired.has(p):
			continue
		fired[p] = true
		blasts.append([p, piece.special])
		for q in _blast_squares(p, piece.special):
			if not hit.has(q):
				hit[q] = true
				queue.append(q)

	var result := {"cleared": [], "made": [], "blasts": blasts, "static": []}
	for p: Vector2i in hit:
		var piece := at(p)
		if piece == null:
			continue
		result["cleared"].append([p, piece])
		grid[p.y][p.x] = null
		if piece.is_block():
			_count("blocks")
		elif piece.kind != NO_KIND:
			_count(KINDS[piece.kind])
		if static_layers[p.y][p.x] > 0:
			static_layers[p.y][p.x] -= 1
			result["static"].append(p)
			_count("static")
	for p: Vector2i in makes:
		grid[p.y][p.x] = makes[p]
		result["made"].append([p, makes[p]])
	result["points"] = result["cleared"].size() * GameSettings.POLYGLOW_POINTS * chain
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
		for y in size:
			for x in size:
				var p := Vector2i(x, y)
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
			return _area(p, size, 0)
		Special.COLUMN:
			return _area(p, 0, size)
		Special.NOVA:
			return _area(p, 1, 1)
		Special.PRISM:
			return _all_of(_commonest())
	return []


# Every square within `across` columns and `down` rows of p.
func _area(p: Vector2i, across: int, down: int) -> Array[Vector2i]:
	var squares: Array[Vector2i] = []
	for y in range(maxi(0, p.y - down), mini(size, p.y + down + 1)):
		for x in range(maxi(0, p.x - across), mini(size, p.x + across + 1)):
			squares.append(Vector2i(x, y))
	return squares


func _all_of(kind: int) -> Array[Vector2i]:
	var squares: Array[Vector2i] = []
	for p in _area(Vector2i.ZERO, size, size):
		if at(p) and at(p).kind == kind:
			squares.append(p)
	return squares


# The shape there's most of (what a Prism takes if a blast hits it).
func _commonest() -> int:
	var best := 0
	for kind in kinds:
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
		squares.append_array(_area(a, size, size)) # the whole board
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
		squares.append_array(_area(a, size, wide))
		squares.append_array(_area(a, wide, size))
		blasts.append([a, Special.ROW])
		blasts.append([a, Special.COLUMN])
	for p in squares:
		hit[p] = true


# --- Falling, dealing and shuffling ---

## Drops pieces into the gaps and brings new ones in at the top. Returns the
## new pieces as {Piece: rows above the board it starts from}.
func drop() -> Dictionary:
	var arrivals := {}
	for x in size:
		var to := size - 1
		for y in range(size - 1, -1, -1):
			if grid[y][x] != null:
				var piece: Piece = grid[y][x]
				grid[y][x] = null
				grid[to][x] = piece
				to -= 1
		var gaps := to + 1
		for y in gaps:
			var piece := Piece.new(rng.randi_range(0, kinds - 1))
			if endless and rng.randf() < GameSettings.polyglow_block_chance(stage):
				piece.kind = BLOCK
			grid[y][x] = piece
			arrivals[piece] = gaps
	return arrivals


## Mixes up the shapes when no swap would match anything. Special
## pieces and blocks stay where they are.
func shuffle() -> void:
	_deal()


# Gives every plain shape a new kind, with no lines already made and at
# least one swap that works.
func _deal() -> void:
	var plain: Array[Vector2i] = []
	for p in _area(Vector2i.ZERO, size, size):
		if not at(p).is_block() and at(p).special == Special.NONE:
			plain.append(p)
	for attempt in 200:
		for p in plain:
			at(p).kind = NO_KIND
		for p in plain:
			var start_kind := rng.randi_range(0, kinds - 1)
			for i in kinds:
				at(p).kind = (start_kind + i) % kinds
				if not _makes_line(p):
					break
		if _groups().is_empty() and not possible_swaps().is_empty():
			return
	# Hardly ever: a board so full of blocks that nothing fits. A Prism
	# can be swapped with any shape beside it.
	for p in plain:
		for side in SIDES:
			if at(p + side) and not at(p + side).is_block():
				grid[p.y][p.x] = Piece.new(NO_KIND, Special.PRISM)
				return

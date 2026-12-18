class_name RunestackRules
extends RefCounted
## The rules of Runestack (game 4), with no drawing or sound, so the tests can
## play it move by move. runestack_game.gd owns one of these and calls
## fall() on a timer.
##
## The well is a grid of squares; (0, 0) is the top-left. The top
## RUNESTACK_HIDDEN_ROWS rows are above the visible well, where new stones
## appear. Each square of the well holds -1 (empty) or the kind of stone
## that settled there (0 to 6, an index into SHAPES).
##
## A stone settles ("locks") when it can't fall any further and either the
## lock delay runs out or the player drops it. Full rows then wait in
## `full_rows` while the screen flashes them, and clear_full_rows() removes them.

## The kind number for grey rubble squares, which push up from the bottom.
const RUBBLE := 7

## What happened after a stone settled, for the game screen to react to.
enum Result { LOCKED, CLEARED, TOPPED_OUT }

## The seven stones, each four squares on a small grid (4 × 4 for the long
## one, 2 × 2 for the block, 3 × 3 for the rest). Turning spins the squares
## round the middle of that grid.
const SHAPES := [
	{"name": "Pillar", "size": 4, "cells": [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)]},
	{"name": "Block", "size": 2, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	{"name": "Arch", "size": 3, "cells": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
	{"name": "Step", "size": 3, "cells": [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	{"name": "Stair", "size": 3, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]},
	{"name": "Crook", "size": 3, "cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
	{"name": "Hook", "size": 3, "cells": [Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
]

## Where a stone may slide to if turning it in place would overlap something,
## tried in order: in place, one left, one right, one up, two left, two right.
const NUDGES := [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-2, 0), Vector2i(2, 0)]

var columns: int
var rows: int # including the hidden rows on top
var grid: Array = [] # rows × columns of stone kinds, -1 for empty

var kind := 0 # the falling stone's kind
var cells: Array[Vector2i] = [] # its squares, on its small grid
var position := Vector2i.ZERO # top-left of its small grid, in the well

var next: Array[int] = [] # the stones coming up, soonest first
var held := -1 # the stone put aside with Hold, or -1
var can_hold := true # only once per stone

var score := 0
var lines := 0
var level := 1
var alive := true
var full_rows: Array[int] = [] # rows waiting to be cleared
var moves_while_landed := 0 # lock delay resets used on this stone
var stones_settled := 0 # this run
var stones_until_rubble := 0 # settled stones left before the next rubble row
var rubble_rose := false # true just after a rubble row pushed up (for the sound)

var rng := RandomNumberGenerator.new()
var _bag: Array[int] = []


func _init(well_columns := GameSettings.RUNESTACK_COLUMNS, well_rows := GameSettings.RUNESTACK_ROWS + GameSettings.RUNESTACK_HIDDEN_ROWS) -> void:
	columns = well_columns
	rows = well_rows
	rng.randomize()
	reset()


## An empty well and a new stone at the top.
func reset() -> void:
	grid.clear()
	for y in rows:
		grid.append(_empty_row())
	_bag.clear()
	next.clear()
	held = -1
	score = 0
	lines = 0
	level = 1
	alive = true
	full_rows.clear()
	stones_settled = 0
	stones_until_rubble = GameSettings.runestack_rubble_every(1)
	rubble_rose = false
	_fill_next()
	spawn()


# --- The falling stone ---

## Puts the next stone at the top of the well. Returns false (and ends the
## run) if there's no room for it.
func spawn(new_kind := -1) -> bool:
	if new_kind < 0:
		new_kind = next.pop_front()
		_fill_next()
	kind = new_kind
	cells.assign(SHAPES[kind]["cells"])
	var size: int = SHAPES[kind]["size"]
	# Centred, with its bottom row in the top row of the visible well.
	position = Vector2i((columns - size) / 2, GameSettings.RUNESTACK_HIDDEN_ROWS - _bottom_row())
	can_hold = true
	moves_while_landed = 0
	if not fits(cells, position):
		alive = false
		return false
	return true


## The falling stone's squares in the well.
func piece_squares(at := position, shape := cells) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in shape:
		out.append(at + c)
	return out


## True if a stone with these squares at this place is inside the well and
## on empty squares only.
func fits(shape: Array[Vector2i], at: Vector2i) -> bool:
	for c in shape:
		var p := at + c
		if p.x < 0 or p.x >= columns or p.y < 0 or p.y >= rows:
			return false
		if grid[p.y][p.x] >= 0:
			return false
	return true


## Slides the stone one square left (-1) or right (1). Returns true if it moved.
func shift(dx: int) -> bool:
	return _try_move(Vector2i(dx, 0))


## Moves the stone down one square. Returns false if it's resting on something.
func fall() -> bool:
	return _try_move(Vector2i.DOWN)


## True if the stone can't fall any further.
func landed() -> bool:
	return not fits(cells, position + Vector2i.DOWN)


## Turns the stone a quarter: 1 is clockwise, -1 anticlockwise. If it would
## overlap something it tries the NUDGES in turn. Returns true if it turned.
func turn(way: int) -> bool:
	var size: int = SHAPES[kind]["size"]
	if size == 2:
		return false # the Block looks the same every way round
	var turned: Array[Vector2i] = []
	for c in cells:
		turned.append(Vector2i(size - 1 - c.y, c.x) if way > 0 else Vector2i(c.y, size - 1 - c.x))
	for nudge in NUDGES:
		if fits(turned, position + nudge):
			cells = turned
			position += nudge
			return true
	return false


## Where the stone would land if dropped: its top-left, like `position`.
func drop_position() -> Vector2i:
	var at := position
	while fits(cells, at + Vector2i.DOWN):
		at += Vector2i.DOWN
	return at


## Drops the stone straight down and settles it. Scores 2 points a row.
func hard_drop() -> Result:
	var target := drop_position()
	score += (target.y - position.y) * GameSettings.RUNESTACK_HARD_DROP_POINTS
	position = target
	return lock()


## Swaps the falling stone with the held one (or the next one, the first
## time). Only once per stone. Returns true if it swapped.
func hold() -> bool:
	if not can_hold:
		return false
	var swapping := held
	held = kind
	if swapping < 0:
		spawn()
	else:
		spawn(swapping)
	can_hold = false
	return true


## Fixes the stone into the well. Any full rows go into `full_rows` for
## clear_full_rows(); otherwise the next stone appears straight away.
func lock() -> Result:
	for p in piece_squares():
		grid[p.y][p.x] = kind
	stones_settled += 1
	stones_until_rubble -= 1
	rubble_rose = false
	full_rows.clear()
	for y in rows:
		if not grid[y].has(-1):
			full_rows.append(y)
	if not full_rows.is_empty():
		return Result.CLEARED
	# Settling wholly above the visible well also ends the run.
	if piece_squares().all(func(p: Vector2i) -> bool: return p.y < GameSettings.RUNESTACK_HIDDEN_ROWS):
		alive = false
		return Result.TOPPED_OUT
	if not _rubble_if_due() or not spawn():
		return Result.TOPPED_OUT
	return Result.LOCKED


## Removes the rows in `full_rows`, drops everything above them, scores, and
## brings in the next stone. Returns how many rows went.
func clear_full_rows() -> int:
	var count := full_rows.size()
	if count == 0:
		return 0
	var rubble_cleared := 0
	for y in full_rows:
		if grid[y].has(RUBBLE):
			rubble_cleared += 1
	for y in full_rows:
		grid.remove_at(y)
		grid.insert(0, _empty_row())
	full_rows.clear()
	score += (GameSettings.runestack_line_points(count) + rubble_cleared * GameSettings.RUNESTACK_RUBBLE_POINTS) * level
	lines += count
	level = 1 + lines / GameSettings.RUNESTACK_LINES_PER_LEVEL
	if _rubble_if_due():
		spawn()
	return count


## Pushes everything up one row and adds a row of rubble at the bottom with
## one gap in a random column. Returns false (and ends the run) if there were
## stones in the very top row, which would be pushed out of the well.
func add_rubble_row() -> bool:
	if grid[0].any(func(k: int) -> bool: return k >= 0):
		alive = false
		return false
	grid.remove_at(0)
	var row := []
	row.resize(columns)
	row.fill(RUBBLE)
	row[rng.randi_range(0, columns - 1)] = -1
	grid.append(row)
	rubble_rose = true
	return true


## Seconds the stone takes to fall one row at the current level.
func fall_time() -> float:
	return GameSettings.runestack_fall_time(level)


# --- Helpers ---

# Adds a rubble row if enough stones have settled since the last one.
# Returns false if that ended the run.
func _rubble_if_due() -> bool:
	if stones_until_rubble > 0:
		return true
	stones_until_rubble = GameSettings.runestack_rubble_every(level)
	return add_rubble_row()


func _try_move(by: Vector2i) -> bool:
	if not fits(cells, position + by):
		return false
	position += by
	return true


func _bottom_row() -> int:
	var bottom := 0
	for c in cells:
		bottom = maxi(bottom, c.y)
	return bottom


func _empty_row() -> Array:
	var row := []
	row.resize(columns)
	row.fill(-1)
	return row


# Keeps the preview topped up, drawing from a shuffled bag of all seven
# stones so no stone is missing for long.
func _fill_next() -> void:
	while next.size() < GameSettings.RUNESTACK_PREVIEW:
		if _bag.is_empty():
			for i in SHAPES.size():
				_bag.append(i)
			for i in range(_bag.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var t := _bag[i]
				_bag[i] = _bag[j]
				_bag[j] = t
		next.append(_bag.pop_back())

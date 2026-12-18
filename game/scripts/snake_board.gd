extends Control
## Draws the Snake board: a chequered lawn, the snake and the apple. It only
## draws; the rules live in SnakeRules and the timing in snake_game.gd.

const GRASS_LIGHT := Color("8ccb5e")
const GRASS_DARK := Color("7ab850")
const EDGE := Color("2b2340")
const OPEN_EDGE := Color("b9e88f") # a bright edge says "you can pass through"
const SNAKE := Color("3e9e4a")
const SNAKE_LIGHT := Color("6cc46a")
const SNAKE_CRASHED := Color("d9483b")
const APPLE := Color("d9483b")
const APPLE_LIGHT := Color("f07a6a")
const LEAF := Color("3e8e4a")
const STEM := Color("64402a")
const STONE := Color("a3a19a")
const STONE_LIGHT := Color("c9c6bd")
const STONE_DARK := Color("75736d")
const PEAR := Color("ffc93c")
const PEAR_LIGHT := Color("ffe79a")
const BONUS_RING := Color(1, 0.95, 0.6)

var rules: SnakeRules
## True after the snake crashes: its head turns red.
var crashed := false

var _cell := float(GameSettings.SNAKE_CELL)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if rules == null:
		return
	var board := Rect2(Vector2.ZERO, Vector2(rules.columns, rules.rows) * _cell)
	draw_rect(board.grow(6), OPEN_EDGE if rules.wrap_walls else EDGE)
	draw_rect(board, GRASS_LIGHT)
	for y in rules.rows:
		for x in rules.columns:
			if (x + y) % 2 == 1:
				draw_rect(_square(Vector2i(x, y)), GRASS_DARK)
	_draw_walls()
	_draw_apple()
	_draw_bonus()
	_draw_snake()


func _square(at: Vector2i, inset := 0.0) -> Rect2:
	return Rect2(Vector2(at) * _cell, Vector2(_cell, _cell)).grow(-inset)


func _draw_apple() -> void:
	if rules.apple.x < 0:
		return
	var centre := (Vector2(rules.apple) + Vector2(0.5, 0.55)) * _cell
	var r := _cell * 0.36
	draw_circle(centre, r + 2.5, EDGE)
	draw_circle(centre, r, APPLE)
	draw_circle(centre - Vector2(r, r) * 0.35, r * 0.3, APPLE_LIGHT)
	draw_line(centre + Vector2(0, -r), centre + Vector2(2, -r - 6), STEM, 3.0)
	draw_circle(centre + Vector2(6, -r - 5), 3.5, LEAF)


# Stone blocks for the walls of levels and the maze.
func _draw_walls() -> void:
	for square: Vector2i in rules.walls:
		var rect := _square(square)
		draw_rect(rect, STONE_DARK)
		draw_rect(rect.grow(-2), STONE)
		draw_rect(Rect2(rect.position + Vector2(4, 4), Vector2(_cell * 0.45, _cell * 0.25)), STONE_LIGHT)
		draw_rect(rect, EDGE, false, 1.5)


# The bonus fruit: a golden pear with a ring round it that runs down as its
# time does. It blinks in its last 2 seconds.
func _draw_bonus() -> void:
	if not rules.has_bonus():
		return
	var left := rules.bonus_time_left
	if left < 2.0 and fmod(left, 0.3) < 0.12:
		return
	var centre := (Vector2(rules.bonus) + Vector2(0.5, 0.55)) * _cell
	var r := _cell * 0.3
	var share := clampf(left / GameSettings.SNAKE_BONUS_TIME, 0.0, 1.0)
	draw_arc(centre - Vector2(0, _cell * 0.05), _cell * 0.5, -PI / 2, -PI / 2 + TAU * share, 32, BONUS_RING, 3.0, true)
	# Pear: a big round bottom and a smaller top.
	draw_circle(centre + Vector2(0, r * 0.3), r + 2.5, EDGE)
	draw_circle(centre - Vector2(0, r * 0.45), r * 0.68 + 2.5, EDGE)
	draw_circle(centre + Vector2(0, r * 0.3), r, PEAR)
	draw_circle(centre - Vector2(0, r * 0.45), r * 0.68, PEAR)
	draw_circle(centre + Vector2(-r * 0.35, 0), r * 0.25, PEAR_LIGHT)
	draw_line(centre - Vector2(0, r * 1.1), centre - Vector2(-2, r * 1.6), STEM, 3.0)


func _draw_snake() -> void:
	var body := rules.body
	# Dark outline first, then the bridges between squares, then the squares,
	# so the snake reads as one long shape.
	for i in body.size():
		_rounded(_square(body[i], 2.0), EDGE)
		if i > 0:
			for rect in _bridges(body[i - 1], body[i], 2.0):
				_rounded(rect, EDGE)
	for i in range(1, body.size()):
		for rect in _bridges(body[i - 1], body[i], 5.0):
			_rounded(rect, SNAKE)
	for i in range(body.size() - 1, -1, -1):
		var colour := SNAKE_LIGHT if i % 2 == 0 else SNAKE
		if i == 0 and crashed:
			colour = SNAKE_CRASHED
		_rounded(_square(body[i], 5.0), colour)
	_draw_eyes()


# A rectangle covering two neighbouring squares, to join them. When the
# snake has wrapped round, the two squares sit on opposite edges: then each
# one just reaches out to its own edge, so it looks like it goes off the board.
func _bridges(a: Vector2i, b: Vector2i, inset: float) -> Array[Rect2]:
	var gap := b - a
	if absi(gap.x) <= 1 and absi(gap.y) <= 1:
		return [_square(a, inset).merge(_square(b, inset))]
	var out := -Vector2(signi(gap.x), signi(gap.y)) # from a towards its edge
	var rect_a := _square(a, inset)
	var rect_b := _square(b, inset)
	return [rect_a.merge(Rect2(rect_a.position + out * inset, rect_a.size)),
		rect_b.merge(Rect2(rect_b.position - out * inset, rect_b.size))]


func _rounded(rect: Rect2, colour: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(int(_cell * 0.3))
	style.anti_aliasing = true
	draw_style_box(style, rect)


func _draw_eyes() -> void:
	var facing := Vector2(rules.direction)
	var side := Vector2(-facing.y, facing.x)
	var centre := (Vector2(rules.head()) + Vector2(0.5, 0.5)) * _cell
	for s in [-1.0, 1.0]:
		var eye: Vector2 = centre + facing * _cell * 0.16 + side * s * _cell * 0.2
		draw_circle(eye, _cell * 0.14, Color.WHITE)
		if crashed:
			# Little crosses for a dazed look.
			var d := _cell * 0.07
			draw_line(eye - Vector2(d, d), eye + Vector2(d, d), EDGE, 2.0)
			draw_line(eye + Vector2(-d, d), eye + Vector2(d, -d), EDGE, 2.0)
		else:
			draw_circle(eye + facing * _cell * 0.05, _cell * 0.07, EDGE)

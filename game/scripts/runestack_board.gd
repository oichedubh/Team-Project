extends Control
## Draws the Runestack well: the dark stone well, the settled runestones, the
## falling stone, its "ghost" (where it would land) and the glow on full rows.
## It only draws; the rules live in RunestackRules and the timing in
## runestack_game.gd. The "Next" and "Hold" boxes use draw_stone() from here
## too (see runestack_preview.gd), so every stone looks the same.

const WELL := Color("15172a")
const WELL_LINE := Color("1f2340")
const FRAME := Color("4a4658")
const FRAME_LIGHT := Color("6b667d")
const EDGE := Color("2b2340")
const GLOW := Color(1, 0.95, 0.75)

## Each stone's colour, by kind (the order of RunestackRules.SHAPES):
## amber, rose quartz, jade, lapis, copper, amethyst, moonstone, then grey rubble.
const COLOURS := [
	Color("e8a33c"), Color("d4607e"), Color("3fae7f"), Color("4d6ed6"),
	Color("c0612f"), Color("9560cc"), Color("b8c4d0"),
	Color("5f5c66"), # rubble (RunestackRules.RUBBLE): dull grey, no gem
]

## A rune carved on each kind of stone: strokes from point to point, on a
## square from (0, 0) to (1, 1). Made-up runes, one per stone.
const RUNES := [
	[[Vector2(0.5, 0.15), Vector2(0.5, 0.85)], [Vector2(0.5, 0.35), Vector2(0.75, 0.2)], [Vector2(0.5, 0.55), Vector2(0.75, 0.4)]],
	[[Vector2(0.25, 0.25), Vector2(0.75, 0.75)], [Vector2(0.75, 0.25), Vector2(0.25, 0.75)]],
	[[Vector2(0.25, 0.8), Vector2(0.5, 0.2)], [Vector2(0.5, 0.2), Vector2(0.75, 0.8)], [Vector2(0.35, 0.55), Vector2(0.65, 0.55)]],
	[[Vector2(0.3, 0.15), Vector2(0.3, 0.85)], [Vector2(0.3, 0.2), Vector2(0.7, 0.45)], [Vector2(0.7, 0.45), Vector2(0.3, 0.7)]],
	[[Vector2(0.5, 0.15), Vector2(0.5, 0.85)], [Vector2(0.25, 0.4), Vector2(0.5, 0.15)], [Vector2(0.75, 0.4), Vector2(0.5, 0.15)]],
	[[Vector2(0.5, 0.15), Vector2(0.8, 0.5)], [Vector2(0.8, 0.5), Vector2(0.5, 0.85)], [Vector2(0.5, 0.85), Vector2(0.2, 0.5)], [Vector2(0.2, 0.5), Vector2(0.5, 0.15)]],
	[[Vector2(0.35, 0.15), Vector2(0.35, 0.85)], [Vector2(0.65, 0.15), Vector2(0.65, 0.85)], [Vector2(0.35, 0.5), Vector2(0.65, 0.5)]],
	# Rubble: not a rune, just cracks.
	[[Vector2(0.1, 0.3), Vector2(0.45, 0.5)], [Vector2(0.45, 0.5), Vector2(0.35, 0.9)], [Vector2(0.45, 0.5), Vector2(0.9, 0.4)]],
]

var rules: RunestackRules
## Set by the game screen while full rows are glowing before they go: 0 to 1.
var flash := 0.0
## True after the run ends: the stones dim.
var topped_out := false

var _cell := float(GameSettings.RUNESTACK_CELL)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if rules == null:
		return
	var hidden := GameSettings.RUNESTACK_HIDDEN_ROWS
	var well := Rect2(Vector2.ZERO, Vector2(rules.columns, rules.rows - hidden) * _cell)
	# A thick stone frame round a dark well with faint carved lines.
	draw_rect(well.grow(12), EDGE)
	draw_rect(well.grow(9), FRAME_LIGHT)
	draw_rect(Rect2(well.position - Vector2(6, 6), well.size + Vector2(9, 9)), FRAME)
	draw_rect(well.grow(2), EDGE)
	draw_rect(well, WELL)
	for x in range(1, rules.columns):
		draw_line(Vector2(x * _cell, 0), Vector2(x * _cell, well.size.y), WELL_LINE, 1.0)
	for y in range(1, rules.rows - hidden):
		draw_line(Vector2(0, y * _cell), Vector2(well.size.x, y * _cell), WELL_LINE, 1.0)

	# Settled stones.
	for y in range(hidden, rules.rows):
		for x in rules.columns:
			var k: int = rules.grid[y][x]
			if k >= 0:
				var colour: Color = COLOURS[k]
				if topped_out:
					colour = colour.darkened(0.45)
				draw_stone(self, _square(Vector2i(x, y)), k, colour)

	# Full rows glow, brightening, before they're cleared.
	if not rules.full_rows.is_empty():
		for y in rules.full_rows:
			if y >= hidden:
				var row := Rect2(Vector2(0, (y - hidden) * _cell), Vector2(well.size.x, _cell))
				draw_rect(row, Color(GLOW, 0.25 + 0.7 * flash))
		return

	if not rules.alive:
		return
	# The ghost: an outline where the stone would land.
	var ghost := rules.drop_position()
	if ghost != rules.position:
		for p in rules.piece_squares(ghost):
			if p.y >= hidden:
				var r := _square(p).grow(-3)
				draw_rect(r, Color(COLOURS[rules.kind], 0.18))
				draw_rect(r, Color(COLOURS[rules.kind], 0.7), false, 2.0)
	# The falling stone (squares still above the well aren't drawn).
	for p in rules.piece_squares():
		if p.y >= hidden:
			draw_stone(self, _square(p), rules.kind)


func _square(at: Vector2i) -> Rect2:
	return Rect2(Vector2(at.x, at.y - GameSettings.RUNESTACK_HIDDEN_ROWS) * _cell, Vector2(_cell, _cell))


## Draws one carved runestone square on `canvas`, filling `rect`: a bevelled
## block with a dark outline and the stone's rune cut into it.
static func draw_stone(canvas: CanvasItem, rect: Rect2, kind: int, colour := Color.TRANSPARENT) -> void:
	if colour == Color.TRANSPARENT:
		colour = COLOURS[kind]
	var s := rect.size.x
	var bevel := maxf(2.0, s * 0.12)
	canvas.draw_rect(rect, EDGE)
	var inner := rect.grow(-1.5)
	# Light top and left edges, dark bottom and right, flat face in the middle.
	canvas.draw_rect(inner, colour.darkened(0.35))
	canvas.draw_colored_polygon(PackedVector2Array([
		inner.position, inner.position + Vector2(inner.size.x, 0),
		inner.end - Vector2(bevel, inner.size.y - bevel), inner.position + Vector2(bevel, bevel),
		inner.position + Vector2(bevel, inner.size.y - bevel), inner.position + Vector2(0, inner.size.y),
	]), colour.lightened(0.35))
	var face := inner.grow(-bevel)
	canvas.draw_rect(face, colour)
	# The rune, cut in: a dark groove with a light lip below it.
	var width := maxf(1.5, s * 0.07)
	for stroke in RUNES[kind]:
		var a: Vector2 = face.position + stroke[0] * face.size
		var b: Vector2 = face.position + stroke[1] * face.size
		canvas.draw_line(a + Vector2(0, 1), b + Vector2(0, 1), colour.lightened(0.3), width)
		canvas.draw_line(a, b, colour.darkened(0.45), width)

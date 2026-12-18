extends Control
## Draws the Brick Smash play area: the walls, the bricks, the paddle, the
## ball and bricks shattering. It only draws; the rules live in BricksRules
## and the timing in bricks_game.gd.

const FLOOR := Color("1b1b33")
const FLOOR_LINE := Color("24244a")
const EDGE := Color("2b2340")
const WALL := Color("6b5a8e")
const WALL_LIGHT := Color("9483bd")
## One colour per row, top row first (it repeats for taller levels).
const ROW_COLOURS := [Color("e5534b"), Color("f08a3c"), Color("f2c94c"), Color("6fcf6a"), Color("4fb3e8"), Color("7b7ff0"), Color("c46fe0")]
const TOUGH_TRIM := Color("d8dbe8")
const PADDLE := Color("f2c94c")
const PADDLE_LIGHT := Color("fff1b0")
const BALL := Color("ffffff")
const HINT := Color(1, 1, 1, 0.85)
const SHATTER_TIME := 0.3 # seconds a broken brick takes to fade away
const FLASH_TIME := 0.6 # seconds the paddle flashes red after losing a ball
const POWER_COLOURS := {"wide": Color("6fcf6a"), "multi": Color("4fb3e8"), "slow": Color("a98bf0"), "catch": Color("f08a3c"), "life": Color("e5534b")}
const NOTE_TIME := 1.2 # seconds a power's name floats up after catching it

var rules: BricksRules
## Broken bricks fading out: {"rect", "colour", "time"}.
var _shattering: Array[Dictionary] = []
var _flash := 0.0
## Power names floating up from the paddle: {"text", "colour", "time"}.
var _notes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Called by the game after each step, so new broken bricks start fading.
func add_broken(bricks: Array[Dictionary]) -> void:
	for brick in bricks:
		_shattering.append({"rect": brick["rect"], "colour": brick_colour(brick), "time": SHATTER_TIME})


## Called by the game when the paddle catches capsules, to name the powers.
func add_caught(kinds: Array[String]) -> void:
	for kind in kinds:
		# Several at once stack upwards so they don't overlap.
		_notes.append({"text": GameSettings.BRICKS_POWERS[kind]["name"] + "!", "colour": POWER_COLOURS[kind], "time": NOTE_TIME, "x": rules.paddle_x, "row": _notes.size()})


func flash_paddle() -> void:
	_flash = FLASH_TIME


func clear_effects() -> void:
	_shattering.clear()
	_notes.clear()
	_flash = 0.0


func _process(delta: float) -> void:
	if _shattering.is_empty() and _notes.is_empty() and _flash <= 0.0:
		return
	_flash = maxf(0.0, _flash - delta)
	for piece in _shattering + _notes:
		piece["time"] -= delta
	_shattering = _shattering.filter(func(piece: Dictionary) -> bool: return piece["time"] > 0.0)
	_notes = _notes.filter(func(note: Dictionary) -> bool: return note["time"] > 0.0)
	queue_redraw()


static func brick_colour(brick: Dictionary) -> Color:
	return ROW_COLOURS[int(brick["row"]) % ROW_COLOURS.size()]


func _draw() -> void:
	if rules == null:
		return
	var area := Rect2(Vector2.ZERO, rules.field)
	# Walls on three sides; the bottom is open.
	draw_rect(Rect2(-16, -16, area.size.x + 32, area.size.y + 16), EDGE)
	draw_rect(Rect2(-12, -12, area.size.x + 24, area.size.y + 12), WALL)
	draw_rect(Rect2(-12, -12, area.size.x + 24, 4), WALL_LIGHT)
	draw_rect(area, FLOOR)
	for y in range(40, int(area.size.y), 40):
		draw_line(Vector2(0, y), Vector2(area.size.x, y), FLOOR_LINE, 1.0)

	for brick in rules.bricks:
		_draw_brick(brick)
	for piece in _shattering:
		_draw_shatter(piece)
	for drop in rules.drops:
		_draw_capsule(drop)
	_draw_paddle()
	_draw_balls()
	_draw_power_timers()
	for note in _notes:
		var rise: float = (1.0 - note["time"] / NOTE_TIME) * 50.0
		var colour: Color = note["colour"]
		colour.a = minf(1.0, note["time"] / NOTE_TIME * 2.0)
		_centred_text(note["text"], Vector2(note["x"] as float, GameSettings.BRICKS_PADDLE_Y - 30 - rise - note["row"] * 30.0), 24, colour)
	if rules.ball_on_paddle and not rules.over:
		var text := "Space, Up or click to launch  (A on a controller)"
		if rules.has_power("catch") and rules.paddle_hits > 0:
			text = "Caught! Launch it again"
		_centred_text(text, Vector2(area.size.x / 2.0, 470), 22, HINT)


func _centred_text(text: String, at: Vector2, font_size: int, colour: Color) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var outline := EDGE
	outline.a = colour.a
	draw_string_outline(font, at - Vector2(width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, outline)
	draw_string(font, at - Vector2(width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


## A falling capsule: a rounded pill in the power's colour with its letter.
func _draw_capsule(drop: Dictionary) -> void:
	var kind: String = drop["kind"]
	var rect := BricksRules.drop_rect(drop["pos"])
	var colour: Color = POWER_COLOURS[kind]
	_rounded(rect.grow(2.5), EDGE, 12)
	_rounded(rect, colour, 10)
	_rounded(Rect2(rect.position + Vector2(8, 3), Vector2(rect.size.x - 16, 4)), colour.lightened(0.45), 2)
	_centred_text(GameSettings.BRICKS_POWERS[kind]["letter"], rect.get_center() + Vector2(0, 7), 18, Color.WHITE)


## Timed powers that are on, with seconds left, in the top-left corner.
func _draw_power_timers() -> void:
	var x := 14.0
	var font := get_theme_default_font()
	for kind in rules.power_time:
		var text := "%s  %d" % [GameSettings.BRICKS_POWERS[kind]["name"], ceili(rules.power_time[kind])]
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 24
		var rect := Rect2(x, 12, width, 28)
		_rounded(rect, Color(POWER_COLOURS[kind], 0.25), 8)
		_rounded_outline(rect, POWER_COLOURS[kind], 8, 2.0)
		draw_string(font, rect.position + Vector2(12, 20), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		x += width + 10


func _draw_brick(brick: Dictionary) -> void:
	var rect: Rect2 = brick["rect"]
	var colour := brick_colour(brick)
	_rounded(rect.grow(2), EDGE, 5)
	_rounded(rect, colour, 4)
	# A light top edge and darker bottom give each brick a little depth.
	draw_rect(Rect2(rect.position + Vector2(4, 3), Vector2(rect.size.x - 8, 4)), colour.lightened(0.35))
	draw_rect(Rect2(rect.position + Vector2(4, rect.size.y - 6), Vector2(rect.size.x - 8, 3)), colour.darkened(0.25))
	if brick["tough"]:
		# Tough bricks have a steel rim and a rivet at each end.
		_rounded_outline(rect.grow(-1), TOUGH_TRIM, 4, 3.0)
		for x in [8.0, rect.size.x - 8.0]:
			draw_circle(rect.position + Vector2(x, rect.size.y / 2.0), 3.5, EDGE)
			draw_circle(rect.position + Vector2(x, rect.size.y / 2.0), 2.5, TOUGH_TRIM)
		if brick["hits"] < GameSettings.BRICKS_TOUGH_HITS:
			# A crack shows it has been hit once.
			var c := rect.get_center()
			var crack := PackedVector2Array([c + Vector2(-16, -9), c + Vector2(-5, -1), c + Vector2(-9, 5), c + Vector2(4, 1), c + Vector2(13, 9)])
			draw_polyline(crack, EDGE, 2.5)


func _draw_shatter(piece: Dictionary) -> void:
	var t: float = piece["time"] / SHATTER_TIME # 1 when it breaks, 0 when gone
	var rect: Rect2 = piece["rect"]
	var colour: Color = piece["colour"]
	colour.a = t
	var spread := (1.0 - t) * 18.0
	var half := rect.size / 2.0
	# Four quarters flying apart and shrinking.
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var piece_size := half * (0.5 + 0.5 * t)
		var centre: Vector2 = rect.get_center() + corner * (half / 2.0 + Vector2(spread, spread * 0.6))
		draw_rect(Rect2(centre - piece_size / 2.0, piece_size), colour)


func _draw_paddle() -> void:
	var rect := rules.paddle_rect()
	var colour := PADDLE.lerp(Color("e5534b"), _flash / FLASH_TIME) if _flash > 0.0 else PADDLE
	_rounded(rect.grow(3), EDGE, 11)
	_rounded(rect, colour, 9)
	if rules.has_power("catch"):
		# Orange sticky pads on top while Catch is on.
		draw_rect(Rect2(rect.position + Vector2(6, -2), Vector2(rect.size.x - 12, 4)), POWER_COLOURS["catch"])
	_rounded(Rect2(rect.position + Vector2(10, 3), Vector2(rect.size.x - 20, 4)), PADDLE_LIGHT if _flash <= 0.0 else colour.lightened(0.3), 2)


func _draw_balls() -> void:
	if rules.over or rules.bricks.is_empty():
		return
	var colour := Color("e2d6ff") if rules.has_power("slow") else BALL
	for b in rules.balls:
		var pos: Vector2 = b["pos"]
		draw_circle(pos, rules.radius + 2.5, EDGE)
		draw_circle(pos, rules.radius, colour)
		draw_circle(pos - Vector2(3, 3), rules.radius * 0.35, Color("dfe6ff"))


func _rounded(rect: Rect2, colour: Color, corner: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(corner)
	style.anti_aliasing = true
	draw_style_box(style, rect)


func _rounded_outline(rect: Rect2, colour: Color, corner: int, width: float) -> void:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = colour
	style.set_border_width_all(int(width))
	style.set_corner_radius_all(corner)
	style.anti_aliasing = true
	draw_style_box(style, rect)

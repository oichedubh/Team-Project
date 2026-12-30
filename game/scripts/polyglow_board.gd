extends Control
## Draws Polyglow's board in The Tower's neon style and animates it: pieces
## sliding and falling, bursts, beams, floating points, the cursor and the
## hint. Also turns mouse and touch presses into swaps. It never changes the
## rules; polyglow_game.gd does that and tells the board what happened.
##
## draw_piece() is also used for the little pictures in the goals and the
## menu (polyglow_icon.gd), so every shape looks the same everywhere.

## The player asked to swap these two neighbours.
signal swap_asked(a: Vector2i, b: Vector2i)
## A square was chosen for the booster in hand (while `aiming`).
signal square_chosen(square: Vector2i)
## The board was pressed at all (hides the hint).
signal touched

const FLOOR := TowerUI.NIGHT
const SQUARE := Color("15153a") # every other square is a little lighter
const SQUARE_LIGHT := Color("1b1b47")
const PIECE := 0.41 # of a square: how far a piece reaches from its middle
const PLAIN := Color("44464d") # the squares with the plain grey board on, and the lines round them
const PLAIN_LINE := Color("5c5e66")
const STEEL := Color("8b93a8")
## By how many layers are left, from one to five.
const BARRIER_COLOURS: Array[Color] = [Color("c9d4ff"), Color("ff5fb0"), Color("b06bff"), Color("ff8a4a"), Color("ff3a4c")]
const SPARK := Color.WHITE
## Red, orange, yellow, green, blue, indigo, violet, in the order of
## PolyglowRules.KINDS.
const COLOURS: Array[Color] = [
	Color("ff3a4c"), Color("ff9433"), Color("ffe53b"), Color("3dff74"),
	Color("35c3ff"), Color("5a62ff"), Color("e46bff"),
]
const BULB := Color("ffe9a8")
const CLAMP := Color("ffcf4a")
const COMET := Color("dff6ff")
const GLASS := Color("ffb648")
const GENERATOR := Color("4affd4")
const VORTEX := Color("9a8cff")
const LOCK := Color("ff4fd8")
const PORTALS: Array[Color] = [Color("35ffe0"), Color("ff7ad9"), Color("ffd65c")] # each pair of ends shares one
const BURST_TIME := 0.5
const FLOAT_TIME := 0.9
const BLAST_TIME := 0.45
const RING_TIME := 0.35
const LAND_TIME := 0.18 # a piece squashes when it lands
const DRAG_SHARE := 0.45 # of a square: how far a drag goes before it swaps
const PIECE_LIMIT := 260

var rules: PolyglowRules
var cell := float(GameSettings.POLYGLOW_CELL)
var cursor := Vector2i(3, 3)
var show_cursor := false # with keys or a controller
var picked := Vector2i(-1, -1) # the piece waiting for a partner
var hint: Array = [] # two squares to wiggle
var playing := false # presses do something
var aiming := false # the next piece pressed is what a booster goes on
var dimmed := false
var calm := false # softer blasts and no flicker
var plain := false # a grey board

var _slides := {} # Piece -> {path (in squares), age, time, falling, back}
var _dying: Array[Dictionary] = [] # pieces shrinking away: at, piece, age
var _born := {} # Piece -> age, for special pieces appearing
var _bits: Array[Dictionary] = []
var _floats: Array[Dictionary] = []
var _flying: Array[Dictionary] = [] # sparks leaving a generator
var _blasts: Array[Dictionary] = []
var _rings: Array[Dictionary] = [] # round pieces that burst: at, colour, age
var _landed := {} # Piece -> age, for ones that have just stopped falling
var _light := Control.new() # over the pieces, where light adds up
var _words := Control.new() # and over that, for the points

static var _glow: GradientTexture2D
var _time := 0.0
var _open_time := 0.0 # since the lockbox opened
var _press := Vector2i(-1, -1)
var _press_at := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.material = CanvasItemMaterial.new()
	_light.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.draw.connect(_draw_light)
	add_child(_light)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.draw.connect(_draw_words)
	add_child(_words)


# --- Mouse and touch ---
# Press a piece and drag it towards a neighbour, or press one and then the other.

func _gui_input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			touched.emit()
			show_cursor = false
			_press = _square_at(event.position)
			if aiming:
				if rules.inside(_press):
					square_chosen.emit(_press)
				_press = Vector2i(-1, -1)
				return
			_press_at = event.position
			if not rules.inside(_press):
				picked = Vector2i(-1, -1)
			elif _beside(picked, _press):
				_ask(picked, _press)
			else:
				picked = _press if _press != picked else Vector2i(-1, -1)
		else:
			_press = Vector2i(-1, -1)
	elif event is InputEventMouseMotion and rules.inside(_press):
		var pull: Vector2 = event.position - _press_at
		if pull.length() >= cell * DRAG_SHARE:
			var way := Vector2i(int(signf(pull.x)), 0) if absf(pull.x) > absf(pull.y) else Vector2i(0, int(signf(pull.y)))
			_ask(_press, _press + way)


func _ask(a: Vector2i, b: Vector2i) -> void:
	_press = Vector2i(-1, -1)
	picked = Vector2i(-1, -1)
	if rules.inside(b):
		swap_asked.emit(a, b)


func _square_at(at: Vector2) -> Vector2i:
	return Vector2i((at / cell).floor())


static func _beside(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


# --- What just happened ---

func reset() -> void:
	for list: Variant in [_slides, _dying, _born, _bits, _floats, _flying, _blasts, _rings, _landed, hint]:
		list.clear()
	picked = Vector2i(-1, -1)
	_press = Vector2i(-1, -1)
	aiming = false
	_open_time = 0.0
	cursor = Vector2i(rules.columns, rules.rows) / 2 - Vector2i.ONE
	dimmed = false
	queue_redraw()


## Two pieces that have just changed places slide across. With `refused`,
## they haven't changed places: they start to and slip back.
func slide_swap(a: Vector2i, b: Vector2i, refused: bool) -> void:
	for pair: Array in [[a, b], [b, a]]:
		var piece := rules.at(pair[0])
		if piece:
			_slides[piece] = {"path": [Vector2(pair[1]), Vector2(pair[0])], "age": 0.0, "time": GameSettings.POLYGLOW_SWAP_TIME, "falling": false, "back": refused}


## Pieces fall along the paths that PolyglowRules.drop() gave. Returns how
## long the longest takes.
func slide_falls(paths: Dictionary) -> float:
	var longest := 0.0
	for piece: PolyglowRules.Piece in paths:
		# Twice as long for four times as far, as falling things do.
		var time := GameSettings.POLYGLOW_FALL_TIME * sqrt(_length(paths[piece]))
		_slides[piece] = {"path": paths[piece], "age": 0.0, "time": time, "falling": true, "back": false}
		longest = maxf(longest, time)
	return longest


# Rows fallen along a path. The jump through a portal takes no time.
static func _length(path: Array) -> float:
	var length := 0.0
	for i in path.size() - 1:
		if path[i] != PolyglowRules.JUMP and path[i + 1] != PolyglowRules.JUMP:
			length += path[i + 1].y - path[i].y
	return length


# The place on a path after falling this many rows, and how solid the piece is
# there (z): it fades in at the top edge, and out and in again through a portal.
static func _along(path: Array, fallen: float) -> Vector3:
	for i in path.size() - 1:
		if path[i] == PolyglowRules.JUMP or path[i + 1] == PolyglowRules.JUMP:
			continue
		var step: float = path[i + 1].y - path[i].y
		if fallen <= step and step > 0.0:
			var at: Vector2 = path[i].lerp(path[i + 1], fallen / step)
			var solid := 1.0
			if i > 0 and path[i - 1] == PolyglowRules.JUMP:
				solid = clampf(1.0 + (at.y - path[i + 1].y) * 1.8, 0.0, 1.0)
			elif i + 2 < path.size() and path[i + 2] == PolyglowRules.JUMP:
				solid = clampf(1.0 - (at.y - path[i].y) * 1.8, 0.0, 1.0)
			return Vector3(at.x, at.y, solid)
		fallen -= step
	return Vector3(path[-1].x, path[-1].y, 1.0)


## Bursts, beams and points for a result from PolyglowRules.resolve_step().
func show_step(step: Dictionary) -> void:
	var middle := Vector2.ZERO
	for entry: Array in step["cleared"]:
		var piece: PolyglowRules.Piece = entry[1]
		var at := centre(entry[0])
		middle += at
		_dying.append({"at": at, "piece": piece, "age": 0.0})
		_spark(at, colour_of(piece))
		_rings.append({"at": at, "colour": colour_of(piece), "age": 0.0})
	for square: Vector2i in step["chipped"]:
		middle += centre(square)
		var bulb := rules.at(square).kind == PolyglowRules.BULB
		_spark(centre(square), BULB if bulb else BARRIER_COLOURS[mini(rules.at(square).layers, BARRIER_COLOURS.size() - 1)])
	for square: Vector2i in step["opened"]:
		middle += centre(square)
		_spark(centre(square), GLASS)
	for square: Vector2i in step["unlocked"]:
		middle += centre(square)
		_spark(centre(square), LOCK)
	for square: Vector2i in step["sparks"]:
		middle += centre(square)
		_spark(centre(square), GENERATOR)
		_flying.append({"at": centre(square), "age": 0.0})
	for entry: Array in step["made"]:
		_born[entry[1]] = 0.0
	for entry: Array in step["blasts"]:
		var to: Array[Vector2] = []
		if entry[1] == PolyglowRules.Special.PRISM:
			for gone: Array in step["cleared"]:
				to.append(centre(gone[0]))
		elif entry[1] == PolyglowRules.Special.DART:
			to.append(centre(entry[2]))
		_blasts.append({"at": centre(entry[0]), "kind": entry[1], "to": to, "age": 0.0})
	middle /= maxi(1, step["cleared"].size() + step["chipped"].size() + step["opened"].size() + step["unlocked"].size() + step["sparks"].size())
	add_float(middle, "+%d" % step["points"] + ("  ×%d" % rules.chain if rules.chain > 1 else ""), 22 + 4 * mini(rules.chain, 5))


func _spark(at: Vector2, colour: Color) -> void:
	for i in 8:
		if _bits.size() < PIECE_LIMIT:
			_bits.append({"pos": at, "velocity": Vector2.from_angle(TAU * i / 8 + randf()) * randf_range(70, 260), "colour": colour, "age": 0.0})


## The flash where the Zap booster hits.
func show_zap(square: Vector2i) -> void:
	_blasts.append({"at": centre(square), "kind": PolyglowRules.Special.NOVA, "to": [], "age": 0.0})


## A special piece that has just appeared here.
func show_new(square: Vector2i) -> void:
	if rules.at(square):
		_born[rules.at(square)] = 0.0
		_spark(centre(square), Color.WHITE)


func add_float(at: Vector2, text: String, font_size: int) -> void:
	_floats.append({"pos": at, "text": text, "size": font_size, "age": 0.0})


func centre(square: Vector2i) -> Vector2:
	return (Vector2(square) + Vector2(0.5, 0.5)) * cell


## Where the lockbox goes.
func box_rect() -> Rect2:
	return Rect2(rules.lockbox_at * cell, Vector2.ONE * 3.0 * cell)


## Moves everything on. The game calls this each frame.
func animate(delta: float) -> void:
	_time += delta
	if rules.lockbox and rules.won():
		_open_time += delta
	for piece: PolyglowRules.Piece in _slides.keys():
		_slides[piece]["age"] += delta
		if _slides[piece]["age"] >= _slides[piece]["time"] * (2.0 if _slides[piece]["back"] else 1.0):
			if _slides[piece]["falling"]:
				_landed[piece] = 0.0
			_slides.erase(piece)
	for piece: PolyglowRules.Piece in _landed.keys():
		_landed[piece] += delta
		if _landed[piece] > LAND_TIME:
			_landed.erase(piece)
	for piece: PolyglowRules.Piece in _born.keys():
		_born[piece] += delta
		if _born[piece] > 0.3:
			_born.erase(piece)
	for part: Array in [[_dying, GameSettings.POLYGLOW_CLEAR_TIME], [_bits, BURST_TIME], [_floats, FLOAT_TIME], [_flying, FLOAT_TIME], [_blasts, BLAST_TIME], [_rings, RING_TIME]]:
		for i in range(part[0].size() - 1, -1, -1):
			part[0][i]["age"] += delta
			if part[0][i]["age"] >= part[1]:
				part[0].remove_at(i)
	for bit in _bits:
		bit["pos"] += bit["velocity"] * delta
		bit["velocity"] *= 1.0 - 2.5 * delta
	queue_redraw()
	_light.queue_redraw()
	_words.queue_redraw()


# --- Drawing ---

func _draw() -> void:
	if rules == null or rules.grid.is_empty():
		return
	var squares: Array[Vector2i] = []
	for y in rules.rows:
		for x in rules.columns:
			if rules.inside(Vector2i(x, y)):
				squares.append(Vector2i(x, y))
	# The frame follows the board's shape: each layer is drawn for every
	# square, a little smaller than the one before.
	var glow := PLAIN if plain else TowerUI.GLOW
	for layer: Array in [[12.0, Color(FLOOR.lerp(glow, 0.3), 1.0)], [8.0, FLOOR.lerp(glow, 0.75)], [6.0, PLAIN_LINE if plain else TowerUI.EDGE], [4.0, FLOOR]]:
		for square in squares:
			draw_rect(_rect_of(square).grow(layer[0]), layer[1])
		if rules.lockbox:
			draw_rect(box_rect().grow(layer[0]), layer[1])
	for square in squares:
		_draw_square(square)
	for square in squares:
		if rules.is_exit(square):
			_draw_exit(self, Vector2(square.x + 0.5, square.y + 1) * cell, cell)

	# Nothing falling in shows above the board.
	for square in squares:
		if rules.at(square):
			_draw_placed(rules.at(square), square)
	for from: Vector2i in rules.portals:
		var tint := PORTALS[rules.portals.keys().find(from) % PORTALS.size()]
		_draw_portal(Vector2(from.x + 0.5, from.y + 1) * cell, tint)
		_draw_portal(Vector2(rules.portals[from].x + 0.5, rules.portals[from].y) * cell, tint)
	for key: Variant in rules.dispensers:
		_draw_dispenser(rules.under_dispenser(key), rules.dispensers[key][0])
	if rules.lockbox:
		draw_lockbox(self, box_rect(), rules.goals["barriers"] - rules.done["barriers"], _time, _open_time)
	for dying in _dying:
		var share: float = dying["age"] / GameSettings.POLYGLOW_CLEAR_TIME
		draw_piece(self, dying["at"], cell * PIECE * (1.0 + 0.3 * share), dying["piece"].kind, dying["piece"].special, _time, 1.0 - share)
	for spark in _flying:
		var share: float = spark["age"] / FLOAT_TIME
		draw_spark(self, spark["at"] - Vector2(0, cell * 1.1 * sqrt(share)), cell * 0.22, _time, minf(1.0, 2.0 - 2.0 * share))
	if playing:
		if rules.inside(picked):
			_draw_corners(picked, TowerUI.EDGE, 3.0 + 2.0 * sin(_time * 8.0))
		if show_cursor:
			_draw_corners(cursor, TowerUI.PINK if aiming else Color.WHITE, 2.0)
		if aiming: # a target on everything that can be hit
			for square in squares:
				if rules.at(square) and (rules.at(square).kind != PolyglowRules.COMET or rules.at(square).is_shut()):
					draw_rect(_rect_of(square).grow(-2.0), Color(TowerUI.PINK, 0.35 + 0.25 * sin(_time * 6.0)), false, 2.0)
	if dimmed:
		for square in squares:
			draw_rect(_rect_of(square), Color(FLOOR, 0.6))


# The points, over everything.
func _draw_words() -> void:
	var font := get_theme_default_font()
	for float_text in _floats:
		var share: float = float_text["age"] / FLOAT_TIME
		var width := font.get_string_size(float_text["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, float_text["size"]).x
		var at: Vector2 = float_text["pos"] + Vector2(-width / 2.0, -34.0 * share)
		at.x = clampf(at.x, 4.0, maxf(4.0, size.x - width - 4.0))
		var alpha := clampf(2.0 - 2.0 * share, 0.0, 1.0)
		_words.draw_string_outline(font, at, float_text["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, float_text["size"], 8, Color(FLOOR, alpha))
		_words.draw_string(font, at, float_text["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, float_text["size"], Color(1, 1, 1, alpha))


# Blasts, rings and sparks. Where they cross, they get brighter.
func _draw_light() -> void:
	var strength := 0.35 if calm else 1.0
	for ring in _rings:
		var share: float = ring["age"] / RING_TIME
		var left := (1.0 - share) * strength
		_glow_at(_light, ring["at"], cell * (0.7 + 0.5 * share), ring["colour"], 0.75 * left)
		_light.draw_arc(ring["at"], cell * (0.3 + 0.45 * share), 0, TAU, 28, Color(ring["colour"].lightened(0.3), left), 4.0 * left + 0.5, true)
	_draw_blasts()
	for bit in _bits:
		var left: float = 1.0 - bit["age"] / BURST_TIME
		_glow_at(_light, bit["pos"], 11.0 * left + 2.0, bit["colour"], left * strength)
		_light.draw_line(bit["pos"], bit["pos"] - bit["velocity"] * 0.045, Color(bit["colour"].lightened(0.35), left), 3.5 * left + 0.5, true)


## A soft round light that fades to nothing at its edge.
static func glow_texture() -> GradientTexture2D:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.gradient = Gradient.new()
		_glow.gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 1.0])
		_glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.17), Color(1, 1, 1, 0)])
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow


static func _glow_at(canvas: CanvasItem, at: Vector2, radius: float, colour: Color, alpha: float) -> void:
	canvas.draw_texture_rect(glow_texture(), Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(colour, alpha))


func _rect_of(square: Vector2i) -> Rect2:
	return Rect2(Vector2(square) * cell, Vector2.ONE * cell)


# One end of a portal: a glowing ring lying flat along the edge of a square.
func _draw_portal(middle: Vector2, tint: Color) -> void:
	var ring := PackedVector2Array()
	for i in 25:
		ring.append(middle + Vector2.from_angle(TAU * i / 24) * Vector2(0.45, 0.1) * cell)
	draw_colored_polygon(ring.slice(0, 24), Color(FLOOR, 0.85))
	var pulse := 0.75 + 0.25 * sin(_time * 4.0)
	draw_polyline(ring, Color(tint, 0.35 * pulse), cell * 0.12, true)
	draw_polyline(ring, tint, maxf(2.0, cell * 0.04), true)


# A little hatch over a square's top edge, showing what it drops. One that
# drops a mix shows them side by side.
func _draw_dispenser(square: Vector2i, drops: Variant) -> void:
	var middle := Vector2((square.x + 0.5) * cell, square.y * cell - cell * 0.2)
	var wide := Vector2(0.86, 0.52) * cell
	draw_style_box(TowerUI.box(Color("1c1a4a"), TowerUI.LILAC, 0, Color(TowerUI.PURPLE, 0.4)), Rect2(middle - wide / 2.0, wide))
	if drops is Array:
		for i in drops.size():
			_draw_drop(middle + Vector2((i - (drops.size() - 1) / 2.0) * cell * 0.4, 0), drops[i], 0.55)
	else:
		_draw_drop(middle, drops, 1.0)


# What a dispenser drops, inside its hatch.
func _draw_drop(middle: Vector2, drops: String, share: float) -> void:
	if drops == "dart":
		_draw_dart(self, middle, cell * 0.2 * lerpf(share, 1.0, 0.4), -PI / 4, 1.0)
	elif drops == "vortex":
		draw_vortex(self, middle, cell * 0.17, _time)
	elif drops == "comet":
		draw_comet(self, middle, cell * 0.14, _time)
	elif drops == "prism":
		draw_piece(self, middle, cell * 0.17, PolyglowRules.NO_KIND, PolyglowRules.Special.PRISM, _time)
	elif drops == "nova":
		draw_circle(middle, cell * 0.08, SPARK)
		for i in 4:
			var start := _time * 2.0 + TAU * i / 4
			draw_arc(middle, cell * 0.17, start, start + 1.0, 8, SPARK, 2.5, true)
	else: # arrows the way its Beams point
		for way: Vector2 in {"row": [Vector2.LEFT, Vector2.RIGHT], "column": [Vector2.UP, Vector2.DOWN]}.get(drops, [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]):
			var reach := cell * (0.3 * share if way.y == 0 else 0.17)
			var tip := middle + way * reach
			var arm := cell * 0.07
			draw_line(middle, tip, SPARK, 2.5, true)
			draw_polyline(PackedVector2Array([tip - (way + way.orthogonal()) * arm, tip, tip - (way - way.orthogonal()) * arm]), SPARK, 2.5, true)


func _draw_square(square: Vector2i) -> void:
	var rect := _rect_of(square)
	draw_rect(rect, PLAIN if plain else SQUARE if (square.x + square.y) % 2 else SQUARE_LIGHT)
	if plain:
		draw_rect(rect.grow(-1.0), PLAIN_LINE, false, 1.0)
	draw_static(self, rect, rules.static_layers[square.y][square.x], 0.0 if calm else _time + square.x * 0.7 + square.y * 1.3)


func _draw_placed(piece: PolyglowRules.Piece, square: Vector2i) -> void:
	var at := Vector2(square)
	var alpha := 1.0
	if _slides.has(piece):
		var slide: Dictionary = _slides[piece]
		var share: float = slide["age"] / slide["time"]
		if slide["back"]: # out halfway and back
			at = at.lerp(slide["path"][0], 0.4 * sin(PI * clampf(share / 2.0, 0.0, 1.0)))
		else:
			share = clampf(share, 0.0, 1.0)
			if slide["falling"]:
				var place := _along(slide["path"], share * share * _length(slide["path"]))
				at = Vector2(place.x, place.y)
				alpha = place.z
			else:
				at = slide["path"][0].lerp(at, smoothstep(0.0, 1.0, share))
	if alpha <= 0.0:
		return
	var radius := cell * PIECE
	if _born.has(piece):
		radius *= 1.0 + 0.5 * sin(PI * clampf(_born[piece] / 0.3, 0.0, 1.0))
	if piece.primed: # about to go off again
		radius *= 1.12 + (0.0 if calm else 0.14) * sin(_time * 30.0)
	if square == picked and playing:
		radius *= 1.08
	if hint.has(square):
		var other: Vector2i = hint[1] if hint[0] == square else hint[0]
		at += Vector2(other - square) * 0.1 * maxf(0.0, sin(_time * 7.0))
	if piece.stays_put():
		var hides: bool = rules.static_layers[square.y][square.x] > 0
		if hides: # static underneath glows round the edge
			draw_rect(_rect_of(square).grow(-1.5), Color(TowerUI.TEAL, 0.6), false, 3.0)
		var rect := _rect_of(square).grow(-3.0 if hides else 0.0)
		if piece.is_shut():
			rect = rect.grow(-cell * 0.07)
		if piece.kind < PolyglowRules.BLOCK or piece.kind == PolyglowRules.VORTEX:
			draw_piece(self, rect.get_center(), radius * 0.92, piece.kind, piece.special, _time)
		elif piece.kind == PolyglowRules.GENERATOR:
			draw_generator(self, rect, _time + square.x * 0.9 + square.y * 1.7)
		elif piece.kind == PolyglowRules.BULB:
			draw_bulb(self, rect, piece.layers, _time)
		else:
			draw_barrier(self, rect, piece.layers)
			if piece.clamped:
				draw_clamp(self, rect)
		if piece.covered:
			draw_glass(self, _rect_of(square).grow(-3.0 if hides else 0.0))
		if piece.locked:
			draw_lock(self, _rect_of(square).grow(-3.0 if hides else 0.0), _time + square.x * 0.6 + square.y * 0.8)
	else:
		var middle := (at + Vector2(0.5, 0.5)) * cell
		if _landed.has(piece): # flatter and wider for a moment, with its foot staying put
			var flat := 0.13 * sin(PI * _landed[piece] / LAND_TIME)
			var foot := middle + Vector2(0, radius)
			draw_set_transform(foot * Vector2(-flat, flat), 0.0, Vector2(1.0 + flat, 1.0 - flat))
		draw_piece(self, middle, radius, piece.kind, piece.special, _time, alpha)
		if _landed.has(piece):
			draw_set_transform(Vector2.ZERO)


func _draw_blasts() -> void:
	# Many at once are each dimmer, so the board never goes white.
	var strength := (0.3 if calm else 1.0) / sqrt(maxf(1.0, _blasts.size() * 0.6))
	for blast in _blasts:
		var left: float = (1.0 - blast["age"] / BLAST_TIME) * strength
		var at: Vector2 = blast["at"]
		match blast["kind"]:
			PolyglowRules.Special.ROW:
				_draw_beam(Vector2(0, at.y), Vector2(size.x, at.y), left, SPARK)
			PolyglowRules.Special.COLUMN:
				_draw_beam(Vector2(at.x, 0), Vector2(at.x, size.y), left, SPARK)
			PolyglowRules.Special.NOVA:
				var share: float = blast["age"] / BLAST_TIME
				var reach: float = cell * lerpf(0.5, 1.75, sqrt(share))
				_glow_at(_light, at, reach * 1.35, Color("ff9a4a"), 0.9 * left)
				_glow_at(_light, at, reach * 0.7, SPARK, left)
				_light.draw_arc(at, reach, 0, TAU, 48, Color(TowerUI.PINK, 0.6 * left), 16.0 * left + 1.0, true)
				_light.draw_arc(at, reach, 0, TAU, 48, Color(SPARK, left), 5.0 * left + 1.0, true)
			PolyglowRules.Special.DART:
				var way: Vector2 = blast["to"][0] - at
				var along: float = minf(1.0, blast["age"] / BLAST_TIME * 1.5)
				var tip := at + way * along
				_light.draw_line(at + way * maxf(0.0, along - 0.5), tip, Color(TowerUI.GLOW, 0.5 * left), 14.0, true)
				_light.draw_line(at + way * maxf(0.0, along - 0.35), tip, Color(SPARK, left), 4.0, true)
				_draw_dart(_light, tip, cell * 0.3, way.angle(), left)
			PolyglowRules.Special.PRISM:
				for i in blast["to"].size():
					_draw_beam(at, blast["to"][i], left * 0.6 / sqrt(maxf(1.0, blast["to"].size() / 4.0)), COLOURS[i % COLOURS.size()])


func _draw_beam(from: Vector2, to: Vector2, left: float, colour: Color) -> void:
	for layer: Array in [[0.62, 0.16, TowerUI.BLUE], [0.36, 0.3, TowerUI.GLOW], [0.13, 1.0, colour]]: # how wide, how strong, colour
		_light.draw_line(from, to, Color(layer[2], layer[1] * left), cell * layer[0] * (0.35 + 0.65 * left), true)
	_glow_at(_light, from, cell * 0.5 * left, colour, left)
	_glow_at(_light, to, cell * 0.5 * left, colour, left)


# Bright corners round a square.
func _draw_corners(square: Vector2i, colour: Color, out: float) -> void:
	var rect := Rect2(Vector2(square) * cell, Vector2.ONE * cell).grow(out - 3.0)
	var arm := cell * 0.24
	for corner: Array in [[rect.position, 1, 1], [Vector2(rect.end.x, rect.position.y), -1, 1], [rect.end, -1, -1], [Vector2(rect.position.x, rect.end.y), 1, -1]]:
		var points := PackedVector2Array([corner[0] + Vector2(0, arm * corner[2]), corner[0], corner[0] + Vector2(arm * corner[1], 0)])
		draw_polyline(points, Color(TowerUI.GLOW, 0.5), 9.0, true)
		draw_polyline(points, colour, 4.0, true)


static func colour_of(piece: PolyglowRules.Piece) -> Color:
	match piece.kind:
		PolyglowRules.BULB:
			return BULB
		PolyglowRules.BARRIER:
			return BARRIER_COLOURS[0]
		PolyglowRules.GENERATOR:
			return GENERATOR
		PolyglowRules.VORTEX:
			return VORTEX
		PolyglowRules.BLOCK:
			return STEEL
		PolyglowRules.COMET:
			return COMET
		PolyglowRules.NO_KIND:
			return Color.WHITE
	return COLOURS[piece.kind]


## Static behind a piece: a teal haze with flickering scan lines, brighter and
## with a frame when there are two layers.
static func draw_static(canvas: CanvasItem, rect: Rect2, layers: int, time: float) -> void:
	if layers <= 0:
		return
	var inside := rect.grow(-1.5)
	canvas.draw_rect(inside, Color(TowerUI.TEAL.darkened(0.25), 0.2 + 0.2 * layers))
	var lines := 6
	for i in lines:
		var y := inside.position.y + inside.size.y * (i + 0.5) / lines
		var flicker := 0.13 + 0.09 * sin(time * 5.0 + i * 2.4)
		canvas.draw_line(Vector2(inside.position.x, y), Vector2(inside.end.x, y), Color(TowerUI.TEAL, flicker * layers), 2.0)
	if layers > 1:
		canvas.draw_rect(inside.grow(-1.5), Color(TowerUI.TEAL.lightened(0.45), 0.85), false, 2.0)


## A barrier fills its square: a dark panel with slanting bars, dimmer than
## the pieces so that they stand out. Each number
## of layers has its own colour. Thick ones have a second frame inside, with a
## dot for each layer when there are more than two.
static func draw_barrier(canvas: CanvasItem, rect: Rect2, layers: int, alpha := 1.0) -> void:
	var colour := BARRIER_COLOURS[clampi(layers, 1, BARRIER_COLOURS.size()) - 1]
	var panel := rect.grow(-rect.size.x * 0.035)
	var wide := panel.size.x
	var dark := Color("11112b").lerp(colour, 0.2)
	canvas.draw_polygon(PackedVector2Array([panel.position, Vector2(panel.end.x, panel.position.y), panel.end, Vector2(panel.position.x, panel.end.y)]),
		PackedColorArray([Color(dark.lightened(0.07), alpha), Color(dark.lightened(0.07), alpha), Color(dark.darkened(0.25), alpha), Color(dark.darkened(0.25), alpha)]))
	for i in 3:
		var along := wide * (0.25 + 0.25 * i)
		canvas.draw_line(panel.position + Vector2(maxf(0.0, along * 2.0 - wide), minf(wide, along * 2.0)), panel.position + Vector2(minf(wide, along * 2.0), maxf(0.0, along * 2.0 - wide)), Color(colour, 0.1 * alpha), wide * 0.09, true)
	canvas.draw_rect(panel.grow(-wide * 0.02), Color(colour, 0.42 * alpha), false, maxf(1.5, wide * 0.035))
	if layers > 1:
		canvas.draw_rect(panel.grow(-wide * 0.22), Color(colour, 0.14 * alpha))
		canvas.draw_rect(panel.grow(-wide * 0.22), Color(colour, 0.75 * alpha), false, maxf(1.5, wide * 0.035))
	if layers > 2:
		for i in layers:
			var out := 0.0 if layers == 5 and i == 4 else wide * 0.14
			var turn := TAU * i / mini(layers, 4) + (PI / 4 if layers > 3 else -PI / 2)
			canvas.draw_circle(panel.get_center() + Vector2.from_angle(turn) * out, wide * 0.05, Color(colour.lightened(0.5), alpha))


## Amber glass over a whole square: you can see what's shut inside.
static func draw_glass(canvas: CanvasItem, rect: Rect2, alpha := 1.0) -> void:
	var panel := rect.grow(-rect.size.x * 0.04)
	var wide := panel.size.x
	canvas.draw_rect(panel, Color(GLASS, 0.15 * alpha))
	for shine: Array in [[0.18, 0.12], [0.4, 0.05]]: # light catching it
		canvas.draw_line(panel.position + Vector2(shine[0] * 2.0, 0.06) * wide, panel.position + Vector2(0.06, shine[0] * 2.0) * wide, Color(1, 1, 1, 0.22 * alpha), wide * shine[1], true)
	canvas.draw_rect(panel, Color(GLASS, 0.22 * alpha), false, wide * 0.12)
	canvas.draw_rect(panel, Color(GLASS, 0.7 * alpha), false, maxf(1.5, wide * 0.04))
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]: # a rivet in each corner
			canvas.draw_circle(panel.position + Vector2(lerpf(0.09, 0.91, x), lerpf(0.09, 0.91, y)) * wide, wide * 0.045, Color(GLASS.lightened(0.4), 0.8 * alpha))


## A lock: two laser bars crossed over a square, from a lamp in each corner,
## with a padlock where they meet.
static func draw_lock(canvas: CanvasItem, rect: Rect2, time := 0.0, alpha := 1.0) -> void:
	var panel := rect.grow(-rect.size.x * 0.1)
	var wide := rect.size.x
	var glow := 0.28 + 0.08 * sin(time * 5.0)
	for pair: Array in [[panel.position, panel.end], [Vector2(panel.end.x, panel.position.y), Vector2(panel.position.x, panel.end.y)]]:
		canvas.draw_line(pair[0], pair[1], Color(FLOOR, 0.55 * alpha), wide * 0.12, true)
		canvas.draw_line(pair[0], pair[1], Color(LOCK, glow * alpha), wide * 0.11, true)
		canvas.draw_line(pair[0], pair[1], Color(LOCK.lightened(0.15), 0.85 * alpha), wide * 0.03, true)
		for corner: Vector2 in pair:
			canvas.draw_circle(corner, wide * 0.055, Color(FLOOR.lerp(LOCK, 0.4), alpha))
			canvas.draw_arc(corner, wide * 0.055, 0, TAU, 16, Color(LOCK, alpha), maxf(1.5, wide * 0.03), true)
	var big := wide * 0.8 # of the padlock
	var body := Rect2(panel.get_center() - Vector2(0.14, 0.05) * big, Vector2(0.28, 0.21) * big)
	var hoop := body.position + Vector2(0.14, 0.0) * big
	canvas.draw_arc(hoop, big * 0.09, PI, TAU, 12, Color(FLOOR, alpha), big * 0.09, true)
	canvas.draw_rect(body.grow(big * 0.025), Color(FLOOR, alpha))
	canvas.draw_arc(hoop, big * 0.09, PI, TAU, 12, Color(1, 1, 1, alpha), big * 0.04, true)
	canvas.draw_rect(body, Color(LOCK, alpha))
	canvas.draw_circle(body.get_center(), big * 0.035, Color(FLOOR, alpha))


## A vortex: a dark hole with light spiralling into it.
static func draw_vortex(canvas: CanvasItem, at: Vector2, radius: float, time := 0.0, alpha := 1.0) -> void:
	canvas.draw_circle(at, radius * 1.28, Color(VORTEX, 0.1 * alpha))
	canvas.draw_circle(at, radius * 1.15, Color(FLOOR.darkened(0.6), alpha))
	canvas.draw_arc(at, radius * 1.15, 0, TAU, 32, Color(VORTEX, 0.55 * alpha), maxf(1.5, radius * 0.07), true)
	for arm in 3:
		var curl := PackedVector2Array()
		for i in 13:
			curl.append(at + Vector2.from_angle(TAU * arm / 3 - time * 1.6 + i * 0.27) * radius * lerpf(1.02, 0.3, i / 12.0))
		canvas.draw_polyline(curl, Color(VORTEX, 0.2 * alpha), radius * 0.26, true)
		canvas.draw_polyline(curl, Color(VORTEX.lightened(0.3), 0.85 * alpha), radius * 0.09, true)
	canvas.draw_circle(at, radius * 0.24, Color(0, 0, 0, alpha))
	canvas.draw_arc(at, radius * 0.24, 0, TAU, 16, Color(VORTEX.lightened(0.4), 0.7 * alpha), maxf(1.0, radius * 0.06), true)


## A generator: a coil in a glowing case, with a spark jumping between its two ends.
static func draw_generator(canvas: CanvasItem, rect: Rect2, time := 0.0, alpha := 1.0) -> void:
	var panel := rect.grow(-rect.size.x * 0.05)
	var wide := panel.size.x
	var dark := FLOOR.lerp(GENERATOR, 0.12)
	canvas.draw_rect(panel, Color(dark, alpha))
	canvas.draw_rect(panel, Color(GENERATOR, 0.12 * alpha), false, wide * 0.1)
	canvas.draw_rect(panel, Color(GENERATOR, 0.45 * alpha), false, maxf(1.5, wide * 0.03))
	for side: float in [-1.0, 1.0]: # two posts with a ball on each
		var post := panel.position + Vector2(0.5 + side * 0.27, 0.0) * wide
		canvas.draw_line(post + Vector2(0, 0.7) * wide, post + Vector2(0, 0.32) * wide, Color(STEEL, alpha), wide * 0.07, true)
		canvas.draw_circle(post + Vector2(0, 0.3) * wide, wide * 0.09, Color(GENERATOR.lightened(0.2), alpha))
	var arc := PackedVector2Array()
	for i in 6:
		var jump := sin(time * 17.0 + i * 2.3) * 0.075 if i > 0 and i < 5 else 0.0
		arc.append(panel.position + Vector2(lerpf(0.3, 0.7, i / 5.0), 0.3 + jump) * wide)
	canvas.draw_polyline(arc, Color(GENERATOR, 0.45 * alpha), wide * 0.1, true)
	canvas.draw_polyline(arc, Color(1, 1, 1, alpha), wide * 0.035, true)
	for i in 3: # the coil
		var y := 0.62 + 0.11 * i
		canvas.draw_line(panel.position + Vector2(0.16, y + 0.03) * wide, panel.position + Vector2(0.84, y - 0.03) * wide, Color(CLAMP.darkened(0.35), alpha), wide * 0.055, true)


## A spark from a generator: a small ball of light with rays.
static func draw_spark(canvas: CanvasItem, at: Vector2, radius: float, time := 0.0, alpha := 1.0) -> void:
	canvas.draw_circle(at, radius * 1.1, Color(GENERATOR, 0.2 * alpha))
	var rays := PackedVector2Array()
	for i in 16:
		rays.append(at + Vector2.from_angle(TAU * i / 16 + time * 0.8) * radius * ([1.1, 0.5, 0.8, 0.5][i % 4]))
	canvas.draw_colored_polygon(rays, Color(GENERATOR, alpha))
	canvas.draw_circle(at, radius * 0.42, Color(1, 1, 1, alpha))


## A gold band bolted across a barrier.
static func draw_clamp(canvas: CanvasItem, rect: Rect2, alpha := 1.0) -> void:
	var wide := rect.size.x
	var middle := rect.get_center()
	var band := Rect2(rect.position + Vector2(-wide * 0.01, wide * 0.36), Vector2(wide * 1.02, wide * 0.28))
	canvas.draw_rect(band.grow(wide * 0.04), Color(FLOOR, 0.75 * alpha))
	canvas.draw_rect(band, Color(FLOOR.lerp(CLAMP, 0.32), alpha))
	canvas.draw_rect(band, Color(CLAMP, 0.65 * alpha), false, maxf(1.5, wide * 0.035))
	for side: float in [-1.0, 1.0]:
		canvas.draw_circle(middle + Vector2(side * wide * 0.37, 0), wide * 0.05, Color(CLAMP.lightened(0.5), alpha))
	var bolt := _polygon(middle, wide * 0.2, 6, 0.0)
	canvas.draw_colored_polygon(bolt, Color(FLOOR.lerp(CLAMP, 0.55), alpha))
	_draw_loop(canvas, bolt, Color(CLAMP.lightened(0.5), alpha), maxf(1.5, wide * 0.04))
	canvas.draw_line(middle - Vector2(wide * 0.09, 0), middle + Vector2(wide * 0.09, 0), Color(FLOOR, alpha), maxf(1.5, wide * 0.05))


## The box under the board: a star behind bars, and how many layers of barrier
## are left. When there are none the bars go and the star rises out.
static func draw_lockbox(canvas: CanvasItem, rect: Rect2, left: int, time: float, open_time := 0.0) -> void:
	var wide := rect.size.x
	var panel := rect.grow(-wide * 0.03)
	canvas.draw_rect(panel, FLOOR.lerp(TowerUI.PURPLE, 0.28))
	canvas.draw_rect(panel, Color(CLAMP, 0.25), false, wide * 0.07)
	canvas.draw_rect(panel, CLAMP, false, maxf(2.0, wide * 0.018))
	var middle := rect.position + Vector2(0.5, 0.42) * wide
	var hole := wide * 0.29
	canvas.draw_circle(middle, hole, FLOOR.darkened(0.3))
	var open := left <= 0
	var rise := smoothstep(0.0, 1.0, clampf(open_time / 0.7, 0.0, 1.0))
	var at := middle + Vector2(sin(time * 2.2) * wide * 0.02 * (1.0 - rise), -rise * wide * 0.5)
	var reach := wide * (0.17 + 0.1 * rise)
	canvas.draw_arc(middle, hole, 0, TAU, 40, CLAMP, maxf(2.0, wide * 0.025), true)
	if not open:
		_draw_star(canvas, at, reach, time)
		for i in 3:
			var x := middle.x + (i - 1) * hole * 0.6
			var tall := sqrt(hole * hole - pow(x - middle.x, 2))
			canvas.draw_line(Vector2(x, middle.y - tall), Vector2(x, middle.y + tall), FLOOR, wide * 0.045)
			canvas.draw_line(Vector2(x, middle.y - tall), Vector2(x, middle.y + tall), STEEL.lightened(0.3), wide * 0.022)
	else:
		_draw_star(canvas, at, reach, time)
	for x: float in [0.09, 0.91]:
		for y: float in [0.09, 0.91]:
			canvas.draw_circle(rect.position + Vector2(x, y) * wide, wide * 0.02, CLAMP.lightened(0.5))
	var plate := Rect2(rect.position + Vector2(0.3, 0.76) * wide, Vector2(0.4, 0.17) * wide)
	canvas.draw_rect(plate, FLOOR)
	canvas.draw_rect(plate, TowerUI.TEAL if open else CLAMP, false, maxf(1.5, wide * 0.014))
	var font := (canvas as Control).get_theme_default_font()
	var words := "OPEN" if open else str(left)
	var font_size := maxi(8, int(wide * 0.13))
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	canvas.draw_string(font, Vector2(plate.get_center().x - width / 2.0, plate.get_center().y + font_size * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


static func _draw_star(canvas: CanvasItem, at: Vector2, reach: float, time: float) -> void:
	canvas.draw_circle(at, reach * 1.25, Color(CLAMP, 0.14 + 0.05 * sin(time * 4.0)))
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(-PI / 2 + TAU * i / 10) * reach * (1.0 if i % 2 == 0 else 0.48))
	canvas.draw_colored_polygon(points, FLOOR.lerp(CLAMP, 0.7))
	_draw_loop(canvas, points, CLAMP.lightened(0.6), maxf(1.5, reach * 0.1))


## A comet: a white-hot head with its tail streaming up behind it.
static func draw_comet(canvas: CanvasItem, at: Vector2, radius: float, time := 0.0, alpha := 1.0) -> void:
	var head := at + Vector2(0, radius * 0.42)
	for part: Array in [[0.78, 1.65, Color("ff5fb0")], [0.56, 1.4, Color("ffb03b")], [0.34, 1.05, Color.WHITE]]:
		var half: float = radius * part[0]
		var flicker := 1.0 + 0.07 * sin(time * 9.0 + half)
		var tail := PackedVector2Array([head + Vector2(half, 0)])
		for i in range(1, 8): # round the bottom
			tail.append(head + Vector2.from_angle(PI * i / 8.0) * half)
		tail.append(head + Vector2(-half, 0))
		tail.append(head + Vector2(-half * 0.55, -radius * part[1] * 0.55 * flicker))
		tail.append(head + Vector2(0, -radius * part[1] * flicker))
		tail.append(head + Vector2(half * 0.55, -radius * part[1] * 0.55 * flicker))
		canvas.draw_colored_polygon(tail, Color(FLOOR.lerp(part[2], 0.55), alpha))
		_draw_loop(canvas, tail, Color(part[2], alpha), maxf(1.5, radius * 0.08))
	canvas.draw_circle(head, radius * 0.42, Color(COMET, alpha))


## The way out for comets, under the foot of a column.
static func _draw_exit(canvas: CanvasItem, foot: Vector2, cell: float) -> void:
	for i in 2:
		var tip := foot + Vector2(0, cell * (0.2 + 0.14 * i))
		var arm := Vector2(cell * 0.2, -cell * 0.13)
		var arrow := PackedVector2Array([tip + arm, tip, tip + Vector2(-arm.x, arm.y)])
		canvas.draw_polyline(arrow, FLOOR, cell * 0.14, true)
		canvas.draw_polyline(arrow, Color("ff5fb0") if i == 0 else Color("ffb03b"), cell * 0.06, true)


## A bulb held in a square mount by one plate at a corner for each layer, and
## a cap over the bulb for a fifth. The
## fewer plates are left, the bigger and brighter it glows.
static func draw_bulb(canvas: CanvasItem, rect: Rect2, layers: int, time := 0.0, alpha := 1.0) -> void:
	var panel := rect.grow(-rect.size.x * 0.05)
	var wide := panel.size.x
	var middle := panel.get_center()
	var bright := 1.0 - (clampi(layers, 1, 4) - 1) / 4.0
	canvas.draw_rect(panel, Color(FLOOR.lerp(BULB, 0.06 + 0.1 * bright), alpha))
	canvas.draw_rect(panel, Color(BULB, 0.35 * alpha), false, maxf(1.5, wide * 0.03))
	var radius := wide * (0.16 + 0.14 * bright)
	var pulse := 1.0 + 0.08 * sin(time * 5.0) * (1.0 if layers <= 1 else 0.0)
	_glow_at(canvas, middle, wide * 0.5 * pulse, Color("ffb84d"), 0.75 * bright * alpha)
	canvas.draw_circle(middle, radius, Color(FLOOR.lerp(BULB, 0.2 + 0.75 * bright * bright), alpha))
	canvas.draw_arc(middle, radius, 0, TAU, 24, Color(BULB, (0.45 + 0.55 * bright) * alpha), maxf(1.5, wide * 0.035), true)
	var arm := wide * 0.36
	for i in mini(layers, 4):
		var side: Vector2 = [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)][i]
		var corner := middle + side * wide / 2.0
		var plate := PackedVector2Array([corner, corner - Vector2(side.x * arm, 0), corner - side * arm * 0.62, corner - Vector2(0, side.y * arm)])
		canvas.draw_colored_polygon(plate, Color(STEEL.darkened(0.5), alpha))
		plate.append(corner)
		canvas.draw_polyline(plate, Color(STEEL.lightened(0.2), 0.75 * alpha), 1.5, true)
	if layers > 4:
		var cap := _polygon(middle, wide * 0.22, 6, 0.0)
		canvas.draw_colored_polygon(cap, Color(STEEL.darkened(0.45), alpha))
		_draw_loop(canvas, cap, Color(STEEL.lightened(0.2), 0.75 * alpha), 1.5)


## Draws one piece round `at`. `kind` is a shape's number, BLOCK, or NO_KIND
## for a Prism.
static func draw_piece(canvas: CanvasItem, at: Vector2, radius: float, kind: int, special: int, time := 0.0, alpha := 1.0) -> void:
	if kind == PolyglowRules.BULB: # bursting, with its last plate gone
		draw_bulb(canvas, Rect2(at - Vector2.ONE * radius * 1.4, Vector2.ONE * radius * 2.8), 0, time, alpha)
		return
	if kind == PolyglowRules.BARRIER:
		draw_barrier(canvas, Rect2(at - Vector2.ONE * radius * 1.4, Vector2.ONE * radius * 2.8), 1, alpha)
		return
	if kind == PolyglowRules.GENERATOR:
		draw_generator(canvas, Rect2(at - Vector2.ONE * radius * 1.4, Vector2.ONE * radius * 2.8), time, alpha)
		return
	if kind == PolyglowRules.VORTEX:
		draw_vortex(canvas, at, radius, time, alpha)
		return
	if kind == PolyglowRules.COMET:
		draw_comet(canvas, at, radius, time, alpha)
		return
	if kind == PolyglowRules.BLOCK:
		_draw_block(canvas, at, radius, alpha)
		return
	if special == PolyglowRules.Special.PRISM:
		_draw_prism(canvas, at, radius, time, alpha)
		return
	var colour: Color = COLOURS[kind]
	var points := outline(kind, at, radius)
	_draw_shape(canvas, points, colour, radius, alpha)
	var glint := Color(1, 1, 1, alpha)
	match special:
		PolyglowRules.Special.ROW, PolyglowRules.Special.COLUMN:
			# A bright bar with arrowheads, the way it will fire.
			var way := Vector2.RIGHT if special == PolyglowRules.Special.ROW else Vector2.DOWN
			var across := way.orthogonal()
			var reach := radius * (1.18 + 0.08 * sin(time * 6.0))
			canvas.draw_line(at - way * reach, at + way * reach, Color(colour, 0.6 * alpha), radius * 0.42, true)
			canvas.draw_line(at - way * reach, at + way * reach, glint, radius * 0.16, true)
			for side: float in [-1.0, 1.0]:
				var tip := at + way * side * reach
				canvas.draw_polyline(PackedVector2Array([tip - way * side * radius * 0.32 + across * radius * 0.32, tip, tip - way * side * radius * 0.32 - across * radius * 0.32]), glint, radius * 0.14, true)
		PolyglowRules.Special.NOVA:
			# A turning broken ring round a white-hot middle.
			canvas.draw_circle(at, radius * 0.36, Color(1, 1, 1, 0.9 * alpha))
			for i in 4:
				var start := time * 2.0 + TAU * i / 4
				canvas.draw_arc(at, radius * 1.2, start, start + 1.0, 10, glint, radius * 0.13, true)
		PolyglowRules.Special.DART:
			_draw_dart(canvas, at + Vector2(0, radius * 0.08 * sin(time * 5.0)), radius * 0.72, -PI / 4, alpha)


# A folded paper dart, pointing along `angle`.
static func _draw_dart(canvas: CanvasItem, at: Vector2, radius: float, angle: float, alpha: float) -> void:
	var turned := func(x: float, y: float) -> Vector2: return at + Vector2(x, y).rotated(angle) * radius
	canvas.draw_colored_polygon(PackedVector2Array([turned.call(1.0, 0.0), turned.call(-0.75, -0.75), turned.call(-0.4, 0.0)]), Color(1, 1, 1, alpha))
	canvas.draw_colored_polygon(PackedVector2Array([turned.call(1.0, 0.0), turned.call(-0.4, 0.0), turned.call(-0.75, 0.75)]), Color(0.72, 0.76, 0.95, alpha))
	_draw_loop(canvas, PackedVector2Array([turned.call(1.0, 0.0), turned.call(-0.75, -0.75), turned.call(-0.4, 0.0), turned.call(-0.75, 0.75)]), Color(FLOOR, 0.8 * alpha), maxf(1.5, radius * 0.1))


## The outline of a shape: circle, lens, triangle, square, pentagon, hexagon
## or septagon.
static func outline(kind: int, at: Vector2, radius: float) -> PackedVector2Array:
	match kind:
		0:
			return _polygon(at, radius * 0.95, 32, 0.0)
		1: # two arcs meeting in a point at the top and the bottom
			var points := PackedVector2Array()
			var half := deg_to_rad(58.3) # more is rounder
			var big := radius * 1.14 / sin(half)
			for side: float in [1.0, -1.0]:
				var middle := at - Vector2(side * big * cos(half), 0)
				for i in 14:
					var angle := -half + 2.0 * half * i / 14.0 + (0.0 if side > 0 else PI)
					points.append(middle + Vector2.from_angle(angle) * big)
			return points
		2:
			return _polygon(at + Vector2(0, radius * 0.18), radius * 1.16, 3, -PI / 2)
		3:
			return _polygon(at, radius * 1.2, 4, PI / 4)
		_:
			return _polygon(at, radius * 1.04, kind + 1, -PI / 2)


static func _draw_block(canvas: CanvasItem, at: Vector2, radius: float, alpha: float) -> void:
	var rect := Rect2(at - Vector2.ONE * radius * 1.15, Vector2.ONE * radius * 2.3)
	canvas.draw_rect(rect, Color(STEEL.darkened(0.62), alpha))
	canvas.draw_rect(rect, Color(STEEL, 0.25 * alpha), false, radius * 0.24)
	canvas.draw_rect(rect, Color(STEEL.lightened(0.3), alpha), false, 2.0)
	var inner := rect.grow(-radius * 0.26)
	for pair: Array in [[inner.position, inner.end], [Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.end.y)]]:
		canvas.draw_line(pair[0], pair[1], Color(STEEL.darkened(0.2), alpha), radius * 0.16, true)
	for x: float in [inner.position.x, inner.end.x]:
		for y: float in [inner.position.y, inner.end.y]:
			canvas.draw_circle(Vector2(x, y), radius * 0.1, Color(STEEL.lightened(0.5), alpha))


# A white star in a turning ring of all seven colours.
static func _draw_prism(canvas: CanvasItem, at: Vector2, radius: float, time: float, alpha: float) -> void:
	canvas.draw_circle(at, radius * 1.1, Color(FLOOR, alpha))
	for i in COLOURS.size():
		var start := time * 1.2 + TAU * i / COLOURS.size()
		canvas.draw_arc(at, radius, start, start + TAU / COLOURS.size() * 0.82, 8, Color(COLOURS[i], 0.3 * alpha), radius * 0.42, true)
		canvas.draw_arc(at, radius, start, start + TAU / COLOURS.size() * 0.82, 8, Color(COLOURS[i], alpha), radius * 0.2, true)
	var star := PackedVector2Array()
	for i in 8:
		star.append(at + Vector2.from_angle(-time * 0.6 + TAU * i / 8) * radius * (0.66 if i % 2 == 0 else 0.22))
	canvas.draw_colored_polygon(star, Color(1, 1, 1, alpha))


static func _polygon(middle: Vector2, radius: float, sides: int, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		points.append(middle + Vector2.from_angle(turn + TAU * i / sides) * radius)
	return points


## A shape full of its own colour, lighter at the top and deeper at the foot,
## with a bright neon outline and a soft glow behind it.
static func _draw_shape(canvas: CanvasItem, points: PackedVector2Array, colour: Color, radius: float, alpha: float) -> void:
	var middle := Vector2.ZERO
	var top := INF
	var foot := -INF
	for point in points:
		middle += point / points.size()
		top = minf(top, point.y)
		foot = maxf(foot, point.y)
	_glow_at(canvas, middle, radius * 1.75, colour, 0.5 * alpha)
	var fills := PackedColorArray()
	for point in points:
		fills.append(Color(FLOOR.lerp(colour, lerpf(0.95, 0.5, (point.y - top) / maxf(1.0, foot - top))), alpha))
	canvas.draw_polygon(points, fills)
	_draw_loop(canvas, points, Color(colour, 0.35 * alpha), radius * 0.24)
	_draw_loop(canvas, points, Color(colour.lightened(0.45), alpha), maxf(2.0, radius * 0.1))


static func _draw_loop(canvas: CanvasItem, points: PackedVector2Array, colour: Color, width: float) -> void:
	# Starts and ends halfway along a side, so every corner is joined.
	var closed := points.duplicate()
	var start := (points[0] + points[points.size() - 1]) / 2.0
	closed.insert(0, start)
	closed.append(start)
	canvas.draw_polyline(closed, colour, width, true)

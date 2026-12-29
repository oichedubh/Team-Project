extends Control
## Draws The Tower's play area: the tower, its range ring, enemies, bolts and
## little effects (pieces flying off, floating cash). It only looks at
## tower_rules.gd and never changes it. Everything is drawn in code.

const FLOOR := Color("0d1026")
const STAR := Color(0.6, 0.65, 0.95, 0.35)
const EDGE := Color("39407a")
const TOWER := Color("7df0d0")
const RING := Color("5a68b8")
const BOLT := Color("d9fff3")
const CRITICAL := Color("ffd65c")
const CASH := Color("8ff08a")
const COIN := Color("ffd65c")
const SHELL := Color("6fe07a")
const ORB := Color("9fe8ff")
const HURT := Color("ff5470")
const ENEMY_COLOURS := {
	"drifter": Color("ff9a4d"), "dart": Color("ffe066"), "brute": Color("c07bff"),
	"spitter": Color("7be05a"), "boss": Color("ff4d6d"),
	"leech": Color("ff5ec4"), "splitter": Color("5aa9ff"), "shard": Color("5aa9ff"), "lancer": Color("e8f0ff"),
	"bulwark": Color("4de0d0"), "gremlin": Color("c8ff3d"), "herald": Color("ffc24d"), "dynamo": Color("7f8cff"),
}
const PIECE_TIME := 0.5
const FLOAT_TIME := 0.9
const BEAM_TIME := 0.25
const EFFECT_LIMIT := 150

var rules: TowerRules
var _stars: Array[Vector2] = []
var _pieces: Array[Dictionary] = [] # pos, velocity, colour, age
var _floats: Array[Dictionary] = [] # pos, text, colour, age
var _beams: Array[Dictionary] = [] # pos, kind, age
var _pulses: Array[Dictionary] = [] # pos, age
var _time := 0.0
var _hurt := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 70:
		_stars.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))


## Moves the effects on. The game calls this with the sped-up time.
func animate(delta: float) -> void:
	_time += delta
	_hurt = maxf(0.0, _hurt - delta)
	for list: Array in [_pieces, _floats, _beams, _pulses]:
		var lasts := PIECE_TIME if is_same(list, _pieces) else FLOAT_TIME if is_same(list, _floats) else BEAM_TIME if is_same(list, _beams) else PIECE_TIME
		for i in range(list.size() - 1, -1, -1):
			list[i]["age"] += delta
			if list[i]["age"] >= lasts:
				list.remove_at(i)
	for piece in _pieces:
		piece["pos"] += piece["velocity"] * delta
	queue_redraw()


## Adds effects for what just happened in the rules.
func add_effects() -> void:
	for from in rules.just_beams:
		_beams.append({"pos": from["pos"], "kind": from["kind"], "age": 0.0})
	for from in rules.just_pulsed:
		_pulses.append({"pos": from, "age": 0.0})
	for hit in rules.just_hit:
		if hit["critical"]:
			_add_float(hit["pos"] + Vector2(0, -14), GameSettings.format_number(hit["damage"]) + "!", CRITICAL)
	for kill in rules.just_killed:
		var colour: Color = ENEMY_COLOURS[kill["kind"]]
		var count := 24 if kill["kind"] == "boss" else 7
		for i in count:
			if _pieces.size() >= EFFECT_LIMIT:
				break
			var direction := Vector2.from_angle(TAU * i / count + randf())
			_pieces.append({"pos": kill["pos"], "velocity": direction * randf_range(40, 130), "colour": colour, "age": 0.0})
		_add_float(kill["pos"], "+$" + GameSettings.format_number(maxf(1.0, kill["cash"])), CASH)
		if kill["coins"] > 0.0:
			_add_float(kill["pos"] + Vector2(0, 18), "+1 coin" if kill["coins"] < 2.0 else "+%d coins" % floori(kill["coins"]), COIN)


func _add_float(at: Vector2, text: String, colour: Color) -> void:
	if _floats.size() < EFFECT_LIMIT:
		_floats.append({"pos": at, "text": text, "colour": colour, "age": 0.0})


func flash_tower() -> void:
	_hurt = 0.15


func clear_effects() -> void:
	_pieces.clear()
	_floats.clear()
	_beams.clear()
	_pulses.clear()
	_hurt = 0.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FLOOR)
	for star in _stars:
		draw_circle(star, 1.2, STAR)
	_draw_ring()
	for bolt in rules.bolts:
		var colour := CRITICAL if bolt["critical"] else BOLT
		var back: Vector2 = (rules.centre() - bolt["pos"]).limit_length(14.0)
		draw_line(bolt["pos"], bolt["pos"] + back, Color(colour, 0.4), 4.0)
		draw_circle(bolt["pos"], 5.0 if bolt["critical"] else 3.5, colour)
	for spit in rules.spits:
		var spit_colour: Color = ENEMY_COLOURS[spit.get("kind", "spitter")]
		draw_circle(spit["pos"], 7.0, Color(spit_colour, 0.3))
		draw_circle(spit["pos"], 4.0, spit_colour)
	for pulse in _pulses:
		var spread: float = pulse["age"] / PIECE_TIME
		draw_arc(pulse["pos"], GameSettings.TOWER_HERALD_REACH * spread, 0, TAU, 40, Color(ENEMY_COLOURS["herald"], 0.8 * (1.0 - spread)), 3.0, true)
	for enemy in rules.enemies:
		_draw_enemy(enemy)
	for beam in _beams:
		var strength: float = 1.0 - beam["age"] / BEAM_TIME
		draw_line(beam["pos"], rules.centre(), Color(ENEMY_COLOURS[beam["kind"]], 0.35 * strength), 12.0)
		draw_line(beam["pos"], rules.centre(), Color(ENEMY_COLOURS[beam["kind"]], strength), 3.0)
	_draw_tower()
	if rules.shell_time > 0.0:
		_draw_shell()
	if rules.is_super():
		draw_arc(rules.centre(), 33.0 + sin(_time * 8.0) * 2.0, 0, TAU, 40, Color(CRITICAL, 0.8), 3.0, true)
	if rules.guard_time > 0.0:
		draw_circle(rules.centre(), 38.0, Color(HURT if rules.demon_time > 0.0 else TOWER, 0.25 + 0.1 * sin(_time * 5.0)))
	if rules.cards.has("energy_shield") and rules.shield_wait <= 0.0:
		draw_arc(rules.centre(), 54.0, 0, TAU, 48, Color(ORB, 0.6), 2.0, true)
	if rules.ray_time > 0.0:
		var ray_end := rules.centre() + Vector2.from_angle(rules.ray_angle) * rules.value("range")
		draw_line(rules.centre(), ray_end, Color(HURT, 0.35), GameSettings.TOWER_RAY_WIDTH * 2.0, true)
		draw_line(rules.centre(), ray_end, Color.WHITE.lerp(HURT, 0.3), GameSettings.TOWER_RAY_WIDTH * 0.6, true)
	if rules.cards.has("extra_orb"):
		var orb := rules.orb_position()
		draw_arc(rules.centre(), GameSettings.TOWER_ORB_REACH, rules.orb_angle - 0.7, rules.orb_angle, 16, Color(ORB, 0.3), 4.0, true)
		draw_circle(orb, GameSettings.TOWER_ORB_SIZE + 4.0, Color(ORB, 0.25))
		draw_circle(orb, GameSettings.TOWER_ORB_SIZE, ORB)
	for piece in _pieces:
		var fade: float = 1.0 - piece["age"] / PIECE_TIME
		draw_rect(Rect2(piece["pos"] - Vector2(2.5, 2.5), Vector2(5, 5)), Color(piece["colour"], fade))
	var font := get_theme_default_font()
	for entry in _floats:
		var fade: float = clampf(2.0 * (1.0 - entry["age"] / FLOAT_TIME), 0.0, 1.0)
		var at: Vector2 = entry["pos"] + Vector2(-50, -24.0 * entry["age"])
		draw_string_outline(font, at, entry["text"], HORIZONTAL_ALIGNMENT_CENTER, 100, 15, 4, Color(FLOOR, fade))
		draw_string(font, at, entry["text"], HORIZONTAL_ALIGNMENT_CENTER, 100, 15, Color(entry["colour"], fade))
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1.5), EDGE, false, 3.0)


## The range ring: slowly turning dashes.
func _draw_ring() -> void:
	var reach := rules.value("range")
	draw_circle(rules.centre(), reach, Color(RING, 0.07))
	var dashes := 36
	for i in dashes:
		var start := TAU * i / dashes + _time * 0.08
		draw_arc(rules.centre(), reach, start, start + TAU / dashes * 0.6, 6, Color(RING, 0.8), 2.0, true)


## The tower from above: an eight-sided keep with corner turrets and a bright core.
func _draw_tower() -> void:
	var middle := rules.centre()
	var colour := HURT if _hurt > 0.0 else TOWER
	var radius := GameSettings.TOWER_RADIUS
	draw_circle(middle, radius + 12.0, Color(colour, 0.08))
	_draw_shape(_polygon(middle, radius, 8, PI / 8), colour)
	for i in 4:
		draw_circle(middle + Vector2.from_angle(PI / 4 + i * PI / 2) * radius, 5.0, FLOOR)
		draw_arc(middle + Vector2.from_angle(PI / 4 + i * PI / 2) * radius, 5.0, 0, TAU, 12, colour, 2.0, true)
	draw_circle(middle, 7.0 + sin(_time * 4.0), Color(colour, 0.35))
	draw_circle(middle, 4.5, Color.WHITE.lerp(colour, 0.3))


## The Aegis: two eight-sided shells turning against each other. It flickers
## in its last 3 seconds.
func _draw_shell() -> void:
	var strength := 0.9 if rules.shell_time > 3.0 or fmod(_time, 0.3) < 0.2 else 0.3
	draw_circle(rules.centre(), 46.0, Color(SHELL, 0.1 * strength))
	var outer := _polygon(rules.centre(), 48.0, 8, _time * 0.5)
	var inner := _polygon(rules.centre(), 42.0, 8, -_time * 0.5)
	for i in 8:
		draw_line(outer[i], outer[(i + 1) % 8], Color(SHELL, strength), 2.5, true)
		draw_line(inner[i], inner[(i + 1) % 8], Color(SHELL, 0.5 * strength), 1.5, true)


func _draw_enemy(enemy: Dictionary) -> void:
	var at: Vector2 = enemy["pos"]
	var radius: float = enemy["size"]
	var colour: Color = Color.WHITE if enemy["flash"] > 0.0 else ENEMY_COLOURS[enemy["kind"]]
	var facing := (rules.centre() - at).angle()
	match enemy["kind"]:
		"dart":
			_draw_shape(PackedVector2Array([
				at + Vector2(radius * 1.4, 0).rotated(facing), at + Vector2(-radius, radius * 0.8).rotated(facing),
				at + Vector2(-radius * 0.4, 0).rotated(facing), at + Vector2(-radius, -radius * 0.8).rotated(facing)]), colour)
		"brute":
			_draw_shape(_polygon(at, radius, 6, facing), colour)
			_draw_shape(_polygon(at, radius * 0.5, 6, facing), colour)
		"spitter":
			_draw_shape(_polygon(at, radius, 3, facing + PI), colour)
			draw_circle(at, 3.0, colour)
		"leech": # a fat crescent with its open side to the tower
			var crescent := PackedVector2Array()
			for i in 13:
				crescent.append(at + Vector2.from_angle(facing + PI * 0.3 + PI * 1.4 * i / 12) * radius)
			for i in 9:
				crescent.append(at + (Vector2.from_angle(facing + PI * 1.55 - PI * 1.1 * i / 8) * radius * 0.6 + Vector2.from_angle(facing) * radius * 0.25))
			_draw_shape(crescent, colour)
		"splitter": # a shell packed with three Shards
			_draw_shape(_polygon(at, radius, 9, _time * 0.4), colour)
			for i in 3:
				_draw_shape(_polygon(at + Vector2.from_angle(_time * 0.4 + TAU * i / 3) * radius * 0.5, radius * 0.3, 3, _time), colour)
		"bulwark": # a round shield in its field
			draw_circle(at, GameSettings.TOWER_BULWARK_REACH, Color(colour, 0.08))
			draw_arc(at, GameSettings.TOWER_BULWARK_REACH, 0, TAU, 48, Color(colour, 0.45), 1.5, true)
			_draw_shape(_polygon(at, radius, 10, facing), colour)
			draw_line(at + Vector2(0, -radius * 0.6).rotated(facing), at + Vector2(0, radius * 0.6).rotated(facing), colour, 3.0, true)
		"gremlin": # a spiky imp with two eyes
			var spikes := PackedVector2Array()
			for i in 14:
				spikes.append(at + Vector2.from_angle(facing + TAU * i / 14) * (radius if i % 2 == 0 else radius * 0.6))
			_draw_shape(spikes, colour)
			for side in [-1, 1]:
				draw_circle(at + Vector2(radius * 0.3, radius * 0.25 * side).rotated(facing), 2.5, colour)
		"herald": # a pennant in a ring
			draw_arc(at, radius, 0, TAU, 32, colour, 2.0, true)
			_draw_shape(PackedVector2Array([at + Vector2(-radius * 0.4, -radius * 0.6), at + Vector2(radius * 0.7, -radius * 0.2), at + Vector2(-radius * 0.4, radius * 0.2)]), colour)
			draw_line(at + Vector2(-radius * 0.4, -radius * 0.6), at + Vector2(-radius * 0.4, radius * 0.7), colour, 2.5, true)
		"dynamo": # a core with three turning coils
			_draw_shape(_polygon(at, radius * 0.45, 8, 0.0), colour)
			for i in 3:
				draw_arc(at, radius, _time * 2.0 + TAU * i / 3, _time * 2.0 + TAU * i / 3 + 1.4, 12, colour, 4.0, true)
		"shard":
			_draw_shape(_polygon(at, radius, 3, _time * 2.0), colour)
		"lancer": # a long needle that glows brighter as it charges
			_draw_shape(PackedVector2Array([
				at + Vector2(radius * 1.7, 0).rotated(facing), at + Vector2(0, radius * 0.45).rotated(facing),
				at + Vector2(-radius, 0).rotated(facing), at + Vector2(0, -radius * 0.45).rotated(facing)]), colour)
			var charge: float = 1.0 - enemy["hit_timer"] / GameSettings.TOWER_ENEMIES["lancer"]["hit_time"]
			draw_circle(at + Vector2(radius * 1.7, 0).rotated(facing), 6.0 * clampf(charge, 0.0, 1.0), Color(colour, 0.7))
		"boss":
			if enemy.get("held", 0.0) > 0.0:
				for i in 4: # the Energy net
					draw_arc(at, radius * (0.6 + 0.25 * i), 0, TAU, 8, Color(ORB, 0.6), 1.5, true)
			var points := PackedVector2Array()
			for i in 16:
				points.append(at + Vector2.from_angle(_time * 0.5 + TAU * i / 16) * (radius if i % 2 == 0 else radius * 0.72))
			_draw_shape(points, colour)
			_draw_shape(_polygon(at, radius * 0.4, 4, -_time), colour)
		_:
			_draw_shape(_polygon(at, radius, 4, _time * 0.8), colour)
	if enemy["health"] < enemy["max_health"]:
		var width := radius * 2.0
		var corner := at + Vector2(-radius, -radius - 9.0)
		draw_rect(Rect2(corner, Vector2(width, 3)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(corner, Vector2(width * clampf(enemy["health"] / enemy["max_health"], 0.0, 1.0), 3)), ENEMY_COLOURS[enemy["kind"]])


func _polygon(middle: Vector2, radius: float, sides: int, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		points.append(middle + Vector2.from_angle(turn + TAU * i / sides) * radius)
	return points


## A dark shape with a bright outline and a soft glow round it.
func _draw_shape(points: PackedVector2Array, colour: Color) -> void:
	draw_colored_polygon(points, FLOOR.lerp(colour, 0.18))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(colour, 0.25), 7.0, true)
	draw_polyline(outline, colour, 2.0, true)

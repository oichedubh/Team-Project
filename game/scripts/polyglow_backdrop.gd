class_name PolyglowBackdrop
extends Control
## What's behind Polyglow's board and menu: a night sky from deep blue to
## violet, soft clouds of light, stars, and big faint outlines of the seven
## shapes drifting past. It's kept dim so the pieces stand out.

const TOP := Color("0d1238")
const BOTTOM := Color("2a0f3d")
const CLOUDS := [[Vector2(0.1, 0.35), 0.75, Color("2a5cff"), 0.2], [Vector2(0.92, 0.6), 0.8, Color("c02aff"), 0.2], [Vector2(0.5, 1.05), 0.7, Color("ff2e8a"), 0.13]] # where, how big, colour, how strong
const DRIFTERS := 12
const STARS := 90

var still := false: # nothing drifts
	set(value):
		still = value
		set_process(not value)
var plain := false: # one dark grey
	set(value):
		plain = value
		queue_redraw()

var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	if plain:
		draw_rect(Rect2(Vector2.ZERO, size), Color("202126"))
		return
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([TOP, TOP, BOTTOM, BOTTOM]))
	for cloud: Array in CLOUDS:
		var reach: float = maxf(size.x, size.y) * cloud[1]
		var at: Vector2 = cloud[0] * size + Vector2(sin(_time * 0.07 + reach), cos(_time * 0.05)) * 40.0
		draw_texture_rect(PolyglowIcon.BOARD.glow_texture(), Rect2(at - Vector2.ONE * reach / 2.0, Vector2.ONE * reach), false, Color(cloud[2], cloud[3]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in STARS:
		var at := Vector2(rng.randf(), rng.randf()) * size
		var bright := rng.randf_range(0.12, 0.5) * (0.8 + 0.2 * sin(_time * 1.5 + i))
		draw_circle(at, rng.randf_range(0.8, 1.8), Color(0.85, 0.88, 1.0, bright))
	for i in DRIFTERS:
		var radius := rng.randf_range(26.0, 74.0)
		var tall := size.y + radius * 4.0
		var at := Vector2((i + rng.randf()) / DRIFTERS * size.x, fposmod(rng.randf() * tall - _time * rng.randf_range(5.0, 12.0), tall) - radius * 2.0)
		var kind := i % 7
		var loop := PolyglowIcon.BOARD.outline(kind, Vector2.ZERO, radius)
		var turn := Transform2D(rng.randf() * TAU + _time * rng.randf_range(-0.08, 0.08), at)
		var points: PackedVector2Array = turn * loop
		points.append(points[0])
		var colour: Color = PolyglowIcon.BOARD.COLOURS[kind]
		draw_polyline(points, Color(colour, 0.07), 9.0, true)
		draw_polyline(points, Color(colour, 0.2), 2.0, true)

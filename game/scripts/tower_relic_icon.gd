class_name TowerRelicIcon
extends Control
## A relic's picture, drawn from its number, so each one is different: a sign
## carved in a plate whose shape shows how rare it is.

const RARITY := {"rare": Color("4bb4ff"), "epic": Color("d06bff"), "legendary": Color("ffb83d")}
const DARK := Color("0f0d22")

var number := 1
var held := false


func _init(relic := 1, width := 60.0) -> void:
	number = relic
	custom_minimum_size = Vector2(width, width)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_relic(relic: int, is_held: bool) -> void:
	if number != relic or held != is_held:
		number = relic
		held = is_held
		queue_redraw()


## On a square from -1 to 1.
func _draw() -> void:
	var rarity: String = TowerRelics.all()[number]["rarity"]
	var edge: Color = RARITY[rarity] if held else Color("5a5876")
	var scale_by := minf(size.x, size.y) / 2.0
	draw_set_transform(size / 2.0, 0.0, Vector2.ONE * scale_by)
	var plate := PackedVector2Array()
	var corners: int = {"rare": 4, "epic": 6, "legendary": 16}[rarity]
	for i in corners:
		var out := 0.96 if rarity != "legendary" or i % 2 == 0 else 0.8
		plate.append(Vector2.from_angle(TAU * i / corners - PI / 2.0) * out)
	draw_colored_polygon(plate, DARK.lerp(edge, 0.22))
	plate.append(plate[0])
	draw_polyline(plate, edge, 0.07, true)

	var dice := RandomNumberGenerator.new()
	dice.seed = hash("relic %d" % number)
	var colour := Color.from_hsv(dice.randf(), 0.45, 1.0) if held else Color("7a7896")
	# Strokes in one slice, turned or mirrored all the way round.
	var turns: int = [1, 2, 3, 4, 5, 6][dice.randi_range(0, 5)]
	var most := 0.52 if rarity == "rare" else 0.64
	for stroke in dice.randi_range(2, 3) if turns < 4 else 2:
		var from := Vector2.from_angle(dice.randf() * PI / turns) * dice.randf_range(0.12, most)
		var to := Vector2.from_angle(dice.randf() * PI / turns) * dice.randf_range(0.2, most)
		var kind := dice.randi_range(0, 2)
		for turn in turns:
			for side: float in [1.0, -1.0]:
				var a := Vector2(from.x * side, from.y).rotated(TAU * turn / turns)
				var b := Vector2(to.x * side, to.y).rotated(TAU * turn / turns)
				match kind:
					0:
						draw_line(a, b, colour, 0.075, true)
					1:
						draw_line(a, b, colour, 0.05, true)
						draw_circle(b, 0.075, colour)
					2:
						draw_polyline(PackedVector2Array([a, (a + b) * 0.65, b]), colour, 0.06, true)
	if dice.randf() < 0.6:
		draw_circle(Vector2.ZERO, dice.randf_range(0.07, 0.14), edge)
	else:
		draw_arc(Vector2.ZERO, dice.randf_range(0.14, 0.24), 0, TAU, 24, edge, 0.05, true)

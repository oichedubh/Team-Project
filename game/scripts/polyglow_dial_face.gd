class_name PolyglowDialFace
extends Control
## The Daily Dial's picture: an arc of steps from 1 to Max that light up, and
## a needle at the one it's on.

var step := 0
var most := 7


func _init(on: int, last: int) -> void:
	step = on
	most = last
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var radius := minf(size.x / 2.0, size.y / 2.0) / 1.13
	var middle := Vector2(size.x / 2.0, radius * 1.13)
	var font := get_theme_default_font()
	draw_circle(middle, radius * 1.1, TowerUI.DARK_TILE)
	draw_arc(middle, radius * 1.1, 0, TAU, 72, TowerUI.EDGE, 3.0, true)
	for i in most:
		var from := _angle(i + 1) - _gap() * 0.44
		var to := _angle(i + 1) + _gap() * 0.44
		var colour: Color = PolyglowIcon.BOARD.COLOURS[i % PolyglowIcon.BOARD.COLOURS.size()]
		var lit := i < step
		if lit:
			draw_arc(middle, radius * 0.86, from, to, 16, Color(colour, 0.3), radius * 0.36, true)
		draw_arc(middle, radius * 0.86, from, to, 16, colour if lit else TowerUI.NAV_ICON.darkened(0.3), radius * 0.24, true)
		var text := "Max" if i == most - 1 else str(i + 1)
		var tall := int(radius * (0.13 if i == most - 1 else 0.17))
		var at := middle + Vector2.from_angle(_angle(i + 1)) * radius * 0.86
		draw_string_outline(font, at + Vector2(-60, tall * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, 120, tall, 6, TowerUI.NIGHT)
		draw_string(font, at + Vector2(-60, tall * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, 120, tall, Color.WHITE)
	var way := Vector2.from_angle(_angle(step))
	draw_colored_polygon(PackedVector2Array([middle + way.orthogonal() * radius * 0.08, middle + way * radius * 0.66, middle - way.orthogonal() * radius * 0.08]), Color.WHITE)
	draw_circle(middle, radius * 0.16, TowerUI.PINK)
	draw_circle(middle, radius * 0.08, Color.WHITE)


# Step 0 is before the first part, at the lower left.
func _angle(at: int) -> float:
	return PI * 0.78 + _gap() * (at - 0.5 if at > 0 else 0.0)


func _gap() -> float:
	return PI * 1.44 / most

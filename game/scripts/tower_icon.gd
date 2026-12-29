class_name TowerIcon
extends Control
## The Tower's little menu pictures, drawn in code. `kind` is battle,
## workshop, lab, cards, coin,
## settings, tick or lock. Our own designs.

var kind := "battle"
var colour := Color.WHITE:
	set(value):
		if colour != value:
			colour = value
			queue_redraw()


func _init(what := "battle", tint := Color.WHITE, width := 32.0) -> void:
	kind = what
	colour = tint
	custom_minimum_size = Vector2(width, width)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_kind(new_kind: String) -> void:
	if kind != new_kind:
		kind = new_kind
		queue_redraw()


## Points below are on a 32 by 32 square, scaled to fit.
func _draw() -> void:
	var scale_by := minf(size.x, size.y) / 32.0
	draw_set_transform((size - Vector2.ONE * 32.0 * scale_by) / 2.0, 0.0, Vector2.ONE * scale_by)
	match kind:
		"battle": # a little keep
			_shape([5, 28, 5, 6, 10, 6, 10, 11, 14, 11, 14, 6, 18, 6, 18, 11, 22, 11, 22, 6, 27, 6, 27, 28])
			_shape([13, 28, 13, 21, 16, 18, 19, 21, 19, 28])
		"workshop": # a hammer
			_shape([6, 5, 21, 5, 27, 11, 21, 13, 6, 13])
			_shape([12, 13, 17, 13, 17, 29, 12, 29])
		"lab": # a round flask
			_shape([12, 3, 20, 3, 20, 12, 27, 24, 24, 29, 8, 29, 5, 24, 12, 12])
			draw_line(Vector2(8.5, 20), Vector2(23.5, 20), colour, 2.0, true)
			draw_circle(Vector2(14, 25), 1.6, colour)
			draw_circle(Vector2(19, 23.5), 1.2, colour)
		"cards": # two cards, one behind the other
			_shape([14, 3, 28, 6, 24, 25, 20, 24])
			_shape([5, 8, 19, 8, 19, 29, 5, 29])
			_shape([12, 13, 15.5, 18.5, 12, 24, 8.5, 18.5])
		"coin":
			draw_circle(Vector2(16, 16), 12.0, Color(colour, 0.25))
			draw_arc(Vector2(16, 16), 12.0, 0, TAU, 32, colour, 3.0, true)
			_shape([16, 10, 21, 16, 16, 22, 11, 16])
		"tick":
			draw_polyline(PackedVector2Array([Vector2(6, 17), Vector2(13, 25), Vector2(27, 8)]), colour, 5.0, true)
		"lock":
			draw_arc(Vector2(16, 14), 6.0, PI, TAU, 16, colour, 3.0, true)
			_shape([7, 14, 25, 14, 25, 28, 7, 28])
		"settings": # a cog
			var points := []
			for i in 32:
				var reach := 13.5 if i % 4 < 2 else 9.5
				var at := Vector2(16, 16) + Vector2.from_angle(TAU * i / 32) * reach
				points.append_array([at.x, at.y])
			_shape(points)
			draw_arc(Vector2(16, 16), 4.0, 0, TAU, 20, colour, 2.0, true)


func _shape(numbers: Array) -> void:
	var points := PackedVector2Array()
	for i in range(0, numbers.size(), 2):
		points.append(Vector2(numbers[i], numbers[i + 1]))
	draw_colored_polygon(points, Color(colour, 0.25))
	points.append(points[0])
	draw_polyline(points, colour, 2.0, true)

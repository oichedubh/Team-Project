class_name TowerIcon
extends Control
## The Tower's little menu pictures, drawn in code. `kind` is battle,
## workshop, lab, cards, coin,
## settings, tick, lock, gem, stone, shell, star or one of the card pictures. Our own designs.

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
		"swords": # two crossed swords
			for side: float in [1.0, -1.0]:
				var points := PackedVector2Array()
				for at: Vector2 in [Vector2(12, -13), Vector2(13, -8), Vector2(-3, 8), Vector2(-7, 4)]:
					points.append(Vector2(16 + at.x * side, 16 + at.y))
				draw_colored_polygon(points, colour)
				draw_line(Vector2(16 - 9 * side, 17), Vector2(16 - 2 * side, 26), colour, 3.0, true)
				draw_line(Vector2(16 - 7 * side, 22), Vector2(16 - 13 * side, 29), colour, 4.0, true)
		"dot":
			draw_circle(Vector2(16, 16), 15.0, colour)
		"glow": # soft light behind a prize
			for i in 8:
				draw_circle(Vector2(16, 16), 15.0 - i * 1.6, Color(colour, 0.035))
			for i in 14:
				var ray := Vector2.from_angle(TAU * i / 14 + 0.1)
				draw_line(Vector2(16, 16) + ray * 6.0, Vector2(16, 16) + ray * (12.0 + 3.0 * (i % 3)), Color(colour, 0.13), 1.2, true)
		"left":
			draw_polyline(PackedVector2Array([Vector2(21, 5), Vector2(10, 16), Vector2(21, 27)]), colour, 4.5, true)
		"right":
			draw_polyline(PackedVector2Array([Vector2(11, 5), Vector2(22, 16), Vector2(11, 27)]), colour, 4.5, true)
		"down":
			draw_polyline(PackedVector2Array([Vector2(5, 11), Vector2(16, 22), Vector2(27, 11)]), colour, 4.5, true)
		"cross":
			for side: float in [1.0, -1.0]:
				draw_line(Vector2(16 - 10 * side, 6), Vector2(16 + 10 * side, 26), Color(TowerUI.GLOW, 0.4), 11.0, true)
			for side: float in [1.0, -1.0]:
				draw_line(Vector2(16 - 10 * side, 6), Vector2(16 + 10 * side, 26), colour, 6.0, true)
		"menu":
			for y: float in [7.0, 16.0, 25.0]:
				draw_line(Vector2(4, y), Vector2(28, y), colour, 4.0)
		"minus", "add":
			draw_line(Vector2(5, 16), Vector2(27, 16), colour, 4.0)
			if kind == "add":
				draw_line(Vector2(16, 5), Vector2(16, 27), colour, 4.0)
		"info":
			draw_rect(Rect2(4, 3, 24, 26), colour, false, 2.5)
			draw_circle(Vector2(16, 10), 2.4, colour)
			draw_line(Vector2(16, 14), Vector2(16, 24), colour, 3.5)
		"box_off", "box_on":
			draw_rect(Rect2(4, 4, 24, 24), colour, false, 3.0)
			if kind == "box_on":
				draw_polyline(PackedVector2Array([Vector2(8, 16), Vector2(14, 23), Vector2(27, 6)]), Color("43e86a"), 4.5, true)
		"cash_sign":
			draw_string(get_theme_default_font(), Vector2(0, 27), "$", HORIZONTAL_ALIGNMENT_CENTER, 32, 32, colour)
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
		"arc": # forked lightning
			draw_polyline(PackedVector2Array([Vector2(18, 3), Vector2(9, 16), Vector2(17, 16), Vector2(11, 29)]), colour, 3.0, true)
			draw_polyline(PackedVector2Array([Vector2(17, 16), Vector2(24, 20), Vector2(22, 28)]), colour, 2.0, true)
		"seeker": # a missile
			_shape([16, 3, 20, 10, 20, 22, 25, 28, 7, 28, 12, 22, 12, 10])
			draw_circle(Vector2(16, 13), 2.0, colour)
		"wave":
			for i in 3:
				draw_arc(Vector2(16, 28), 8.0 + 8.0 * i, PI * 1.15, PI * 1.85, 16, colour, 3.0, true)
		"clock":
			draw_circle(Vector2(16, 16), 12.0, Color(colour, 0.25))
			draw_arc(Vector2(16, 16), 12.0, 0, TAU, 32, colour, 3.0, true)
			draw_polyline(PackedVector2Array([Vector2(16, 8), Vector2(16, 16), Vector2(22, 19)]), colour, 2.5, true)
		"mine":
			for i in 8:
				draw_line(Vector2(16, 16), Vector2(16, 16) + Vector2.from_angle(TAU * i / 8) * 14.0, colour, 2.5, true)
			draw_circle(Vector2(16, 16), 9.0, colour)
			draw_circle(Vector2(16, 16), 4.0, Color.BLACK)
		"mire": # bubbles over a pool
			draw_arc(Vector2(16, 34), 15.0, PI * 1.15, PI * 1.85, 16, colour, 3.0, true)
			for bubble in [Vector3(10, 14, 4), Vector3(20, 9, 3), Vector3(22, 17, 2)]:
				draw_arc(Vector2(bubble.x, bubble.y), bubble.z, 0, TAU, 14, colour, 2.0, true)
		"well": # a dark middle with arms winding in
			draw_circle(Vector2(16, 16), 5.0, colour)
			for i in 3:
				draw_arc(Vector2(16, 16), 9.0 + 2.0 * i, TAU * i / 3, TAU * i / 3 + 2.6, 14, colour, 2.5, true)
		"light": # a lamp and its beam
			_shape([5, 13, 11, 13, 11, 19, 5, 19])
			_shape([13, 14, 28, 5, 28, 27, 13, 18])
		"medal": # on a ribbon
			_shape([8, 2, 14, 2, 18, 14, 13, 16])
			_shape([24, 2, 18, 2, 14, 14, 19, 16])
			draw_circle(Vector2(16, 21), 8.0, colour)
			draw_arc(Vector2(16, 21), 5.0, 0, TAU, 20, Color(0, 0, 0, 0.5), 1.8, true)
		"cell": # a round cell with a middle
			draw_circle(Vector2(16, 16), 12.0, Color(colour, 0.25))
			_ring(12.0, 2.5)
			draw_circle(Vector2(19, 14), 4.5, colour)
			draw_circle(Vector2(11, 20), 2.0, colour)
		"lock":
			draw_polyline(PackedVector2Array([Vector2(10.5, 15), Vector2(10.5, 9), Vector2(12, 5.5), Vector2(16, 4), Vector2(20, 5.5), Vector2(21.5, 9), Vector2(21.5, 15)]), colour, 2.4, true)
			_shape([7, 14.5, 25, 14.5, 25, 28, 7, 28], 0.15)
			draw_circle(Vector2(16, 20), 2.2, colour)
			draw_line(Vector2(16, 20), Vector2(16, 25), colour, 2.0, true)
		"key":
			draw_arc(Vector2(10, 16), 5.5, 0.0, TAU, 24, colour, 3.2, true)
			draw_line(Vector2(15.5, 16), Vector2(29, 16), colour, 3.2, true)
			draw_line(Vector2(27, 16), Vector2(27, 22), colour, 3.2, true)
			draw_line(Vector2(22, 16), Vector2(22, 20.5), colour, 3.2, true)
		"gem":
			_shape([9, 5, 23, 5, 29, 12, 16, 28, 3, 12])
			draw_polyline(PackedVector2Array([Vector2(3, 12), Vector2(29, 12)]), colour, 2.0, true)
			draw_polyline(PackedVector2Array([Vector2(11, 12), Vector2(16, 28), Vector2(21, 12)]), colour, 1.5, true)
		"stone": # a rune stone
			_shape([10, 4, 21, 3, 28, 13, 25, 27, 8, 29, 4, 15])
			draw_polyline(PackedVector2Array([Vector2(12, 23), Vector2(12, 10), Vector2(20, 15), Vector2(12, 18)]), colour, 2.0, true)
		"shell": # the Aegis: a shell round the tower
			_ring(13.0, 3.0)
			_ring(9.0, 1.5)
			_shape([13, 13, 19, 13, 19, 19, 13, 19])
		"star":
			var tips := []
			for i in 10:
				var at := Vector2(16, 17) + Vector2.from_angle(-PI / 2 + TAU * i / 10) * (14.0 if i % 2 == 0 else 6.0)
				tips.append_array([at.x, at.y])
			_shape(tips, 1.0)
		"sword":
			_shape([26, 4, 28, 6, 14, 22, 10, 18])
			draw_line(Vector2(8, 15), Vector2(17, 24), colour, 3.0, true)
			draw_line(Vector2(11, 21), Vector2(5, 27), colour, 4.0, true)
		"gauge":
			draw_arc(Vector2(16, 21), 12.0, PI, TAU, 24, colour, 4.0, true)
			draw_line(Vector2(16, 21), Vector2(23, 12), colour, 3.0, true)
			draw_circle(Vector2(16, 21), 3.0, colour)
		"heart":
			_shape([16, 28, 4, 15, 4, 9, 9, 5, 13, 6, 16, 10, 19, 6, 23, 5, 28, 9, 28, 15])
		"box": # a crate
			_shape([16, 3, 28, 9, 28, 23, 16, 29, 4, 23, 4, 9])
			draw_polyline(PackedVector2Array([Vector2(4, 9), Vector2(16, 15), Vector2(28, 9)]), colour, 2.0, true)
			draw_line(Vector2(16, 15), Vector2(16, 29), colour, 2.0, true)
		"store": # a basket
			_shape([3, 13, 29, 13, 25, 28, 7, 28])
			draw_polyline(PackedVector2Array([Vector2(8, 13), Vector2(13, 4), Vector2(19, 4), Vector2(24, 13)]), colour, 2.5, true)
			for x: float in [12.0, 16.0, 20.0]:
				draw_line(Vector2(x, 17), Vector2(x, 24), colour, 2.0, true)
		"gift":
			_shape([4, 10, 28, 10, 28, 15, 4, 15])
			_shape([6, 15, 26, 15, 26, 29, 6, 29])
			draw_line(Vector2(16, 10), Vector2(16, 29), colour, 3.0, true)
			_shape([16, 10, 8, 8, 9, 3, 14, 4])
			_shape([16, 10, 24, 8, 23, 3, 18, 4])
		"plus":
			_shape([12, 4, 20, 4, 20, 12, 28, 12, 28, 20, 20, 20, 20, 28, 12, 28, 12, 20, 4, 20, 4, 12, 12, 12])
		"cash":
			for at: Vector2 in [Vector2(6, 22), Vector2(16, 13), Vector2(26, 24)]:
				_dollar(at)
		"target":
			_ring(12.0, 2.0)
			_ring(6.0, 2.0)
			for i in 4:
				draw_line(Vector2(16, 16) + Vector2.from_angle(PI / 2 * i) * 9.0, Vector2(16, 16) + Vector2.from_angle(PI / 2 * i) * 15.0, colour, 2.0, true)
		"burst":
			var spikes := []
			for i in 16:
				var at := Vector2(16, 16) + Vector2.from_angle(TAU * i / 16) * (14.0 if i % 2 == 0 else 7.0)
				spikes.append_array([at.x, at.y])
			_shape(spikes)
		"balance": # enemies against cash
			_shape([3, 5, 13, 5, 13, 15, 3, 15])
			draw_line(Vector2(7, 28), Vector2(25, 4), colour, 2.5, true)
			_dollar(Vector2(24, 25))
		"ticket":
			_shape([3, 9, 29, 9, 29, 13, 26, 16, 29, 19, 29, 23, 3, 23, 3, 19, 6, 16, 3, 13])
			draw_line(Vector2(20, 11), Vector2(20, 21), colour, 2.0, true)
		"reroll": # a broken crystal
			_shape([13, 3, 20, 12, 14, 20, 7, 12])
			_shape([23, 14, 27, 20, 23, 26, 18, 21])
			_shape([10, 21, 14, 25, 11, 29, 6, 25])
		"module":
			_shape([9, 9, 23, 9, 23, 23, 9, 23])
			for at: float in [12.0, 20.0]:
				for ends: Vector2 in [Vector2(3, 9), Vector2(23, 29)]:
					draw_line(Vector2(ends.x, at), Vector2(ends.y, at), colour, 2.0, true)
					draw_line(Vector2(at, ends.x), Vector2(at, ends.y), colour, 2.0, true)
		"relic": # a carved stone with an eye
			_shape([16, 2, 29, 16, 16, 30, 3, 16])
			draw_circle(Vector2(16, 16), 6.5, TowerUI.NIGHT)
			draw_circle(Vector2(16, 16), 3.0, colour)
		"orb":
			_ring(13.0, 1.5)
			draw_circle(Vector2(16, 16), 4.0, Color(colour, 0.5))
			draw_circle(Vector2(25, 7), 5.0, colour)
		"sprint": # a stopwatch in a hurry
			draw_arc(Vector2(19, 17), 9.0, 0, TAU, 28, colour, 2.5, true)
			draw_line(Vector2(19, 17), Vector2(23, 12), colour, 2.0, true)
			draw_line(Vector2(16, 4), Vector2(22, 4), colour, 3.0, true)
			for y: float in [12.0, 18.0, 24.0]:
				draw_line(Vector2(2, y), Vector2(7, y), colour, 2.0, true)
		"wind": # up again
			for y: float in [6.0, 14.0]:
				_shape([16, y, 27, y + 10, 22, y + 10, 16, y + 5, 10, y + 10, 5, y + 10])
		"shield", "keep", "bubble":
			if kind == "bubble":
				_ring(13.0, 2.5)
				_shape([16, 8, 11, 17, 15, 17, 14, 24, 21, 14, 17, 14])
			else:
				_shape([16, 3, 27, 7, 26, 19, 16, 29, 6, 19, 5, 7])
				_shape([14, 10, 18, 10, 18, 14, 22, 14, 22, 18, 18, 18, 18, 22, 14, 22, 14, 18, 10, 18, 10, 14, 14, 14] if kind == "shield" else [10, 20, 10, 10, 13, 10, 13, 13, 15, 13, 15, 10, 17, 10, 17, 13, 19, 13, 19, 10, 22, 10, 22, 20], 0.8)
		"up":
			_ring(13.0, 2.0)
			_shape([16, 7, 23, 15, 18, 15, 18, 24, 14, 24, 14, 15, 9, 15], 0.8)
		"cannon":
			draw_circle(Vector2(20, 12), 7.0, colour)
			for i in 3:
				draw_line(Vector2(13 - i, 9 + i * 5), Vector2(4 + i * 2, 18 + i * 5), colour, 2.0, true)
		"critcoin":
			draw_arc(Vector2(13, 19), 9.0, 0, TAU, 28, colour, 2.5, true)
			_shape([22, 2, 24, 8, 30, 8, 25, 12, 27, 18, 22, 14, 17, 14, 19, 9])
		"skip":
			_shape([4, 7, 14, 16, 4, 25])
			_shape([14, 7, 24, 16, 14, 25])
			draw_line(Vector2(27, 7), Vector2(27, 25), colour, 3.0, true)
		"fast":
			_shape([5, 7, 16, 16, 5, 25])
			_shape([16, 7, 27, 16, 16, 25])
		"parcel":
			_shape([5, 10, 27, 10, 27, 27, 5, 27])
			draw_line(Vector2(16, 10), Vector2(16, 27), colour, 2.0, true)
			_shape([16, 10, 9, 4, 13, 3, 16, 10, 19, 3, 23, 4])
		"ray":
			draw_circle(Vector2(7, 25), 4.0, colour)
			draw_line(Vector2(7, 25), Vector2(28, 4), colour, 4.0, true)
			draw_line(Vector2(7, 25), Vector2(20, 3), Color(colour, 0.4), 2.0, true)
			draw_line(Vector2(7, 25), Vector2(29, 12), Color(colour, 0.4), 2.0, true)
		"net":
			for i in 4:
				draw_line(Vector2(4 + i * 8, 4), Vector2(4 + i * 8, 28), colour, 1.5, true)
				draw_line(Vector2(4, 4 + i * 8), Vector2(28, 4 + i * 8), colour, 1.5, true)
		"tower":
			_shape([9, 29, 9, 11, 13, 11, 13, 14, 19, 14, 19, 11, 23, 11, 23, 29])
			_shape([16, 1, 21, 7, 11, 7], 0.9)
		"demon":
			_shape([6, 3, 11, 9, 21, 9, 26, 3, 27, 16, 22, 26, 16, 29, 10, 26, 5, 16])
			draw_line(Vector2(9, 15), Vector2(14, 18), colour, 2.5, true)
			draw_line(Vector2(23, 15), Vector2(18, 18), colour, 2.5, true)
		"flame":
			_shape([16, 2, 22, 11, 24, 19, 21, 27, 16, 30, 10, 27, 7, 20, 10, 13, 13, 16])
		"rage":
			_shape([16, 2, 23, 12, 25, 20, 21, 28, 11, 28, 7, 20, 11, 14, 13, 17])
			_shape([16, 17, 20, 23, 16, 27, 12, 23], 0.8)
		"nuke":
			draw_circle(Vector2(16, 16), 3.0, colour)
			for i in 3:
				var wedge := PackedVector2Array()
				for k in 7:
					wedge.append(Vector2(16, 16) + Vector2.from_angle(-PI / 2 + TAU / 3 * i - PI / 6 + PI / 3 * k / 6) * 13.0)
				for k in 7:
					wedge.append(Vector2(16, 16) + Vector2.from_angle(-PI / 2 + TAU / 3 * i + PI / 6 - PI / 3 * k / 6) * 5.0)
				draw_colored_polygon(wedge, colour)
		"cold":
			for i in 3:
				var arm := Vector2.from_angle(PI / 3 * i + PI / 2) * 13.0
				draw_line(Vector2(16, 16) - arm, Vector2(16, 16) + arm, colour, 2.0, true)
			for i in 6:
				var tip := Vector2(16, 16) + Vector2.from_angle(PI / 3 * i + PI / 2) * 9.0
				draw_line(tip, tip + Vector2.from_angle(PI / 3 * i + PI / 2 + 0.8) * 5.0, colour, 1.5, true)
				draw_line(tip, tip + Vector2.from_angle(PI / 3 * i + PI / 2 - 0.8) * 5.0, colour, 1.5, true)
		"settings": # a cog
			var points := []
			for i in 32:
				var reach := 13.5 if i % 4 < 2 else 9.5
				var at := Vector2(16, 16) + Vector2.from_angle(TAU * i / 32) * reach
				points.append_array([at.x, at.y])
			_shape(points)
			draw_arc(Vector2(16, 16), 4.0, 0, TAU, 20, colour, 2.0, true)


func _ring(radius: float, width: float) -> void:
	draw_arc(Vector2(16, 16), radius, 0, TAU, 32, colour, width, true)


func _dollar(at: Vector2) -> void:
	draw_string(get_theme_default_font(), at + Vector2(-6, 6), "$", HORIZONTAL_ALIGNMENT_CENTER, 12, 15, colour)


func _shape(numbers: Array, fill := 0.25) -> void:
	var points := PackedVector2Array()
	for i in range(0, numbers.size(), 2):
		points.append(Vector2(numbers[i], numbers[i + 1]))
	draw_colored_polygon(points, Color(colour, fill))
	points.append(points[0])
	draw_polyline(points, colour, 2.0, true)

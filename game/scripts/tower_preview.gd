extends "res://scripts/tower_board.gd"
## The big tower on The Tower's main menu: the same tower the board draws,
## close up, with rings of light turning round it.

const CLOSE_UP := 3.4
const GLOW := Color("8f7bff")


func _draw() -> void:
	var middle := size / 2.0
	for star in _stars:
		draw_circle(star, 1.4, STAR)
	for i in 3:
		var radius := 128.0 + i * 34.0
		var turn := _time * 0.12 * (1 if i % 2 == 0 else -1) + PI / 8
		var ring := _polygon(middle, radius, 8, turn)
		draw_colored_polygon(ring, Color(GLOW, 0.05))
		ring.append(ring[0])
		draw_polyline(ring, Color(GLOW, 0.14), 12.0, true)
		draw_polyline(ring, Color(GLOW, 0.75 - 0.22 * i), 2.5, true)
	draw_set_transform(middle - rules.centre() * CLOSE_UP, 0.0, Vector2.ONE * CLOSE_UP)
	_draw_tower()

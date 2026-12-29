extends "res://scripts/tower_board.gd"
## The big tower on The Tower's main menu: the same tower the board draws,
## close up, with rings of light turning round it.

const GLOW := TowerUI.BLUE


func _draw() -> void:
	var middle := size / 2.0
	var reach := minf(size.x, size.y) / 2.0 - 8.0
	for i in 2:
		var turn := _time * 0.12 * (1 if i == 0 else -1) + PI / 8
		var ring := _polygon(middle, reach * (1.0 - 0.2 * i), 8, turn)
		draw_colored_polygon(ring, Color(GLOW, 0.05))
		ring.append(ring[0])
		draw_polyline(ring, Color(GLOW, 0.18), 12.0, true)
		draw_polyline(ring, Color(GLOW, 0.5), 5.0, true)
		draw_polyline(ring, Color("d8f3ff", 1.0 - 0.45 * i), 2.5, true)
	var close_up := reach / 52.0
	draw_set_transform(middle - rules.centre() * close_up, 0.0, Vector2.ONE * close_up)
	_draw_tower()

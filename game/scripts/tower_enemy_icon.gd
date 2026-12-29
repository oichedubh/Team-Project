extends "res://scripts/tower_board.gd"
## One small enemy, drawn the way the board draws it, for the wave information.

var kind := "drifter"


func _draw() -> void:
	var full: float = GameSettings.TOWER_ENEMIES[kind]["size"]
	var close_up := size.y * 0.36 / full
	draw_set_transform(size / 2.0, 0.0, Vector2.ONE * close_up)
	_draw_enemy({"kind": kind, "pos": Vector2.ZERO, "size": full, "flash": 0.0, "health": 1.0, "max_health": 1.0, "hit_timer": 1000.0})

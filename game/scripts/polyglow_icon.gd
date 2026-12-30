class_name PolyglowIcon
extends Control
## A little picture of one Polyglow piece, for the goals, the menu and the
## notes. `what` is a shape's name, "static", "blocks", "barriers", "row", "nova" or "prism".

const BOARD := preload("res://scripts/polyglow_board.gd")

var what := "circle"
var moving := false # turn slowly, for the menu

var _time := 0.0


func _init(shown := "circle", width := 40.0) -> void:
	what = shown
	custom_minimum_size = Vector2.ONE * width
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if moving:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	var radius := minf(size.x, size.y) * 0.36
	match what:
		"static":
			BOARD.draw_static(self, Rect2(middle - Vector2.ONE * radius * 1.3, Vector2.ONE * radius * 2.6), 1, _time)
		"blocks":
			BOARD.draw_piece(self, middle, radius, PolyglowRules.BLOCK, PolyglowRules.Special.NONE)
		"barriers":
			BOARD.draw_piece(self, middle, radius, PolyglowRules.BARRIER, PolyglowRules.Special.NONE)
		"row":
			BOARD.draw_piece(self, middle, radius * 0.9, 4, PolyglowRules.Special.ROW, _time)
		"nova":
			BOARD.draw_piece(self, middle, radius * 0.9, 0, PolyglowRules.Special.NOVA, _time)
		"prism":
			BOARD.draw_piece(self, middle, radius, PolyglowRules.NO_KIND, PolyglowRules.Special.PRISM, _time)
		_:
			BOARD.draw_piece(self, middle, radius, PolyglowRules.KINDS.find(what), PolyglowRules.Special.NONE, _time)

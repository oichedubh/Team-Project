class_name PolyglowIcon
extends Control
## A little picture of one Polyglow piece, for the goals, the menu and the
## notes. `what` is a shape's name, "static", "blocks", "barriers", "bulbs" (with all its layers), "bulb_last" (with one), "clamps", "lockbox", "comets", "exit", "covers", "generators", "sparks", "lamp_on", "lamp_off", "row", "nova", "prism", "dart" or "lumen".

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
		"bulbs", "bulb_last":
			BOARD.draw_bulb(self, Rect2(middle - Vector2.ONE * radius * 1.35, Vector2.ONE * radius * 2.7), 4 if what == "bulbs" else 1, _time)
		"clamps":
			var square := Rect2(middle - Vector2.ONE * radius * 1.35, Vector2.ONE * radius * 2.7)
			BOARD.draw_barrier(self, square, 2)
			BOARD.draw_clamp(self, square)
		"lockbox":
			BOARD.draw_lockbox(self, Rect2(middle - Vector2.ONE * radius * 1.35, Vector2.ONE * radius * 2.7), 46, _time)
		"covers":
			BOARD.draw_piece(self, middle, radius * 0.9, 4, PolyglowRules.Special.NONE)
			BOARD.draw_glass(self, Rect2(middle - Vector2.ONE * radius * 1.35, Vector2.ONE * radius * 2.7))
		"generators":
			BOARD.draw_generator(self, Rect2(middle - Vector2.ONE * radius * 1.35, Vector2.ONE * radius * 2.7), _time)
		"sparks":
			BOARD.draw_spark(self, middle, radius * 1.15, _time)
		"lamp_on", "lamp_off":
			var lit := what == "lamp_on"
			draw_circle(middle, radius * 1.2, TowerUI.NIGHT)
			draw_arc(middle, radius * 1.2, 0, TAU, 32, BOARD.CLAMP if lit else TowerUI.NAV_ICON, maxf(2.0, radius * 0.14), true)
			if lit:
				draw_circle(middle, radius * 1.05, Color(BOARD.CLAMP, 0.35))
				draw_circle(middle, radius * 0.7, BOARD.CLAMP.lightened(0.5))
		"comets":
			BOARD.draw_comet(self, middle, radius, _time)
		"exit":
			BOARD.draw_comet(self, middle - Vector2(0, radius * 0.45), radius * 0.8, _time)
			BOARD._draw_exit(self, middle + Vector2(0, radius * 0.5), radius * 2.2)
		"row":
			BOARD.draw_piece(self, middle, radius * 0.9, 4, PolyglowRules.Special.ROW, _time)
		"nova":
			BOARD.draw_piece(self, middle, radius * 0.9, 0, PolyglowRules.Special.NOVA, _time)
		"dart":
			BOARD.draw_piece(self, middle, radius * 0.9, 6, PolyglowRules.Special.DART, _time)
		"prism":
			BOARD.draw_piece(self, middle, radius, PolyglowRules.NO_KIND, PolyglowRules.Special.PRISM, _time)
		"lumen": # a gold disc with a spark on it
			var gold := BOARD.COLOURS[1].lerp(BOARD.COLOURS[2], 0.6)
			draw_circle(middle, radius * 1.15, Color(gold, 0.25))
			draw_circle(middle, radius, TowerUI.NIGHT.lerp(gold, 0.35))
			draw_arc(middle, radius, 0, TAU, 32, gold, maxf(2.0, radius * 0.16), true)
			var spark := PackedVector2Array()
			for i in 8:
				spark.append(middle + Vector2.from_angle(-PI / 2 + TAU * i / 8) * radius * (0.7 if i % 2 == 0 else 0.2))
			draw_colored_polygon(spark, gold.lightened(0.4))
		_:
			BOARD.draw_piece(self, middle, radius, PolyglowRules.KINDS.find(what), PolyglowRules.Special.NONE, _time)

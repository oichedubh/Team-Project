class_name PolyglowIcon
extends Control
## A little picture of one Polyglow piece, for the goals, the menu and the
## notes. `what` is a shape's name, "static", "blocks", "barriers", "bulbs" (with all its layers), "bulb_last" (with one), "clamps", "lockbox", "comets", "exit", "covers", "generators", "locks", "vortexes", "portals", "nudge", "paint", "sparks", "lamp_on", "lamp_off", "row", "nova", "column", "prism", "dart",
## "shapes" (all seven), "trophy", "trophy_off", "champion", "award" or "lumen".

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
		"locks":
			BOARD.draw_piece(self, middle, radius * 0.9, 3, PolyglowRules.Special.NONE)
			BOARD.draw_lock(self, Rect2(middle - Vector2.ONE * radius * 1.35, Vector2.ONE * radius * 2.7), _time)
		"portals": # in at one end and out at the other
			for end: float in [-1.0, 1.0]:
				var ring := PackedVector2Array()
				for i in 25:
					ring.append(middle + Vector2(0, end * radius * 0.95) + Vector2.from_angle(TAU * i / 24) * Vector2(1.0, 0.26) * radius)
				draw_polyline(ring, Color(BOARD.PORTALS[0], 0.35), radius * 0.26, true)
				draw_polyline(ring, BOARD.PORTALS[0], maxf(2.0, radius * 0.1), true)
			BOARD.draw_piece(self, middle, radius * 0.5, 3, PolyglowRules.Special.NONE)
		"nudge": # two pieces changing places
			for side: float in [-1.0, 1.0]:
				BOARD.draw_piece(self, middle + Vector2(side * radius * 0.72, 0), radius * 0.42, 3 if side < 0 else 0, PolyglowRules.Special.NONE)
				var arc := PackedVector2Array()
				for i in 9:
					arc.append(middle + Vector2.from_angle(lerpf(-PI * 0.85, -PI * 0.15, i / 8.0) + (0.0 if side > 0 else PI)) * Vector2(0.8, 0.95) * radius)
				draw_polyline(arc, Color.WHITE, maxf(2.0, radius * 0.13), true)
				var way := (arc[8] - arc[6]).normalized()
				draw_colored_polygon(PackedVector2Array([arc[8] + way * radius * 0.3, arc[8] + way.orthogonal() * radius * 0.24, arc[8] - way.orthogonal() * radius * 0.24]), Color.WHITE)
		"paint": # a brush with a glowing tip
			var way := Vector2(1, -1).normalized()
			draw_line(middle - way * radius * 0.05, middle + way * radius * 1.15, BOARD.CLAMP, radius * 0.3, true)
			draw_line(middle - way * radius * 0.05, middle + way * radius * 0.25, BOARD.STEEL.lightened(0.4), radius * 0.5, true)
			var tip := PackedVector2Array([middle + way.orthogonal() * radius * 0.32, middle - way * radius * 0.75 + way.orthogonal() * radius * 0.2, middle - way * radius * 1.15, middle - way * radius * 0.75 - way.orthogonal() * radius * 0.2, middle - way.orthogonal() * radius * 0.32])
			draw_colored_polygon(tip, BOARD.COLOURS[4])
			draw_polyline(tip, Color.WHITE, maxf(1.5, radius * 0.08), true)
		"vortexes":
			BOARD.draw_vortex(self, middle, radius * 1.05, _time)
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
		"column":
			BOARD.draw_piece(self, middle, radius * 0.9, 1, PolyglowRules.Special.COLUMN, _time)
		"shapes":
			for i in 7:
				BOARD.draw_piece(self, middle + Vector2.from_angle(TAU * i / 7 - PI / 2) * radius * 0.86, radius * 0.34, i, PolyglowRules.Special.NONE)
			draw_circle(middle, radius * 0.2, Color.WHITE)
		"trophy", "trophy_off", "champion":
			var colour: Color = TowerUI.NAV_ICON if what == "trophy_off" else TowerUI.PINK if what == "champion" else BOARD.CLAMP
			var cup := PackedVector2Array()
			for at: Vector2 in [Vector2(-0.65, -1), Vector2(0.65, -1), Vector2(0.55, -0.25), Vector2(0.15, 0.2), Vector2(0.15, 0.65), Vector2(0.5, 0.95), Vector2(-0.5, 0.95), Vector2(-0.15, 0.65), Vector2(-0.15, 0.2), Vector2(-0.55, -0.25)]:
				cup.append(middle + at * radius)
			for side: float in [-1.0, 1.0]:
				draw_arc(middle + Vector2(side * 0.68, -0.6) * radius, radius * 0.34, 0, TAU, 20, colour, radius * 0.13, true)
			draw_colored_polygon(cup, TowerUI.NIGHT.lerp(colour, 0.45))
			cup.append(cup[0])
			draw_polyline(cup, colour, maxf(2.0, radius * 0.12), true)
		"award": # a crown of the seven colours
			var crown := PackedVector2Array()
			for at: Vector2 in [Vector2(-1, 0.75), Vector2(-1, -0.45), Vector2(-0.5, 0.1), Vector2(0, -0.8), Vector2(0.5, 0.1), Vector2(1, -0.45), Vector2(1, 0.75)]:
				crown.append(middle + at * radius)
			draw_colored_polygon(crown, TowerUI.NIGHT.lerp(BOARD.CLAMP, 0.4))
			crown.append(crown[0])
			draw_polyline(crown, BOARD.CLAMP, maxf(2.0, radius * 0.12), true)
			for i in 7:
				draw_circle(middle + Vector2((i - 3) * 0.27, 0.45) * radius, radius * 0.1, BOARD.COLOURS[i])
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

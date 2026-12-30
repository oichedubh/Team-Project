class_name PolyglowTrack
extends Control
## The five racers of the Circuit Race, each on a lane with a mark for every
## level. The player is on the top lane.

const LINE := 92.0 # where the lanes start, after the names

var racers := [] # [name, kind, steps]


func _init(race: Dictionary, now: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	racers.append(["You", "circle", race["cleared"].size()])
	var until: float = race["finished"] if race["finished"] > 0.0 else now
	for rival: Dictionary in race["rivals"]:
		racers.append([rival["name"], rival["kind"], PolyglowRace.rival_steps(rival, race, until)])
	resized.connect(_place)


func _place() -> void:
	for child in get_children():
		child.free()
	for i in racers.size():
		var icon := PolyglowIcon.new(racers[i][1], 54)
		icon.size = Vector2.ONE * 54
		icon.position = _spot(i, racers[i][2]) - icon.size / 2.0
		add_child(icon)
	queue_redraw()


func _spot(lane: int, step: int) -> Vector2:
	return Vector2(LINE + 30.0 + (size.x - LINE - 62.0) * step / PolyglowRace.STEPS, size.y * (lane + 0.5) / racers.size())


func _draw() -> void:
	var font := get_theme_default_font()
	for i in racers.size():
		var colour: Color = PolyglowIcon.BOARD.COLOURS[PolyglowRules.KINDS.find(racers[i][1])]
		var from := _spot(i, 0)
		var to := _spot(i, PolyglowRace.STEPS)
		if i == 0:
			draw_rect(Rect2(0, from.y - size.y * 0.09, size.x, size.y * 0.18), Color(1, 1, 1, 0.07))
		draw_line(from, to, TowerUI.NAV_ICON, 4.0, true)
		draw_line(from, _spot(i, racers[i][2]), colour, 5.0, true)
		for step in PolyglowRace.STEPS + 1:
			draw_circle(_spot(i, step), 5.0, colour if step <= racers[i][2] else TowerUI.NAV_ICON)
		draw_string(font, Vector2(6, from.y + 7), racers[i][0], HORIZONTAL_ALIGNMENT_LEFT, LINE - 6.0, 20, Color.WHITE if i == 0 else colour.lerp(Color.WHITE, 0.4))
	# The finish: a chequered line.
	var x := _spot(0, PolyglowRace.STEPS).x
	for i in int(size.y / 8.0):
		for side in 2:
			if (i + side) % 2 == 0:
				draw_rect(Rect2(x - 8.0 + side * 8.0, i * 8.0, 8.0, 8.0), Color(1, 1, 1, 0.55))

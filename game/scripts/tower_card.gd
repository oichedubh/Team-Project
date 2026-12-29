class_name TowerCard
extends Button
## One card on The Tower's Cards screen, drawn in code: its name, picture,
## stars, what it does and how many copies you have. One you haven't found
## shows a lock.

const FACE := Color("171b3d")
const NAME_BAR := 28.0
const FOOT := 46.0

var id := ""
var level := 0
var footer := "" # copies towards the next star
var ticked := false
var picture := TowerIcon.new("lock", Color.WHITE, 10)


func _init() -> void:
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	for look in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


## `card` is an id of TOWER_CARDS, or "" for an empty slot.
func show_card(card: String, progress: TowerProgress, tick: bool) -> void:
	id = card
	level = progress.card_level(card) if card != "" else 0
	ticked = tick
	footer = ""
	tooltip_text = ""
	var small := is_small()
	picture.offset_top = 6.0 if small else NAME_BAR + 8.0
	picture.offset_bottom = -24.0 if small else -FOOT - 8.0
	if card == "":
		picture.hide()
		tooltip_text = "An empty slot. Click a card in your inventory to equip it."
		queue_redraw()
		return
	var info: Dictionary = GameSettings.TOWER_CARDS[card]
	picture.show()
	picture.show_kind(info["icon"] if level > 0 else "lock")
	picture.colour = Color.WHITE if level > 0 else Color(1, 1, 1, 0.4)
	tooltip_text = "%s (%s)\n%s" % [info["name"], GameSettings.TOWER_CARD_RARITIES[info["rarity"]]["name"], info["tip"]]
	if info.has("locked"):
		tooltip_text += "\nPadlocked: can't be put on or taken off during a run."
	if level == 0:
		tooltip_text += "\nNot found yet"
		if info.has("needs_wave"):
			tooltip_text += ". Joins the draw at wave %d on any tier" % info["needs_wave"]
		if info.has("needs_unlock"):
			tooltip_text += ". Joins the draw when you unlock Recovery package"
		if info.has("needs_weapon"):
			tooltip_text += ". Joins the draw when you own %s" % GameSettings.TOWER_ULTIMATES[info["needs_weapon"]]["name"]
	elif level < GameSettings.TOWER_CARD_COPIES.size():
		# Copies count from zero again after each star, like the first star's 1 of 3.
		var from: int = GameSettings.TOWER_CARD_COPIES[level - 1] if level > 1 else 0
		footer = "%d/%d" % [progress.copies[card] - from, GameSettings.TOWER_CARD_COPIES[level] - from]
	else:
		footer = "Top level"
	for i in GameSettings.TOWER_CARD_COPIES.size():
		tooltip_text += "\n%s Level %d:  %s" % [">" if i + 1 == level else "   ", i + 1, GameSettings.tower_card_text(card, i + 1)]
	queue_redraw()


## The small tiles, when a lot are equipped, show only a picture and a name.
func is_small() -> bool:
	return custom_minimum_size.y < 100.0


func _draw() -> void:
	var colour := Color("39407a")
	if level > 0:
		colour = GameSettings.TOWER_CARD_RARITIES[GameSettings.TOWER_CARDS[id]["rarity"]]["colour"]
	var style := StyleBoxFlat.new()
	style.bg_color = FACE.lightened(0.08 if is_hovered() else 0.0)
	style.border_color = colour
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	if id == "":
		draw_string(font, Vector2(0, size.y / 2 + 6), "Empty", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(1, 1, 1, 0.35))
		return
	if is_small():
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 23), Color(colour, 0.32))
		draw_string(font, Vector2(3, size.y - 7), GameSettings.TOWER_CARDS[id]["name"], HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, 11, Color.WHITE)
		_draw_padlock(Vector2(size.x - 14, 14))
		return
	draw_string(font, Vector2(4, 20), GameSettings.TOWER_CARDS[id]["name"], HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 15, Color.WHITE if level > 0 else Color(1, 1, 1, 0.45))
	if level == 0:
		return
	draw_rect(Rect2(2, NAME_BAR, size.x - 4, size.y - NAME_BAR - FOOT), Color(colour, 0.32))
	_draw_padlock(Vector2(16, NAME_BAR + 17))
	for i in level:
		_draw_star(Vector2(12 + i * 13, size.y - 33))
	draw_string(font, Vector2(8, size.y - 8), GameSettings.tower_card_text(id, level), HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 15, Color("ffd65c"))
	draw_string(font, Vector2(8, size.y - 8), footer, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, 13, Color(1, 1, 1, 0.7))
	if ticked:
		var at := Vector2(size.x - 24, NAME_BAR + 14)
		draw_polyline(PackedVector2Array([at, at + Vector2(6, 8), at + Vector2(16, -6)]), Color("5ff08a"), 4.0, true)


## Cards that can't change during a run have a small padlock.
func _draw_padlock(at: Vector2) -> void:
	if GameSettings.TOWER_CARDS[id].has("locked"):
		draw_arc(at + Vector2(0, -2), 4.0, PI, TAU, 12, Color(1, 1, 1, 0.8), 2.0, true)
		draw_rect(Rect2(at + Vector2(-6, -2), Vector2(12, 9)), Color(1, 1, 1, 0.8))


func _draw_star(at: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(-PI / 2 + TAU * i / 10) * (6.0 if i % 2 == 0 else 2.6))
	draw_colored_polygon(points, Color.WHITE)

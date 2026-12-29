class_name TowerCard
extends Button
## One card on The Tower's Cards screen, drawn in code: its name, a picture on
## a glowing panel, and its stars. The copies you have go underneath when
## there's a `foot`. One you haven't found shows a lock.

const NAME_BAR := 26.0
const STAR_BAR := 38.0
# The colour behind each picture: pink for hitting, blue for lasting, gold for money.
const FACES := {"pink": Color("e0126b"), "blue": Color("08b4d6"), "gold": Color("d99a14")}
const PINK_CARDS := ["keen_edge", "quick_hands", "spyglass", "weak_spots", "deep_pockets", "mine_stun", "death_ray", "berserker", "ultimate_crit", "area_of_effect", "demon_mode", "nuke"]
const GOLD_CARDS := ["treasure_map", "critical_coin", "wave_skip", "intro_sprint", "free_upgrades", "wave_accelerator", "package_chance"]

var id := ""
var level := 0
var foot := 0.0 # room under the card for the copies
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
	picture.offset_left = 10
	picture.offset_right = -10
	picture.offset_top = NAME_BAR + 10.0
	picture.offset_bottom = -STAR_BAR - foot - 8.0
	if card == "":
		picture.hide()
		tooltip_text = "An empty slot. Pick a card from your inventory."
		queue_redraw()
		return
	var info: Dictionary = GameSettings.TOWER_CARDS[card]
	picture.show()
	picture.show_kind(info["icon"] if level > 0 else "lock")
	picture.colour = Color.WHITE
	if level == 0:
		picture.offset_top = 34
		picture.offset_bottom = -34 - foot
	tooltip_text = "%s (%s)\n%s" % [info["name"], GameSettings.TOWER_CARD_RARITIES[info["rarity"]]["name"], about()]
	if level == 0:
		pass
	elif level < GameSettings.TOWER_CARD_COPIES.size():
		# Copies count from zero again after each star, like the first star's 1 of 3.
		var from: int = GameSettings.TOWER_CARD_COPIES[level - 1] if level > 1 else 0
		footer = "%d/%d" % [progress.copies[card] - from, GameSettings.TOWER_CARD_COPIES[level] - from]
	else:
		footer = "Top"
	queue_redraw()


## What it does, and how to find it if you haven't.
func about() -> String:
	var info: Dictionary = GameSettings.TOWER_CARDS[id]
	var text: String = info["tip"]
	if info.has("locked"):
		text += " Padlocked: it can't be put on or taken off during a run."
	if level == 0:
		text += "\nNot found yet"
		if info.has("needs_wave"):
			text += ". Joins the draw at wave %d on any tier" % info["needs_wave"]
		if info.has("needs_unlock"):
			text += ". Joins the draw when you unlock %s" % GameSettings.TOWER_UNLOCKS[info["needs_unlock"]]["name"].trim_suffix(" upgrades")
		if info.has("needs_weapon"):
			text += ". Joins the draw when you own %s" % GameSettings.TOWER_ULTIMATES[info["needs_weapon"]]["name"]
		text += "."
	return text


func _draw() -> void:
	var card := Rect2(Vector2(3, 3), size - Vector2(6, 6 + foot))
	var edge := TowerUI.EDGE
	if level > 0 and GameSettings.TOWER_CARDS[id]["rarity"] != "common":
		edge = GameSettings.TOWER_CARD_RARITIES[GameSettings.TOWER_CARDS[id]["rarity"]]["colour"]
	var style := TowerUI.box(TowerUI.TILE.lightened(0.1 if is_hovered() else 0.0), edge, 0, Color(edge if edge != TowerUI.EDGE else TowerUI.GLOW, 0.5))
	style.set_corner_radius_all(7)
	style.shadow_size = 4
	draw_style_box(style, card)
	var font := get_theme_default_font()
	if id == "":
		draw_string(font, card.position + Vector2(0, card.size.y / 2 + 6), "Empty", HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 16, Color(1, 1, 1, 0.35))
		return
	if level == 0:
		return
	var right := card.end.x - 2
	var name_size := 14
	while name_size > 9 and font.get_string_size(GameSettings.TOWER_CARDS[id]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > card.size.x - 8:
		name_size -= 1
	draw_rect(Rect2(card.position + Vector2(2, 2), Vector2(card.size.x - 4, NAME_BAR - 2)), TowerUI.CELL_FILL.darkened(0.2))
	draw_string(font, card.position + Vector2(4, 18), GameSettings.TOWER_CARDS[id]["name"], HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 8, name_size, Color.WHITE)
	var top := card.position.y + NAME_BAR
	var bottom := card.end.y - STAR_BAR
	var face: Color = FACES["pink" if PINK_CARDS.has(id) else "gold" if GOLD_CARDS.has(id) else "blue"]
	_draw_face(Rect2(card.position.x + 2, top, card.size.x - 4, bottom - top), face)
	for y: float in [top, bottom]:
		draw_rect(Rect2(card.position.x + 1, y - 1, card.size.x - 2, 2.5), edge)
	_draw_padlock(Vector2(card.position.x + 14, top + 16))
	var gap := minf(19.0, (card.size.x - 16) / maxf(1.0, level))
	for i in level:
		_draw_star(Vector2(card.position.x + 15 + i * gap, bottom + STAR_BAR / 2.0))
	if foot > 0.0:
		draw_string(font, Vector2(0, size.y - 6), footer, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color.WHITE)
	if ticked:
		var at := Vector2(right - 20, card.end.y - 4)
		var tick := PackedVector2Array([at, at + Vector2(9, 9), at + Vector2(24, -10)])
		draw_polyline(tick, Color("0b3a18"), 10.0, true)
		draw_polyline(tick, Color("43e86a"), 6.0, true)


## A panel that's dark in the middle and glows at the edges.
func _draw_face(area: Rect2, face: Color) -> void:
	var dark := face.darkened(0.72)
	var bright := face.darkened(0.12)
	var middle := area.get_center()
	var corners := [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	for i in 4:
		draw_polygon(PackedVector2Array([middle, corners[i], corners[(i + 1) % 4]]), PackedColorArray([dark, bright, bright]))


## Cards that can't change during a run have a small padlock.
func _draw_padlock(at: Vector2) -> void:
	if GameSettings.TOWER_CARDS[id].has("locked"):
		draw_arc(at + Vector2(0, -2), 4.0, PI, TAU, 12, Color(1, 1, 1, 0.8), 2.0, true)
		draw_rect(Rect2(at + Vector2(-6, -2), Vector2(12, 9)), Color(1, 1, 1, 0.8))


func _draw_star(at: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(-PI / 2 + TAU * i / 10) * (10.0 if i % 2 == 0 else 4.4))
	draw_colored_polygon(points, Color.WHITE)

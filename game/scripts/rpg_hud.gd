extends Control
## Game 7, Lanternmoor: the bars in the bottom right corner (HP, MP, TP and
## gear durability), with level, XP and coins. Drawn in code. The numbers slide
## to their new values instead of jumping.

const HP_BAR := Rect2(694, 596, 330, 20)
const LOW := Color("d8402f")

var hero: RpgHero
## Set during a battle's playback, so the bars follow each step. Otherwise empty.
var override := {}

var _shown := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func value(id: String) -> int:
	return int(override.get(id, hero.get(id)))


## Jump straight to the real values, e.g. after loading.
func snap() -> void:
	for id in ["hp", "mp", "tp", "gear"]:
		_shown[id] = float(value(id))


func _process(delta: float) -> void:
	if hero == null or not is_visible_in_tree():
		return
	for id in ["hp", "mp", "tp", "gear"]:
		var now := float(value(id))
		var before: float = _shown.get(id, now)
		_shown[id] = move_toward(before, now, maxf(20.0, absf(now - before) * 6.0) * delta)
	queue_redraw()


func _draw() -> void:
	if hero == null or _shown.is_empty():
		return
	# A soft dark sweep behind the bars, so they read over any background.
	var clear := Color(0.05, 0.04, 0.08, 0.0)
	var dark := Color(0.05, 0.04, 0.08, 0.82)
	draw_polygon(PackedVector2Array([Vector2(780, 545), Vector2(1280, 545), Vector2(1280, 720), Vector2(780, 720)]), PackedColorArray([clear, clear, dark, dark]))
	draw_polygon(PackedVector2Array([Vector2(560, 720), Vector2(780, 545), Vector2(780, 720)]), PackedColorArray([clear, clear, dark]))

	var hp := roundi(_shown["hp"])
	_words("HP", Vector2(700, 588), 30, RpgUi.PAPER)
	_number("%d" % hp, hero.max_hp(), Vector2(1020, 588), 38, RpgUi.PAPER if hp > hero.max_hp() * 0.3 else Color("ff8a70"))
	_bar(HP_BAR, _shown["hp"] / hero.max_hp(), LOW, Color("f79a3c"))
	_ends(HP_BAR)

	_small("MP", _shown["mp"], hero.max_mp(), Rect2(694, 668, 140, 5), Color("5aa9f0"))
	_small("TP", _shown["tp"], GameSettings.RPG_TP_MAX, Rect2(862, 668, 140, 5), Color("5fd08a"))
	var gear_colour := Color("e0c27c") if _shown["gear"] > GameSettings.RPG_GEAR_WORN else Color("f07a5a")
	_small("Gear", _shown["gear"], GameSettings.RPG_GEAR_MAX, Rect2(1030, 668, 210, 5), gear_colour)

	_words("Level %d" % hero.level, Vector2(1064, 588), 27, RpgUi.GOLD)
	_right("%d coins" % hero.coins, Vector2(1240, 588), 22, RpgUi.GOLD)
	_bar(Rect2(1064, 600, 176, 10), float(hero.xp) / GameSettings.rpg_xp_needed(hero.level), Color("8f79d8"), Color("cdb8ff"))
	_words("XP %d / %d" % [hero.xp, GameSettings.rpg_xp_needed(hero.level)], Vector2(1064, 630), 17, RpgUi.SOFT)


func _small(title: String, now: float, most: int, line: Rect2, colour: Color) -> void:
	_words(title, line.position + Vector2(2, -7), 22, RpgUi.PAPER)
	_number("%d" % roundi(now), most, Vector2(line.end.x, line.position.y - 7), 26, colour.lightened(0.35))
	draw_rect(line.grow(1), RpgUi.INK)
	draw_rect(Rect2(line.position, Vector2(line.size.x * clampf(now / most, 0, 1), line.size.y)), colour)
	for x in [line.position.x - 7, line.end.x + 7]:
		_diamond(Vector2(x, line.get_center().y), 5, RpgUi.BRONZE)


func _bar(rect: Rect2, share: float, from: Color, to: Color) -> void:
	draw_rect(rect.grow(3), RpgUi.BRONZE)
	draw_rect(rect.grow(1), RpgUi.INK)
	var width := rect.size.x * clampf(share, 0.0, 1.0)
	if width < 1.0:
		return
	var end := from.lerp(to, clampf(share, 0.0, 1.0))
	var a := rect.position
	draw_polygon(PackedVector2Array([a, a + Vector2(width, 0), a + Vector2(width, rect.size.y), a + Vector2(0, rect.size.y)]), PackedColorArray([from, end, end, from]))
	draw_rect(Rect2(a, Vector2(width, rect.size.y * 0.35)), Color(1, 1, 1, 0.22))


# The bronze points at each end of the HP bar.
func _ends(rect: Rect2) -> void:
	var middle := rect.get_center().y
	for side in [-1, 1]:
		var x: float = rect.position.x - 3 if side < 0 else rect.end.x + 3
		var points := PackedVector2Array([Vector2(x, middle - 15), Vector2(x + side * 11, middle - 7), Vector2(x + side * 28, middle), Vector2(x + side * 11, middle + 7), Vector2(x, middle + 15)])
		draw_colored_polygon(points, RpgUi.BRONZE)
		points.append(points[0])
		draw_polyline(points, RpgUi.INK, 2.0, true)
		_diamond(Vector2(x + side * 9, middle), 5, RpgUi.GOLD)


func _diamond(at: Vector2, size: float, colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)]), colour)


func _words(text: String, at: Vector2, size: int, colour: Color) -> void:
	draw_string_outline(RpgUi.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, RpgUi.INK)
	draw_string(RpgUi.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


## Words that end at `at`. Returns how wide they are.
func _right(text: String, at: Vector2, size: int, colour: Color) -> float:
	var width := RpgUi.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_words(text, at - Vector2(width, 0), size, colour)
	return width


# "96 / 120", with the second number smaller.
func _number(now: String, most: int, at: Vector2, size: int, colour: Color) -> void:
	var width := _right(" / %d" % most, at, roundi(size * 0.72), RpgUi.SOFT)
	_right(now, at - Vector2(width, 0), size, colour)

class_name RpgUi
extends RefCounted
## Game 7, Lanternmoor: the shared look of its boxes, buttons and words.

static var BODY := _font(preload("res://assets/fonts/alegreya_medium.woff2"))
static var BOLD := _font(preload("res://assets/fonts/alegreya_extrabold.woff2"))
const PAPER := Color("f6ecd6")
const SOFT := Color("c9c2b2")
const GOLD := Color("f6cf7a")
const BRONZE := Color("b98a5c")
const INK := Color("1a1720")
const PANEL := Color(0.09, 0.085, 0.12, 0.93)


# Alegreya's own numbers dip below the line; "lnum" asks for its upright ones.
static func _font(base: FontFile) -> FontVariation:
	var made := FontVariation.new()
	made.base_font = base
	made.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
	return made


static func label(text: String, size: int, colour := PAPER, bold := false) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_override("font", BOLD if bold else BODY)
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", colour)
	made.add_theme_color_override("font_outline_color", INK)
	made.add_theme_constant_override("outline_size", 5)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func box(fill := PANEL, border := BRONZE, margin := 18, width := 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(margin)
	return style


static func panel(at: Vector2, size: Vector2) -> PanelContainer:
	var made := PanelContainer.new()
	made.add_theme_stylebox_override("panel", box())
	made.position = at
	made.custom_minimum_size = size
	return made


static func button(text: String, action: Callable, size := 21) -> Button:
	var made := Button.new()
	made.text = text
	made.add_theme_font_override("font", BOLD)
	made.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		made.add_theme_color_override(state, PAPER)
	made.add_theme_color_override("font_disabled_color", Color(SOFT, 0.45))
	made.add_theme_constant_override("outline_size", 0)
	made.add_theme_stylebox_override("normal", _button_box(Color("2f2a38"), Color("6d5842")))
	made.add_theme_stylebox_override("hover", _button_box(Color("453c4c"), BRONZE))
	made.add_theme_stylebox_override("pressed", _button_box(Color("231f2b"), GOLD))
	made.add_theme_stylebox_override("disabled", _button_box(Color("211e28"), Color("3a3440")))
	var focus := _button_box(Color(0, 0, 0, 0), GOLD)
	focus.draw_center = false
	focus.set_border_width_all(3)
	made.add_theme_stylebox_override("focus", focus)
	made.pressed.connect(action)
	return made


static func _button_box(fill: Color, border: Color) -> StyleBoxFlat:
	var style := box(fill, border, 8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	return style

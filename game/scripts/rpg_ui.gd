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
const COPPER := Color("d58d55")
const SKY := Color("a9cdf7")
const BETTER := Color("8fe3a5")
const WORSE := Color("ff9a85")
const ART := "res://assets/images/rpg/ui/"
## The pictures in icons.svg, 5 across. Made by tools/art/make_rpg_menu_art.py.
const ICONS := ["tonic", "moonwater", "repair_kit", "flare", "mend", "sunder", "wardens_blade", "moor_falchion", "lantern_steel", "wardens_leathers",
	"studded_leathers", "waxed_coat", "swift_ribbon", "ember_ring", "moss_ward", "iron_band", "tusk_charm", "mission", "done", "coin",
	"clock", "place", "objective", "empty", "optimise"]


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
	made.add_theme_stylebox_override("panel", frame())
	made.position = at
	made.custom_minimum_size = size
	return made


## The see-through blue panel with a copper frame. Only its middle stretches.
static func frame(margin := 22) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(ART + "panel.svg")
	style.set_texture_margin_all(30)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.set_content_margin_all(margin)
	return style


static func icon(id: String, size := 40) -> TextureRect:
	var made := TextureRect.new()
	set_icon(made, id)
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.custom_minimum_size = Vector2(size, size)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func set_icon(on: TextureRect, id: String) -> void:
	var at := ICONS.find(id)
	var picture := AtlasTexture.new()
	picture.atlas = load(ART + "icons.svg")
	picture.region = Rect2((at % 5) * 64, floori(at / 5.0) * 64, 64, 64)
	picture.filter_clip = true
	on.texture = picture


## A banner that comes out of the left edge of the screen: the main menu's buttons.
static func banner(text: String, action: Callable) -> Button:
	var made := button(text, action, 27)
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state: Array in [["normal", "button"], ["hover", "button_lit"], ["pressed", "button_lit"], ["hover_pressed", "button_lit"], ["focus", "button_lit"], ["disabled", "button_off"]]:
		var style := StyleBoxTexture.new()
		style.texture = load(ART + state[1] + ".svg")
		style.texture_margin_left = 10
		style.texture_margin_right = 62
		style.content_margin_left = 26
		style.content_margin_right = 62
		made.add_theme_stylebox_override(state[0], style)
	return made


## One line of a list: a picture, words, and something at the right-hand end.
## The labels are children called "Name" and "End".
static func row(picture: String, text: String, end: String, action: Callable, size := 21) -> Button:
	var made := button("", action)
	for state: Array in [["normal", Color("16294a"), Color("3f5b86")], ["hover", Color("2b4f8d"), COPPER], ["pressed", Color("1b3767"), GOLD], ["disabled", Color("152035"), Color("2c3a54")]]:
		made.add_theme_stylebox_override(state[0], _button_box(Color(state[1], 0.85), state[2]))
	var lit := _button_box(Color(Color("3d6fbd"), 0.55), GOLD)
	made.add_theme_stylebox_override("focus", lit)
	made.custom_minimum_size = Vector2(0, 50)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 9 if picture != "" else 16
	line.offset_right = -14
	made.add_child(line)
	if picture != "":
		line.add_child(icon(picture, 38))
	var name_label := label(text, size)
	name_label.name = "Name"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(name_label)
	var end_label := label(end, size, GOLD, true)
	end_label.name = "End"
	line.add_child(end_label)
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
	made.add_theme_stylebox_override("normal", _button_box(Color("1c315c"), Color("8a6346")))
	made.add_theme_stylebox_override("hover", _button_box(Color("2f5292"), COPPER))
	made.add_theme_stylebox_override("pressed", _button_box(Color("142447"), GOLD))
	made.add_theme_stylebox_override("disabled", _button_box(Color("1a2236"), Color("3c465c")))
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

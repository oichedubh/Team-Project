class_name TowerUI
extends RefCounted
## The Tower's shared look: its colours, sizes and font, and the boxes every
## screen is made from. The game is drawn as a tall phone-shaped screen, WIDTH
## wide, in the middle of the window.

const WIDTH := 540.0
const HEIGHT := 960.0 # at least; a taller window gets a taller screen
const HEADER_HEIGHT := 92.0
const NAV_HEIGHT := 76.0
const MARGIN := 14.0
const GAP := 8.0
const INSIDE := WIDTH - MARGIN * 2.0 # the width that content has

const HEADER := Color("363076")
const STRIP := Color("5950ad")
const BODY := Color("1a172c")
const BODY_LIGHT := Color("252049")
const NIGHT := Color("060511") # behind a run
const NAV := Color("080611")
const NAV_ICON := Color("3d3473")
const LILAC := Color("a99cff")
const TILE := Color("202052")
const POPUP := Color("141335")
const EDGE := Color("d6fff4") # the nearly white edge of most boxes
const GLOW := Color("25c7ae")
const DARK_TILE := Color("0b0a1a")
const DARK_EDGE := Color("4a5a5e")
const CELL_EDGE := Color("1c78d2")
const CELL_FILL := Color("123a5d")
const RED_TILE := Color("21112c")
const RED_EDGE := Color("e07c70")
const TEAL := Color("17e0b4") # health and progress bars
const PURPLE := Color("c04dff")
const PINK := Color("ff2e6e")
const BLUE := Color("2aa8ff")
const LIME := Color("8dff2a")

## The project's theme with this game's font, scroll bars and tooltips.
static func theme() -> Theme:
	var made: Theme = load("res://ui/theme.tres").duplicate()
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/exo2.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	made.default_font = font
	made.set_constant("outline_size", "Button", 0)
	made.set_color("font_color", "Button", Color.WHITE)
	made.set_color("font_hover_color", "Button", Color.WHITE)
	for bar in ["VScrollBar", "HScrollBar"]:
		for part in [["scroll", 0.0], ["grabber", 0.35], ["grabber_highlight", 0.6], ["grabber_pressed", 0.8]]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color(1, 1, 1, part[1])
			style.set_corner_radius_all(2)
			style.set_content_margin_all(2)
			made.set_stylebox(part[0], bar, style)
	var tip := box(POPUP, EDGE, 10)
	made.set_stylebox("panel", "TooltipPanel", tip)
	made.set_font_size("font_size", "TooltipLabel", 16)
	return made


## A square-cornered box with a bright edge and a soft glow round it.
static func box(fill: Color, edge: Color, margin := 8, glow := Color(GLOW, 0.4)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_content_margin_all(margin)
	style.shadow_color = glow
	style.shadow_size = 3
	return style


## No edge and no glow.
static func flat(fill: Color, margin := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_content_margin_all(margin)
	return style


## The look of a button in its three states.
static func dress(button: Button, normal: StyleBox, hover: StyleBox, pressed: StyleBox) -> void:
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)


static func neon(button: Button, colour: Color, lit := 1.0, margin := 6.0) -> void:
	dress(button, TowerNeon.new(colour, lit, 0.05, margin), TowerNeon.new(colour, 1.0, 0.25, margin), TowerNeon.new(colour, 1.0, 0.45, margin))


static func tile(button: Button, fill: Color, edge: Color, margin := 8) -> void:
	var glow := Color(edge, 0.3) if edge != EDGE else Color(GLOW, 0.4)
	dress(button, box(fill, edge, margin, glow), box(fill.lightened(0.12), edge.lightened(0.3), margin, glow), box(fill.darkened(0.25), edge, margin, glow))


## Only dresses the button again when its look has changed.
static func tile_if_new(button: Button, fill: Color, edge: Color, margin := 8) -> void:
	var look := [fill, edge]
	if button.get_meta("look", []) != look:
		button.set_meta("look", look)
		tile(button, fill, edge, margin)


static func neon_if_new(button: Button, colour: Color, lit := 1.0) -> void:
	var look := [colour, lit]
	if button.get_meta("look", []) != look:
		button.set_meta("look", look)
		neon(button, colour, lit)


## Fills its parent, leaving this much at each side.
static func fill(control: Control, left := 0.0, top := 0.0, right := 0.0, bottom := 0.0) -> void:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = left
	control.offset_top = top
	control.offset_right = -right
	control.offset_bottom = -bottom


## Centres a picture or a box on a button, without it catching the mouse.
static func put_on(button: Control, what: Control) -> void:
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	what.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(what)
	button.add_child(centre)

class_name ItemCell
extends Button
## One square in the equipment screen: a worn gear slot, an inventory item
## or a bag. Shows a picture with a rarity-coloured border, an optional
## green "better" / red "worse" arrow, a small number in the corner, and a
## big tooltip on hover. Left-click is the normal `pressed` signal;
## right-click sends `right_clicked`.

signal right_clicked

const EMPTY_BORDER := Color(0.42, 0.4, 0.45)
const BACKGROUND := Color(0.13, 0.12, 0.18)

## The item shown ({} = none). Used for the tooltip.
var item: Dictionary = {}
## 1 = green up arrow (an upgrade), -1 = red down arrow, 0 = none.
var arrow := 0
## Tooltip used when there's no item (e.g. "Helm (empty)").
var plain_tooltip := ""
## Extra line at the bottom of an item's tooltip, e.g. what clicking does.
var hint := ""

var _badge := Label.new()


func _init(cell_size := 56) -> void:
	custom_minimum_size = Vector2(cell_size, cell_size)
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	focus_mode = Control.FOCUS_ALL # so a controller can move onto it (see controller.gd)
	_badge.add_theme_font_size_override("font_size", 14)
	_badge.add_theme_color_override("font_color", Color(0.55, 1, 0.45))
	_badge.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15))
	_badge.add_theme_constant_override("outline_size", 4)
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_badge.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_badge.offset_right = -4
	_badge.offset_bottom = -1
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge)
	set_border(EMPTY_BORDER)


func set_border(colour: Color) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = BACKGROUND.lightened(0.12) if state == "hover" else BACKGROUND
		style.border_color = colour.lightened(0.25) if state == "hover" else colour
		style.set_border_width_all(3)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(6)
		add_theme_stylebox_override(state, style)


## Shows an item (or an empty slot, with a faded picture if given).
func show_item(new_item: Dictionary, empty_picture: Texture2D = null) -> void:
	item = new_item
	if item.is_empty():
		icon = empty_picture
		modulate_icon(Color(1, 1, 1, 0.25))
		set_border(EMPTY_BORDER)
	else:
		icon = load(GameSettings.gear_icon(item["type"]))
		modulate_icon(Color.WHITE)
		set_border(GameSettings.GEAR_RARITIES[item["rarity"]]["colour"])
	tooltip_text = " " # any text makes Godot ask for the custom tooltip below
	queue_redraw()


func modulate_icon(colour: Color) -> void:
	add_theme_color_override("icon_normal_color", colour)
	add_theme_color_override("icon_hover_color", colour)
	add_theme_color_override("icon_pressed_color", colour)


func set_badge(text: String) -> void:
	_badge.text = text


func set_arrow(direction: int) -> void:
	arrow = direction
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		right_clicked.emit()
		accept_event()


func _draw() -> void:
	if arrow == 0:
		return
	# A small triangle in the top-right corner.
	var x := size.x - 14.0
	var points: PackedVector2Array
	if arrow > 0:
		points = PackedVector2Array([Vector2(x, 14), Vector2(x + 10, 14), Vector2(x + 5, 5)])
	else:
		points = PackedVector2Array([Vector2(x, 5), Vector2(x + 10, 5), Vector2(x + 5, 14)])
	var colour := Color(0.4, 0.95, 0.4) if arrow > 0 else Color(1, 0.45, 0.4)
	draw_colored_polygon(points, colour)
	draw_polyline(points + PackedVector2Array([points[0]]), Color(0.1, 0.08, 0.15), 1.5)


func _make_custom_tooltip(_for_text: String) -> Object:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.custom_minimum_size = Vector2(330, 0)
	label.add_theme_font_size_override("normal_font_size", 16)
	label.text = describe(item, hint) if not item.is_empty() else plain_tooltip
	return label


## The tooltip text for an item, in Godot's BBCode (like simple HTML tags).
static func describe(the_item: Dictionary, the_hint := "") -> String:
	var rarity: Dictionary = GameSettings.GEAR_RARITIES[the_item["rarity"]]
	var colour: String = rarity["colour"].to_html(false)
	var stat_colour := "ffb8a0" if the_item["stat"] == "power" else "8fd8ff"
	var kind := "%s %s" % [rarity["name"], GameSettings.gear_type_name(the_item["type"])]
	if the_item.has("weight"):
		kind += " - %s" % GameSettings.ARMOUR_WEIGHTS[the_item["weight"]]["name"]
	var lines := [
		"[center][font_size=24][color=#%s]%s[/color][/font_size]" % [colour, the_item["name"]],
		kind,
		"Item level %d" % the_item["wave"],
		"",
		"[color=#%s]+%s %s[/color]" % [stat_colour, GameSettings.format_number(the_item["amount"]), the_item["stat"].capitalize()],
	]
	# Armour's defences, in the order Armour, Evasion, Energy shield.
	var defences: Dictionary = the_item.get("defences", {})
	for defence in GameSettings.DEFENCE_BASES:
		if defences.has(defence):
			lines.append("[color=#8fd8ff]+%s %s[/color]" % [GameSettings.format_number(defences[defence]), GameSettings.DEFENCE_NAMES[defence]])
	if not the_item["attributes"].is_empty():
		lines.append("")
		lines.append("[color=#7fc8ff][lb]Attributes[rb][/color][/center]")
		for attribute in the_item["attributes"]:
			var tier: int = attribute["tier"]
			var tier_colour := "5fd068" if tier >= 7 else ("7fa8ff" if tier >= 4 else "a0a0a0")
			lines.append("[color=#%s][lb]%d/%d[rb][/color]   %s" % [tier_colour, tier, GameSettings.GEAR_MAX_TIER,
				GameSettings.attribute_text(attribute["id"], attribute["value"])])
		lines.append("[center]") # (after the left-aligned attributes)
	else:
		lines.append("")
	lines[-1] += "Sells for %s coins" % GameSettings.format_number(GameSettings.sell_price(the_item))
	if the_hint != "":
		lines.append("[color=#ffd86b]%s[/color]" % the_hint)
	return "\n".join(lines) + "[/center]"

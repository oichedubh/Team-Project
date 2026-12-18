extends ColorRect
## The menu down the left side of the screen. Its buttons come from
## GameSettings.MENU_ITEMS: ones with a screen open it, the rest show a lock
## and "coming soon". The button for what's on screen now is lit up.
## Only one screen (Character or Equipment) is open at a time; Combat closes
## them and goes back to the fight, which carries on behind them anyway.

const LOCK := preload("res://assets/images/icons/menu_lock.png")
const BUTTON_SIZE := Vector2(96, 62)
## The screens LB / RB (or Q / E) step through, in order down the menu.
const CYCLE := ["combat", "character", "equipment"]

@onready var equipment_menu: Control = $"../EquipmentMenu"
@onready var character_screen: Control = $"../CharacterScreen"
@onready var class_picker: Control = $"../ClassPicker"
@onready var pause_menu: Control = $"../PauseMenu"

var _buttons := {} # menu id -> Button
var _gear_badge := Label.new()


func _ready() -> void:
	var list := VBoxContainer.new()
	list.name = "List"
	list.position = Vector2(4, 4)
	list.add_theme_constant_override("separation", 1)
	add_child(list)
	for entry in GameSettings.MENU_ITEMS:
		var button := _make_button(entry)
		list.add_child(button)
		_buttons[entry["id"]] = button
	_buttons["equipment"].add_child(_gear_badge)
	_gear_badge.add_theme_font_size_override("font_size", 14)
	_gear_badge.add_theme_color_override("font_color", Color(0.55, 1, 0.45))
	_gear_badge.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15))
	_gear_badge.add_theme_constant_override("outline_size", 4)
	_gear_badge.position = Vector2(62, 2)
	_gear_badge.size = Vector2(30, 20)
	_gear_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gear_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for screen in [equipment_menu, character_screen]:
		screen.visibility_changed.connect(_refresh)
	Game.gear_changed.connect(_refresh)
	_refresh()


func _make_button(entry: Dictionary) -> Button:
	# A wooden button with its own icon and name inside, so ten fit down the side.
	var button := Button.new()
	button.name = entry["id"]
	button.tooltip_text = entry["tip"]
	button.custom_minimum_size = BUTTON_SIZE
	button.toggle_mode = true
	var locked: bool = entry["screen"] == ""
	var icon := TextureRect.new()
	icon.texture = load("res://assets/images/icons/menu_%s.png" % entry["id"])
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(32, 5)
	icon.size = Vector2(32, 32)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	var label := Label.new()
	label.text = entry["name"]
	label.position = Vector2(0, 36)
	label.size = Vector2(BUTTON_SIZE.x, 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_outline_color", Color(0.17, 0.14, 0.25))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	# Gold frame, shown on the button for what's on screen now.
	var frame := Panel.new()
	frame.name = "Lit"
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color(1, 0.84, 0.3)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", style)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.hide()
	button.add_child(frame)
	if locked:
		button.disabled = true
		icon.modulate = Color(1, 1, 1, 0.35)
		label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8, 0.6))
		var lock := TextureRect.new()
		lock.texture = LOCK
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.position = Vector2(68, 4)
		lock.size = Vector2(22, 22)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(lock)
	else:
		button.pressed.connect(open_screen.bind(entry["screen"]))
	return button


## Shows one screen: "combat", "character", "equipment", "class" or "settings".
func open_screen(screen: String) -> void:
	if screen in ["combat", "character", "equipment"]:
		if screen != "equipment":
			equipment_menu.close()
		if screen != "character":
			character_screen.close()
	match screen:
		"character": character_screen.open()
		"equipment": equipment_menu.open()
		"class": class_picker.open(false)
		"settings": pause_menu.open()
	_refresh()


# LB / RB on a controller (Q / E on the keyboard) step to the previous or
# next screen. Not while the pause menu, class picker or a pop-up is open.
func _unhandled_input(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed("menu_next"):
		step = 1
	elif event.is_action_pressed("menu_prev"):
		step = -1
	if step == 0 or get_tree().paused:
		return
	if Pad.active_screen() not in [null, equipment_menu, character_screen]:
		return
	var index := CYCLE.find(current_screen())
	open_screen(CYCLE[wrapi(index + step, 0, CYCLE.size())])
	get_viewport().set_input_as_handled()


## The screen on show now (for lighting up its button).
func current_screen() -> String:
	if equipment_menu.visible:
		return "equipment"
	if character_screen.visible:
		return "character"
	return "combat"


func _refresh() -> void:
	var current := current_screen()
	for id in _buttons:
		_buttons[id].set_pressed_no_signal(id == current)
		_buttons[id].get_node("Lit").visible = id == current
	_gear_badge.text = str(Game.inventory.size()) if not Game.inventory.is_empty() else ""

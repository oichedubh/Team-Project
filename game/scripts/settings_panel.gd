class_name SettingsPanel
extends Control
## The Settings window: Audio (music, sound effect and voice volumes), Display
## (screen size, full screen) and Controls (keyboard and controller buttons).
## Built in code; open it with SettingsPanel.open_on(parent). Changes save at
## once to user://settings.cfg (see prefs.gd). Works while the game is paused.

signal closed

var _tabs := TabContainer.new()
var _back := Button.new()
var _controls_list := GridContainer.new()
# While waiting for a key: the button that was clicked, and which column.
var _listening_button: Button
var _listening_action := ""
var _listening_kind := ""


## Makes the panel, adds it on top of `parent` and shows it.
static func open_on(parent: Node) -> SettingsPanel:
	var panel := SettingsPanel.new()
	parent.add_child(panel)
	return panel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pad_screen")
	position = Vector2.ZERO
	size = Vector2(GameSettings.WINDOW_SIZE)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.size = Vector2(GameSettings.WINDOW_SIZE)
	add_child(dim)

	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.13, 0.2, 0.97)
	style.border_color = Color(1, 0.84, 0.3, 0.7)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	card.add_theme_stylebox_override("panel", style)
	card.position = Vector2(290, 50)
	card.custom_minimum_size = Vector2(700, 620)
	add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var heading := Label.new()
	heading.text = "Settings"
	heading.add_theme_font_size_override("font_size", 34)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)

	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	_tabs.add_child(_make_audio_tab())
	_tabs.add_child(_make_display_tab())
	_tabs.add_child(_make_controls_tab())

	_back.text = "Back"
	_back.custom_minimum_size = Vector2(0, 50)
	_back.pressed.connect(close)
	box.add_child(_back)
	_tabs.get_tab_bar().grab_focus.call_deferred()


func close() -> void:
	_set_pad_enabled(true)
	closed.emit()
	queue_free()


## Controller B button (see the controller support's Pad autoload).
func pad_back() -> void:
	if _listening_button == null:
		close()


func pad_first_focus() -> Control:
	return _tabs.get_tab_bar()


func _unhandled_input(event: InputEvent) -> void:
	if _listening_button == null and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


# --- Audio ---

func _make_audio_tab() -> Control:
	var grid := _make_tab("Audio", 3)
	for id in Prefs.VOLUMES:
		_add_label(grid, Prefs.VOLUMES[id]["name"])
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.value = Prefs.volume(id)
		slider.custom_minimum_size = Vector2(330, 32)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(slider)
		var amount := _add_label(grid, "%d%%" % slider.value)
		amount.custom_minimum_size = Vector2(70, 0)
		slider.value_changed.connect(func(value: float) -> void:
			Prefs.set_volume(id, int(value))
			amount.text = "%d%%" % value
			if id == "effects":
				Sound.play("coin_clink")) # a sample so you hear the new level
	return grid.get_parent()


# --- Display ---

func _make_display_tab() -> Control:
	var grid := _make_tab("Display", 2)
	_add_label(grid, "Window size")
	var sizes := OptionButton.new()
	for size_option in Prefs.RESOLUTIONS:
		sizes.add_item("%d × %d" % [size_option.x, size_option.y])
	sizes.selected = Prefs.RESOLUTIONS.find(Prefs.resolution())
	sizes.custom_minimum_size = Vector2(300, 46)
	sizes.item_selected.connect(func(index: int) -> void:
		Prefs.set_resolution(Prefs.RESOLUTIONS[index]))
	grid.add_child(sizes)

	_add_label(grid, "Full screen")
	var fullscreen := CheckButton.new()
	fullscreen.button_pressed = Prefs.fullscreen()
	fullscreen.toggled.connect(func(on: bool) -> void:
		Prefs.set_fullscreen(on)
		sizes.disabled = on)
	sizes.disabled = fullscreen.button_pressed
	grid.add_child(fullscreen)

	_add_label(grid, "The Tower: ask before big purchases")
	var asks := CheckButton.new()
	asks.name = "AskFirst"
	asks.tooltip_text = "Asks first when something costs %d gems or %d stones, or more" % [GameSettings.TOWER_ASK_FROM["gems"], GameSettings.TOWER_ASK_FROM["stones"]]
	asks.button_pressed = str(Prefs.get_value(GameSettings.TOWER_ASK_KEY, true)) == "true"
	asks.toggled.connect(func(on: bool) -> void:
		Prefs.set_value(GameSettings.TOWER_ASK_KEY, on))
	grid.add_child(asks)
	return grid.get_parent()


# --- Controls (key bindings) ---

func _make_controls_tab() -> Control:
	var page := VBoxContainer.new()
	page.name = "Controls"
	page.add_theme_constant_override("separation", 10)
	var help := Label.new()
	help.text = "Click a button, then press the new key or controller button."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(help)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_controls_list.columns = 3
	_controls_list.add_theme_constant_override("h_separation", 16)
	_controls_list.add_theme_constant_override("v_separation", 8)
	_controls_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_controls_list)
	_fill_controls()

	var reset := Button.new()
	reset.text = "Reset to defaults"
	reset.custom_minimum_size = Vector2(0, 44)
	reset.pressed.connect(func() -> void:
		Prefs.reset_keybinds()
		_fill_controls())
	page.add_child(reset)
	_wrap_in_margin(page)
	return page.get_parent()


func _fill_controls() -> void:
	_listening_button = null
	for child in _controls_list.get_children():
		_controls_list.remove_child(child)
		child.queue_free()
	for heading in ["Action", "Keyboard", "Controller"]:
		var label := _add_label(_controls_list, heading)
		label.add_theme_color_override("font_color", Color(1, 0.84, 0.3))
	for action in Prefs.rebindable_actions():
		var name_label := _add_label(_controls_list, Prefs.REBINDABLE_ACTIONS[action])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for kind in ["keyboard", "controller"]:
			var button := Button.new()
			button.custom_minimum_size = Vector2(180, 40)
			button.text = Prefs.event_name(Prefs.binding(action, kind))
			button.pressed.connect(_start_listening.bind(button, action, kind))
			_controls_list.add_child(button)


func _start_listening(button: Button, action: String, kind: String) -> void:
	if _listening_button:
		_listening_button.text = Prefs.event_name(Prefs.binding(_listening_action, _listening_kind))
	_listening_button = button
	_listening_action = action
	_listening_kind = kind
	button.text = "Press a key…" if kind == "keyboard" else "Press a button…"
	_set_pad_enabled(false)


# Catches the next key or controller button while a binding button waits.
# A mouse click cancels.
func _input(event: InputEvent) -> void:
	if _listening_button == null or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton:
		_listening_button.text = Prefs.event_name(Prefs.binding(_listening_action, _listening_kind))
		_listening_button = null
		_set_pad_enabled(true)
		return
	if event is InputEventJoypadMotion and absf(event.axis_value) < 0.6:
		return # ignore a stick that's only drifting
	if not Prefs.is_kind(event, _listening_kind):
		return
	var new_event: InputEvent = event.duplicate()
	if new_event is InputEventKey:
		new_event.keycode = KEY_NONE # bind by key position, like the game's defaults
		new_event.unicode = 0
	if new_event is InputEventJoypadMotion:
		new_event.axis_value = signf(new_event.axis_value)
	new_event.device = -1 # any controller
	Prefs.rebind(_listening_action, _listening_kind, new_event)
	_listening_button.text = Prefs.event_name(new_event)
	_listening_button = null
	get_viewport().set_input_as_handled()
	_set_pad_enabled.call_deferred(true) # after this press, so it doesn't also move focus


# The controller support (Pad autoload, if this build has it) moves focus with
# arrows and the d-pad; it's paused while waiting for a new binding.
func _set_pad_enabled(on: bool) -> void:
	var pad := get_node_or_null("/root/Pad")
	if pad and "enabled" in pad:
		pad.enabled = on


# --- Helpers ---

func _make_tab(tab_name: String, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 18)
	var margin := _wrap_in_margin(grid)
	margin.name = tab_name
	return grid


func _wrap_in_margin(node: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	if node.name != "":
		margin.name = node.name
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.add_child(node)
	return margin


func _add_label(parent: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(label)
	return label

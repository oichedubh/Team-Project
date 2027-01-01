extends RpgPage
## Game 7, Lanternmoor: the Option screen, with the keyboard and gamepad
## controls. Everything here is kept in Prefs (user://settings.cfg); the two
## volumes are the same ones as on the start menu's Settings.

const SWITCHES := {
	"rpg_always_dash": ["Always dash", false, "On: she runs, and holding the dash button walks. Off: the other way round."],
	"rpg_command_memory": ["Command memory", false, "On: battle menus start on what you picked last time."],
	"rpg_light_effects": ["Light effects", true, "Lamps that glow and flicker, and bright flashes in battle."],
}
const PAD_ACTIONS := ["rpg_talk", "rpg_dash", "rpg_menu"] # walking is always the stick and d-pad
const LISTEN_TIME := 6.0 # seconds to press something before it gives up
# Always do their own job, so they can't be given another.
const FIXED_KEYS := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
const FIXED_BUTTONS := [JOY_BUTTON_START, JOY_BUTTON_GUIDE, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]

var title: Label
var rows: GridContainer
var about: Label
var controls := "" # "keyboard" or "controller" while changing those

var _listening := "" # the action waiting for a press
var _waited := 0.0


## Is this switch on?
static func on(id: String) -> bool:
	return bool(Prefs.get_value(id, SWITCHES[id][1]))


func build() -> void:
	title = heading("Option")
	rows = list(Rect2(LEFT + 40, 84, WIDTH - 80, 508))
	about = words("", 21)
	about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel(Rect2(LEFT + 40, 604, WIDTH - 80, 86)).add_child(about)


func open() -> void:
	_listening = ""
	_show_options(0)


func back() -> bool:
	if controls == "":
		return false
	_show_options(5 if controls == "keyboard" else 6)
	return true


func _show_options(lit: int) -> void:
	controls = ""
	title.text = "Option"
	empty(rows)
	for id: String in SWITCHES:
		var button := _add(SWITCHES[id][0], "On" if on(id) else "Off", SWITCHES[id][2], Callable())
		button.pressed.connect(_flip.bind(id, button))
	_add_volume("music", "Music volume")
	_add_volume("effects", "Sound volume")
	_add("Keyboard controls", "Change", "Pick your own keys.", _show_controls.bind("keyboard", 0))
	_add("Gamepad controls", "Change", "Pick your own buttons.", _show_controls.bind("controller", 0))
	_light(lit)


func _add(text: String, end: String, help: String, action: Callable) -> Button:
	var button := add_row(rows, RpgUi.row("", text, end, action if action.is_valid() else func() -> void: pass, 24))
	button.custom_minimum_size.y = 56
	button.focus_entered.connect(func() -> void: about.text = help)
	return button


# A row can be a button or a volume slider.
func _light(which: int) -> void:
	var row := rows.get_child(which)
	(row if row is Button else row.find_children("*", "HSlider", true, false)[0]).grab_focus()


func _flip(id: String, button: Button) -> void:
	Prefs.set_value(id, not on(id))
	button.find_child("End", true, false).text = "On" if on(id) else "Off"
	Sound.play("tower_select")
	menu.options_changed.emit()


func _add_volume(id: String, text: String) -> void:
	var box := PanelContainer.new()
	box.custom_minimum_size.y = 56
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(box)
	var plain := RpgUi.box(Color(Color("16294a"), 0.85), Color("3f5b86"), 9)
	var lit := RpgUi.box(Color(Color("2b4f8d"), 0.9), RpgUi.GOLD, 9)
	plain.content_margin_right = 14
	lit.content_margin_right = 14
	box.add_theme_stylebox_override("panel", plain)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	box.add_child(line)
	var name_label := RpgUi.label(text, 24)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	var slider := HSlider.new()
	slider.name = id
	slider.step = 5
	slider.custom_minimum_size = Vector2(270, 30)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.add_theme_stylebox_override("slider", RpgUi.box(RpgUi.INK, RpgUi.COPPER, 4, 1))
	slider.add_theme_stylebox_override("grabber_area", RpgUi.box(Color("5b82cf"), RpgUi.COPPER, 4, 1))
	slider.add_theme_stylebox_override("grabber_area_highlight", RpgUi.box(Color("8fb6ff"), RpgUi.GOLD, 4, 1))
	line.add_child(slider)
	var number := RpgUi.label("", 24, RpgUi.GOLD, true)
	number.custom_minimum_size.x = 62
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(number)
	slider.value = Prefs.volume(id)
	number.text = "%d%%" % Prefs.volume(id)
	slider.value_changed.connect(func(percent: float) -> void:
		Prefs.set_volume(id, int(percent))
		number.text = "%d%%" % int(percent)
		if id == "effects":
			Sound.play("coin_clink"))
	slider.mouse_entered.connect(slider.grab_focus)
	slider.focus_entered.connect(func() -> void:
		box.add_theme_stylebox_override("panel", lit)
		about.text = "Left and right to change it. This is the same volume as in the start menu's Settings.")
	slider.focus_exited.connect(func() -> void: box.add_theme_stylebox_override("panel", plain))


# --- Controls ---

func _show_controls(kind: String, lit: int) -> void:
	controls = kind
	var keys := kind == "keyboard"
	title.text = "Keyboard controls" if keys else "Gamepad controls"
	var help := "Press it, then press the new key. The arrow keys, Enter and Esc always work too." if keys \
		else "Press it, then press the new button. Walk with the left stick or the d-pad; Start always opens the menu."
	empty(rows)
	for action: String in (Prefs.RPG_ACTIONS.keys() if keys else PAD_ACTIONS):
		_add(Prefs.RPG_ACTIONS[action], Prefs.event_name(Prefs.binding(action, kind)), help, _listen.bind(action))
	_add("Put them all back", "", "Back to how the game came, for keyboard and gamepad.", _reset)
	_light(lit)


func _reset() -> void:
	Prefs.reset_keybinds(Prefs.RPG_ACTIONS.keys())
	Sound.play("tower_select")
	_show_controls(controls, rows.get_child_count() - 1)


func _actions() -> Array:
	return Prefs.RPG_ACTIONS.keys() if controls == "keyboard" else PAD_ACTIONS


func _listen(action: String) -> void:
	_listening = action
	_waited = 0.0
	Pad.enabled = false # so the press isn't taken as moving round the menu
	rows.get_child(_actions().find(action)).find_child("End", true, false).text = "..."
	about.text = "Press the new %s for \"%s\". Esc cancels." % ["key" if controls == "keyboard" else "button", Prefs.RPG_ACTIONS[action]]


func _process(delta: float) -> void:
	if _listening != "":
		_waited += delta
		if _waited > LISTEN_TIME: # so a player with only a gamepad isn't stuck
			_stop_listening("Nothing pressed, so nothing changed.")


func _stop_listening(say := "") -> void:
	var which := _actions().find(_listening)
	_listening = ""
	Pad.enabled = true
	_show_controls(controls, which)
	if say != "":
		about.text = say


func _input(event: InputEvent) -> void:
	if _listening == "" or not is_visible_in_tree() or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion:
		if event.axis < JOY_AXIS_TRIGGER_LEFT or event.axis_value < 0.6:
			return # the sticks are for walking; only the triggers count
	elif not event.pressed or event.is_echo():
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		_stop_listening("Nothing changed.")
	elif Prefs.is_kind(event, controls):
		take(event)


## Gives the action being changed this key or button. If another one has it
## already, they swap.
func take(event: InputEvent) -> void:
	var made: InputEvent
	if event is InputEventKey:
		if event.physical_keycode in FIXED_KEYS:
			return _stop_listening("%s already has a job of its own. Try another key." % Prefs.event_name(event))
		made = InputEventKey.new()
		made.physical_keycode = event.physical_keycode
	elif event is InputEventJoypadButton:
		if event.button_index in FIXED_BUTTONS or (event.button_index == JOY_BUTTON_A and _listening != "rpg_talk"):
			return _stop_listening("%s already has a job of its own. Try another button." % Prefs.event_name(event))
		made = InputEventJoypadButton.new()
		made.button_index = event.button_index
	else:
		made = InputEventJoypadMotion.new()
		made.axis = event.axis
		made.axis_value = 1.0
	made.device = -1 # any keyboard or gamepad
	var old := Prefs.binding(_listening, controls)
	var say := ""
	for other: String in _actions():
		var theirs := Prefs.binding(other, controls)
		if other != _listening and theirs and Prefs.event_name(theirs) == Prefs.event_name(made):
			if old is InputEventJoypadButton and old.button_index == JOY_BUTTON_A:
				return _stop_listening("%s is already used for \"%s\"." % [Prefs.event_name(made), Prefs.RPG_ACTIONS[other]])
			Prefs.rebind(other, controls, old)
			say = "\"%s\" had that one, so they've swapped." % Prefs.RPG_ACTIONS[other]
	Prefs.rebind(_listening, controls, made)
	_stop_listening(say)

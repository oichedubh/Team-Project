extends Node
## The player's own settings, kept in user://settings.cfg and shared by every
## save slot: last slot played, volumes, screen size, full screen and key
## bindings. An autoload, so any script can use it as `Prefs`. It loads before
## Game and Sound so they can read it in their _ready().

## Volume sliders, 0 to 100. Each is an audio bus (a channel the sounds play
## through); Sound makes the buses and puts each sound on one.
const VOLUMES := {
	"music": {"name": "Music", "bus": "Music", "default": 80},
	"effects": {"name": "Sound effects", "bus": "Effects", "default": 100},
	"voice": {"name": "Voices", "bus": "Voice", "default": 100},
}
## Window sizes offered in Settings. The game is drawn at 1280×720 and scaled.
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
## Actions that can be rebound in Settings > Controls, in the order shown.
## Actions missing from the project's Input Map are left out of the list.
const REBINDABLE_ACTIONS := {
	"pause": "Pause menu",
	"cheer": "Cheer (hit the enemy)",
	"item_options": "Item options",
	"menu_prev": "Previous menu",
	"menu_next": "Next menu",
	"ui_accept": "Confirm / press",
	"ui_cancel": "Back",
	"ui_up": "Move up",
	"ui_down": "Move down",
	"ui_left": "Move left",
	"ui_right": "Move right",
}
## The same, for Lanternmoor (game 7). Changed in its own Options screen.
const RPG_ACTIONS := {
	"rpg_up": "Walk up", "rpg_down": "Walk down", "rpg_left": "Walk left", "rpg_right": "Walk right",
	"rpg_talk": "Talk or look", "rpg_dash": "Dash (hold)", "rpg_menu": "Open the menu",
}

## Where settings are kept. Tests point this somewhere else.
var path := GameSettings.SETTINGS_PATH

var _config := ConfigFile.new()
# Each rebindable action's events as the game ships, so "Reset" can put them back.
var _default_events := {}


func _ready() -> void:
	for action in rebindable_actions() + RPG_ACTIONS.keys():
		_default_events[action] = InputMap.action_get_events(action)
	load_settings()


func load_settings() -> void:
	_config = ConfigFile.new()
	_config.load(path) # no file yet is fine: everything uses its default
	_apply_keybinds()
	if DisplayServer.get_name() != "headless":
		_apply_window()


func save() -> void:
	_config.save(path)


func get_value(key: String, default: Variant) -> Variant:
	return _config.get_value("player", key, default)


func set_value(key: String, value: Variant) -> void:
	_config.set_value("player", key, value)
	save()


## Sets several values with a single write to the file.
func set_values(values: Dictionary) -> void:
	for key: String in values:
		_config.set_value("player", key, values[key])
	save()


# --- Volume ---

func volume(id: String) -> int:
	return int(get_value("volume_" + id, VOLUMES[id]["default"]))


func set_volume(id: String, percent: int) -> void:
	set_value("volume_" + id, clampi(percent, 0, 100))
	apply_volume(id)


## Sets the bus volume from the slider: 0 mutes, 100 is full.
func apply_volume(id: String) -> void:
	var bus := AudioServer.get_bus_index(VOLUMES[id]["bus"])
	if bus < 0:
		return
	var percent := volume(id)
	AudioServer.set_bus_mute(bus, percent == 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(percent / 100.0))


# --- Screen ---

func fullscreen() -> bool:
	return bool(get_value("fullscreen", false))


func set_fullscreen(on: bool) -> void:
	set_value("fullscreen", on)
	_apply_window()


func resolution() -> Vector2i:
	var size: Vector2i = get_value("resolution", RESOLUTIONS[0])
	return size if size in RESOLUTIONS else RESOLUTIONS[0]


func set_resolution(size: Vector2i) -> void:
	set_value("resolution", size)
	_apply_window()


func _apply_window() -> void:
	if fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var size := resolution()
	var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	size = size.min(screen.size) # never bigger than the monitor
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


# --- Key and controller bindings ---
# Each action has one keyboard key and one controller button that the player
# can change. Other events (e.g. arrow keys for ui_up as well as W) stay.

## "keyboard" or "controller": does this event belong to that column?
static func is_kind(event: InputEvent, kind: String) -> bool:
	if kind == "keyboard":
		return event is InputEventKey
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## The first event of that kind bound to the action (null if none).
func binding(action: String, kind: String) -> InputEvent:
	for event in InputMap.action_get_events(action):
		if is_kind(event, kind):
			return event
	return null


## A short name for an event, for the Controls list: "Escape", "Start", "A".
static func event_name(event: InputEvent) -> String:
	if event == null:
		return "None"
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return OS.get_keycode_string(code)
	if event is InputEventJoypadButton:
		const NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
			JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
			JOY_BUTTON_LEFT_STICK: "Left stick press", JOY_BUTTON_RIGHT_STICK: "Right stick press",
			JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
			JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
			JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right"}
		return NAMES.get(event.button_index, "Button %d" % event.button_index)
	if event is InputEventJoypadMotion:
		var stick := "Left stick" if event.axis < 2 else "Right stick" if event.axis < 4 else "Trigger"
		return "%s %s" % [stick, "+" if event.axis_value > 0 else "-"]
	return event.as_text()


## Replaces the action's key (or controller button) with this one and saves it.
func rebind(action: String, kind: String, event: InputEvent) -> void:
	_swap_event(action, binding(action, kind), event)
	_config.set_value("keybinds", "%s/%s" % [action, kind], event)
	save()


# Puts the new event exactly where the old one was, so an action that also has the
# arrow keys still counts the new key as its main one.
func _swap_event(action: String, old: InputEvent, new: InputEvent) -> void:
	var events := InputMap.action_get_events(action)
	var at := events.find(old)
	if at >= 0:
		events[at] = new
	else:
		events.append(new)
	InputMap.action_erase_events(action)
	for event in events:
		InputMap.action_add_event(action, event)


## Puts these actions' bindings back as the game ships. With no list: the ones in
## Settings > Controls.
func reset_keybinds(actions: Array = rebindable_actions()) -> void:
	for action in actions:
		for kind in ["keyboard", "controller"]:
			if _config.has_section_key("keybinds", "%s/%s" % [action, kind]):
				_config.erase_section_key("keybinds", "%s/%s" % [action, kind])
	save()
	for action in actions:
		InputMap.action_erase_events(action)
		for event in _default_events[action]:
			InputMap.action_add_event(action, event)


## The rebindable actions this build actually has.
func rebindable_actions() -> Array:
	return REBINDABLE_ACTIONS.keys().filter(InputMap.has_action)


func _apply_keybinds() -> void:
	for action in rebindable_actions() + RPG_ACTIONS.keys():
		for kind in ["keyboard", "controller"]:
			var key := "%s/%s" % [action, kind]
			if not _config.has_section_key("keybinds", key):
				continue
			var saved = _config.get_value("keybinds", key)
			if saved is InputEvent:
				_swap_event(action, binding(action, kind), saved)

extends Control
## Gatewarden's own title screen, reached from box 1 on the start menu (and
## from Main menu in the pause menu). Continue picks up the last game, New
## game starts again in a save slot, Load game opens another slot, Settings
## has volumes, screen size and controls, All games goes back to the 9 boxes.
## The pop-ups (slots, settings, "are you sure?") are built in code.

@onready var title: Label = $Title
@onready var continue_button: Button = $Card/Buttons/ContinueButton
@onready var new_game_button: Button = $Card/Buttons/NewGameButton
@onready var load_game_button: Button = $Card/Buttons/LoadGameButton
@onready var settings_button: Button = $Card/Buttons/SettingsButton
@onready var back_button: Button = $Card/Buttons/BackButton
@onready var popup: Control = $Popup
@onready var popup_box: VBoxContainer = $Popup/Card/Box


func _ready() -> void:
	Sound.play_music("menu")
	Game.in_game = false
	add_to_group("pad_screen")
	title.text = GameSettings.GAME_TITLE
	$Card.add_theme_stylebox_override("panel", _card_style())
	$Popup/Card.add_theme_stylebox_override("panel", _card_style())
	continue_button.pressed.connect(_on_continue)
	new_game_button.pressed.connect(_open_slots.bind(true))
	load_game_button.pressed.connect(_open_slots.bind(false))
	settings_button.pressed.connect(_open_settings)
	back_button.pressed.connect(func() -> void:
		get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE))
	_refresh()


## Continue shows only when the current slot has a save in it.
func _refresh() -> void:
	var summary := Game.slot_summary(Game.save_slot)
	continue_button.visible = not summary.is_empty()
	if continue_button.visible:
		continue_button.text = "Continue  (%s, wave %d)" % [summary["class"], summary["wave"]]
	var any_saves := false
	for slot in range(1, GameSettings.SAVE_SLOTS + 1):
		any_saves = any_saves or not Game.slot_summary(slot).is_empty()
	load_game_button.disabled = not any_saves
	(continue_button if continue_button.visible else new_game_button).grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")) and popup.visible:
		_close_popup()
		get_viewport().set_input_as_handled()


## Controller B button: close a pop-up, or go back to the game picker.
func pad_back() -> void:
	if popup.visible:
		_close_popup()
	else:
		back_button.pressed.emit()


func pad_first_focus() -> Control:
	return continue_button if continue_button.visible else new_game_button


func _on_continue() -> void:
	_start_game()


func _start_game() -> void:
	Sound.play("upgrade_ding")
	get_tree().change_scene_to_file(GameSettings.GAME_SCENE)


# --- Save slots (New game and Load game) ---

func _open_slots(for_new_game: bool) -> void:
	_clear_popup()
	_add_heading("New game: pick a save slot" if for_new_game else "Load game")
	for slot in range(1, GameSettings.SAVE_SLOTS + 1):
		var summary := Game.slot_summary(slot)
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 64)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "Slot %d:  %s" % [slot, _describe(summary)]
		if slot == Game.save_slot and not summary.is_empty():
			button.text += "  (current)"
		if for_new_game:
			button.pressed.connect(_on_new_game_slot.bind(slot, summary))
		else:
			button.disabled = summary.is_empty()
			button.pressed.connect(_on_load_slot.bind(slot))
		popup_box.add_child(button)
	_add_back_button()
	popup.show()


func _describe(summary: Dictionary) -> String:
	if summary.is_empty():
		return "Empty"
	return "%s, wave %d (best %d), %s coins\n            saved %s" % [summary["class"], summary["wave"],
		summary["best_wave"], GameSettings.format_number(summary["coins"]), _format_time(summary["saved_at"])]


## "18 Dec 2026, 04:02" in the computer's own time zone.
func _format_time(unix_time: float) -> String:
	var local: float = unix_time + Time.get_time_zone_from_system()["bias"] * 60
	var d := Time.get_datetime_dict_from_unix_time(int(local))
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%d %s %d, %02d:%02d" % [d["day"], MONTHS[d["month"] - 1], d["year"], d["hour"], d["minute"]]


func _on_new_game_slot(slot: int, summary: Dictionary) -> void:
	if summary.is_empty():
		_start_new_game(slot)
		return
	# Starting over in a used slot wipes it, so ask first.
	_clear_popup()
	_add_heading("Erase slot %d?" % slot)
	_add_text("Slot %d has a %s at wave %d. Starting a new game here deletes it for good." % [slot, summary["class"], summary["wave"]])
	var erase := Button.new()
	erase.text = "Erase and start a new game"
	erase.custom_minimum_size = Vector2(0, 54)
	erase.pressed.connect(_start_new_game.bind(slot))
	popup_box.add_child(erase)
	var cancel := _add_back_button("Cancel")
	cancel.pressed.disconnect(_close_popup)
	cancel.pressed.connect(_open_slots.bind(true))
	cancel.grab_focus.call_deferred()


func _start_new_game(slot: int) -> void:
	Game.new_game(slot)
	_start_game() # the class picker opens in the game, as on a first launch


func _on_load_slot(slot: int) -> void:
	if Game.load_slot(slot):
		_start_game()


# --- Settings ---

func _open_settings() -> void:
	SettingsPanel.open_on(self).closed.connect(_refresh)


# --- Pop-up helpers ---

func _clear_popup() -> void:
	for child in popup_box.get_children():
		popup_box.remove_child(child)
		child.queue_free()


func _close_popup() -> void:
	popup.hide()
	_refresh()


func _add_heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 32)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_box.add_child(label)


func _add_text(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(600, 0)
	popup_box.add_child(label)


func _add_back_button(text := "Back") -> Button:
	var back := Button.new()
	back.text = text
	back.custom_minimum_size = Vector2(0, 50)
	back.pressed.connect(_close_popup)
	popup_box.add_child(back)
	return back


func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.13, 0.2, 0.92)
	style.border_color = Color(1, 0.84, 0.3, 0.7)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	return style

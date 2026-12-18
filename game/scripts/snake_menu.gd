extends Control
## Snake's own menu, reached from box 2 on the start menu: Normal game, Level
## select, Maze, Options and Back (to all games). Level select and Options open
## as pop-ups. The whole screen is built in code.
##
## The choice is passed to the game screen through SnakeMode, which also reads
## and saves the options and level progress (in settings.cfg, through Prefs).

const GAME_SCENE := "res://scenes/snake.tscn"
const PICTURE := preload("res://assets/images/ui/snake_box.png")
const LOCK_ICON := preload("res://assets/images/icons/menu_lock.png")
const BACKGROUND := Color("1e3320")
const GOLD := Color(1, 0.84, 0.3)
const GREY := Color(0.6, 0.62, 0.7)

var buttons: VBoxContainer
var records: Label
var popup: Control
var popup_box: VBoxContainer
var _focus_after_popup: Control


func _ready() -> void:
	Game.in_game = false
	Pad.enabled = true
	Sound.play_music("menu")
	add_to_group("pad_screen")
	_build_screen()
	_refresh_records()
	buttons.get_child(0).grab_focus.call_deferred()


## Controller B: close a pop-up, or go back to all games.
func pad_back() -> void:
	if popup.visible:
		_close_popup()
	else:
		_back()


func pad_first_focus() -> Control:
	return buttons.get_child(0)


func _unhandled_input(event: InputEvent) -> void:
	if popup.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_close_popup()
		get_viewport().set_input_as_handled()


# --- The choices ---

func _play(mode: String, level := 1) -> void:
	SnakeMode.mode = mode
	SnakeMode.level = level
	Sound.play("upgrade_ding")
	get_tree().change_scene_to_file(GAME_SCENE)


func _back() -> void:
	get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE)


func _refresh_records() -> void:
	records.text = "Best %d   ·   Maze best %d   ·   Levels open %d of %d" % [
		int(Prefs.get_value(GameSettings.SNAKE_BEST_KEY, 0)),
		int(Prefs.get_value(SnakeMode.MAZE_BEST_KEY, 0)),
		SnakeMode.levels_unlocked(), SnakeLevels.LEVELS.size()]


# --- Level select ---

func _open_levels() -> void:
	_open_popup("Level select")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	popup_box.add_child(grid)
	var unlocked := SnakeMode.levels_unlocked()
	for i in SnakeLevels.LEVELS.size():
		var level: Dictionary = SnakeLevels.LEVELS[i]
		var button := Button.new()
		button.name = "Level%d" % (i + 1)
		button.custom_minimum_size = Vector2(200, 64)
		button.add_theme_font_size_override("font_size", 20)
		if i < unlocked:
			button.text = "%d  %s\nScore %d" % [i + 1, level["name"], level["goal"]]
			button.tooltip_text = "Level %d: %s. Score %d points to clear it." % [i + 1, level["name"], level["goal"]]
			button.pressed.connect(_play.bind("level", i + 1))
		else:
			button.text = "%d  Locked" % (i + 1)
			button.icon = LOCK_ICON
			button.expand_icon = false
			button.add_theme_constant_override("icon_max_width", 28)
			button.disabled = true
			button.tooltip_text = "Clear level %d to open this one." % i
		grid.add_child(button)
	_add_close_button("Back")
	grid.get_child(unlocked - 1).grab_focus.call_deferred()


# --- Options ---

func _open_options() -> void:
	_open_popup("Options")
	var first: Button = null
	for id in ["walls", "speed", "bonus"]:
		var button := _option_button(id)
		if first == null:
			first = button
	_add_close_button("Done")
	first.grab_focus.call_deferred()


const OPTION_TIPS := {
	"walls": "Wrap round: go off an open edge and come back on the other side.\nSolid: the edges of the board are walls.",
	"speed": "How fast the snake moves, in every mode.",
	"bonus": "Golden pears worth 3 points that vanish after a few seconds.",
}


## A button showing "Name:  value" that steps to the next value when pressed.
func _option_button(id: String) -> Button:
	var button := Button.new()
	button.name = id.capitalize()
	button.custom_minimum_size = Vector2(420, 56)
	button.add_theme_font_size_override("font_size", 22)
	button.text = _option_text(id)
	button.tooltip_text = OPTION_TIPS[id]
	button.pressed.connect(func() -> void:
		_change_option(id)
		Sound.play("upgrade_ding")
		button.text = _option_text(id))
	popup_box.add_child(button)
	return button


func _option_text(id: String) -> String:
	match id:
		"walls":
			return "Walls:  " + ("Wrap round" if SnakeMode.wrap_walls() else "Solid")
		"speed":
			return "Speed:  " + String(GameSettings.SNAKE_SPEED_NAMES[SnakeMode.speed()])
	return "Bonus fruit:  " + ("On" if SnakeMode.bonus_fruit() else "Off")


func _change_option(id: String) -> void:
	match id:
		"walls":
			Prefs.set_value(SnakeMode.WRAP_KEY, not SnakeMode.wrap_walls())
		"speed":
			var order: Array = GameSettings.SNAKE_SPEEDS.keys()
			Prefs.set_value(SnakeMode.SPEED_KEY, order[(order.find(SnakeMode.speed()) + 1) % order.size()])
		"bonus":
			Prefs.set_value(SnakeMode.BONUS_KEY, not SnakeMode.bonus_fruit())


# --- Pop-up helpers ---

func _open_popup(heading: String) -> void:
	_focus_after_popup = get_viewport().gui_get_focus_owner()
	for child in popup_box.get_children():
		popup_box.remove_child(child)
		child.queue_free()
	var title := _label(heading, 36, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_box.add_child(title)
	popup.show()


func _add_close_button(text: String) -> void:
	var close := Button.new()
	close.name = "Close"
	close.text = text
	close.custom_minimum_size = Vector2(0, 50)
	close.add_theme_font_size_override("font_size", 22)
	close.pressed.connect(_close_popup)
	popup_box.add_child(close)


func _close_popup() -> void:
	popup.hide()
	_refresh_records()
	if _focus_after_popup and is_instance_valid(_focus_after_popup):
		_focus_after_popup.grab_focus.call_deferred()


# --- Building the screen ---

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var picture := TextureRect.new()
	picture.texture = PICTURE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.modulate = Color(0.55, 0.6, 0.55)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)

	var title := _label("Snake", 84, GOLD)
	title.add_theme_constant_override("outline_size", 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 30)
	title.size = Vector2(1280, 110)
	add_child(title)

	records = _label("", 20, Color.WHITE)
	records.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	records.position = Vector2(0, 136)
	records.size = Vector2(1280, 36)
	add_child(records)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style())
	card.position = Vector2(420, 190)
	card.size = Vector2(440, 0)
	add_child(card)
	buttons = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	card.add_child(buttons)
	for entry in [["Normal game", _play.bind("normal", 1), "Endless: eat, grow and beat your best score."],
			["Level select", _open_levels, "9 gardens with stone walls. Reach the score to open the next."],
			["Maze", _play.bind("maze", 1), "Endless, round a maze of stone walls."],
			["Options", _open_options, "Walls, speed and bonus fruit."],
			["Back", _back, "Back to all games."]]:
		var button := Button.new()
		button.name = String(entry[0]).to_pascal_case()
		button.text = entry[0]
		button.tooltip_text = entry[2]
		button.custom_minimum_size = Vector2(0, 62 if entry[0] != "Back" else 50)
		button.add_theme_font_size_override("font_size", 24)
		button.pressed.connect(entry[1])
		buttons.add_child(button)

	popup = Control.new()
	popup.name = "Popup"
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_to_group("pad_screen")
	popup.hide()
	add_child(popup)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(centre)
	var popup_card := PanelContainer.new()
	popup_card.add_theme_stylebox_override("panel", _card_style())
	centre.add_child(popup_card)
	popup_box = VBoxContainer.new()
	popup_box.add_theme_constant_override("separation", 14)
	popup_card.add_child(popup_box)


func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.13, 0.2, 0.94)
	style.border_color = GOLD.darkened(0.2)
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(28)
	return style


func _label(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	label.add_theme_constant_override("outline_size", 6)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

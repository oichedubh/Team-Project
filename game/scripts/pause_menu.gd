extends Control
## Esc (or Start on a controller) opens and closes this menu. Its process mode
## is "Always" so it keeps working while the rest of the game is paused.
## When a controller is plugged in, its buttons are listed under the menu.

const PAD_HELP := "Controller\nA: press   B: back   Start: pause\nD-pad or left stick: move   Right stick: scroll\nX: cheer hit   Y: item options   LB / RB: switch screen"

@onready var resume_button: Button = $Box/ResumeButton
@onready var sound_toggle: CheckButton = $Box/SoundToggle
@onready var settings_button: Button = $Box/SettingsButton
@onready var main_menu_button: Button = $Box/MainMenuButton
@onready var quit_button: Button = $Box/QuitButton

var _pad_help := Label.new()


func _ready() -> void:
	hide()
	add_to_group("pad_screen") # controller focus stays on this menu (controller.gd)
	_pad_help.name = "PadHelp"
	_pad_help.text = PAD_HELP
	_pad_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pad_help.add_theme_font_size_override("font_size", 18)
	_pad_help.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15))
	_pad_help.add_theme_constant_override("outline_size", 6)
	_pad_help.position = Vector2(340, 516)
	_pad_help.size = Vector2(600, 110)
	add_child(_pad_help)
	resume_button.pressed.connect(_set_paused.bind(false))
	settings_button.pressed.connect(func() -> void: SettingsPanel.open_on(self))
	main_menu_button.pressed.connect(_go_to_start_menu)
	quit_button.pressed.connect(func() -> void:
		Game.save_game()
		get_tree().quit())
	sound_toggle.button_pressed = Game.sound_on
	sound_toggle.toggled.connect(Game.set_sound)


func _unhandled_input(event: InputEvent) -> void:
	# No pausing until a class is picked on first launch.
	if event.is_action_pressed("pause") and Game.has_chosen_class:
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_pad_help.visible = Pad.using_pad or not Input.get_connected_joypads().is_empty()
	visible = paused


## The controller's B button: back to the game.
func pad_back() -> void:
	_set_paused(false)


## Opens the menu (the side menu's Settings button). Pauses the game.
func open() -> void:
	if Game.has_chosen_class:
		_set_paused(true)


## Saves, then goes back to this game's title screen.
func _go_to_start_menu() -> void:
	Game.save_game()
	Game.in_game = false
	get_tree().paused = false
	get_tree().change_scene_to_file(GameSettings.TITLE_SCREEN_SCENE)

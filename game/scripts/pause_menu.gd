extends Control
## Esc opens and closes this menu. Its process mode is "Always" so it keeps
## working while the rest of the game is paused.

@onready var resume_button: Button = $Box/ResumeButton
@onready var sound_toggle: CheckButton = $Box/SoundToggle
@onready var quit_button: Button = $Box/QuitButton


func _ready() -> void:
	hide()
	resume_button.pressed.connect(_set_paused.bind(false))
	quit_button.pressed.connect(func() -> void:
		Game.save_game()
		get_tree().quit())
	sound_toggle.button_pressed = Game.sound_on
	sound_toggle.toggled.connect(func(on: bool) -> void:
		Game.sound_on = on
		Sound.set_enabled(on))


func _unhandled_input(event: InputEvent) -> void:
	# No pausing until a class is picked on first launch.
	if event.is_action_pressed("pause") and Game.has_chosen_class:
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused


## Opens the menu (the side menu's Settings button). Pauses the game.
func open() -> void:
	if Game.has_chosen_class:
		_set_paused(true)

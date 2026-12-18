extends Control
## "While you were away" pop-up: shows the coins earned while the game was
## closed (worked out by Game when it loads), with a Collect button.

@onready var message: Label = $Card/Message
@onready var collect_button: Button = $Card/CollectButton


func _ready() -> void:
	hide()
	add_to_group("pad_screen") # controller focus stays on this pop-up (controller.gd)
	collect_button.pressed.connect(_on_collect)
	if Game.offline_coins > 0 and Game.has_chosen_class:
		open()


func open() -> void:
	message.text = "While you were away, your hero earned\n%s coins!" % GameSettings.format_number(Game.offline_coins)
	show()
	Sound.play("away_fanfare")


func _on_collect() -> void:
	Game.collect_offline_coins()
	Sound.play("coin_clink")
	hide()

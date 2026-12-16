extends ColorRect
## The top bar: coins, current wave and best wave.

@onready var coins_label: Label = $CoinsLabel
@onready var wave_label: Label = $WaveLabel
@onready var best_label: Label = $BestLabel
@onready var class_button: Button = $ClassButton
@onready var switching_label: Label = $SwitchingLabel
@onready var class_picker: Control = $"../ClassPicker"


func _ready() -> void:
	Game.coins_changed.connect(_refresh)
	Game.wave_changed.connect(_refresh)
	Game.pending_class_changed.connect(_refresh)
	class_button.pressed.connect(func() -> void: class_picker.open(false))
	_refresh()


func _refresh() -> void:
	coins_label.text = "Coins: %s" % GameSettings.format_number(Game.coins)
	wave_label.text = "Wave: %d" % Game.wave
	best_label.text = "Best: %d" % Game.best_wave
	switching_label.visible = Game.pending_class != ""
	if switching_label.visible:
		switching_label.text = "Switching to %s after this wave" % Game.hero_class_data(Game.pending_class).display_name

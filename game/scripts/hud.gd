extends ColorRect
## The top bar: coins, current wave and best wave.

@onready var coins_label: Label = $CoinsLabel
@onready var wave_label: Label = $WaveLabel
@onready var best_label: Label = $BestLabel


func _ready() -> void:
	Game.coins_changed.connect(_refresh)
	Game.wave_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	coins_label.text = "Coins: %s" % GameSettings.format_number(Game.coins)
	wave_label.text = "Wave: %d" % Game.wave
	best_label.text = "Best: %d" % Game.best_wave

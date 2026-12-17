extends ColorRect
## The top bar: coins, current wave, best wave, and the hero's class, level
## and XP. (The screens are opened from the side menu.)

@onready var coins_label: Label = $CoinsLabel
@onready var wave_label: Label = $WaveLabel
@onready var best_label: Label = $BestLabel
@onready var level_label: Label = $LevelLabel
@onready var xp_bar: ProgressBar = $XPBar
@onready var switching_label: Label = $SwitchingLabel


func _ready() -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.13, 0.12, 0.18)
	background.border_color = Color(0.05, 0.04, 0.08)
	background.set_border_width_all(2)
	background.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.4, 0.75, 0.25)
	fill.set_corner_radius_all(4)
	xp_bar.add_theme_stylebox_override("background", background)
	xp_bar.add_theme_stylebox_override("fill", fill)
	Game.coins_changed.connect(_refresh)
	Game.wave_changed.connect(_refresh)
	Game.pending_class_changed.connect(_refresh)
	Game.class_changed.connect(_refresh)
	Game.xp_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	coins_label.text = "Coins: %s" % GameSettings.format_number(Game.coins)
	wave_label.text = "Wave: %d" % Game.wave
	best_label.text = "Best: %d" % Game.best_wave
	level_label.text = "%s · Level %d" % [Game.hero_class_data().display_name, Game.hero_level()]
	var needed := Game.hero_xp_needed()
	xp_bar.max_value = maxi(1, needed)
	xp_bar.value = Game.hero_xp() if needed > 0 else 1
	xp_bar.tooltip_text = "XP: %s / %s" % [GameSettings.format_number(Game.hero_xp()), GameSettings.format_number(needed)] if needed > 0 else "Top level!"
	switching_label.visible = Game.pending_class != ""
	if switching_label.visible:
		switching_label.text = "Switching to %s after this wave" % Game.hero_class_data(Game.pending_class).display_name

extends ColorRect
## The top bar: coins, current wave and best wave.

@onready var coins_label: Label = $CoinsLabel
@onready var wave_label: Label = $WaveLabel
@onready var best_label: Label = $BestLabel
@onready var class_button: Button = $ClassButton
@onready var switching_label: Label = $SwitchingLabel
@onready var class_picker: Control = $"../ClassPicker"
@onready var gear_button: Button = $GearButton
@onready var equipment_menu: Control = $"../EquipmentMenu"


func _ready() -> void:
	Game.coins_changed.connect(_refresh)
	Game.wave_changed.connect(_refresh)
	Game.pending_class_changed.connect(_refresh)
	Game.gear_changed.connect(_refresh)
	class_button.pressed.connect(func() -> void: class_picker.open(false))
	gear_button.pressed.connect(equipment_menu.open)
	_refresh()


func _refresh() -> void:
	coins_label.text = "Coins: %s" % GameSettings.format_number(Game.coins)
	wave_label.text = "Wave: %d" % Game.wave
	best_label.text = "Best: %d" % Game.best_wave
	# Show how many items are waiting in the bag.
	gear_button.text = "Gear (%d)" % Game.inventory.size() if not Game.inventory.is_empty() else "Gear"
	switching_label.visible = Game.pending_class != ""
	if switching_label.visible:
		switching_label.text = "Switching to %s after this wave" % Game.hero_class_data(Game.pending_class).display_name

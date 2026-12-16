extends ColorRect
## The right-hand panel: stat upgrade buttons and (locked) special power slots.
## The buttons are made in code from GameSettings.UPGRADES, so adding an
## upgrade there adds a button here.

@onready var list: VBoxContainer = $List

var _buttons := {} # upgrade kind -> Button


func _ready() -> void:
	_add_heading("Training")
	for kind in GameSettings.UPGRADES:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 72)
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(Game.try_buy_upgrade.bind(kind))
		list.add_child(button)
		_buttons[kind] = button

	_add_heading("Special powers")
	for power in GameSettings.SPECIAL_POWERS:
		var slot := Label.new()
		slot.text = "Locked: %s, reach wave %d, %s coins" % [power["name"], power["unlock_wave"], GameSettings.format_number(power["cost"])]
		slot.modulate = Color(1, 1, 1, 0.5)
		slot.tooltip_text = "Coming in a later version"
		list.add_child(slot)

	Game.coins_changed.connect(_refresh)
	Game.upgrades_changed.connect(_refresh)
	_refresh()


func _add_heading(text: String) -> void:
	var heading := Label.new()
	heading.text = text
	heading.add_theme_font_size_override("font_size", 26)
	list.add_child(heading)


func _refresh() -> void:
	for kind in _buttons:
		var upgrade: Dictionary = GameSettings.UPGRADES[kind]
		var cost := Game.upgrade_cost(kind)
		var effect: String
		match kind:
			"power": effect = "+%d damage" % upgrade["amount"]
			"toughness": effect = "+%d health" % upgrade["amount"]
			"speed": effect = "attack %d%% faster" % roundi((1.0 - upgrade["amount"]) * 100)
		var button: Button = _buttons[kind]
		if Game.is_upgrade_maxed(kind):
			button.text = "%s (level %d)\nMaxed" % [upgrade["name"], Game.upgrade_levels[kind]]
			button.disabled = true
			continue
		button.text = "%s (level %d)   %s\nCost: %s coins" % [upgrade["name"], Game.upgrade_levels[kind], effect, GameSettings.format_number(cost)]
		button.disabled = Game.coins < cost

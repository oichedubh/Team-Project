extends NinePatchRect
## The right-hand parchment panel: stat upgrade buttons and (locked) special
## power slots. The buttons are made in code from GameSettings.UPGRADES, so
## adding an upgrade there adds a button here.

const INK := Color(0.17, 0.14, 0.25) # dark text on parchment

@onready var list: VBoxContainer = $List

var _buttons := {} # upgrade kind -> Button
var _signature_icon: TextureRect
var _signature_label: Label


func _ready() -> void:
	_add_heading("Training")
	for kind in GameSettings.UPGRADES:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 72)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = load(GameSettings.UPGRADES[kind]["icon"])
		button.add_theme_font_size_override("font_size", 19)
		button.pressed.connect(_on_upgrade_pressed.bind(kind))
		list.add_child(button)
		_buttons[kind] = button

	_add_heading("Special powers")
	for power in GameSettings.SPECIAL_POWERS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.tooltip_text = "Coming in a later version"
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color(0.4, 0.4, 0.4, 0.8) # greyed out while locked
		var label := Label.new()
		label.add_theme_color_override("font_color", Color(INK, 0.7))
		label.add_theme_font_size_override("font_size", 17)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if power["icon"] == "":
			_signature_icon = icon
			_signature_label = label
		else:
			icon.texture = load(power["icon"])
		label.text = _locked_text(power["name"], power)
		row.add_child(icon)
		row.add_child(label)
		list.add_child(row)

	Game.coins_changed.connect(_refresh)
	Game.upgrades_changed.connect(_refresh)
	Game.class_changed.connect(_refresh_signature)
	_refresh()
	_refresh_signature()


func _locked_text(power_name: String, power: Dictionary) -> String:
	return "%s: locked\nreach wave %d, %s coins" % [power_name, power["unlock_wave"], GameSettings.format_number(power["cost"])]


func _refresh_signature() -> void:
	var hero_class := Game.hero_class_data()
	_signature_icon.texture = hero_class.signature_icon
	_signature_label.text = _locked_text(hero_class.signature_power, GameSettings.SPECIAL_POWERS[0])


func _add_heading(text: String) -> void:
	var heading := Label.new()
	heading.text = text
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", INK)
	list.add_child(heading)


func _on_upgrade_pressed(kind: String) -> void:
	if Game.try_buy_upgrade(kind):
		Sound.play("upgrade_ding")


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

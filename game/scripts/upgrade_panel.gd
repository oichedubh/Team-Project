extends NinePatchRect
## The right-hand parchment panel: stat upgrade buttons and the three
## special power slots with their cooldown rings. The buttons are made in code from GameSettings.UPGRADES, so
## adding an upgrade there adds a button here.

const INK := Color(0.17, 0.14, 0.25) # dark text on parchment

@onready var list: VBoxContainer = $List

var _buttons := {} # upgrade kind -> Button
var _power_rows := {} # slot -> {"ring", "icon", "label", "button"}

const RING_UNDER := preload("res://assets/images/ui/cooldown_ring_under.png")
const RING_FILL := preload("res://assets/images/ui/cooldown_ring_fill.png")

@onready var battle: Node = $"../Arena"


func _ready() -> void:
	_add_heading("Training")
	for kind in GameSettings.UPGRADES:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 56)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = load(GameSettings.UPGRADES[kind]["icon"])
		button.add_theme_font_size_override("font_size", 19)
		button.pressed.connect(_on_upgrade_pressed.bind(kind))
		list.add_child(button)
		_buttons[kind] = button

	_add_heading("Special powers")
	for slot in GameSettings.POWER_SLOTS:
		_power_rows[slot] = _make_power_row()

	Game.coins_changed.connect(_refresh)
	Game.upgrades_changed.connect(_refresh)
	Game.powers_changed.connect(_refresh)
	Game.class_changed.connect(_refresh)
	Game.wave_changed.connect(_refresh) # a new best wave can make a power available
	Game.gear_changed.connect(_refresh) # Skill level on gear changes power levels
	_refresh()


# One row: icon inside a cooldown ring, a description, and a buy button.
func _make_power_row() -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var ring := TextureProgressBar.new()
	ring.texture_under = RING_UNDER
	ring.texture_progress = RING_FILL
	ring.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	ring.max_value = 1.0
	ring.step = 0.0
	ring.custom_minimum_size = Vector2(80, 80)
	var icon := TextureRect.new()
	icon.position = Vector2(8, 8)
	icon.size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.add_child(icon)
	var label := Label.new()
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", 15)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(150, 0)
	var button := Button.new()
	button.custom_minimum_size = Vector2(130, 56)
	button.add_theme_font_size_override("font_size", 15)
	row.add_child(ring)
	row.add_child(label)
	row.add_child(button)
	list.add_child(row)
	return {"ring": ring, "icon": icon, "label": label, "button": button, "id": ""}


# What a power does at a level, in words.
func _power_effect(id: String, level: int) -> String:
	var power: Dictionary = GameSettings.POWERS[id]
	var amount := GameSettings.power_amount(id, level)
	match power["kind"]:
		"strike": return "every %d s, a hit for %s × Power" % [power["cooldown"], _short(amount)]
		"rush": return "every %d s, attacks twice as fast for %s s" % [power["cooldown"], _short(amount)]
		"ward": return "every %d s, blocks all damage for %s s" % [power["cooldown"], _short(amount)]
		"coins": return "+%d%% coins" % roundi(amount * 100)
	return ""


func _short(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value


func _refresh_powers() -> void:
	for slot in _power_rows:
		var row: Dictionary = _power_rows[slot]
		var id := Game.power_in_slot(slot)
		var power: Dictionary = GameSettings.POWERS[id]
		var level := Game.power_level(id)
		var cost := Game.power_cost(id)
		var button: Button = row["button"]
		row["id"] = id
		row["icon"].texture = load(power["icon"])
		var available := Game.is_power_available(id)
		# Greyed out until unlocked.
		row["icon"].modulate = Color.WHITE if level > 0 else Color(0.45, 0.45, 0.45, 0.85)
		button.disabled = not available or Game.coins < cost
		if not available:
			row["label"].text = "%s\n%s" % [power["name"], _power_effect(id, 1)]
			button.text = "Reach\nwave %d" % power["unlock_wave"]
		elif level == 0:
			row["label"].text = "%s\n%s" % [power["name"], _power_effect(id, 1)]
			button.text = "Unlock\n%s coins" % GameSettings.format_number(cost)
		else:
			# Skill level from gear shows as "level 3+1".
			var bonus := Game.skill_level_bonus()
			var shown := ("%d+%d" % [level, bonus]) if bonus > 0 else str(level)
			row["label"].text = "%s (level %s)\n%s" % [power["name"], shown, _power_effect(id, level + bonus)]
			button.text = "Level up\n%s coins" % GameSettings.format_number(cost)
		for connection in button.pressed.get_connections():
			button.pressed.disconnect(connection["callable"])
		button.pressed.connect(_on_power_pressed.bind(id))


func _on_power_pressed(id: String) -> void:
	if Game.try_buy_power(id):
		Sound.play("upgrade_ding")


# Fill each cooldown ring from the Battle's power timers.
func _process(_delta: float) -> void:
	for slot in _power_rows:
		var row: Dictionary = _power_rows[slot]
		row["ring"].value = battle.power_progress(row["id"]) if row["id"] != "" else 0.0


func _add_heading(text: String) -> void:
	var heading := Label.new()
	heading.text = text
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", INK)
	list.add_child(heading)


func _on_upgrade_pressed(kind: String) -> void:
	if Game.try_buy_upgrade(kind):
		Sound.play("upgrade_ding")


func _refresh() -> void:
	_refresh_powers()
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

extends Control
## The equipment menu, opened by the Gear button in the top bar.
## Left: the hero's 15 gear slots (click one to take that item off).
## Right: the bag of carried items, each with Equip and Sell buttons.
## The fight carries on behind it. Everything inside the card is made in
## code from GameSettings.GEAR_SLOTS, so adding a slot there adds it here.

const INK := Color(0.17, 0.14, 0.25) # dark text on parchment
const SLOT_SIZE := Vector2(200, 84)

@onready var card: NinePatchRect = $Card
@onready var summary: Label = $Card/Summary
@onready var slot_grid: GridContainer = $Card/SlotGrid
@onready var bag_title: Label = $Card/BagTitle
@onready var bag_list: VBoxContainer = $Card/BagScroll/BagList
@onready var close_button: Button = $Card/CloseButton

var _slot_buttons := {} # slot id -> Button


func _ready() -> void:
	hide()
	close_button.pressed.connect(close)
	for slot in GameSettings.GEAR_SLOTS:
		var button := Button.new()
		button.custom_minimum_size = SLOT_SIZE
		button.add_theme_font_size_override("font_size", 15)
		button.clip_text = true
		# A dark outline so the rarity colours read on the wooden button.
		button.add_theme_color_override("font_outline_color", INK)
		button.add_theme_constant_override("outline_size", 4)
		button.pressed.connect(_on_slot_pressed.bind(slot))
		slot_grid.add_child(button)
		_slot_buttons[slot] = button
	Game.gear_changed.connect(_refresh)
	Game.class_changed.connect(_refresh)


func open() -> void:
	_refresh()
	show()


func close() -> void:
	hide()


func _on_slot_pressed(slot: String) -> void:
	if Game.unequip(slot):
		Sound.play("upgrade_ding")


func _on_equip_pressed(index: int) -> void:
	if Game.equip_from_bag(index):
		Sound.play("upgrade_ding")


func _on_sell_pressed(index: int) -> void:
	if Game.sell_from_bag(index):
		Sound.play("coin_clink")


## "+12 Health" or "+5 Power".
static func stat_text(item: Dictionary) -> String:
	return "+%s %s" % [GameSettings.format_number(item["amount"]), "Power" if item["stat"] == "power" else "Health"]


static func rarity_colour(item: Dictionary) -> Color:
	return GameSettings.GEAR_RARITIES[item["rarity"]]["colour"]


func _refresh() -> void:
	summary.text = "Your gear adds +%s Power and +%s Health. Click a worn item to take it off." % [
		GameSettings.format_number(Game.gear_total("power")), GameSettings.format_number(Game.gear_total("health"))]
	for slot in _slot_buttons:
		var button: Button = _slot_buttons[slot]
		var item: Dictionary = Game.equipped[slot]
		var slot_name: String = GameSettings.GEAR_SLOTS[slot]["name"]
		if item.is_empty():
			button.text = "%s\n(empty)" % slot_name
			button.remove_theme_color_override("font_color")
			button.tooltip_text = ""
		else:
			button.text = "%s\n%s\n%s" % [slot_name, item["name"], stat_text(item)]
			button.add_theme_color_override("font_color", rarity_colour(item))
			button.tooltip_text = "%s %s from wave %d" % [GameSettings.GEAR_RARITIES[item["rarity"]]["name"], item["name"], item["wave"]]
	_refresh_bag()


func _refresh_bag() -> void:
	bag_title.text = "Bag (%d of %d)" % [Game.bag.size(), GameSettings.GEAR_BAG_SIZE]
	for old in bag_list.get_children():
		bag_list.remove_child(old)
		old.queue_free()
	if Game.bag.is_empty():
		bag_list.add_child(_ink_label("Empty. Monsters sometimes drop gear, and bosses always do. A drop goes straight on if its slot is empty."))
		return
	for index in Game.bag.size():
		bag_list.add_child(_make_bag_row(index, Game.bag[index]))


func _make_bag_row(index: int, item: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var rarity: Dictionary = GameSettings.GEAR_RARITIES[item["rarity"]]
	# Compare with what's worn in the slot it would replace.
	var slot := Game.best_slot_for(item)
	var worn: Dictionary = Game.equipped[slot]
	var compare := "slot is empty" if worn.is_empty() else "worn: %s" % stat_text(worn)
	var label := _ink_label("%s %s (%s)\n%s   %s" % [rarity["name"], item["name"],
		GameSettings.GEAR_SLOTS[slot]["name"].trim_suffix(" 1").trim_suffix(" 2"), stat_text(item), compare])
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Darker rarity colour so it reads on the parchment.
	label.add_theme_color_override("font_color", INK if item["rarity"] == 0 else rarity["colour"].darkened(0.55))
	var equip := Button.new()
	equip.text = "Equip"
	equip.custom_minimum_size = Vector2(80, 48)
	equip.add_theme_font_size_override("font_size", 15)
	equip.pressed.connect(_on_equip_pressed.bind(index))
	var sell := Button.new()
	sell.text = "Sell\n%s" % GameSettings.format_number(Game.sell_price(item))
	sell.custom_minimum_size = Vector2(80, 48)
	sell.add_theme_font_size_override("font_size", 13)
	sell.tooltip_text = "Sell for %s coins" % GameSettings.format_number(Game.sell_price(item))
	sell.pressed.connect(_on_sell_pressed.bind(index))
	row.add_child(label)
	row.add_child(equip)
	row.add_child(sell)
	return row


func _ink_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", 15)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(200, 0)
	return label

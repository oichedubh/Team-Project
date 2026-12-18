extends Control
## The equipment and inventory screen, opened from the side menu (Equipment).
##   Left:   the hero's 15 gear slots (click one to take it off) and the
##           hero's stats.
##   Middle: the bag slots (each bag adds inventory space; click an empty
##           one to buy a bag) and quick buttons: sort, equip best, sell Commons.
##   Right:  the inventory grid. Click an item to equip it; right-click for
##           options. Green/red arrows show if it beats what's worn.
## Hover anything for details. The fight carries on behind it.
## Everything is made in code from GameSettings, so new slots or bag places
## show up by themselves.

const INK := Color(0.17, 0.14, 0.25) # dark text on parchment
const PARCHMENT := preload("res://assets/images/ui/panel_parchment.png")
const BAG_ICON := preload("res://assets/images/items/bag.png")

var _gear_cells := {} # slot id -> ItemCell
var _bag_cells: Array = [] # ItemCell per bag slot
var _inventory_grid := GridContainer.new()
var _inventory_title := Label.new()
var _stats := Label.new()
var _auto_sell := OptionButton.new()
var _close_button := Button.new()
var _popup := PopupMenu.new()
# What the open right-click menu is about: ["item", index] or ["bag", index].
var _popup_target: Array = []


func _ready() -> void:
	hide()
	add_to_group("pad_screen") # controller focus stays on this screen (controller.gd)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(1280, 720)
	add_child(dim)
	var card := NinePatchRect.new()
	card.name = "Card"
	card.texture = PARCHMENT
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		card.set_patch_margin(side, 24)
	card.position = Vector2(112, 30) # right of the side menu
	card.size = Vector2(1160, 670)
	add_child(card)

	var title := _ink_label("Equipment", 30)
	title.position = Vector2(0, 10)
	title.size = Vector2(1160, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(title)

	_build_gear(card)
	_build_bags_and_actions(card)
	_build_inventory(card)

	_close_button.name = "CloseButton"
	_close_button.text = "Close"
	_close_button.add_theme_font_size_override("font_size", 22)
	_close_button.position = Vector2(978, 604)
	_close_button.size = Vector2(166, 50)
	_close_button.pressed.connect(close)
	card.add_child(_close_button)

	_popup.id_pressed.connect(_on_popup_chosen)
	add_child(_popup)

	Game.gear_changed.connect(_refresh_if_open)
	Game.coins_changed.connect(func() -> void:
		if visible: # only bag prices and stats change with coins
			_refresh_bags()
			_refresh_stats())
	Game.class_changed.connect(_refresh_if_open)
	Game.upgrades_changed.connect(_refresh_if_open)


func open() -> void:
	_refresh()
	show()


func close() -> void:
	_popup.hide()
	hide()


## The controller's B button.
func pad_back() -> void:
	close()


func _refresh_if_open() -> void:
	if visible:
		_refresh()


# --- Building the screen ---

func _build_gear(card: Control) -> void:
	var heading := _ink_label("Worn gear", 22)
	heading.position = Vector2(24, 60)
	card.add_child(heading)
	var grid := GridContainer.new()
	grid.name = "GearGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	grid.position = Vector2(24, 94)
	card.add_child(grid)
	for slot in GameSettings.GEAR_SLOTS:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		var cell := ItemCell.new(72)
		cell.custom_minimum_size = Vector2(82, 72)
		cell.pressed.connect(_on_gear_pressed.bind(slot))
		cell.right_clicked.connect(_on_gear_pressed.bind(slot))
		box.add_child(cell)
		var name_label := _ink_label(GameSettings.GEAR_SLOTS[slot]["name"], 13)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name_label)
		grid.add_child(box)
		_gear_cells[slot] = cell
	_stats.position = Vector2(24, 400)
	_stats.size = Vector2(440, 250)
	_stats.add_theme_color_override("font_color", INK)
	_stats.add_theme_font_size_override("font_size", 17)
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(_stats)


func _build_bags_and_actions(card: Control) -> void:
	var heading := _ink_label("Bags", 22)
	heading.position = Vector2(474, 60)
	card.add_child(heading)
	var grid := GridContainer.new()
	grid.name = "BagGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.position = Vector2(474, 94)
	card.add_child(grid)
	for index in GameSettings.BAG_SLOTS:
		var cell := ItemCell.new(52)
		cell.pressed.connect(_on_bag_pressed.bind(index))
		cell.right_clicked.connect(_open_popup.bind("bag", index))
		grid.add_child(cell)
		_bag_cells.append(cell)

	var actions := VBoxContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override("separation", 4)
	actions.position = Vector2(594, 94)
	card.add_child(actions)
	_add_action(actions, "sort", "Sort\nBy slot, then rarity, then item level.", Game.sort_inventory)
	_add_action(actions, "equip_best", "Equip best\nPuts on every item that makes your hero stronger.", func() -> void:
		if Game.equip_best() > 0:
			Sound.play("upgrade_ding"))
	_add_action(actions, "sell", "Sell all Commons\nSells every Common item in the inventory.", func() -> void:
		if Game.sell_all_below(1) > 0:
			Sound.play("coin_clink"))


func _add_action(parent: Control, id: String, tooltip: String, action: Callable) -> void:
	var cell := ItemCell.new(52)
	cell.name = id
	cell.icon = load("res://assets/images/icons/inv_%s.png" % id)
	cell.plain_tooltip = tooltip
	cell.tooltip_text = " "
	cell.pressed.connect(action)
	parent.add_child(cell)


func _build_inventory(card: Control) -> void:
	_inventory_title.add_theme_color_override("font_color", INK)
	_inventory_title.add_theme_font_size_override("font_size", 22)
	_inventory_title.position = Vector2(656, 60)
	card.add_child(_inventory_title)
	var scroll := ScrollContainer.new()
	scroll.name = "InventoryScroll"
	scroll.position = Vector2(656, 94)
	scroll.size = Vector2(488, 496)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true # scrolls to the item a controller moves onto
	card.add_child(scroll)
	_inventory_grid.name = "InventoryGrid"
	_inventory_grid.columns = 8
	_inventory_grid.add_theme_constant_override("h_separation", 4)
	_inventory_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_inventory_grid)

	var auto_label := _ink_label("Auto-sell new drops:", 17)
	auto_label.position = Vector2(474, 614)
	card.add_child(auto_label)
	_auto_sell.name = "AutoSell"
	_auto_sell.add_item("Off", 0)
	_auto_sell.add_item("Commons", 1)
	_auto_sell.add_item("Up to Uncommons", 2)
	_auto_sell.add_item("Up to Rares", 3)
	_auto_sell.position = Vector2(656, 604)
	_auto_sell.size = Vector2(250, 50)
	_auto_sell.tooltip_text = "Sell new drops of these rarities straight away (an item for an empty slot is still put on)."
	_auto_sell.item_selected.connect(func(index: int) -> void: Game.set_auto_sell(index))
	card.add_child(_auto_sell)


# --- Showing the current state ---

func _refresh() -> void:
	for slot in _gear_cells:
		var cell: ItemCell = _gear_cells[slot]
		var type: String = GameSettings.GEAR_SLOTS[slot]["type"]
		cell.show_item(Game.equipped[slot], load(GameSettings.gear_icon(type)))
		cell.plain_tooltip = "%s (empty)\nMonsters sometimes drop gear, and bosses always do." % GameSettings.GEAR_SLOTS[slot]["name"]
		cell.hint = "Click to take it off."
	_refresh_bags()
	_refresh_inventory()
	_auto_sell.select(Game.auto_sell_below)
	_refresh_stats()


func _refresh_bags() -> void:
	for index in _bag_cells.size():
		var cell: ItemCell = _bag_cells[index]
		var size: int = Game.bags[index]
		cell.icon = BAG_ICON
		cell.tooltip_text = " "
		if size > 0:
			cell.modulate_icon(Color.WHITE)
			cell.set_border(GameSettings.GEAR_RARITIES[0]["colour"])
			cell.set_badge(str(size))
			cell.plain_tooltip = "Inventory bag\n%d slots\n\nRight-click for bag options." % size
		else:
			cell.modulate_icon(Color(1, 1, 1, 0.2))
			cell.set_border(ItemCell.EMPTY_BORDER)
			cell.set_badge("")
			cell.plain_tooltip = "Empty bag slot\nClick to buy a %d-slot bag for %s coins." % [
				GameSettings.BAG_SIZE, GameSettings.format_number(Game.next_bag_cost())]


func _refresh_inventory() -> void:
	_inventory_title.text = "Inventory (%d of %d)" % [Game.inventory.size(), Game.inventory_size()]
	for old in _inventory_grid.get_children():
		_inventory_grid.remove_child(old)
		old.queue_free()
	for index in Game.inventory_size():
		var cell := ItemCell.new(56)
		if index < Game.inventory.size():
			var item: Dictionary = Game.inventory[index]
			cell.show_item(item)
			cell.set_arrow(1 if Game.is_upgrade(item) else -1)
			cell.hint = "Click to equip. Right-click for options."
			cell.pressed.connect(_on_item_pressed.bind(index))
			cell.right_clicked.connect(_open_popup.bind("item", index))
		else:
			cell.tooltip_text = ""
		_inventory_grid.add_child(cell)


func _refresh_stats() -> void:
	_stats.text = "Your hero\nPower: %s     Health: %s\nAttacks every %.2f s     Critical chance: %s%%\nCoin bonus: +%d%%\nArmour: %s     Evasion: %s     Energy shield: %s\n\nGear adds +%s Power and +%s Health, plus its attributes. Hover over an item to see them." % [
		GameSettings.format_number(Game.hero_power()), GameSettings.format_number(Game.hero_max_health()),
		Game.hero_attack_time(), ("%.1f" % (Game.crit_chance() * 100)).trim_suffix(".0"),
		roundi((Game.coin_multiplier() - 1.0) * 100),
		GameSettings.format_number(Game.hero_armour()), GameSettings.format_number(Game.hero_evasion()),
		GameSettings.format_number(Game.hero_energy_shield()),
		GameSettings.format_number(Game.gear_total("power")), GameSettings.format_number(Game.gear_total("health"))]


# --- Clicks ---

func _on_gear_pressed(slot: String) -> void:
	if Game.unequip(slot):
		Sound.play("upgrade_ding")


func _on_item_pressed(index: int) -> void:
	if Game.equip_from_bag(index):
		Sound.play("upgrade_ding")


func _on_bag_pressed(index: int) -> void:
	if Game.bags[index] > 0:
		_open_popup("bag", index)
	elif Game.try_buy_bag(index):
		Sound.play("coin_clink")


## Right-click menu next to the mouse (or next to the item, with a controller's Y).
func _open_popup(kind: String, index: int) -> void:
	_popup.clear()
	_popup_target = [kind, index]
	if kind == "item":
		var item: Dictionary = Game.inventory[index]
		_popup.add_item("Equip", 0)
		_popup.add_item("Sell for %s coins" % GameSettings.format_number(Game.sell_price(item)), 1)
	else:
		_popup.add_item("Sort inventory", 2)
		_popup.add_item("Equip best", 3)
		_popup.add_item("Sell all Commons", 4)
	_popup.add_item("Cancel", 9)
	_popup.position = Vector2i(Pad.popup_position(get_global_mouse_position()))
	_popup.reset_size()
	_popup.popup()


func _on_popup_chosen(id: int) -> void:
	var index: int = _popup_target[1]
	match id:
		0: _on_item_pressed(index)
		1:
			if Game.sell_from_bag(index):
				Sound.play("coin_clink")
		2: Game.sort_inventory()
		3:
			if Game.equip_best() > 0:
				Sound.play("upgrade_ding")
		4:
			if Game.sell_all_below(1) > 0:
				Sound.play("coin_clink")


func _ink_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", font_size)
	return label

extends Control
## The Tower's Cards screen: buy random cards with gems, see the ones you've
## equipped, and pick from your inventory. Pressing a card opens a box about it
## with Equip in it. tower_game.gd makes it and shows it in its CARDS state;
## `game` is that screen, which also lends its button looks.

const ACTIVE_SIZE := Vector2(130, 160)
const TILE_SIZE := Vector2(122, 172) # with the copies under it
const HOLD_TIME := 0.6 # seconds to hold a set's button to rename it

var game: Control

var header: Dictionary
var message: Label
var info_button: Button
var buy_one: Button
var buy_ten: Button
var active_heading: Label
var active_cards: Array[TowerCard] = []
var slot_button: Button
var preset_row: HBoxContainer
var active_row: HBoxContainer
var active_list: ScrollContainer
var card_box: Control # about one card
var card_view: TowerCard
var card_text: Label
var card_levels: VBoxContainer
var equip_button: Button
var master_button: Button
var mastery_text: Label
var chances_box: Control
var chances_list: VBoxContainer
var rename_box: Control
var rename_field: LineEdit
var _held := -1 # the set whose button is being held down...
var _hold_time := 0.0 # ...and for how long
var _renaming := 0
var inventory := {} # card id -> TowerCard


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	message.text = "Cards work for a whole run."
	if not game.progress.saved_run.is_empty():
		message.text = game.progress.cards_stuck()
		if message.text == "":
			message.text = "Cards you change here change in your run too. Padlocked ones stay until it ends."
	if not game.progress.cards_open():
		message.text = "Cards open after you've finished %d runs." % GameSettings.TOWER_CARD_RUNS
	elif game.progress.claim_card_gift():
		message.text = "Here are %d gems for your first two cards." % GameSettings.TOWER_CARD_GIFT
	refresh()
	buy_one.grab_focus.call_deferred()


func _buy(count: int) -> void:
	if game.progress.cards_open(): # if not, the message says why
		game.spend("gems", GameSettings.TOWER_CARD_GEMS * count, _buy_now.bind(count))


func _buy_now(count: int) -> void:
	var found: Array[Dictionary] = game.progress.buy_cards(count)
	if found.is_empty():
		message.text = "Every card is at its top level." if game.progress.card_chances().is_empty() else "Not enough gems. Overlords and milestones give them."
		return
	Sound.play("away_fanfare")
	var counts := {}
	for card in found:
		var card_name: String = GameSettings.TOWER_CARDS[card["id"]]["name"]
		counts[card_name] = counts.get(card_name, 0) + 1
	message.text = "You got: " + ", ".join(counts.keys().map(func(card_name: String) -> String:
		return card_name if counts[card_name] == 1 else "%s ×%d" % [card_name, counts[card_name]]))
	refresh()


## Opens the box about a card, whether you have it or not.
func _look(id: String) -> void:
	if id == "":
		message.text = "An empty slot. Pick a card from your inventory."
		return
	var progress: TowerProgress = game.progress
	var info: Dictionary = GameSettings.TOWER_CARDS[id]
	var rarity: Dictionary = GameSettings.TOWER_CARD_RARITIES[info["rarity"]]
	var level := progress.card_level(id)
	var title: Label = card_box.get_node("%Title")
	title.text = rarity["name"].to_upper()
	title.add_theme_color_override("font_color", Color.WHITE if info["rarity"] == "common" else rarity["colour"])
	card_view.show_card(id, progress, false)
	card_text.text = card_view.about()
	for i in card_levels.get_child_count():
		var row: HBoxContainer = card_levels.get_child(i)
		var here := i + 1 == level
		row.get_child(1).text = GameSettings.tower_card_text(id, i + 1)
		row.get_child(0).add_theme_color_override("font_color", Color.WHITE if here else Color(1, 1, 1, 0.35))
		row.get_child(1).add_theme_color_override("font_color", Color("52c8ff") if here else Color(1, 1, 1, 0.35))
	var lab := "m_" + id
	var mastered := progress.masteries.has(id)
	var problem := progress.mastery_problem(id)
	mastery_text.visible = level == GameSettings.TOWER_CARD_COPIES.size()
	mastery_text.text = "%s: %s\n%s%s" % ["Mastered" if mastered else "Mastery", GameSettings.TOWER_LABS[lab]["name"] + " " + GameSettings.tower_lab_text(lab, progress.labs[lab]), GameSettings.TOWER_LABS[lab]["tip"],
		"" if mastered or problem == "" else "\n" + problem]
	master_button.visible = mastery_text.visible and not mastered and progress.mastery_open()
	master_button.text = "Master it for %s stones" % GameSettings.tower_number(GameSettings.TOWER_MASTERY[id])
	master_button.modulate.a = 1.0 if problem == "" else 0.5
	equip_button.visible = level > 0
	equip_button.text = "Take off" if progress.equipped.has(id) else "Equip"
	card_box.set_meta("card", id)
	card_box.show()
	(equip_button if equip_button.visible else card_box.get_node("%Cross")).grab_focus.call_deferred()


func _equip() -> void:
	var id: String = card_box.get_meta("card")
	close_box()
	_toggle(id)


func _master() -> void:
	var id: String = card_box.get_meta("card")
	if game.progress.mastery_problem(id) == "":
		game.spend("stones", GameSettings.TOWER_MASTERY[id], _master_now.bind(id))


func _master_now(id: String) -> void:
	if game.progress.master(id):
		Sound.play("away_fanfare")
		message.text = "%s is mastered. The Lab can make it stronger." % GameSettings.TOWER_CARDS[id]["name"]
		refresh()
		_look(id)


func _show_chances() -> void:
	for old in chances_list.get_children():
		chances_list.remove_child(old)
		old.queue_free()
	var chances: Dictionary = game.progress.card_chances()
	for rarity: String in GameSettings.TOWER_CARD_RARITIES:
		var info: Dictionary = GameSettings.TOWER_CARD_RARITIES[rarity]
		var ids := chances.keys().filter(func(id: String) -> bool: return GameSettings.TOWER_CARDS[id]["rarity"] == rarity)
		if ids.is_empty():
			continue
		var colour: Color = Color.WHITE if rarity == "common" else info["colour"]
		var heading := PanelContainer.new()
		heading.add_theme_stylebox_override("panel", TowerUI.flat(Color("35324f"), 5))
		heading.add_child(_chance_row(null, info["name"], "%d%%" % roundi(chances[ids[0]] * ids.size()), 20, colour))
		chances_list.add_child(heading)
		for id: String in ids:
			chances_list.add_child(_chance_row(TowerIcon.new(GameSettings.TOWER_CARDS[id]["icon"], Color.WHITE, 24), GameSettings.TOWER_CARDS[id]["name"], "%.2f%%" % chances[id], 17, Color.WHITE))
	chances_box.show()
	chances_box.get_node("%Cross").grab_focus.call_deferred()


func _chance_row(icon: Control, called: String, chance: String, font_size: int, colour: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if icon != null:
		var space := Control.new()
		space.custom_minimum_size = Vector2(22, 0)
		row.add_child(space)
		row.add_child(icon)
	var name_label: Label = game._label(called, font_size, colour)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(game._label(chance + "  ", font_size, colour))
	return row


## Esc: closes a box first. False when there was nothing to close.
func close_box() -> bool:
	if rename_box.visible:
		close_rename()
		return true
	for box: Control in [card_box, chances_box]:
		if box.visible:
			box.hide()
			var from: Control = info_button if box == chances_box else inventory[card_box.get_meta("card")]
			from.grab_focus.call_deferred()
			return true
	return false


func _toggle(id: String) -> void:
	var progress: TowerProgress = game.progress
	if id == "":
		return
	if progress.cards_stuck() != "":
		message.text = progress.cards_stuck()
	elif progress.is_locked(id):
		message.text = "%s can't change during a run." % GameSettings.TOWER_CARDS[id]["name"]
	elif progress.toggle_card(id):
		Sound.play("upgrade_ding")
	elif progress.copies[id] == 0:
		message.text = "You haven't found this card yet."
	else:
		message.text = "All your slots are full. Take a card off first."
	refresh()


func _use_preset(number: int) -> void:
	if rename_box.visible: # it was held down to rename it
		return
	if not game.progress.use_preset(number):
		message.text = game.progress.cards_stuck()
		if message.text == "":
			message.text = "In a run you can only switch to a set with the same padlocked cards."
	refresh()


func _process(delta: float) -> void:
	if _held < 0:
		return
	_hold_time += delta
	if _hold_time >= HOLD_TIME:
		_renaming = _held
		_held = -1
		rename_field.text = game.progress.preset_names[_renaming]
		rename_box.show()
		rename_field.grab_focus()
		rename_field.select_all()


func _hold(number: int) -> void:
	_held = number
	_hold_time = 0.0


func _rename(_text := "") -> void:
	game.progress.rename_preset(_renaming, rename_field.text)
	game.progress.save()
	close_rename()
	refresh()


func close_rename() -> void:
	rename_box.hide()
	preset_row.get_child(_renaming).grab_focus.call_deferred()


func _buy_slot() -> void:
	game.spend("gems", game.progress.card_slot_cost(), _buy_slot_now)


func _buy_slot_now() -> void:
	if game.progress.buy_card_slot():
		refresh()
	else:
		message.text = "Not enough gems for another slot."


func refresh() -> void:
	var progress: TowerProgress = game.progress
	game._empty_field() # so the tower has the new cards
	game.fill_header(header)
	TowerUI.neon_if_new(buy_one, TowerUI.PINK, 1.0 if progress.gems >= GameSettings.TOWER_CARD_GEMS else 0.25)
	TowerUI.neon_if_new(buy_ten, TowerUI.PINK, 1.0 if progress.gems >= GameSettings.TOWER_CARD_GEMS * GameSettings.TOWER_CARD_PACK else 0.25)
	active_heading.text = "%d/%d" % [progress.equipped.size(), progress.card_room()]
	for i in active_cards.size():
		active_cards[i].visible = i < progress.card_room()
		active_cards[i].show_card(progress.equipped[i] if i < progress.equipped.size() else "", progress, false)
	var price := progress.card_slot_cost()
	slot_button.visible = price >= 0
	slot_button.get_node("%Price").text = GameSettings.tower_number(price)
	slot_button.modulate.a = 1.0 if progress.gems >= price else 0.65
	preset_row.visible = progress.labs["presets"] > 0
	for i in preset_row.get_child_count():
		preset_row.get_child(i).text = progress.preset_names[i]
		TowerUI.neon_if_new(preset_row.get_child(i), TowerUI.LIME if i == progress.preset else TowerUI.BLUE, 1.0 if i == progress.preset else 0.6)
	for id: String in inventory:
		inventory[id].show_card(id, progress, progress.equipped.has(id))


func _build() -> void:
	header = game.make_header(self, "CARDS")

	# Buying, which stays put while the rest scrolls.
	var bar := HBoxContainer.new()
	bar.position = Vector2(TowerUI.MARGIN, TowerUI.HEADER_HEIGHT + 12)
	bar.size = Vector2(TowerUI.INSIDE, 54)
	bar.add_theme_constant_override("separation", 10)
	add_child(bar)
	var words: Label = game._label("BUY NEW\nCARD", 18, Color.WHITE)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("line_spacing", -4)
	bar.add_child(words)
	info_button = game._bare_button(_show_chances, "Chances")
	info_button.tooltip_text = "The chance of each card"
	info_button.custom_minimum_size = Vector2(44, 44)
	TowerUI.dress(info_button, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.12)), TowerUI.flat(Color(1, 1, 1, 0.25)))
	TowerUI.put_on(info_button, TowerIcon.new("info", Color.WHITE, 32))
	bar.add_child(info_button)
	buy_one = _buy_button(1, "BuyOne")
	buy_ten = _buy_button(GameSettings.TOWER_CARD_PACK, "BuyTen")
	bar.add_child(buy_one)
	bar.add_child(buy_ten)

	var column: VBoxContainer = game.make_list(self, TowerUI.HEADER_HEIGHT + 72)
	column.add_theme_constant_override("separation", 4)
	message = game._label("", 15, game.SOFT)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(message)
	column.add_child(_heading("ACTIVE"))
	active_heading = game._label("", 17, Color.WHITE)
	active_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(active_heading)
	active_list = ScrollContainer.new() # sideways
	active_list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	active_list.follow_focus = true
	active_list.custom_minimum_size = Vector2(0, ACTIVE_SIZE.y + 12)
	column.add_child(active_list)
	active_row = HBoxContainer.new()
	active_row.add_theme_constant_override("separation", 10)
	active_list.add_child(active_row)
	for i in GameSettings.TOWER_CARD_SLOTS.size() + GameSettings.TOWER_VAULT["card_room"]["keys"].size():
		var card := _card(ACTIVE_SIZE)
		card.pressed.connect(func() -> void: _look(card.id))
		active_cards.append(card)
		active_row.add_child(card)
	slot_button = game._bare_button(_buy_slot, "BuySlot")
	slot_button.tooltip_text = "Equip one more card"
	slot_button.custom_minimum_size = ACTIVE_SIZE
	TowerUI.tile(slot_button, TowerUI.TILE, TowerUI.EDGE)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	var slot_words: Label = game._label("Unlock New\nSlot", 15, Color.WHITE)
	slot_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(slot_words)
	stack.add_child(TowerIcon.new("lock", Color.WHITE, 54))
	var price: HBoxContainer = game._icon_label("gem", game.GEM, 20, 16, true)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.get_child(0).name = "Price"
	stack.add_child(price)
	TowerUI.put_on(slot_button, stack)
	game._own(slot_button, [price.get_child(0)])
	active_row.add_child(slot_button)

	column.add_child(_heading("INVENTORY"))
	preset_row = HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 8)
	column.add_child(preset_row)
	for i in GameSettings.TOWER_PRESETS:
		var button: Button = game._small_button("Set %d" % (i + 1), "Click to switch to this set of cards. Hold to rename it.", _use_preset.bind(i), "Set%d" % (i + 1))
		button.button_down.connect(_hold.bind(i))
		button.button_up.connect(func() -> void: _held = -1)
		button.clip_text = true
		button.add_theme_font_size_override("font_size", 16)
		button.custom_minimum_size = Vector2(0, 38)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		preset_row.add_child(button)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	for id: String in GameSettings.TOWER_CARDS:
		var card := _card(TILE_SIZE)
		card.name = id
		card.foot = 22.0
		card.pressed.connect(_look.bind(id))
		inventory[id] = card
		grid.add_child(card)

	card_box = game._make_popup("", "", [["Equip", _equip], ["Master", _master]], close_box)
	add_child(card_box)
	equip_button = card_box.get_node("%Equip")
	master_button = card_box.get_node("%Master")
	var about := HBoxContainer.new()
	about.add_theme_constant_override("separation", 16)
	card_view = _card(Vector2(144, 200))
	card_view.foot = 22.0
	card_view.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_view.focus_mode = Control.FOCUS_NONE
	about.add_child(card_view)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	about.add_child(side)
	card_text = game._label("", 16, Color.WHITE)
	card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_text.custom_minimum_size = Vector2(262, 60)
	card_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	side.add_child(card_text)
	card_levels = VBoxContainer.new()
	card_levels.add_theme_constant_override("separation", 0)
	side.add_child(card_levels)
	for i in GameSettings.TOWER_CARD_COPIES.size():
		var row := HBoxContainer.new()
		var level: Label = game._label("Lv. %d" % (i + 1), 16, Color.WHITE)
		level.custom_minimum_size = Vector2(110, 0)
		row.add_child(level)
		row.add_child(game._label("", 16, Color.WHITE))
		card_levels.add_child(row)
	card_box.get_node("%Text").hide()
	mastery_text = game._label("", 16, game.SOFT)
	mastery_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mastery_text.custom_minimum_size = Vector2(400, 0)
	card_box.get_node("%Text").add_sibling(mastery_text)
	card_box.get_node("%Text").add_sibling(about)

	chances_box = game._make_popup("Card Chances", "Your chance of each card in the next draw", [], close_box)
	add_child(chances_box)
	var list := ScrollContainer.new()
	list.custom_minimum_size = Vector2(440, 560)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chances_box.get_node("%Text").add_sibling(list)
	chances_list = VBoxContainer.new()
	chances_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chances_list.add_theme_constant_override("separation", 7)
	list.add_child(chances_list)

	rename_box = game._make_popup("Rename this set", "", [["Save name", _rename], ["Cancel", close_rename]])
	rename_field = LineEdit.new()
	rename_field.max_length = GameSettings.TOWER_PRESET_NAME
	rename_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	rename_field.add_theme_font_size_override("font_size", 24)
	rename_field.text_submitted.connect(_rename)
	var text: Label = rename_box.get_node("%Text")
	text.add_sibling(rename_field)
	text.hide()
	add_child(rename_box)


func _card(how_big: Vector2) -> TowerCard:
	var card := TowerCard.new()
	card.custom_minimum_size = how_big
	return card


func _heading(text: String) -> Label:
	var label: Label = game._label(text, 24, Color.WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _buy_button(count: int, called: String) -> Button:
	var button: Button = game._small_button("", "", _buy.bind(count), called)
	button.custom_minimum_size = Vector2(156, 54)
	var row := HBoxContainer.new()
	row.add_child(game._label("×%d" % count, 20, Color.WHITE))
	var space := Control.new()
	space.custom_minimum_size = Vector2(14, 0)
	row.add_child(space)
	row.add_child(game._label(str(count * GameSettings.TOWER_CARD_GEMS), 20, Color.WHITE))
	row.add_child(TowerIcon.new("gem", game.GEM, 24))
	TowerUI.put_on(button, row)
	return button

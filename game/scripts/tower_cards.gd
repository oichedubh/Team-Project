extends Control
## The Tower's Cards screen: buy random cards with gems, see the ones you've
## equipped, and pick from your inventory. tower_game.gd makes it and shows it
## in its CARDS state; `game` is that screen, which also lends its button looks.

const CARD_WIDTH := 166.0
const GAP := 12
const HOLD_TIME := 0.6 # seconds to hold a set's button to rename it
const ONE_ROW := 9 # more tiles than this go in two rows of smaller ones
const LEFT := 27.0

var game: Control

var gems_label: Label
var message: Label
var buy_one: Button
var buy_ten: Button
var active_heading: Label
var active_cards: Array[TowerCard] = []
var slot_button: Button
var preset_row: HBoxContainer
var back_button: Button
var active_row: GridContainer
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
	message.text = "Cards work for a whole run. Click one to equip it or take it off."
	if not game.progress.saved_run.is_empty():
		message.text = game.progress.cards_stuck()
		if message.text == "":
			message.text = "Cards you change here change in your run too. Padlocked ones stay until it ends."
	refresh()
	buy_one.grab_focus.call_deferred()


func _buy(count: int) -> void:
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
	if game.progress.buy_card_slot():
		refresh()
	else:
		message.text = "Not enough gems for another slot."


func refresh() -> void:
	var progress: TowerProgress = game.progress
	game._empty_field() # so the tower has the new cards
	gems_label.text = GameSettings.format_number(progress.gems)
	_price(buy_one, progress.gems >= GameSettings.TOWER_CARD_GEMS)
	_price(buy_ten, progress.gems >= GameSettings.TOWER_CARD_GEMS * GameSettings.TOWER_CARD_PACK)
	active_heading.text = "Active  %d/%d" % [progress.equipped.size(), progress.card_slots]
	buy_one.tooltip_text = _odds()
	buy_ten.tooltip_text = buy_one.tooltip_text
	# The tiles get smaller to fit as you buy slots.
	var tiles := mini(progress.card_slots + 1, active_cards.size())
	var gap := GAP if tiles <= ONE_ROW else 6
	active_row.columns = tiles if tiles <= ONE_ROW else maxi(ceili(tiles / 2.0), ONE_ROW)
	active_row.add_theme_constant_override("h_separation", gap)
	active_row.add_theme_constant_override("v_separation", gap)
	var width := minf(CARD_WIDTH, (1280 - LEFT * 2 + gap) / active_row.columns - gap)
	var height := 168.0 if tiles <= ONE_ROW else 81.0
	slot_button.custom_minimum_size = Vector2(width, height)
	slot_button.add_theme_font_size_override("font_size", 18 if tiles <= ONE_ROW else 13)
	for i in active_cards.size():
		active_cards[i].custom_minimum_size = Vector2(width, height)
		active_cards[i].visible = i < progress.card_slots
		active_cards[i].show_card(progress.equipped[i] if i < progress.equipped.size() else "", progress, false)
	var price := progress.card_slot_cost()
	slot_button.visible = price >= 0
	slot_button.text = "Unlock\nnew slot\n%s gems" % GameSettings.format_number(price)
	_price(slot_button, progress.gems >= price)
	back_button.visible = not progress.saved_run.is_empty()
	preset_row.visible = progress.labs["presets"] > 0
	for i in preset_row.get_child_count():
		preset_row.get_child(i).text = progress.preset_names[i]
		preset_row.get_child(i).modulate.a = 1.0 if i == progress.preset else 0.55
	for id: String in inventory:
		inventory[id].show_card(id, progress, progress.equipped.has(id))


func _price(button: Button, can: bool) -> void:
	button.add_theme_color_override("font_color", game.GEM if can else game.GREY)


func _build() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(LEFT, 12)
	bar.size = Vector2(1280 - LEFT * 2, 48)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	bar.add_child(game._label("Cards", 34, game.GOLD))
	bar.add_child(TowerIcon.new("gem", game.GEM, 34))
	gems_label = game._label("", 28, game.GEM)
	gems_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gems_label)
	bar.add_child(game._label("Buy new card", 20, Color.WHITE))
	buy_one = game._small_button("×1   %d gems" % GameSettings.TOWER_CARD_GEMS, "", _buy.bind(1), "BuyOne")
	buy_ten = game._small_button("×%d   %d gems" % [GameSettings.TOWER_CARD_PACK, GameSettings.TOWER_CARD_PACK * GameSettings.TOWER_CARD_GEMS], "", _buy.bind(GameSettings.TOWER_CARD_PACK), "BuyTen")
	bar.add_child(buy_one)
	bar.add_child(buy_ten)
	back_button = game._small_button("Back to run", "", game._continue_run, "BackToRun")
	bar.add_child(back_button)
	bar.add_child(game._small_button("Main menu", "", game._show_menu, "MainMenu"))

	active_heading = game._label("", 22, Color.WHITE)
	active_heading.position = Vector2(LEFT, 70)
	add_child(active_heading)
	message = game._label("", 17, game.SOFT)
	message.position = Vector2(LEFT + 180, 70)
	message.size = Vector2(1280 - LEFT * 2 - 180, 30)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	message.clip_text = true
	add_child(message)
	active_row = GridContainer.new()
	active_row.position = Vector2(LEFT, 106)
	add_child(active_row)
	for i in GameSettings.TOWER_CARD_SLOTS.size():
		var card := _card(168)
		card.pressed.connect(func() -> void: _toggle(card.id))
		active_cards.append(card)
		active_row.add_child(card)
	slot_button = game._small_button("", "Equip one more card", _buy_slot, "BuySlot")
	for look in ["normal", "hover", "pressed"]:
		var thin: StyleBoxFlat = slot_button.get_theme_stylebox(look).duplicate()
		thin.set_content_margin_all(3)
		slot_button.add_theme_stylebox_override(look, thin)
	active_row.add_child(slot_button)

	var heading: Label = game._label("Inventory", 22, Color.WHITE)
	heading.position = Vector2(LEFT, 284)
	add_child(heading)
	preset_row = HBoxContainer.new()
	preset_row.position = Vector2(LEFT + 626, 279)
	preset_row.add_theme_constant_override("separation", 8)
	add_child(preset_row)
	for i in GameSettings.TOWER_PRESETS:
		var button: Button = game._small_button("Set %d" % (i + 1), "Click to switch to this set of cards. Hold to rename it.", _use_preset.bind(i), "Set%d" % (i + 1))
		button.button_down.connect(_hold.bind(i))
		button.button_up.connect(func() -> void: _held = -1)
		button.clip_text = true
		button.add_theme_font_size_override("font_size", 16)
		button.custom_minimum_size = Vector2(112, 32)
		for look in ["normal", "hover", "pressed"]:
			var style: StyleBoxFlat = button.get_theme_stylebox(look).duplicate()
			style.set_content_margin_all(3)
			button.add_theme_stylebox_override(look, style)
		preset_row.add_child(button)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	var list := ScrollContainer.new()
	list.position = Vector2(LEFT, 318)
	list.size = Vector2(1280 - LEFT * 2 + 14, 390)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.follow_focus = true
	add_child(list)
	list.add_child(grid)
	for id: String in GameSettings.TOWER_CARDS:
		var card := _card(184)
		card.name = id
		card.pressed.connect(_toggle.bind(id))
		inventory[id] = card
		grid.add_child(card)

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


func _card(height: float) -> TowerCard:
	var card := TowerCard.new()
	card.custom_minimum_size = Vector2(CARD_WIDTH, height)
	return card


## The chance of each card in the next draw.
func _odds() -> String:
	var lines := ["One random card. Chances now:"]
	var chances: Dictionary = game.progress.card_chances()
	for rarity: String in GameSettings.TOWER_CARD_RARITIES:
		var ids := chances.keys().filter(func(id: String) -> bool: return GameSettings.TOWER_CARDS[id]["rarity"] == rarity)
		if not ids.is_empty():
			lines.append("%s: %d%%, or %.2f%% for each of %d cards" % [GameSettings.TOWER_CARD_RARITIES[rarity]["name"], roundi(chances[ids[0]] * ids.size()), chances[ids[0]], ids.size()])
	return "\n".join(lines)

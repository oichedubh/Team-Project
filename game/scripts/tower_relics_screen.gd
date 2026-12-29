extends Control
## The Tower's Relics screen: what they add up to, this event's relics, the
## ones for sale, and all of them. tower_game.gd makes it and shows it in its
## RELICS state; `game` is that screen, which also lends its button and box
## looks. The rules are in tower_relics.gd.

const MEDAL := Color("ffb45a")
const ACROSS := 5

var game: Control

var header: Dictionary
var medals_label: Label
var total: Label
var event_title: Label
var event_note: Label
var event_row: HBoxContainer
var shop_note: Label
var shop_grid: GridContainer
var tier_grid: GridContainer
var all_grid: GridContainer
var tiles := {} # relic number -> its tile in the collection
var back_button: Button
var list: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	if tiles.is_empty(): # 300 of them, so only when they're first wanted
		for number: int in TowerRelics.all():
			tiles[number] = _tile(tier_grid if TowerRelics.all()[number].has("tier") else all_grid, number, "all")
	game.progress.relics.news.clear()
	refresh()
	await get_tree().process_frame # the list needs a frame to get its size
	back_button.grab_focus()
	list.scroll_vertical = 0


func refresh() -> void:
	var progress: TowerProgress = game.progress
	var relics := progress.relics
	game.fill_header(header)
	medals_label.text = GameSettings.tower_number(progress.medals)
	total.text = "%d of %d" % [relics.count(progress), TowerRelics.all().size()]
	var sums: Array = GameSettings.TOWER_RELIC_STATS.keys().filter(func(stat: String) -> bool: return relics.bonuses.has(stat)).map(func(stat: String) -> String: return TowerRelics.bonus_text(stat, relics.bonuses[stat]))
	total.text += "\n" + ("They work by themselves, for good. Press one to read about it." if sums.is_empty() else "  ·  ".join(sums))

	var open_now := progress.events.is_open(progress)
	var now := TowerRelics.event_now(progress)
	event_title.text = "This event: " + TowerRelics.event_name(now)
	event_note.text = "%d medals earned so far. Claiming event missions earns them." % progress.events.earned if open_now else "Events open at the wave %d milestone on tier 1." % GameSettings.TOWER_EVENT_WAVE
	_fill(event_row, TowerRelics.in_event(now).filter(func(number: int) -> bool: return TowerRelics.all()[number]["medals"] > 0), "event")
	shop_note.text = _shop_text()
	_fill(shop_grid, (relics.sale(progress) + relics.offers(progress)) if open_now else [], "shop")
	for number: int in tiles:
		_show_tile(tiles[number], number, "all")


func _shop_text() -> String:
	return "New ones for gems in %s. When an event comes back, its older relics are here for medals." % GameSettings.tower_time_text(game.progress.week_ends_in())


## Called every frame while the screen shows, so the clock ticks.
func tick() -> void:
	shop_note.text = _shop_text()


## Puts these relics in a row, making tiles as needed.
func _fill(row: Container, numbers: Array, place: String) -> void:
	while row.get_child_count() < numbers.size():
		_tile(row, numbers[row.get_child_count()], place)
	for i in row.get_child_count():
		var tile: Button = row.get_child(i)
		tile.visible = i < numbers.size()
		if tile.visible:
			_show_tile(tile, numbers[i], place)


func _show_tile(tile: Button, number: int, place: String) -> void:
	var progress: TowerProgress = game.progress
	var info: Dictionary = TowerRelics.all()[number]
	var held := progress.relics.has(progress, number)
	tile.set_meta("relic", number)
	tile.get_meta("icon").show_relic(number, held)
	var words: Label = tile.get_meta("words")
	var money := _money(number)
	if held:
		words.text = TowerRelics.amount_text(info["stat"], info["amount"])
	elif place == "event":
		words.text = "%d medals" % info["medals"]
	elif place == "shop" and money != "":
		words.text = "%s %s" % [GameSettings.tower_number(progress.relics.price(progress, number, money)), money]
	else:
		words.text = "Tier %d" % info["tier"] if info.has("tier") else "–"
	words.modulate = TowerRelicIcon.RARITY[info["rarity"]] if held else MEDAL if place == "event" or money == "medals" and place == "shop" else game.GEM if place == "shop" else game.SOFT
	tile.tooltip_text = info["name"]


## What it's for sale for: "medals" first, as they're cheaper, then "gems".
func _money(number: int) -> String:
	for money: String in ["medals", "gems"]:
		if game.progress.relics.price(game.progress, number, money) >= 0:
			return money
	return ""


func _about(tile: Button) -> void:
	var number: int = tile.get_meta("relic")
	var progress: TowerProgress = game.progress
	var info: Dictionary = TowerRelics.all()[number]
	var how: String
	if info.has("tier"):
		how = "From the wave %s milestone on tier %d." % ["4,500", info["tier"]]
	elif info["medals"] < 0:
		how = "Sold for medals when the event “%s” is on." % TowerRelicList.EVENTS[info["event"]][0]
	else:
		how = "For earning %d medals in the event “%s”." % [info["medals"], TowerRelics.event_name(info["event"])]
	var what := {"small": "%s RELIC" % info["rarity"].to_upper(), "title": info["name"], "change": TowerRelics.bonus_text(info["stat"], info["amount"]), "text": how,
		"facts": [["Yours", "Yes" if progress.relics.has(progress, number) else "Not yet"], ["All your relics", TowerRelics.bonus_text(info["stat"], progress.relics.bonuses.get(info["stat"], 0.0))]]}
	var money := _money(number)
	if money != "":
		var price: int = progress.relics.price(progress, number, money)
		what["button"] = "Buy for %s %s" % [GameSettings.tower_number(price), money]
		what["action"] = func() -> void:
			game.tip_box.close()
			game.spend(money, price, _buy.bind(number, money))
		if progress.get(money) < price:
			what["note"] = "You need %s more %s." % [GameSettings.tower_number(price - progress.get(money)), money]
	elif not progress.relics.has(progress, number) and info.has("event"):
		what["text"] += "\n\nOlder relics are also sold here for gems, %d a week." % GameSettings.TOWER_RELIC_OFFERS
	game.tip_box.open(what, tile)


func _buy(number: int, money: String) -> void:
	if game.progress.relics.buy(game.progress, number, money):
		Sound.play("away_fanfare")
		game._show_banner(TowerRelics.news_text(number))
	refresh()


# --- Building it ---

func _build() -> void:
	header = game.make_header(self, "RELICS")
	var held: HBoxContainer = game._icon_label("medal", MEDAL, 28, 22)
	held.tooltip_text = "Medals"
	medals_label = held.get_child(1)
	header["row"].add_child(held)
	back_button = game.make_footer(self, game._show_menu)
	var column: VBoxContainer = game.make_list(self)
	list = column.get_parent().get_parent()
	column.add_theme_constant_override("separation", 12)
	total = _words(column, 17, Color.WHITE)

	var event := _card(column, MEDAL)
	event_title = _words(event, 20, MEDAL)
	event_note = _words(event, 15, game.SOFT)
	event_row = HBoxContainer.new()
	event_row.alignment = BoxContainer.ALIGNMENT_CENTER
	event_row.add_theme_constant_override("separation", 8)
	event.add_child(event_row)

	var shop := _card(column, game.GEM)
	_words(shop, 20, game.GEM).text = "Older relics for sale"
	shop_note = _words(shop, 15, game.SOFT)
	shop_grid = _grid(shop, 4)
	_words(column, 20, TowerUI.LILAC).text = "One for wave 4,500 on each tier"
	tier_grid = _grid(column, ACROSS)
	_words(column, 20, TowerUI.LILAC).text = "From events"
	all_grid = _grid(column, ACROSS)


func _words(parent: Container, font_size: int, colour: Color) -> Label:
	var label: Label = game._label("", font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _card(column: VBoxContainer, edge: Color) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.TILE, edge, 8, Color(edge, 0.25)))
	column.add_child(card)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	card.add_child(lines)
	return lines


func _grid(parent: Container, across: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = across
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	return grid


func _tile(parent: Container, number: int, place: String) -> Button:
	var tile := Button.new()
	tile.name = "%s%d" % [place.capitalize(), parent.get_child_count() + 1]
	tile.pressed.connect(_about.bind(tile))
	tile.custom_minimum_size = Vector2(94, 96)
	TowerUI.dress(tile, TowerUI.flat(Color("17153a")), TowerUI.flat(Color("2b2760")), TowerUI.flat(TowerUI.HEADER))
	var icon := TowerRelicIcon.new(number, 62)
	icon.position = Vector2(16, 5)
	icon.size = Vector2(62, 62)
	tile.add_child(icon)
	var words: Label = game._label("", 15, Color.WHITE)
	words.position = Vector2(0, 69)
	words.size = Vector2(94, 24)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(words)
	tile.set_meta("icon", icon)
	tile.set_meta("words", words)
	parent.add_child(tile)
	return tile

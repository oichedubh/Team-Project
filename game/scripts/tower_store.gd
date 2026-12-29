extends Control
## The Tower's Store: free gems every day, trades for medals, a bundle, and packs that multiply
## coins for good. Everything is free. tower_game.gd makes it and shows it in
## its STORE state; `game` is that screen, which also lends its button and box
## looks. What's in it is GameSettings.TOWER_STORE.

const MEDAL := Color("ffb45a")

var game: Control

var header: Dictionary
var bonus_label: Label
var gems_button: Button
var gems_note: Label
var bots_button: Button
var packs := {} # pack id -> button and count
var medals_label: Label
var trades_note: Label
var trade_buttons := {} # "gems", "stones" or "shards/kind" -> its button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	refresh()
	gems_button.grab_focus.call_deferred()


func _claim_gems() -> void:
	if game.progress.claim_gems():
		Sound.play("away_fanfare")
		game._show_banner("+%d gems" % GameSettings.TOWER_DAILY_GEMS)
	refresh()


func _claim(id: String) -> void:
	if game.progress.claim_pack(id):
		Sound.play("away_fanfare")
		game._show_banner("%s claimed!" % GameSettings.TOWER_STORE[id]["name"])
	refresh()


## `kind` is for shards.
func _trade(id: String, kind := "") -> void:
	if game.progress.trade(id, kind):
		Sound.play("tower_select")
		var prize: String = "gems" if id == "gems" else "stones" if id == "stones" else GameSettings.TOWER_MODULE_KINDS[kind]["name"].to_lower() + " shards"
		game._show_banner("+%d %s" % [GameSettings.TOWER_TRADES[id]["amount"], prize])
	refresh()


## Called every frame while the screen shows, so the clock ticks.
func refresh() -> void:
	var progress: TowerProgress = game.progress
	game.fill_header(header)
	var ready := progress.gems_ready()
	_show_claim(gems_button, ready)
	gems_note.text = "%d gems ready. New ones come at 00:00." % GameSettings.TOWER_DAILY_GEMS if ready else "More in %s, at 00:00" % GameSettings.tower_time_text(progress.next_gems_in())
	medals_label.text = GameSettings.tower_number(progress.medals)
	trades_note.text = "Each trade makes the next of its kind dearer.\nPrices start again with the next event, in %s." % GameSettings.tower_time_text(progress.event_ends_in())
	var bots := progress.bots
	bots_button.text = "Bots: %d of %d" % [bots.own.size(), GameSettings.TOWER_BOTS.size()] + ("" if bots.all_owned() else "\nThe next costs %s medals" % GameSettings.tower_number(bots.bot_cost()))
	for key: String in trade_buttons:
		var id := key.get_slice("/", 0)
		var price := progress.trade_price(id)
		var button: Button = trade_buttons[key]
		button.text = "%d %s\n%d medals" % [GameSettings.TOWER_TRADES[id]["amount"], id if id != "shards" else GameSettings.TOWER_MODULE_KINDS[key.get_slice("/", 1)]["name"].to_lower() + " shards", price]
		button.modulate.a = 1.0 if progress.medals >= price else 0.45
		button.visible = id != "shards" or progress.modules.opened
	var times := 1.0
	for id: String in packs:
		var pack: Dictionary = GameSettings.TOWER_STORE[id]
		var left: int = pack["limit"] - progress.packs[id]
		times *= pow(pack.get("coins", 1.0), progress.packs[id])
		_show_claim(packs[id]["button"], left > 0)
		packs[id]["count"].text = "%d/%d" % [left, pack["limit"]] if pack["limit"] > 1 else ""
	bonus_label.text = "All coin packs multiply together. Yours: ×%s" % str(times).trim_suffix(".0")


func _show_claim(button: Button, can: bool) -> void:
	button.text = "Free" if can else "Claimed"
	button.modulate.a = 1.0 if can else 0.45


func _build() -> void:
	header = game.make_header(self, "STORE")
	var free: Label = game._label("FREE", 23, Color("2cff3f")) # where the price is, and it is
	free.position = Vector2(100, 48)
	free.size = Vector2(120, 36)
	header["bar"].add_child(free)
	var column: VBoxContainer = game.make_list(self)
	column.add_theme_constant_override("separation", 12)

	var daily := _card(column, "Daily gems", game.GEM, "%d gems every day" % GameSettings.TOWER_DAILY_GEMS, game.GEM)
	daily["prizes"].add_child(_prize("gem", game.GEM, str(GameSettings.TOWER_DAILY_GEMS)))
	gems_note = daily["about"]
	gems_button = _button(_claim_gems, "DailyGems", game.GEM)
	daily["row"].add_child(gems_button)
	_build_event_shop(column)
	for id: String in GameSettings.TOWER_STORE:
		var pack: Dictionary = GameSettings.TOWER_STORE[id]
		var coin_pack: bool = pack.has("coins")
		if coin_pack and bonus_label == null:
			bonus_label = game._label("", 16, Color.WHITE)
			bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(bonus_label)
		var times := str(pack.get("coins", 1.0)).trim_suffix(".0")
		var about := "×%s all coins earned, for good" % times if coin_pack else "For modules: they open at tier 2, wave %d" % GameSettings.TOWER_MODULE_WAVE if pack.has("tickets") else ""
		var made := _card(column, pack["name"], pack["colour"], about, TowerUI.EDGE if coin_pack else pack["colour"])
		var parts: Array[Control] = []
		if coin_pack:
			parts.append(_prize("coin", pack["colour"], "×" + times))
		elif not pack.has("tickets"):
			parts.append(TowerIcon.new(pack["icon"], pack["colour"], 64))
		for money in [["stones", "stone", game.STONE], ["gems", "gem", game.GEM], ["tickets", "ticket", pack["colour"]]]:
			if pack.has(money[0]):
				if coin_pack:
					parts.append(game._label("+", 30, Color.WHITE))
				parts.append(_prize(money[1], money[2], str(pack[money[0]])))
		for part in parts:
			made["prizes"].add_child(part)
		var button := _button(_claim.bind(id), id.to_pascal_case(), TowerUI.PURPLE if coin_pack else pack["colour"])
		made["row"].add_child(button)
		packs[id] = {"button": button, "count": made["count"]}


## Medals from events and the weekly boxes, traded for other things.
func _build_event_shop(column: VBoxContainer) -> void:
	var shop := _card(column, "Event shop", MEDAL, " ", MEDAL)
	trades_note = shop["about"]
	var held := _prize("medal", MEDAL, "0")
	medals_label = held.get_child(1)
	shop["count"].add_sibling(held)
	shop["row"].hide()
	var grid: GridContainer = game._tile_grid()
	shop["row"].add_sibling(grid)
	bots_button = game._small_button("Bots", "Little helpers that circle the tower", game._show_bots, "Bots")
	bots_button.custom_minimum_size = Vector2(0, 58)
	TowerUI.neon(bots_button, MEDAL)
	grid.add_sibling(bots_button)
	for id: String in GameSettings.TOWER_TRADES:
		for kind: String in GameSettings.TOWER_MODULE_KINDS if id == "shards" else [""]:
			var button: Button = game._small_button("", "", _trade.bind(id, kind), "Trade" + (kind if kind != "" else id).capitalize())
			button.custom_minimum_size = Vector2(game.TILE_WIDTH - 14.0, 58)
			button.add_theme_font_size_override("font_size", 16)
			TowerUI.neon(button, {"gems": game.GEM, "stones": game.STONE}.get(id, TowerUI.BLUE))
			grid.add_child(button)
			trade_buttons[id + ("/" + kind if kind != "" else "")] = button


## A box with the pack's name, what it does, its prizes and room for a button.
func _card(column: VBoxContainer, called: String, colour: Color, about: String, edge: Color) -> Dictionary:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.TILE if edge == TowerUI.EDGE else Color("17151f").lerp(edge, 0.05), edge, 12, Color(edge, 0.35)))
	column.add_child(card)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	card.add_child(lines)
	var top := HBoxContainer.new()
	var name_label: Label = game._label(called.to_upper(), 23, colour)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var count: Label = game._label("", 21, colour)
	top.add_child(count)
	lines.add_child(top)
	var about_label: Label = game._label(about, 16, Color.WHITE)
	about_label.visible = about != ""
	lines.add_child(about_label)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 72)
	lines.add_child(row)
	var prizes := HBoxContainer.new()
	prizes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prizes.add_theme_constant_override("separation", 14)
	row.add_child(prizes)
	return {"row": row, "prizes": prizes, "count": count, "about": about_label}


func _prize(icon: String, colour: Color, text: String) -> HBoxContainer:
	var row: HBoxContainer = game._icon_label(icon, colour, 64 if text.begins_with("×") else 34, 23)
	row.get_child(1).text = text
	return row


func _button(action: Callable, called: String, colour: Color) -> Button:
	var button: Button = game._small_button("", "", action, called)
	button.custom_minimum_size = Vector2(124, 58)
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	TowerUI.neon(button, colour)
	return button

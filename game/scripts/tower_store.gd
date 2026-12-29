extends Control
## The Tower's Store: free gems every day, a bundle, and packs that multiply
## coins for good. Everything is free. tower_game.gd makes it and shows it in
## its STORE state; `game` is that screen, which also lends its button and box
## looks. What's in it is GameSettings.TOWER_STORE.

const LEFT := 24.0
const WIDTH := 1232.0
const GAP := 16.0

var game: Control

var coins_label: Label
var gems_label: Label
var stones_label: Label
var bonus_label: Label
var gems_button: Button
var gems_note: Label
var packs := {} # pack id -> button and count
var back_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	refresh()
	(gems_button if game.progress.gems_ready() else back_button).grab_focus.call_deferred()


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


## Called every frame while the screen shows, so the clock ticks.
func refresh() -> void:
	var progress: TowerProgress = game.progress
	coins_label.text = GameSettings.format_number(progress.coins)
	gems_label.text = GameSettings.format_number(progress.gems)
	stones_label.text = GameSettings.format_number(progress.stones)
	var ready := progress.gems_ready()
	_show_claim(gems_button, ready)
	gems_note.text = "Ready now. New ones come at 00:00." if ready else "More in %s, at 00:00" % GameSettings.tower_time_text(progress.next_gems_in())
	var times := 1.0
	for id: String in packs:
		var pack: Dictionary = GameSettings.TOWER_STORE[id]
		var left: int = pack["limit"] - progress.packs[id]
		times *= pow(pack.get("coins", 1.0), progress.packs[id])
		_show_claim(packs[id]["button"], left > 0)
		packs[id]["count"].text = "%d/%d left" % [left, pack["limit"]] if pack["limit"] > 1 else ""
	bonus_label.text = "Coin packs multiply together and last for good. Yours now: ×%s" % str(times).trim_suffix(".0")


func _show_claim(button: Button, can: bool) -> void:
	button.text = "Free: claim" if can else "Claimed"
	button.modulate.a = 1.0 if can else 0.45


func _build() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 12)
	bar.size = Vector2(1240, 48)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	bar.add_child(game._label("Store", 34, game.GOLD))
	bar.add_child(TowerIcon.new("coin", game.GOLD, 34))
	coins_label = game._label("", 26, game.GOLD)
	bar.add_child(coins_label)
	bar.add_child(TowerIcon.new("gem", game.GEM, 34))
	gems_label = game._label("", 26, game.GEM)
	bar.add_child(gems_label)
	bar.add_child(TowerIcon.new("stone", game.STONE, 34))
	stones_label = game._label("", 26, game.STONE)
	stones_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(stones_label)
	back_button = game._small_button("Main menu", "", game._show_menu, "MainMenu")
	bar.add_child(back_button)

	var third := (WIDTH - GAP * 2) / 3.0
	var daily := _panel(Vector2(LEFT, 84), Vector2(third, 260), game.GEM)
	daily.add_child(_line("Daily gems", 28, game.GEM))
	daily.add_child(_prizes([["gem", game.GEM, str(GameSettings.TOWER_DAILY_GEMS)]]))
	gems_note = _line("", 18, game.SOFT)
	daily.add_child(gems_note)
	gems_button = _button(_claim_gems, "DailyGems", game.GEM)
	daily.add_child(gems_button)

	bonus_label = game._label("", 20, Color.WHITE)
	bonus_label.position = Vector2(LEFT, 362)
	bonus_label.size = Vector2(WIDTH, 30)
	bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(bonus_label)

	var column := 0
	var above := 1 # after the daily gems
	for id: String in GameSettings.TOWER_STORE:
		var pack: Dictionary = GameSettings.TOWER_STORE[id]
		var box: VBoxContainer
		if pack.has("coins"):
			box = _panel(Vector2(LEFT + column * (third + GAP), 406), Vector2(third, 294), pack["colour"])
			column += 1
		else:
			box = _panel(Vector2(LEFT + above * (third + GAP), 84), Vector2(third, 260), pack["colour"])
			above += 1
		box.add_child(_line(pack["name"], 28, pack["colour"]))
		var prizes := []
		if pack.has("coins"):
			prizes.append(["coin", pack["colour"], "×%s" % str(pack["coins"]).trim_suffix(".0")])
		if pack.has("stones"):
			prizes.append(["stone", game.STONE, str(pack["stones"])])
		if pack.has("gems"):
			prizes.append(["gem", game.GEM, str(pack["gems"])])
		if pack.has("tickets"):
			prizes.append(["ticket", pack["colour"], str(pack["tickets"])])
		box.add_child(_prizes(prizes))
		if pack.has("tickets"):
			box.add_child(_line("For modules: tier 2, wave %d" % GameSettings.TOWER_MODULE_WAVE, 18, game.SOFT))
		if pack.has("coins"):
			box.add_child(_line("All coins earned ×%s, for good" % str(pack["coins"]).trim_suffix(".0"), 18, game.SOFT))
		var count := _line("", 18, game.SOFT)
		count.visible = pack["limit"] > 1
		box.add_child(count)
		var button := _button(_claim.bind(id), id.to_pascal_case(), pack["colour"])
		box.add_child(button)
		packs[id] = {"button": button, "count": count}


func _panel(at: Vector2, how_big: Vector2, colour: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.size = how_big
	var style: StyleBoxFlat = game._box(game.CARD, colour)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	return column


func _line(text: String, font_size: int, colour: Color) -> Label:
	var label: Label = game._label(text, font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## A row of pictures with amounts: [icon, colour, text] each.
func _prizes(parts: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for part in parts:
		row.add_child(TowerIcon.new(part[0], part[1], 60))
		row.add_child(game._label(part[2] + "   ", 32, Color.WHITE))
	return row


func _button(action: Callable, called: String, colour: Color) -> Button:
	var button: Button = game._small_button("", "", action, called)
	button.custom_minimum_size = Vector2(220, 54)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for look in [["normal", 0.65], ["hover", 0.5], ["pressed", 0.8]]:
		button.add_theme_stylebox_override(look[0], game._box(colour.darkened(look[1]), colour, 6))
	return button

extends Control
## Polyglow's own menu: Campaign (the level list), Endless, Daily challenge,
## Options and Quit (back to the nine games),
## with the Daily Lights cards in the corner. Built in code in The Tower's
## style. polyglow_game.gd shows it and does what's chosen.

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

var game: Control # polyglow_game.gd
var page := "" # "main", "levels", "lights" or "options"

var _first: Control # what gets focus first on this page
var _settings: SettingsPanel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("pad_screen")
	resized.connect(func() -> void:
		if visible and page != "":
			open(page))


## Shows a page, built afresh so its stars and bests are up to date.
func open(which := "main") -> void:
	page = which
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var back := ColorRect.new()
	back.color = TowerUI.BODY
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	add_child(_purse())
	match which:
		"levels": _build_levels()
		"lights": _build_lights()
		"options": _build_options()
		_: _build_main()


## Controller B.
func pad_back() -> void:
	if page != "main":
		open("main")


func pad_first_focus() -> Control:
	return _first if is_instance_valid(_first) else null


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not is_instance_valid(_settings) and page != "main" and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		open("main")


## "2026-12-30" -> "30 December".
static func nice_date(date: String) -> String:
	var parts := date.split("-")
	return "%d %s" % [int(parts[2]), MONTHS[int(parts[1]) - 1]] if parts.size() == 3 else date


# --- The main page ---

func _build_main() -> void:
	var column := _column(14)
	var shapes := HBoxContainer.new()
	shapes.alignment = BoxContainer.ALIGNMENT_CENTER
	for kind: String in PolyglowRules.KINDS:
		shapes.add_child(PolyglowIcon.new(kind, 64))
	column.add_child(shapes)
	var title: Label = game.make_label("POLYGLOW", 72, TowerUI.LILAC)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var stars: int = PolyglowLevels.saved_stars().reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	var today := PolyglowLevels.today()
	var streak := PolyglowLevels.streak(today)
	var daily := "%s: %s" % [nice_date(today), "done, play again?" if PolyglowLevels.daily_done(today) else "ready to play"]
	if streak > 0:
		daily += "   ·   %d in a row" % streak
	var best: Dictionary = PolyglowLevels.best_endless()
	for entry in [
			["Campaign", "%d levels   ·   %d of %d stars" % [PolyglowLevels.LEVELS.size(), stars, PolyglowLevels.LEVELS.size() * 3], open.bind("levels"), TowerUI.PURPLE],
			["Endless", "Best %d, stage %d" % [best["score"], best["stage"]] if best["score"] > 0 else "Play for a high score", game.play_endless, TowerUI.BLUE],
			["Daily challenge", daily, game.play_daily, game.GOLD],
			["Options", "", open.bind("options"), TowerUI.LIME],
			["Quit", "", game._to_all_games, TowerUI.PINK]]:
		var button: Button = game.make_button(entry[0] if entry[1] == "" else "", entry[2], entry[3], 56.0 if entry[1] == "" else 82.0)
		if entry[1] != "":
			var stack := VBoxContainer.new()
			stack.add_theme_constant_override("separation", 0)
			for line in [[entry[0], 26, Color.WHITE], [entry[1], 17, entry[3].lerp(Color.WHITE, 0.5)]]:
				var label: Label = game.make_label(line[0], line[1], line[2])
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				stack.add_child(label)
			TowerUI.put_on(button, stack)
		button.name = String(entry[0]).to_pascal_case()
		column.add_child(button)
	var ready: bool = PolyglowLights.any_full(today)
	var lights: Button = game.make_button("Open chest!" if ready else "Daily Lights", open.bind("lights"), game.GOLD if ready else TowerUI.TEAL)
	lights.name = "DailyLights"
	lights.tooltip_text = "Finish daily tasks to light lamps and open chests"
	lights.position = Vector2(maxf(20.0, (size.x - 1074.0) / 2.0), 17)
	lights.size = Vector2(170, 50)
	add_child(lights)
	column.get_node("Quit").tooltip_text = "Back to the nine games"
	_focus(column.get_node("Campaign"))


# --- The Campaign's levels ---

func _build_levels() -> void:
	_heading("CAMPAIGN")
	var stars := PolyglowLevels.saved_stars()
	var open_levels := PolyglowLevels.unlocked()
	var columns := 4 if game.is_tall() else 6
	var width := (minf(size.x, 1102.0) - 28.0 - 14.0 * (columns - 1)) / columns
	var grid := GridContainer.new()
	grid.name = "Levels"
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.position = Vector2(0, 86)
	scroll.size = Vector2(size.x, size.y - 86)
	add_child(scroll)
	var edges := MarginContainer.new()
	edges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edges.add_theme_constant_override("margin_top", 22)
	edges.add_theme_constant_override("margin_bottom", 22)
	scroll.add_child(edges)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	edges.add_child(grid)
	for i in PolyglowLevels.LEVELS.size():
		var unlocked := i < open_levels
		var colour := TowerUI.TEAL if stars[i] > 0 else TowerUI.PURPLE
		var button: Button = game.make_button("", game.play_level.bind(i), colour, 112.0)
		button.name = "Level%d" % (i + 1)
		button.custom_minimum_size.x = width
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 0)
		var number: Label = game.make_label(str(i + 1), 30, Color.WHITE)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(number)
		if unlocked:
			var name_label: Label = game.make_label(PolyglowLevels.LEVELS[i]["name"], 16 if columns == 6 else 14, game.SOFT)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stack.add_child(name_label)
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			for star in 3:
				row.add_child(TowerIcon.new("star", game.GOLD if star < stars[i] else TowerUI.NAV_ICON, 24))
			stack.add_child(row)
		else:
			button.disabled = true
			button.add_theme_stylebox_override("disabled", TowerUI.box(TowerUI.DARK_TILE, TowerUI.DARK_EDGE, 8, Color.TRANSPARENT))
			number.modulate.a = 0.4
			stack.add_child(TowerIcon.new("lock", Color(1, 1, 1, 0.4), 34))
			button.tooltip_text = "Clear level %d to open this one" % i
		TowerUI.put_on(button, stack)
		grid.add_child(button)
	_back_button()
	_focus(grid.get_child(open_levels - 1))


# --- Daily Lights ---

func _build_lights() -> void:
	_heading("DAILY LIGHTS")
	var today := PolyglowLevels.today()
	var now := PolyglowLights.state(today)
	var tall: bool = game.is_tall()
	var width := minf(size.x - 28.0, 1074.0)
	var column := VBoxContainer.new()
	column.position = Vector2((size.x - width) / 2.0, 100)
	column.size = Vector2(width, size.y - 114.0)
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var words: Label = game.make_label("Finish a card's task to light a lamp, one a day on each card. Light all six to open its chest.", 18, game.SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.custom_minimum_size = Vector2(width, 0)
	column.add_child(words)
	var grid := GridContainer.new()
	grid.name = "Cards"
	grid.columns = 1 if tall else 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	column.add_child(grid)
	_back_button()
	_focus(get_node("Back"))
	for i in PolyglowLights.CARDS.size():
		var card := _light_card(i, now, today, width if tall else (width - 28.0) / 3.0)
		grid.add_child(card)
		if PolyglowLights.is_full(i, today):
			_focus(card.find_child("OpenChest", true, false))


# One card: its lamps, today's task and what's in the chest.
func _light_card(index: int, now: Dictionary, today: String, width: float) -> PanelContainer:
	var card: Dictionary = now["cards"][index]
	var full: bool = card["lit"] >= PolyglowLights.LAMPS
	var colour: Color = [TowerUI.TEAL, TowerUI.PURPLE, game.GOLD][index]
	var panel := PanelContainer.new()
	panel.name = PolyglowLights.CARDS[index]["name"]
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.POPUP, colour, 16, Color(colour, 0.35)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var top := HBoxContainer.new()
	var title: Label = game.make_label(panel.name, 26, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var left := PolyglowLights.days_left(index, today)
	top.add_child(game.make_label("Full" if full else "Last day" if left == 1 else "%d days left" % left, 16, colour.lerp(Color.WHITE, 0.5)))
	stack.add_child(top)
	var lamps := HBoxContainer.new()
	lamps.name = "Lamps"
	lamps.alignment = BoxContainer.ALIGNMENT_CENTER
	lamps.add_theme_constant_override("separation", 4)
	for i in PolyglowLights.LAMPS:
		lamps.add_child(PolyglowIcon.new("lamp_on" if i < card["lit"] else "lamp_off", 44))
	stack.add_child(lamps)

	var prize := PolyglowLights.prize(index)
	var chest := "%d Lumens" % prize[0]
	if prize[1] > 0:
		chest += " and %d %s" % [prize[1], "Zap" if prize[1] == 1 else "Zaps"]
	if full:
		var button: Button = game.make_button("Open chest", func() -> void:
			if PolyglowLights.open_chest(index, today):
				Sound.play("away_fanfare")
			open("lights"), game.GOLD)
		stack.add_child(button)
	else:
		var job := PolyglowLights.task(index, today)
		var lit_today: bool = card["last"] == today
		var words := PolyglowLights.task_words(index, today)
		words += "\n" + ("Lit for today. A new task comes at midnight." if lit_today else "%d of %d" % [mini(now["counts"].get(job[0], 0), job[1]), job[1]])
		var label: Label = game.make_label(words, 18, Color.WHITE)
		label.name = "Task"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(0, 50)
		stack.add_child(label)
	var inside := HBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_child(TowerIcon.new("gift", game.GOLD, 28))
	inside.add_child(game.make_label(chest, 18, game.GOLD))
	stack.add_child(inside)
	return panel


# --- Options ---

func _build_options() -> void:
	_heading("OPTIONS")
	var column := GridContainer.new()
	column.columns = 1 if game.is_tall() else 2
	column.add_theme_constant_override("h_separation", 20)
	column.add_theme_constant_override("v_separation", 16)
	var middle := _column(16)
	middle.add_child(column)
	var hints := _option("Hints", GameSettings.POLYGLOW_HINTS_KEY, true, ["Off", "On"])
	hints.tooltip_text = "Wiggle a swap when you haven't played for a while"
	column.add_child(hints)
	column.add_child(_option("Speed", GameSettings.POLYGLOW_FAST_KEY, false, ["Normal", "Fast"]))
	for entry: Array in [["Music", GameSettings.POLYGLOW_MUSIC_KEY, true, "Only in Polyglow. How loud it is is in the settings below"], ["Sound effects", GameSettings.POLYGLOW_SOUNDS_KEY, true, "Only in Polyglow. How loud they are is in the settings below"],
			["Vibration", GameSettings.POLYGLOW_VIBRATE_KEY, true, "A phone or controller buzzes when a special piece goes off"], ["Flashing effects", GameSettings.POLYGLOW_FLASH_KEY, true, "Off makes blasts softer and stops the flickering"],
			["Plain grey board", GameSettings.POLYGLOW_PLAIN_KEY, false, "A grey board behind the pieces, which keep their colours"]]:
		var option := _option(entry[0], entry[1], entry[2], ["Off", "On"])
		option.tooltip_text = entry[3]
		column.add_child(option)
	var settings: Button = game.make_button("Sound, screen and buttons", _open_settings, TowerUI.BLUE, 60.0)
	settings.name = "Settings"
	middle.add_child(settings)
	_back_button()
	_focus(hints)


# A button that turns something on and off: "Hints:  On".
func _option(words: String, key: String, usual: bool, names: Array) -> Button:
	var button: Button = game.make_button("", func() -> void: pass, TowerUI.PURPLE, 60.0)
	button.name = words.to_pascal_case()
	button.custom_minimum_size.x = 400
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var show_now := func() -> void:
		button.text = "%s:  %s" % [words, names[int(Prefs.get_value(key, usual))]]
	button.pressed.connect(func() -> void:
		Prefs.set_value(key, not Prefs.get_value(key, usual))
		game.apply_options()
		show_now.call())
	show_now.call()
	return button


func _open_settings() -> void:
	_settings = game.open_settings_on(self, func() -> void: find_child("Settings", true, false).grab_focus.call_deferred())


# --- Shared parts ---

# A column of buttons in the middle of the screen.
func _column(gap: int) -> VBoxContainer:
	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(480, 0)
	column.add_theme_constant_override("separation", gap)
	middle.add_child(column)
	return column


func _heading(text: String) -> void:
	var bar := ColorRect.new()
	bar.color = TowerUI.HEADER
	bar.size = Vector2(size.x, 84)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	var label: Label = game.make_label(text, 34, Color.WHITE)
	label.position = Vector2(maxf(20.0, (size.x - 1074.0) / 2.0), 0)
	label.size = Vector2(300, 84)
	add_child(label)


# How many Lumens there are, in the top corner of the main page or beside
# the Back button.
func _purse() -> HBoxContainer:
	var purse := HBoxContainer.new()
	purse.name = "Purse"
	purse.z_index = 1
	purse.mouse_filter = Control.MOUSE_FILTER_PASS
	purse.tooltip_text = "Lumens: earned with new stars and Daily challenges, spent on boosters and extra moves"
	purse.add_child(PolyglowIcon.new("lumen", 40))
	purse.add_child(game.make_label(str(PolyglowLevels.lumens()), 24, game.GOLD))
	purse.position = Vector2(size.x - maxf(20.0, (size.x - 1074.0) / 2.0) - (85.0 if page == "main" else 255.0), 20)
	purse.size = Vector2(85, 44)
	return purse


func _back_button() -> void:
	var button: Button = game.make_button("Back", open.bind("main"), TowerUI.BLUE)
	button.name = "Back"
	button.position = Vector2(size.x - 150.0 - maxf(20.0, (size.x - 1074.0) / 2.0), 17)
	button.size = Vector2(150, 50)
	add_child(button)


func _focus(button: Control) -> void:
	_first = button
	(func() -> void:
		if is_instance_valid(button) and button.is_visible_in_tree():
			button.grab_focus()).call_deferred()

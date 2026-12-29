extends Control
## The Tower's Bots screen: buy bots with medals, raise their parts, teach them
## something new for stones, and switch between sets. tower_game.gd makes it and
## shows it in its BOTS state; `game` is that screen, which also lends its
## button and box looks. The rules are in tower_bots.gd.

const MEDAL := Color("ffb45a")

var game: Control

var header: Dictionary
var medals_label: Label
var note: Label
var list: ScrollContainer
var set_row: HBoxContainer
var set_buttons: Array[Button] = []
var cards := {} # bot -> buy, about, row, cells, switch_button and path_button
var path_button: Button
var respec_button: Button
var back_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	refresh()
	var first: Dictionary = cards.values()[0]
	await get_tree().process_frame # the cards take their sizes first, or the list scrolls too far
	if is_visible_in_tree():
		(first["buy"] if first["buy"].visible else first["cells"].values()[0]).grab_focus()
		list.scroll_vertical = 0


# --- What the buttons do ---

func _done(worked: bool, words := "") -> void:
	if worked:
		Sound.play("tower_select")
		if words != "":
			game._show_banner(words)
	refresh()


func _buy_bot(bot: String) -> void:
	var bots: TowerBots = game.progress.bots
	var bought := bots.buy_bot(game.progress, bot)
	_done(bought, "%s joins you" % GameSettings.TOWER_BOTS[bot]["name"])
	if bought:
		cards[bot]["cells"].values()[0].grab_focus.call_deferred()


func _press_part(bot: String, part: String) -> void:
	var bots: TowerBots = game.progress.bots
	if part == "plus" and not bots.plus.has(bot):
		_done(bots.learn(game.progress, bot), "%s can now do %s" % [GameSettings.TOWER_BOTS[bot]["name"], GameSettings.TOWER_BOTS[bot]["plus"]["name"]])
	else:
		_done(bots.buy(game.progress, bot, part))


func _switch(bot: String) -> void:
	if not game.progress.saved_run.is_empty():
		game._show_banner("Bots can't be switched until your run ends")
	_done(game.progress.bots.switch(game.progress, bot))


func _share_path(bot: String) -> void:
	var bots: TowerBots = game.progress.bots
	if not game.progress.saved_run.is_empty():
		game._show_banner("Paths can't change until your run ends")
	elif not bots.together.has(bot) and bots.together.size() >= bots.places:
		game._show_banner("The shared path is full. Take a bot off it first")
	_done(bots.share_path(game.progress, bot))


func _open_place() -> void:
	_done(game.progress.bots.open_place(game.progress), "%d bots can share a path now" % maxi(2, game.progress.bots.places + 1))


func _choose_set(number: int) -> void:
	var bots: TowerBots = game.progress.bots
	var price := bots.set_cost(number)
	if number == bots.set_now:
		return
	if not game.progress.saved_run.is_empty():
		game._show_banner("Sets can't change until your run ends")
	elif price > game.progress.medals:
		game._show_banner("Set %d needs %s more medals" % [number + 1, GameSettings.tower_number(price - game.progress.medals)])
	elif price == 0:
		_use_set(number)
	else:
		game.ask("Switch to set %d?" % (number + 1), "Medals are in one set at a time. Switching %s %s medals, and switching back does the opposite." % ["takes" if price > 0 else "gives you back", GameSettings.tower_number(absi(price))], "Switch", _use_set.bind(number))


func _use_set(number: int) -> void:
	_done(game.progress.bots.use_set(game.progress, number))


func _ask_respec() -> void:
	var bots: TowerBots = game.progress.bots
	var problem := bots.respec_problem(game.progress)
	if problem != "":
		game._show_banner(problem)
		return
	var price := bots.respec_cost(game.progress)
	game.ask("Undo all your bots?", "You get back all %s medals spent on them, for %s. The bots in this set and all their levels go. Research, and anything bought with stones, stays." % [GameSettings.tower_number(bots.spent()), "%d gems" % price if price > 0 else "nothing"], "Get my medals back", func() -> void:
		_done(bots.respec(game.progress), "Your medals are back"))


func _about(bot: String) -> void:
	var info: Dictionary = GameSettings.TOWER_BOTS[bot]
	var facts := []
	for part: String in info["parts"]:
		facts.append([info["parts"][part]["name"], _value(bot, part)])
	if game.progress.bots.plus.has(bot):
		facts.append([info["plus"]["name"], _value(bot, "plus")])
	game.tip_box.open({"small": "BOT", "title": info["name"], "text": info["tip"], "facts": facts}, cards[bot]["buy"] if cards[bot]["buy"].visible else cards[bot]["cells"].values()[0])


func _about_part(bot: String, part: String) -> void:
	var bots: TowerBots = game.progress.bots
	var info := GameSettings.tower_bot_part(bot, part)
	var what := {"small": GameSettings.TOWER_BOTS[bot]["name"].to_upper(), "title": info["name"], "text": info["tip"], "change": _change(bot, part),
		"facts": [["Level", "%d/%d" % [bots.level(bot, part), info["max"]]]]}
	if part == "cooldown" and game.progress.vault.has("bot_slider"):
		what["adjust"] = func(by: int) -> String:
			var now: float = game.rules.bots.amount(game.rules, bot, "cooldown")
			if by != 0 and (by < 0 or now < info["from"]):
				bots.set_slower(bot, bots.slower.get(bot, 0) + by * GameSettings.TOWER_BOT_STEP)
				game.progress.save()
				refresh()
			return "%s longer: %s" % [_seconds(bots.slower.get(bot, 0)), _value(bot, "cooldown")]
	game.tip_box.open(what, cards[bot]["cells"][part])


func _seconds(count: int) -> String:
	return "%d s" % count


# --- Showing it ---

func _value(bot: String, part: String) -> String:
	return GameSettings.tower_bot_text(bot, part, GameSettings.tower_bot_value(bot, "plus", game.progress.bots.level(bot, part)) if part == "plus" else game.rules.bots.amount(game.rules, bot, part))


func _change(bot: String, part: String) -> String:
	if game.progress.bots.cost(bot, part) < 0:
		return _value(bot, part)
	var next: float = GameSettings.tower_bot_part(bot, part)["step"] + (GameSettings.tower_bot_value(bot, "plus", game.progress.bots.level(bot, part)) if part == "plus" else game.rules.bots.amount(game.rules, bot, part))
	return "%s » %s" % [_value(bot, part), GameSettings.tower_bot_text(bot, part, next)]


func refresh() -> void:
	var progress: TowerProgress = game.progress
	var bots := progress.bots
	game.fill_header(header)
	medals_label.text = GameSettings.tower_number(progress.medals)
	note.text = "Bots circle the tower and work by themselves. Medals come from events and weekly boxes." if bots.own.is_empty() \
		else "Own all five and each can learn something new." if not bots.all_owned() else "Press a name to read what it does."
	var count := bots.set_count(progress)
	set_row.visible = count > 1
	for i in set_buttons.size():
		set_buttons[i].visible = i < count
		TowerUI.neon_if_new(set_buttons[i], TowerUI.LIME if i == bots.set_now else TowerUI.BLUE, 1.0 if i == bots.set_now else 0.6)
	for bot: String in cards:
		var parts: Dictionary = cards[bot]
		var owned := bots.own.has(bot)
		parts["buy"].visible = not owned
		parts["about"].visible = not owned
		parts["row"].visible = owned
		parts["switch"].visible = owned
		parts["path"].visible = owned and bots.places > 0
		if not owned:
			parts["buy"].text = "Buy for %s medals" % GameSettings.tower_number(bots.bot_cost())
			parts["buy"].modulate.a = 1.0 if progress.medals >= bots.bot_cost() else 0.45
		parts["switch"].text = "Off" if bots.off.has(bot) else "On"
		TowerUI.neon_if_new(parts["switch"], TowerUI.PINK if bots.off.has(bot) else TowerUI.LIME)
		parts["path"].text = "Shared path" if bots.together.has(bot) else "Own path"
		TowerUI.neon_if_new(parts["path"], TowerUI.LIME if bots.together.has(bot) else TowerUI.BLUE, 1.0 if bots.together.has(bot) else 0.6)
		for part: String in parts["cells"]:
			_refresh_part(bot, part, parts["cells"][part])
	path_button.visible = bots.can_open_place()
	path_button.text = "%s for %s stones" % ["Let 2 bots share a path" if bots.places == 0 else "One more bot on the shared path", GameSettings.tower_number(GameSettings.TOWER_BOT_PATH_STONES)]
	path_button.modulate.a = 1.0 if progress.stones >= GameSettings.TOWER_BOT_PATH_STONES else 0.45
	respec_button.visible = bots.spent() > 0
	respec_button.text = "Get my medals back" + (" (%d gems)" % bots.respec_cost(progress) if bots.respec_cost(progress) > 0 else "")
	respec_button.modulate.a = 1.0 if bots.respec_problem(progress) == "" else 0.45


func _refresh_part(bot: String, part: String, button: Button) -> void:
	var bots: TowerBots = game.progress.bots
	var info := GameSettings.tower_bot_part(bot, part)
	button.visible = part != "plus" or bots.all_owned()
	if part == "plus" and not bots.plus.has(bot):
		game._fill_button(button, info["name"], "Learn it", GameSettings.tower_number(GameSettings.TOWER_BOT_PLUS_STONES), "stone", game.progress.stones >= GameSettings.TOWER_BOT_PLUS_STONES, info["tip"])
		return
	var price := bots.cost(bot, part)
	game._fill_button(button, info["name"], _value(bot, part), "Max" if price < 0 else GameSettings.tower_number(price), "" if price < 0 else "medal",
		price >= 0 and game.progress.medals >= price, "%s\n%s\nLevel %d of %d" % [info["tip"], _change(bot, part), bots.level(bot, part), info["max"]])


# --- Building it ---

func _build() -> void:
	header = game.make_header(self, "BOTS")
	var held: HBoxContainer = game._icon_label("medal", MEDAL, 28, 22)
	held.tooltip_text = "Medals"
	medals_label = held.get_child(1)
	header["row"].add_child(held)
	back_button = game.make_footer(self, game._show_store)
	back_button.text = "Back to the Store"
	var column: VBoxContainer = game.make_list(self)
	list = column.get_parent().get_parent()
	column.add_theme_constant_override("separation", 12)
	note = game._label("", 16, game.SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	set_row = HBoxContainer.new()
	set_row.add_theme_constant_override("separation", 8)
	column.add_child(set_row)
	for i in GameSettings.TOWER_BOT_SETS[0] + GameSettings.TOWER_BOT_SETS[1]:
		var button: Button = game._small_button("Set %d" % (i + 1), "", _choose_set.bind(i), "Set%d" % (i + 1))
		button.custom_minimum_size = Vector2(0, 46)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		set_row.add_child(button)
		set_buttons.append(button)
	for bot: String in GameSettings.TOWER_BOTS:
		cards[bot] = _bot_card(column, bot)
	path_button = game._small_button("", "Bots on the shared path go round together, so their circles overlap", _open_place, "OpenPlace")
	path_button.custom_minimum_size = Vector2(0, 54)
	TowerUI.neon(path_button, game.STONE)
	column.add_child(path_button)
	respec_button = game._small_button("", "Undoes every bot, so you can choose again", _ask_respec, "Respec")
	respec_button.custom_minimum_size = Vector2(0, 50)
	TowerUI.neon(respec_button, TowerUI.PINK, 0.7)
	column.add_child(respec_button)


func _bot_card(column: VBoxContainer, bot: String) -> Dictionary:
	var info: Dictionary = GameSettings.TOWER_BOTS[bot]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.TILE, info["colour"], 8, Color(info["colour"], 0.25)))
	column.add_child(card)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	card.add_child(lines)
	var top := HBoxContainer.new()
	top.custom_minimum_size = Vector2(0, 40)
	top.add_theme_constant_override("separation", 8)
	lines.add_child(top)
	top.add_child(TowerIcon.new(info["icon"], info["colour"], 34))
	var called: Label = game._label(info["name"], 22, info["colour"])
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.size_flags_vertical = Control.SIZE_FILL
	called.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	called.mouse_filter = Control.MOUSE_FILTER_PASS
	game._name_button(called, _about.bind(bot))
	top.add_child(called)
	var path: Button = game._small_button("", "Whether it goes round with the other bots on the shared path", _share_path.bind(bot), "Path")
	path.custom_minimum_size = Vector2(120, 40)
	path.add_theme_font_size_override("font_size", 16)
	top.add_child(path)
	var switch_button: Button = game._small_button("", "Whether it works in your runs", _switch.bind(bot), "Switch")
	switch_button.custom_minimum_size = Vector2(64, 40)
	switch_button.add_theme_font_size_override("font_size", 17)
	top.add_child(switch_button)
	var about: Label = game._label(info["tip"], 16, Color.WHITE)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(about)
	var buy: Button = game._small_button("", "", _buy_bot.bind(bot), "Buy" + info["name"])
	buy.custom_minimum_size = Vector2(0, 50)
	buy.set_meta("about", _about.bind(bot))
	TowerUI.neon(buy, MEDAL)
	lines.add_child(buy)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(0, 88)
	lines.add_child(row)
	var cells := {}
	for part: String in info["parts"].keys() + ["plus"]:
		var button: Button = game.part_button(_press_part.bind(bot, part), _about_part.bind(bot, part), part)
		if part == "plus": # on a line of its own
			button.custom_minimum_size = Vector2(0, 84)
			lines.add_child(button)
		else:
			row.add_child(button)
		cells[part] = button
	return {"buy": buy, "about": about, "row": row, "switch": switch_button, "path": path, "cells": cells}

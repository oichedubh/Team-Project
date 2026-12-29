extends Control
## The Tower's Lab screen: up to 5 labs, each running one piece of research.
## Pressing one opens Select research, the list of what can be started, and
## pressing something there says what it does before it starts.
## Research that isn't open yet is hidden, and Hide maxed hides what's finished.
## tower_game.gd makes it and shows it in its LAB state; `game` is that screen,
## which also lends its button and box looks.

var game: Control

var header: Dictionary
var message: Label
var labs: Array[Dictionary] = [] # card, name, title, change, running, bar, time, rush, unlock and start
var buttons := {} # research id -> its button
var headings := {} # group -> its heading
var more_label: Label
var hide_button: Button
var list_button: Button
var back_button: Button # when it was opened from a run
var list_box: Control # Select research
var boost_box: Control # what cells can do for one lab
var boost_title: Label
var boost_note: Label
var boost_cells: Label
var boost_buttons: Array[Button] = [] # one for each speed and length
var cells_label: Label

var _boosting := 0 # the lab that box is about


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	refresh()
	_focus.call_deferred()


func _focus() -> void:
	for parts in labs:
		if parts["start"].is_visible_in_tree():
			parts["start"].grab_focus()
			return
	list_button.grab_focus()


func _open_list() -> void:
	refresh()
	list_box.show()
	for button: Button in buttons.values():
		if button.visible:
			button.grab_focus.call_deferred()
			return
	hide_button.grab_focus.call_deferred()


## Esc: closes the list first. False when there was nothing to close.
func close_box() -> bool:
	if boost_box.visible:
		boost_box.hide()
		labs[_boosting]["boost"].grab_focus.call_deferred()
		return true
	if not list_box.visible:
		return false
	list_box.hide()
	_focus.call_deferred()
	return true


## Pressing a piece of research: what it does and costs. Nothing starts until
## you press Research.
func _look(id: String) -> void:
	var progress: TowerProgress = game.progress
	var info: Dictionary = GameSettings.TOWER_LABS[id]
	var level: int = progress.labs[id]
	var what := {"small": "RESEARCH", "title": info["name"], "text": info["tip"], "facts": [["Level", "%d / %d" % [level, info["max"]]]]}
	if level >= info["max"]:
		what["change"] = GameSettings.tower_lab_text(id, level)
		what["note"] = "This is at its top level."
	else:
		if info["max"] > 1:
			what["title"] += " Lv.%d" % (level + 1)
		what["change"] = _change(id, level)
		what["price"] = GameSettings.tower_number(progress.research_cost(id))
		what["time"] = GameSettings.tower_time_text(progress.research_time(id))
		what["note"] = _problem(id, progress)
		if not progress.is_researching(id):
			what["button"] = "Research"
			what["action"] = _research.bind(id)
	if info.has("adjust") and level > 0:
		what["adjust"] = _adjust.bind(id)
	game.tip_box.open(what, buttons[id])


## The - and + in the box: which level a run uses, up to the one reached.
func _adjust(by: int, id: String) -> String:
	var progress: TowerProgress = game.progress
	if not progress.saved_run.is_empty():
		return "In use: Lv.%d (%s)\nFixed until the run ends" % [progress.used_level(id), GameSettings.tower_lab_text(id, progress.used_level(id))]
	if by != 0:
		progress.choose_level(id, progress.used_level(id) + by)
		progress.save()
	return "In use: Lv.%d (%s)" % [progress.used_level(id), GameSettings.tower_lab_text(id, progress.used_level(id))]


## Why this can't start now, or "".
func _problem(id: String, progress: TowerProgress) -> String:
	if progress.is_researching(id):
		return "A lab is working on this now."
	if not progress.lab_open():
		return "Reach wave %d on tier 1 to open the Lab." % GameSettings.TOWER_LAB_WAVE
	if progress.research.size() >= progress.lab_slots:
		return "Every lab is busy. Rush one, or wait for it to finish."
	if progress.coins < progress.research_cost(id):
		return "You need %s more coins." % GameSettings.tower_number(progress.research_cost(id) - progress.coins)
	return "" if progress.can_research(id) else "This can't start yet."


func _research(id: String) -> void:
	var progress: TowerProgress = game.progress
	if progress.start_research(id):
		Sound.play("tower_select")
		close_box()
	refresh()


func _switch_auto(lab: int) -> void:
	game.progress.switch_lab_auto(lab)
	Sound.play("tower_select")
	refresh()
	if not labs[lab]["waiting"].visible and labs[lab]["start"].is_visible_in_tree():
		labs[lab]["start"].grab_focus()


func _rush(lab: int) -> void:
	var job: Dictionary = game.progress.job_in(lab)
	if not job.is_empty():
		game.spend("gems", GameSettings.tower_rush_cost(game.progress.time_left(job["id"])), _rush_now.bind(job["id"]))


func _rush_now(id: String) -> void:
	if game.progress.rush(id):
		game._check_research()
	refresh()


func _unlock() -> void:
	game.spend("gems", game.progress.lab_slot_cost(), _unlock_now)


func _unlock_now() -> void:
	if game.progress.buy_lab_slot():
		Sound.play("away_fanfare")
	refresh()


func _open_boosts(lab: int) -> void:
	_boosting = lab
	_refresh_boosts()
	boost_box.show()
	boost_buttons[0].grab_focus.call_deferred()


func _boost(which: int, hours: int) -> void:
	var progress: TowerProgress = game.progress
	if progress.boost_problem(_boosting, which, hours) == "":
		game.spend("cells", GameSettings.TOWER_BOOSTS[which][1] * hours, _boost_now.bind(_boosting, which, hours))
	else:
		boost_note.text = progress.boost_problem(_boosting, which, hours)


func _boost_now(lab: int, which: int, hours: int) -> void:
	if game.progress.buy_boost(lab, which, hours):
		Sound.play("tower_select")
		game._check_research()
	_refresh_boosts()
	refresh()


func _refresh_boosts() -> void:
	var progress: TowerProgress = game.progress
	boost_title.text = "BOOST LAB %d" % (_boosting + 1)
	boost_cells.text = GameSettings.tower_number(progress.cells)
	var left := progress.boost_left(_boosting)
	boost_note.text = "Working ×%s as fast for %s more.\nPick the same speed to add time." % [_speed(progress.boost_times(_boosting)), GameSettings.tower_time_text(left)] if left > 0.0 \
		else "Makes this lab work faster for a while. Elites drop cells."
	for i in boost_buttons.size():
		var which := i / GameSettings.TOWER_BOOST_HOURS.size()
		var hours: int = GameSettings.TOWER_BOOST_HOURS[i % GameSettings.TOWER_BOOST_HOURS.size()]
		boost_buttons[i].modulate.a = 1.0 if progress.boost_problem(_boosting, which, hours) == "" else 0.4


func _speed(times: float) -> String:
	return str(times).trim_suffix(".0")


## Called every frame while the screen shows, so the clocks tick.
func refresh() -> void:
	var progress: TowerProgress = game.progress
	game.fill_header(header)
	back_button.visible = game.lab_in_run
	message.text = "Your run is waiting. New research works in it as soon as it's done." if game.lab_in_run else "Research carries on with the game closed."
	cells_label.text = GameSettings.tower_number(progress.cells)
	if not progress.lab_open():
		message.text = "Reach wave %d on tier 1 to open the Lab." % GameSettings.TOWER_LAB_WAVE
	elif progress.research.size() == progress.lab_slots:
		message.text = "Every lab is busy. Rush one, or wait for it to finish."
	for i in labs.size():
		_refresh_lab(i, progress)
	hide_button.get_meta("icon").show_kind("box_on" if progress.hide_maxed else "box_off")
	var showing := {}
	var locked := 0
	for id: String in buttons:
		var open := progress.research_open(id)
		var shown: bool = open and not (progress.hide_maxed and progress.labs[id] >= GameSettings.TOWER_LABS[id]["max"])
		locked += int(not open and not GameSettings.TOWER_LABS[id].has("needs_mastery"))
		if shown:
			showing[GameSettings.TOWER_LABS[id]["group"]] = true
			_refresh_research(id, progress)
		elif buttons[id].has_focus():
			hide_button.grab_focus()
		buttons[id].visible = shown
	for group: String in headings:
		headings[group].visible = showing.has(group)
	more_label.visible = locked > 0
	more_label.text = "%d more to open, by reaching later waves and tiers." % locked


func _refresh_lab(lab: int, progress: TowerProgress) -> void:
	var parts := labs[lab]
	var job := progress.job_in(lab)
	var running := not job.is_empty()
	parts["card"].visible = lab <= progress.lab_slots
	parts["unlock"].visible = lab == progress.lab_slots
	parts["running"].visible = running
	parts["start"].visible = not running and lab < progress.lab_slots
	parts["name"].text = "Lab %d" % (lab + 1)
	parts["boost"].visible = lab < progress.lab_slots
	if lab < progress.lab_slots and progress.boost_left(lab) > 0.0:
		parts["name"].text += "   ·   ×%s for %s" % [_speed(progress.boost_times(lab)), GameSettings.tower_time_text(progress.boost_left(lab))]
	if lab == progress.lab_slots:
		var price := progress.lab_slot_cost()
		parts["unlock"].get_node("%Name").text = "Unlock lab %d" % (lab + 1)
		parts["unlock"].get_node("%Price").text = GameSettings.tower_number(price)
		parts["unlock"].modulate.a = 1.0 if progress.gems >= price and progress.lab_open() else 0.55
	var auto := progress.lab_auto.has(lab)
	parts["waiting"].visible = auto and not running
	if parts["waiting"].visible:
		var next: String = progress.lab_auto[lab]
		var short := progress.research_cost(next) - progress.coins
		parts["waiting"].text = "Auto: %s Lv.%d %s\nPress to stop" % [GameSettings.TOWER_LABS[next]["name"], progress.labs[next] + 1, "needs %s more coins" % GameSettings.tower_number(short) if short > 0 else "is waiting"]
	TowerUI.neon_if_new(parts["auto"], TowerUI.LIME if auto else TowerUI.BLUE, 1.0 if auto else 0.5)
	parts["auto"].text = "Auto\non" if auto else "Auto\noff"
	if not running:
		return
	var id: String = job["id"]
	var left := progress.time_left(id)
	var gems := GameSettings.tower_rush_cost(left)
	parts["title"].text = "%s Lv.%d" % [GameSettings.TOWER_LABS[id]["name"], progress.labs[id] + 1]
	parts["change"].text = _change(id, progress.labs[id])
	parts["bar"].value = 1.0 - progress.work_left(lab) / maxf(1.0, job["time"])
	parts["time"].text = GameSettings.tower_time_text(left)
	parts["rush"].get_node("%Price").text = GameSettings.tower_number(gems)
	parts["rush"].modulate.a = 1.0 if progress.gems >= gems else 0.6


func _refresh_research(id: String, progress: TowerProgress) -> void:
	var info: Dictionary = GameSettings.TOWER_LABS[id]
	var level: int = progress.labs[id]
	var maxed: bool = level >= info["max"]
	var running := progress.is_researching(id)
	var can := progress.can_research(id)
	var button: Button = buttons[id]
	button.get_node("%Name").text = info["name"] if maxed or info["max"] == 1 else "%s Lv.%d" % [info["name"], level + 1]
	button.get_node("%Value").text = GameSettings.tower_lab_text(id, level) if maxed else _change(id, level)
	button.get_node("%Time").text = "Done" if maxed else GameSettings.tower_time_text(progress.research_time(id))
	button.get_node("%Price").text = GameSettings.tower_number(progress.research_cost(id)) if not maxed else ""
	button.get_node("%Icon").visible = not maxed
	button.tooltip_text = "%s\nLevel %d/%d" % [info["tip"], level, info["max"]]
	button.get_node("%Words").modulate.a = 0.25 if running else 1.0
	button.get_node("%Busy").visible = running
	# Red when it costs more than you have, as well as while no lab is free.
	var short: bool = not maxed and not running and progress.coins < progress.research_cost(id)
	TowerUI.tile_if_new(button, TowerUI.RED_TILE if short else TowerUI.TILE if can or maxed else TowerUI.TILE.darkened(0.35), TowerUI.RED_EDGE if short else TowerUI.EDGE if can else TowerUI.EDGE.darkened(0.45))


## "×1.00 » ×1.02", or just what it opens.
func _change(id: String, level: int) -> String:
	if GameSettings.TOWER_LABS[id]["format"] == "unlock":
		return "Opens it for good"
	return "%s » %s" % [GameSettings.tower_lab_text(id, level), GameSettings.tower_lab_text(id, level + 1)]


func _build() -> void:
	header = game.make_header(self, "LAB")
	list_button = game._head_button("All research", "Everything that can be researched", _open_list, "AllResearch", TowerUI.BLUE)
	var held: HBoxContainer = game._icon_label("cell", game.CELL, 26, 21)
	held.tooltip_text = "Cells, from elites. They boost labs"
	cells_label = held.get_child(1)
	header["row"].add_child(held)
	header["row"].add_child(list_button)
	var column: VBoxContainer = game.make_list(self)
	column.add_theme_constant_override("separation", 12)
	message = game._label("", 15, game.SOFT)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(message)
	for i in GameSettings.TOWER_LAB_SLOTS.size():
		var made := _lab_card(i)
		labs.append(made)
		column.add_child(made["card"])
	back_button = game.make_footer(self, game._back_to_run)
	back_button.text = "Back to battle"
	_build_list()
	_build_boosts()


func _lab_card(lab: int) -> Dictionary:
	var made := {}
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.TILE, TowerUI.BLUE, 2, Color(TowerUI.BLUE, 0.35)))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	card.add_child(column)
	made["card"] = card
	made["name"] = game._label("", 17, Color.WHITE)
	var top := TowerUI.flat(TowerUI.CELL_FILL, 4)
	top.content_margin_left = 10
	made["name"].add_theme_stylebox_override("normal", top)
	column.add_child(made["name"])
	var boost: Button = game._small_button("Boost", "Make this lab faster for a while, for cells", _open_boosts.bind(lab), "Boost%d" % (lab + 1))
	boost.add_theme_font_size_override("font_size", 16)
	boost.custom_minimum_size = Vector2(0, 0)
	made["name"].custom_minimum_size = Vector2(0, 40)
	made["name"].add_child(boost)
	boost.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	boost.offset_left = -96
	boost.offset_right = -4
	boost.offset_top = 3
	boost.offset_bottom = -3
	made["name"].mouse_filter = Control.MOUSE_FILTER_PASS
	TowerUI.neon(boost, game.CELL, 0.8)
	made["boost"] = boost

	# While it's busy: what's running, Rush, and how long is left.
	var running := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		running.add_theme_constant_override("margin_" + side, 10)
	running.custom_minimum_size = Vector2(0, 140)
	column.add_child(running)
	made["running"] = running
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	running.add_child(rows)
	var row := HBoxContainer.new()
	rows.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 6)
	made["title"] = game._label("", 19, Color.WHITE)
	made["change"] = game._label("", 17, Color.WHITE)
	words.add_child(made["title"])
	words.add_child(made["change"])
	row.add_child(words)
	var rush: Button = game._bare_button(_rush.bind(lab), "Rush%d" % (lab + 1))
	rush.tooltip_text = "Finish it now for gems"
	rush.custom_minimum_size = Vector2(108, 62)
	TowerUI.tile(rush, TowerUI.TILE, TowerUI.CELL_EDGE, 2)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 0)
	TowerUI.fill(stack, 2, 2, 2, 2)
	var rush_word: Label = game._label("Rush", 17, Color.WHITE)
	rush_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rush_word.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(rush_word)
	var price := _price("gem", game.GEM, 16)
	price["panel"].add_theme_stylebox_override("panel", TowerUI.flat(TowerUI.CELL_FILL, 2))
	stack.add_child(price["panel"])
	rush.add_child(stack)
	game._own(rush, [price["label"]])
	var auto: Button = game._small_button("", "Goes straight on to the next level each time, when you have the coins", _switch_auto.bind(lab), "Auto%d" % (lab + 1))
	auto.custom_minimum_size = Vector2(70, 62)
	auto.add_theme_font_size_override("font_size", 16)
	row.add_child(auto)
	made["auto"] = auto
	row.add_child(rush)
	made["rush"] = rush
	var progress_bar: ProgressBar = game._bar(TowerUI.TEAL, 34)
	progress_bar.max_value = 1.0
	made["time"] = game._bar_label(progress_bar, 18)
	rows.add_child(progress_bar)
	made["bar"] = progress_bar

	# While it's empty, and before it's unlocked.
	var start: Button = game._bare_button(_open_list, "Start%d" % (lab + 1))
	start.text = "Start research"
	start.add_theme_font_size_override("font_size", 22)
	start.custom_minimum_size = Vector2(0, 110)
	TowerUI.dress(start, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.08)), TowerUI.flat(Color(1, 1, 1, 0.16)))
	column.add_child(start)
	made["start"] = start
	var waiting: Button = game._small_button("", "Stop waiting to research the next level", _switch_auto.bind(lab), "Waiting%d" % (lab + 1))
	waiting.custom_minimum_size = Vector2(0, 54)
	waiting.add_theme_font_size_override("font_size", 16)
	TowerUI.neon(waiting, TowerUI.LIME, 0.8)
	column.add_child(waiting)
	made["waiting"] = waiting
	var unlock: Button = game._bare_button(_unlock, "Unlock%d" % (lab + 1))
	unlock.tooltip_text = "Run one more piece of research at a time"
	unlock.custom_minimum_size = Vector2(0, 140)
	TowerUI.dress(unlock, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.08)), TowerUI.flat(Color(1, 1, 1, 0.16)))
	var offer := VBoxContainer.new()
	var offer_name: Label = game._label("", 24, Color.WHITE)
	offer_name.name = "Name"
	offer_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offer.add_child(offer_name)
	var cost: HBoxContainer = game._icon_label("gem", game.GEM, 30, 24)
	cost.alignment = BoxContainer.ALIGNMENT_CENTER
	cost.get_child(1).name = "Price"
	offer.add_child(cost)
	TowerUI.put_on(unlock, offer)
	game._own(unlock, [offer_name, cost.get_child(1)])
	column.add_child(unlock)
	made["unlock"] = unlock
	return made


func _price(icon: String, colour: Color, font_size: int) -> Dictionary:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = game._icon_label(icon, colour, font_size + 4, font_size, true)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.get_child(0).name = "Price"
	box.add_child(row)
	return {"panel": box, "label": row.get_child(0)}


## The speeds a lab can be boosted to, and what each costs.
func _build_boosts() -> void:
	boost_box = Control.new()
	boost_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boost_box.add_to_group("pad_screen")
	boost_box.hide()
	add_child(boost_box)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boost_box.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boost_box.add_child(centre)
	var card := PanelContainer.new()
	var look := TowerUI.box(TowerUI.POPUP, TowerUI.EDGE, 0, Color(TowerUI.GLOW, 0.6))
	look.set_border_width_all(3)
	look.set_corner_radius_all(10)
	look.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", look)
	centre.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	boost_title = game._label("", 23, Color.WHITE)
	boost_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(boost_title)
	var held: HBoxContainer = game._icon_label("cell", game.CELL, 26, 21)
	held.alignment = BoxContainer.ALIGNMENT_CENTER
	boost_cells = held.get_child(1)
	column.add_child(held)
	boost_note = game._label("", 16, game.SOFT)
	boost_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boost_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boost_note.custom_minimum_size = Vector2(440, 48)
	column.add_child(boost_note)
	var grid := GridContainer.new()
	grid.columns = GameSettings.TOWER_BOOST_HOURS.size() + 1
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for text: String in ["Speed", "1 hour", "8 hours", "24 hours"]:
		grid.add_child(game._label(text, 16, game.SOFT))
	for which in GameSettings.TOWER_BOOSTS.size():
		var boost: Array = GameSettings.TOWER_BOOSTS[which]
		var speed_label: Label = game._label("×" + _speed(boost[0]), 20, Color.WHITE)
		speed_label.custom_minimum_size = Vector2(64, 0)
		grid.add_child(speed_label)
		for hours: int in GameSettings.TOWER_BOOST_HOURS:
			var button: Button = game._small_button(GameSettings.tower_number(boost[1] * hours), "×%s for %d hour%s" % [_speed(boost[0]), hours, "" if hours == 1 else "s"], _boost.bind(which, hours), "Boost_%d_%d" % [which, hours])
			button.custom_minimum_size = Vector2(118, 44)
			button.add_theme_font_size_override("font_size", 18)
			grid.add_child(button)
			boost_buttons.append(button)
	var close: Button = game._small_button("Close", "Close", close_box, "CloseBoosts")
	close.custom_minimum_size = Vector2(0, 46)
	column.add_child(close)


## Select research: almost the whole screen, over the labs.
func _build_list() -> void:
	list_box = Control.new()
	list_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	list_box.add_to_group("pad_screen")
	list_box.hide()
	add_child(list_box)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	list_box.add_child(dim)
	var card := Panel.new()
	TowerUI.fill(card, 12, 24, 12, 24)
	var look := TowerUI.box(TowerUI.POPUP, TowerUI.EDGE, 0, Color(TowerUI.GLOW, 0.6))
	look.set_border_width_all(3)
	look.set_corner_radius_all(10)
	card.add_theme_stylebox_override("panel", look)
	list_box.add_child(card)
	var title: Label = game._label("SELECT RESEARCH", 23, Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 14)
	title.size = Vector2(TowerUI.WIDTH - 24, 34)
	card.add_child(title)
	var cross: Button = game._bare_button(close_box, "Cross")
	cross.tooltip_text = "Close"
	cross.position = Vector2(TowerUI.WIDTH - 24 - 54, 12)
	cross.size = Vector2(40, 40)
	TowerUI.dress(cross, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.12)), TowerUI.flat(Color(1, 1, 1, 0.25)))
	TowerUI.put_on(cross, TowerIcon.new("cross", Color.WHITE, 28))
	card.add_child(cross)
	hide_button = game._tick_button("Hide maxed", "Leaves out upgrades and research at their top level", game._toggle_hide_maxed, "HideMaxed")
	hide_button.position = Vector2(14, 60)
	hide_button.size = Vector2(TowerUI.WIDTH - 52, 42)
	hide_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	hide_button.add_theme_font_size_override("font_size", 17)
	hide_button.get_meta("icon").position = Vector2(12, 10)
	card.add_child(hide_button)

	var list := ScrollContainer.new()
	TowerUI.fill(list, 14, 112, 8, 10)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.follow_focus = true
	card.add_child(list)
	var groups := VBoxContainer.new()
	groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	groups.add_theme_constant_override("separation", 8)
	list.add_child(groups)
	for group: String in GameSettings.TOWER_LAB_GROUPS:
		headings[group] = game._label("%s RESEARCH" % GameSettings.TOWER_LAB_GROUPS[group].to_upper(), 20, Color.WHITE)
		headings[group].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		headings[group].custom_minimum_size = Vector2(0, 36)
		groups.add_child(headings[group])
		var grid: GridContainer = game._tile_grid()
		groups.add_child(grid)
		for id: String in GameSettings.TOWER_LABS:
			if GameSettings.TOWER_LABS[id]["group"] == group:
				buttons[id] = _research_button(id)
				grid.add_child(buttons[id])
	more_label = game._label("", 16, game.SOFT)
	more_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	groups.add_child(more_label)


func _research_button(id: String) -> Button:
	var button: Button = game._bare_button(_look.bind(id), id)
	button.custom_minimum_size = Vector2(236, 118)
	var words := VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TowerUI.fill(words, 14, 8, 10, 8)
	button.add_child(words)
	var parts: Array[Node] = [words]
	for entry in [["Name", 17], ["Value", 16]]:
		var label: Label = game._label("", entry[1], Color.WHITE)
		label.name = entry[0]
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(label)
		parts.append(label)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.add_child(row)
	var time: Label = game._label("", 16, Color.WHITE)
	time.name = "Time"
	time.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(time)
	var price: Label = game._label("", 16, Color.WHITE)
	price.name = "Price"
	row.add_child(price)
	var icon := TowerIcon.new("coin", game.GOLD, 20)
	icon.name = "Icon"
	row.add_child(icon)
	var busy: Label = game._label("Researching...", 21, Color.WHITE)
	busy.name = "Busy"
	busy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	busy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(busy)
	parts.append_array([time, price, icon, busy])
	game._own(button, parts)
	return button

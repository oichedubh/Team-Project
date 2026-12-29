extends Control
## The Tower's Lab screen: up to 5 numbered labs on the left, each running one
## piece of research, and everything there is to research on the right.
## tower_game.gd makes it and shows it in its LAB state; `game` is that screen,
## which also lends its button and box looks.

const LEFT_WIDTH := 480.0
const RIGHT := 516.0
const LIST_WIDTH := 748.0

var game: Control

var coins_label: Label
var gems_label: Label
var message: Label
var labs: Array[Dictionary] = [] # card, name, change, bar, time, rush and unlock
var buttons := {} # research id -> its button
var back_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	refresh()
	(buttons.values()[0] if game.progress.lab_open() else back_button).grab_focus.call_deferred()


func _research(id: String) -> void:
	var progress: TowerProgress = game.progress
	if progress.start_research(id):
		Sound.play("upgrade_ding")
	refresh()


func _rush(lab: int) -> void:
	var job: Dictionary = game.progress.job_in(lab)
	if not job.is_empty() and game.progress.rush(job["id"]):
		game._check_research()
	refresh()


func _unlock() -> void:
	if game.progress.buy_lab_slot():
		Sound.play("away_fanfare")
	refresh()


## Called every frame while the screen shows, so the clocks tick.
func refresh() -> void:
	var progress: TowerProgress = game.progress
	coins_label.text = GameSettings.format_number(progress.coins)
	gems_label.text = GameSettings.format_number(progress.gems)
	message.text = "Pick research on the right. It carries on with the game closed."
	if not progress.lab_open():
		message.text = "Reach wave %d on tier 1 to open the Lab." % GameSettings.TOWER_LAB_WAVE
	elif progress.research.size() == progress.lab_slots:
		message.text = "Every lab is busy. Rush one, or wait for it to finish."
	for i in labs.size():
		_refresh_lab(i, progress)
	for id: String in buttons:
		_refresh_research(id, progress)


func _refresh_lab(lab: int, progress: TowerProgress) -> void:
	var parts := labs[lab]
	var job := progress.job_in(lab)
	var running := not job.is_empty()
	parts["card"].visible = lab <= progress.lab_slots
	parts["unlock"].visible = lab == progress.lab_slots
	for part: String in ["change", "bar", "rush"]:
		parts[part].visible = running
	if lab >= progress.lab_slots:
		parts["name"].text = "Lab %d" % (lab + 1)
		var price := progress.lab_slot_cost()
		parts["unlock"].text = "Unlock lab %d:  %s gems" % [lab + 1, GameSettings.format_number(price)]
		parts["unlock"].add_theme_color_override("font_color", game.GEM if progress.gems >= price and progress.lab_open() else game.GREY)
		return
	parts["name"].text = "Lab %d:  empty" % (lab + 1)
	if not running:
		return
	var id: String = job["id"]
	var left := progress.time_left(id)
	var gems := GameSettings.tower_rush_cost(left)
	parts["name"].text = "Lab %d:  %s Lv. %d" % [lab + 1, GameSettings.TOWER_LABS[id]["name"], progress.labs[id] + 1]
	parts["change"].text = _change(id, progress.labs[id])
	parts["bar"].value = 1.0 - left / maxf(1.0, job["time"])
	parts["time"].text = GameSettings.tower_time_text(left)
	parts["rush"].text = "Rush\n%s gems" % GameSettings.format_number(gems)
	parts["rush"].add_theme_color_override("font_color", game.GEM if progress.gems >= gems else game.GREY)


func _refresh_research(id: String, progress: TowerProgress) -> void:
	var info: Dictionary = GameSettings.TOWER_LABS[id]
	var level: int = progress.labs[id]
	var maxed: bool = level >= info["max"]
	var running := progress.is_researching(id)
	var can := progress.can_research(id)
	var button: Button = buttons[id]
	var top: String = info["name"] if maxed or info["max"] == 1 else "%s Lv. %d" % [info["name"], level + 1]
	var middle := GameSettings.tower_lab_text(id, level) if maxed else _change(id, level)
	var bottom := "Done" if maxed else "%s   ·   %s coins" % [GameSettings.tower_time_text(progress.research_time(id)), GameSettings.format_number(progress.research_cost(id))]
	if running:
		bottom = "Researching..."
	elif not maxed and not progress.research_open(id):
		bottom = "Opens at wave %d" % maxi(GameSettings.TOWER_LAB_WAVE, info.get("needs_wave", 0))
		if progress.labs.get(info.get("needs_lab", ""), 1) == 0:
			bottom = "Needs %s" % GameSettings.TOWER_LABS[info["needs_lab"]]["name"]
		elif info.has("needs_tier"):
			bottom += ", tier %d" % info["needs_tier"]
	button.text = "%s\n%s\n%s" % [top, middle, bottom]
	button.tooltip_text = "%s\nLevel %d of %d" % [info["tip"], level, info["max"]]
	var colour: Color = game.LAB_COLOUR if can or running else game.DIM_EDGE
	if button.get_meta("look", []) != [colour, running, can]:
		button.set_meta("look", [colour, running, can])
		var fill: Color = game.CARD.lerp(game.LAB_COLOUR, 0.3) if running else game.CARD
		button.add_theme_stylebox_override("normal", game._box(fill, colour, 6))
		button.add_theme_stylebox_override("hover", game._box(fill.lightened(0.1), colour.lightened(0.2), 6))
		button.add_theme_stylebox_override("pressed", game._box(fill.darkened(0.2), colour, 6))
		button.add_theme_color_override("font_color", Color.WHITE if can or running else game.GREY)


## "×1.00 to ×1.02", or just what it opens.
func _change(id: String, level: int) -> String:
	if GameSettings.TOWER_LABS[id]["format"] == "unlock":
		return "Opens it for good"
	return "%s to %s" % [GameSettings.tower_lab_text(id, level), GameSettings.tower_lab_text(id, level + 1)]


func _build() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 12)
	bar.size = Vector2(1240, 48)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	bar.add_child(game._label("Lab", 34, game.LAB_COLOUR))
	bar.add_child(TowerIcon.new("coin", game.GOLD, 34))
	coins_label = game._label("", 26, game.GOLD)
	bar.add_child(coins_label)
	bar.add_child(TowerIcon.new("gem", game.GEM, 34))
	gems_label = game._label("", 26, game.GEM)
	gems_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gems_label)
	back_button = game._small_button("Main menu", "", game._show_menu, "MainMenu")
	bar.add_child(back_button)

	message = game._label("", 17, game.SOFT)
	message.position = Vector2(20, 66)
	add_child(message)
	var column := VBoxContainer.new()
	column.position = Vector2(20, 100)
	column.size = Vector2(LEFT_WIDTH, 0)
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	for i in GameSettings.TOWER_LAB_SLOTS.size():
		var made := _lab_card(i)
		labs.append(made)
		column.add_child(made["card"])

	var list := ScrollContainer.new()
	list.position = Vector2(RIGHT, 70)
	list.size = Vector2(LIST_WIDTH, 640)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.follow_focus = true
	add_child(list)
	var groups := VBoxContainer.new()
	groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(groups)
	for group: String in GameSettings.TOWER_LAB_GROUPS:
		groups.add_child(game._label("%s research" % GameSettings.TOWER_LAB_GROUPS[group], 20, Color.WHITE))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		groups.add_child(grid)
		for id: String in GameSettings.TOWER_LABS:
			if GameSettings.TOWER_LABS[id]["group"] != group:
				continue
			var button := Button.new()
			button.name = id
			button.custom_minimum_size = Vector2(238, 88)
			button.add_theme_font_size_override("font_size", 16)
			button.pressed.connect(_research.bind(id))
			buttons[id] = button
			grid.add_child(button)


func _lab_card(lab: int) -> Dictionary:
	var made := {}
	var heading: Label = game._label("", 19, Color.WHITE)
	var change: Label = game._label("", 16, game.SOFT)
	var progress_bar: ProgressBar = game._bar(Color("2fcf9a"), 28)
	progress_bar.max_value = 1.0
	progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var time: Label = game._label("", 17, Color.WHITE)
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	progress_bar.add_child(time)
	var rush: Button = game._small_button("", "Finish it now for gems", _rush.bind(lab), "Rush%d" % (lab + 1))
	rush.custom_minimum_size = Vector2(110, 44)
	rush.add_theme_font_size_override("font_size", 14)
	for look in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = rush.get_theme_stylebox(look).duplicate()
		style.set_content_margin_all(3)
		rush.add_theme_stylebox_override(look, style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(progress_bar)
	row.add_child(rush)
	var unlock: Button = game._small_button("", "Run one more piece of research at a time", _unlock, "Unlock%d" % (lab + 1))
	made["card"] = game._status_card([heading, change, row, unlock])
	made["card"].custom_minimum_size = Vector2(LEFT_WIDTH, 0)
	made["name"] = heading
	made["change"] = change
	made["bar"] = progress_bar
	made["time"] = time
	made["rush"] = rush
	made["unlock"] = unlock
	return made

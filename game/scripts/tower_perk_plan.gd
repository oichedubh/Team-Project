extends Control
## The Tower's Perks screen, for choices made between runs: which perks come
## first, which are banned, and the order Auto pick likes them in.
## tower_game.gd makes it and shows it in its PERKS state; `game` is that
## screen, which also lends its button and box looks.

const LISTS := {
	"first": ["First choice", "Heads your first offers. Press a standard perk to add it."],
	"banned": ["Ban", "Banned perks are never offered. Press a perk to ban it or allow it."],
	"ranking": ["Ranking", "Auto pick takes the highest one on offer. Press perks in the order you want them."],
}

var game: Control

var list := "first"
var header: Dictionary
var message: Label
var tabs := {} # list -> its button
var clear_button: Button
var auto_button: Button
var set_button: Button # with Perk sets from the Vault
var buttons := {} # perk id -> its button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	_choose_list(list)
	tabs[list].grab_focus.call_deferred()


func _choose_list(id: String) -> void:
	list = id
	message.text = LISTS[id][1]
	if game.progress.plan_size(id) == 0:
		message.text = "%s research in the Lab opens this." % GameSettings.TOWER_LABS[TowerProgress.PLAN_LABS[id]]["name"]
	elif not game.progress.saved_run.is_empty():
		message.text = "These can't change until your run ends."
	refresh()


func _press(id: String) -> void:
	var problem: String = game.progress.plan_perk(list, id)
	if problem == "":
		message.text = LISTS[list][1]
		Sound.play("upgrade_ding")
	else:
		message.text = problem
	refresh()


## The i on a perk, or Y or T: what it does.
func _look(id: String) -> void:
	var info: Dictionary = GameSettings.TOWER_PERKS[id]
	var perks: TowerPerks = game.rules.perks
	var words: String = perks.text(game.rules, id, 1)
	var what := {"small": "%s PERK" % GameSettings.TOWER_PERK_KINDS[info["kind"]]["name"].to_upper(), "title": info["name"], "text": words}
	if not info.has("tip"): # just a number, so say what of
		what["text"] = GameSettings.TOWER_PERK_TIPS[id]
		what["change"] = words if info["most"] == 1 else "%s » %s" % [words, perks.text(game.rules, id, info["most"])]
	what["facts"] = [["Most in one run", str(info["most"])]]
	if info.has("weapon") and not game.progress.ultimates.has(info["weapon"]):
		what["note"] = "Only offered once you own %s." % GameSettings.TOWER_ULTIMATES[info["weapon"]]["name"]
	game.tip_box.open(what, buttons[id])


func _next_set() -> void:
	var progress: TowerProgress = game.progress
	if progress.use_perk_set((progress.perk_set + 1) % progress.perk_sets.size()):
		_choose_list(list)
	else:
		message.text = "These can't change until your run ends."


func _clear() -> void:
	game.progress.clear_plan(list)
	refresh()


func _toggle_auto() -> void:
	game.progress.perk_plan["auto"] = not game.progress.perk_plan["auto"]
	game.progress.save()
	refresh()


func refresh() -> void:
	var progress: TowerProgress = game.progress
	game.fill_header(header)
	for id: String in tabs:
		tabs[id].text = "%s\n%d/%d" % [LISTS[id][0], progress.perk_plan[id].size(), progress.plan_size(id)]
		TowerUI.neon_if_new(tabs[id], TowerUI.LIME if id == list else TowerUI.BLUE, 1.0 if id == list else 0.6)
	set_button.visible = not progress.perk_sets.is_empty()
	set_button.text = "Set %d of %d" % [progress.perk_set + 1, progress.perk_sets.size()]
	auto_button.visible = progress.labs["auto_perk"] > 0
	auto_button.text = "Auto pick: %s" % ("on" if progress.perk_plan["auto"] else "off")
	var chosen: Array = progress.perk_plan[list]
	for id: String in buttons:
		var info: Dictionary = GameSettings.TOWER_PERKS[id]
		var colour: Color = GameSettings.TOWER_PERK_KINDS[info["kind"]]["colour"]
		var places := []
		for i in chosen.size():
			if chosen[i] == id:
				places.append(str(i + 1))
		var mark := ""
		if not places.is_empty():
			mark = "Banned" if list == "banned" else "No. " + ", ".join(places)
		var button: Button = buttons[id]
		button.text = "%s\n%s" % [info["name"], mark]
		button.tooltip_text = "%s perk, up to %d a run\n%s" % [GameSettings.TOWER_PERK_KINDS[info["kind"]]["name"], info["most"], game.rules.perks.text(game.rules, id, 1)]
		if info.has("weapon") and not progress.ultimates.has(info["weapon"]):
			button.tooltip_text += "\nOnly offered once you own the weapon"
		TowerUI.tile_if_new(button, TowerUI.TILE.lerp(colour, 0.45 if mark != "" else 0.04), colour if mark != "" else colour.darkened(0.25), 6)


func _build() -> void:
	header = game.make_header(self, "PERKS")
	set_button = game._head_button("", "Switch to your next set of choices", _next_set, "PerkSet", TowerUI.BLUE)
	header["row"].add_child(set_button)
	auto_button = game._head_button("", "Whether perks are picked for you", _toggle_auto, "AutoPick", TowerUI.BLUE)
	header["row"].add_child(auto_button)
	clear_button = game._head_button("Clear", "Empty this list", _clear, "Clear")
	header["row"].add_child(clear_button)
	game.make_footer(self, game._show_menu)
	var row := HBoxContainer.new()
	row.position = Vector2(TowerUI.MARGIN, TowerUI.HEADER_HEIGHT + 12)
	row.size = Vector2(TowerUI.INSIDE, 58)
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for id: String in LISTS:
		tabs[id] = game._small_button("", LISTS[id][1], _choose_list.bind(id), id.to_pascal_case())
		tabs[id].custom_minimum_size = Vector2(0, 58)
		tabs[id].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs[id].add_theme_font_size_override("font_size", 17)
		row.add_child(tabs[id])

	var column: VBoxContainer = game.make_list(self, TowerUI.HEADER_HEIGHT + 74)
	message = game._label("", 16, game.SOFT)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(0, 46)
	column.add_child(message)
	for kind: String in GameSettings.TOWER_PERK_KINDS:
		var heading: Label = game._label("%s PERKS" % GameSettings.TOWER_PERK_KINDS[kind]["name"].to_upper(), 20, GameSettings.TOWER_PERK_KINDS[kind]["colour"])
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.custom_minimum_size = Vector2(0, 36)
		column.add_child(heading)
		var grid: GridContainer = game._tile_grid()
		column.add_child(grid)
		for id: String in GameSettings.TOWER_PERKS:
			if GameSettings.TOWER_PERKS[id]["kind"] != kind:
				continue
			var button: Button = game._bare_button(_press.bind(id), id)
			button.custom_minimum_size = Vector2(game.TILE_WIDTH, 66)
			button.add_theme_font_size_override("font_size", 16)
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			buttons[id] = button
			var corner := Control.new() # the i, in the top right corner
			corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			corner.offset_left = -34
			corner.offset_bottom = 34
			button.add_child(corner)
			TowerUI.put_on(game._name_button(corner, _look.bind(id), button), TowerIcon.new("info", Color(1, 1, 1, 0.75), 18))
			grid.add_child(button)

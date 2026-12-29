extends Control
## The Tower's Perks screen, for choices made between runs: which perks come
## first, which are banned, and the order Auto pick likes them in.
## tower_game.gd makes it and shows it in its PERKS state; `game` is that
## screen, which also lends its button and box looks.

const LISTS := {
	"first": ["First choice", "Heads your first offers. Click a standard perk to add it."],
	"banned": ["Ban", "Banned perks are never offered. Click a perk to ban it or allow it."],
	"ranking": ["Ranking", "Auto pick takes the highest one on offer. Click perks in the order you want them."],
}

var game: Control

var list := "first"
var message: Label
var tabs := {} # list -> its button
var clear_button: Button
var auto_button: Button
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


func _clear() -> void:
	game.progress.clear_plan(list)
	refresh()


func _toggle_auto() -> void:
	game.progress.perk_plan["auto"] = not game.progress.perk_plan["auto"]
	game.progress.save()
	refresh()


func refresh() -> void:
	var progress: TowerProgress = game.progress
	for id: String in tabs:
		tabs[id].text = "%s  %d/%d" % [LISTS[id][0], progress.perk_plan[id].size(), progress.plan_size(id)]
		tabs[id].modulate.a = 1.0 if id == list else 0.55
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
		for look in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(look, game._box(game.CARD.lerp(colour, (0.45 if mark != "" else 0.05) + (0.1 if look == "hover" else 0.0)), colour, 4))


func _build() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 12)
	bar.size = Vector2(1240, 48)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	var title: Label = game._label("Perks", 34, game.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	for id: String in LISTS:
		tabs[id] = game._small_button("", LISTS[id][1], _choose_list.bind(id), id.to_pascal_case())
		bar.add_child(tabs[id])
	clear_button = game._small_button("Clear", "Empty this list", _clear, "Clear")
	bar.add_child(clear_button)
	auto_button = game._small_button("", "Whether perks are picked for you", _toggle_auto, "AutoPick")
	bar.add_child(auto_button)
	bar.add_child(game._small_button("Main menu", "", game._show_menu, "MainMenu"))
	message = game._label("", 18, game.SOFT)
	message.position = Vector2(20, 68)
	add_child(message)

	var column := VBoxContainer.new()
	column.position = Vector2(20, 100)
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	for kind: String in GameSettings.TOWER_PERK_KINDS:
		column.add_child(game._label(GameSettings.TOWER_PERK_KINDS[kind]["name"], 18, GameSettings.TOWER_PERK_KINDS[kind]["colour"]))
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		column.add_child(grid)
		for id: String in GameSettings.TOWER_PERKS:
			if GameSettings.TOWER_PERKS[id]["kind"] != kind:
				continue
			var button: Button = game._small_button("", "", _press.bind(id), id)
			button.custom_minimum_size = Vector2(240, 58)
			button.add_theme_font_size_override("font_size", 16)
			buttons[id] = button
			grid.add_child(button)

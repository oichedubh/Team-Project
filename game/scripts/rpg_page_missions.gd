extends RpgPage
## Game 7, Lanternmoor: the Mission screen. Three tabs, the missions in the one
## that's lit, and everything about the chosen mission. The words are in
## rpg_story.gd.

const TABS := ["In progress", "Completed", "All"]

var tabs: Array[Button] = []
var tab := 0
var rows: GridContainer
var details: VBoxContainer


func build() -> void:
	heading("Mission")
	for i in TABS.size():
		var button := RpgUi.button("", show_tab.bind(i))
		button.toggle_mode = true
		button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
		button.position = Vector2(LEFT + 190 + i * 176, 22)
		button.size = Vector2(168, 42)
		add_child(button)
		tabs.append(button)
	rows = list(Rect2(LEFT, 84, 360, 606))
	details = VBoxContainer.new()
	details.add_theme_constant_override("separation", 12)
	panel(Rect2(LEFT + 372, 84, 456, 606)).add_child(details)


func open() -> void:
	show_tab(0 if not _in_tab(0).is_empty() else 2)


func _in_tab(which: int) -> Array:
	return RpgStory.missions(hero).filter(func(m: Dictionary) -> bool: return which == 2 or m["done"] == (which == 1))


func show_tab(which: int) -> void:
	tab = which
	for i in tabs.size():
		tabs[i].text = "%s (%d)" % [TABS[i], _in_tab(i).size()]
		tabs[i].set_pressed_no_signal(i == tab)
		tabs[i].modulate = Color.WHITE if i == tab else Color(1, 1, 1, 0.85)
	empty(rows)
	empty(details)
	for mission: Dictionary in _in_tab(tab):
		var button := add_row(rows, RpgUi.row("done" if mission["done"] else "mission", mission["title"], "", _show.bind(mission)))
		button.focus_entered.connect(_show.bind(mission))
	if rows.get_child_count() == 0:
		rows.add_child(RpgUi.label("Nothing here yet.", 20, RpgUi.SOFT))
		tabs[tab].grab_focus()
	else:
		rows.get_child(0).grab_focus()
		_show(_in_tab(tab)[0])


func _show(mission: Dictionary) -> void:
	empty(details)
	details.add_child(words(mission["title"], 30, RpgUi.GOLD, true))
	for fact: Array in [["objective", "From", "from"], ["place", "Where", "place"], ["coin", "Reward", "reward"]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.add_child(RpgUi.icon(fact[0], 34))
		var title := RpgUi.label(fact[1], 20, RpgUi.SKY)
		title.custom_minimum_size.x = 74
		line.add_child(title)
		line.add_child(RpgUi.label(mission[fact[2]], 20))
		details.add_child(line)
	details.add_child(words(mission["about"], 21))
	details.add_child(words("What to do", 23, RpgUi.GOLD, true))
	for i in mission["steps"].size():
		var done: bool = i < mission["step"]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.add_child(RpgUi.icon("done" if done else "mission" if i == mission["step"] else "empty", 34))
		var text: String = mission["steps"][i]
		if text.begins_with("Beat monsters"):
			text += " (%d of %d)" % [GameSettings.RPG_QUEST_KILLS if done else hero.kills, GameSettings.RPG_QUEST_KILLS]
		line.add_child(RpgUi.label(text, 21, RpgUi.SOFT if done else RpgUi.PAPER))
		details.add_child(line)


# LB and RB on a controller change tab. (Their keys, Q and E, mean other things here.)
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventJoypadButton:
		return
	var step := int(event.is_action_pressed("menu_next")) - int(event.is_action_pressed("menu_prev"))
	if step != 0:
		get_viewport().set_input_as_handled()
		show_tab(posmod(tab + step, TABS.size()))

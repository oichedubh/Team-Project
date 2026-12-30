extends Control
## The Tower's Vault screen: upgrades bought with keys, in sections, with
## Harmony and Power along the top. Pressing one opens a box that says what it
## does, with its price or its choices. tower_game.gd makes it and shows it in
## its VAULT state; `game` is that screen, which also lends its button and box
## looks. What's in it is GameSettings.TOWER_VAULT and TOWER_POWER.

const KEY := Color("ffcf5a")

var game: Control

var tab := "harmony"
var header: Dictionary
var keys_label: Label
var tabs := {} # tab -> its button
var sections := {} # section -> heading, open (its button) and grid
var buttons := {} # upgrade id -> its tile
var list: ScrollContainer
var back_button: Button
var respec_button: Button

var box: Control # about one upgrade
var box_facts: Label
var box_note: Label
var box_choices: HFlowContainer
var buy_button: Button
var picked := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	refresh()
	tabs[tab].grab_focus.call_deferred()


## True if there was one to close.
func close_box() -> bool:
	if not box.visible:
		return false
	box.hide()
	buttons[picked].grab_focus.call_deferred()
	return true


func _choose_tab(id: String) -> void:
	tab = id
	list.scroll_vertical = 0
	refresh()


func _open_section(id: String) -> void:
	if game.progress.open_section(id):
		Sound.play("away_fanfare")
		for button: Button in sections[id]["grid"].get_children():
			button.grab_focus.call_deferred()
			break
	refresh()


func _buy() -> void:
	if game.progress.buy_vault(picked):
		Sound.play("upgrade_ding")
		game._empty_field()
		refresh()
		_look(picked)


func _choose(number: int) -> void:
	if game.progress.choose_in_vault(picked, number):
		game.progress.save()
		game._empty_field()
		refresh()
		_look(picked, number)


## Pressing an upgrade: what it does and costs, and its choices once it's bought.
func _look(id: String, on := -1) -> void:
	picked = id
	var progress: TowerProgress = game.progress
	var is_power := GameSettings.tower_is_power(id)
	var level := progress.vault_level(id)
	var top := GameSettings.tower_vault_keys(id).size()
	box.get_node("%Title").text = _title(id)
	if is_power:
		var info := GameSettings.tower_power_info(id)
		var how := "\nMultiplies the final value." if info["how"] == "times" else "\nAdds to the final value." if info["step"] > 0.0 else "\nComes off the final value."
		box.get_node("%Text").text = _power_info(id)["tip"] + (how if GameSettings.TOWER_POWER.has(id) else "")
	else:
		box.get_node("%Text").text = GameSettings.TOWER_VAULT[id]["tip"]
	box_facts.text = "Level %d of %d" % [level, top] if top > 1 else "Bought" if level > 0 else ""
	if is_power:
		box_facts.text += "\n" + (GameSettings.tower_power_text(id, level) if level == top else "%s » %s" % [GameSettings.tower_power_text(id, level), GameSettings.tower_power_text(id, level + 1)])
	box_facts.visible = box_facts.text != ""

	for old in box_choices.get_children():
		box_choices.remove_child(old)
		old.queue_free()
	if level > 0 and not is_power:
		_add_choices(id, on)
	box_choices.visible = box_choices.get_child_count() > 0

	var price := progress.vault_cost(id)
	buy_button.visible = price >= 0
	buy_button.text = "%s for %s" % ["Buy" if level == 0 else "Next level", _keys(price)]
	box_note.text = "You need %s more." % _keys(price - progress.keys()) if price > progress.keys() else ""
	box_note.visible = box_note.text != ""
	buy_button.modulate.a = 1.0 if box_note.text == "" else 0.45
	box.show()
	if on < 0:
		(buy_button if buy_button.visible and box_note.text == "" else box_choices.get_child(0) if box_choices.visible else box.get_node("%Cross")).grab_focus.call_deferred()


func _add_choices(id: String, on: int) -> void:
	var progress: TowerProgress = game.progress
	if id == "save_order":
		for i in progress.rescues.size():
			var rescue := progress.rescues[i]
			var button := _choice("%d.  %s" % [i + 1, GameSettings.TOWER_RESCUES[rescue]], func() -> void:
				progress.rescue_first(rescue)
				_look(id, 0)
				box_choices.get_child(0).grab_focus.call_deferred(), false, 400)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	elif id == "loadouts":
		for i in progress.loadouts.size():
			var loadout: Dictionary = progress.loadouts[i]
			var label: Label = game._label("Loadout %d:  empty" % (i + 1), 16, Color.WHITE)
			if not loadout.is_empty():
				label.text = "Loadout %d:  %s, modules %d, perks %d" % [i + 1, progress.preset_names[clampi(loadout["cards"], 0, progress.preset_names.size() - 1)], loadout["modules"] + 1, loadout["perks"] + 1]
			label.custom_minimum_size = Vector2(400, 0)
			box_choices.add_child(label)
			var use := _choice("Use", func() -> void:
				var problem := progress.use_loadout(i)
				if problem == "":
					Sound.play("upgrade_ding")
					game._empty_field()
				_look(id, i)
				box_note.text = problem if problem != "" else "Loadout %d is on." % (i + 1)
				box_note.show()
				box_choices.get_child(i * 3 + 1).grab_focus.call_deferred(), false, 194)
			use.modulate.a = 0.45 if loadout.is_empty() else 1.0
			_choice("Save what's on now", func() -> void:
				progress.save_loadout(i)
				_look(id, i)
				box_choices.get_child(i * 3 + 2).grab_focus.call_deferred(), false, 194)
	else:
		for choice: Array in GameSettings.TOWER_VAULT[id].get("choices", []):
			if progress.vault_level(id) < (choice[2] if choice.size() > 2 else 1):
				continue
			var button := _choice(choice[0], _choose.bind(choice[1]), progress.vault_choice[id] == choice[1], 194 if choice[0].length() > 7 else 126)
			if choice[1] == on:
				button.grab_focus.call_deferred()


func _choice(text: String, action: Callable, lit: bool, width: float) -> Button:
	var button: Button = game._small_button(text, "", action, "Choice")
	button.custom_minimum_size = Vector2(width, 44)
	button.add_theme_font_size_override("font_size", 16)
	TowerUI.neon(button, TowerUI.LIME if lit else TowerUI.BLUE, 1.0 if lit else 0.6)
	box_choices.add_child(button)
	return button


func _title(id: String) -> String:
	return _power_info(id)["name"] if GameSettings.tower_is_power(id) else GameSettings.TOWER_VAULT[id]["name"]


## Where a Power upgrade's name and words are: the Workshop's, unless it has its own.
func _power_info(id: String) -> Dictionary:
	var info := GameSettings.tower_power_info(id)
	return info if info.has("name") else GameSettings.TOWER_UPGRADES[id]


func _keys(count: int) -> String:
	return "%s key%s" % [GameSettings.tower_number(count), "" if count == 1 else "s"]


func _ask_respec() -> void:
	if not game.progress.saved_run.is_empty():
		game._show_banner("Finish your run first")
	elif game.progress.can_respec():
		game.ask("Start the Vault again?", "You get back every key you've spent. All your Vault upgrades go, and its sections close, until you buy them again.\n\nThis works only once, ever.", "Get my keys back", _respec)


func _respec() -> void:
	if game.progress.respec_vault():
		Sound.play("away_fanfare")
		game._empty_field()
		game._show_banner("You have %s to spend" % _keys(game.progress.keys()))
	refresh()
	tabs[tab].grab_focus.call_deferred()


func refresh() -> void:
	var progress: TowerProgress = game.progress
	game.fill_header(header)
	respec_button.visible = not progress.respec_used
	respec_button.modulate.a = 1.0 if progress.can_respec() else 0.45
	keys_label.text = GameSettings.tower_number(progress.keys())
	for id: String in tabs:
		TowerUI.neon_if_new(tabs[id], TowerUI.LIME if id == tab else TowerUI.BLUE, 1.0 if id == tab else 0.6)
	for id: String in sections:
		var info: Dictionary = GameSettings.TOWER_VAULT_SECTIONS[id]
		var opened := progress.section_open(id)
		var parts: Dictionary = sections[id]
		parts["all"].visible = info["tab"] == tab
		parts["open"].visible = not opened
		parts["open"].text = "Open for %s" % _keys(info["keys"])
		parts["open"].modulate.a = 1.0 if progress.keys() >= info["keys"] else 0.45
		parts["grid"].visible = opened
	for id: String in buttons:
		var level := progress.vault_level(id)
		var price := progress.vault_cost(id)
		var value := ""
		if GameSettings.tower_is_power(id):
			value = GameSettings.tower_power_text(id, level)
		elif level > 0:
			value = "Bought" if price < 0 else "Level %d" % level
			for choice: Array in GameSettings.TOWER_VAULT[id].get("choices", []):
				if choice[1] == progress.vault_choice[id]:
					value = choice[0]
		var affordable := price >= 0 and progress.keys() >= price
		buttons[id].text = "%s\n%s" % [_title(id), "   ·   ".join([value, _keys(price) if price >= 0 else "Top" if GameSettings.tower_is_power(id) else ""].filter(func(part: String) -> bool: return part != ""))]
		TowerUI.tile_if_new(buttons[id], TowerUI.TILE if level > 0 or affordable else TowerUI.TILE.darkened(0.35), KEY if affordable else TowerUI.EDGE if level > 0 else TowerUI.EDGE.darkened(0.45))


func _build() -> void:
	header = game.make_header(self, "THE VAULT")
	var held: HBoxContainer = game._icon_label("key", KEY, 28, 23)
	keys_label = held.get_child(1)
	held.tooltip_text = "Keys come from milestones and daily missions"
	header["row"].add_child(held)
	back_button = game.make_footer(self, game._show_menu)
	var row := HBoxContainer.new()
	row.position = Vector2(TowerUI.MARGIN, TowerUI.HEADER_HEIGHT + 12)
	row.size = Vector2(TowerUI.INSIDE, 50)
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for id: String in GameSettings.TOWER_VAULT_TABS:
		tabs[id] = game._small_button(GameSettings.TOWER_VAULT_TABS[id], "", _choose_tab.bind(id), id.capitalize())
		tabs[id].custom_minimum_size = Vector2(0, 50)
		tabs[id].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tabs[id])

	var column: VBoxContainer = game.make_list(self, TowerUI.HEADER_HEIGHT + 66)
	list = column.get_parent().get_parent()
	var about: Label = game._label("Keys come from daily missions and their weekly boxes, and from milestones (waves %s)." % ", ".join(GameSettings.TOWER_KEYS.keys().map(func(wave: int) -> String: return str(wave))), 15, game.SOFT)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(about)
	for id: String in GameSettings.TOWER_VAULT_SECTIONS:
		var all := VBoxContainer.new()
		all.add_theme_constant_override("separation", 8)
		column.add_child(all)
		var heading: Label = game._label(GameSettings.TOWER_VAULT_SECTIONS[id]["name"].to_upper(), 20, Color.WHITE)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.custom_minimum_size = Vector2(0, 36)
		all.add_child(heading)
		var opener: Button = game._small_button("", "Shows what's in it, so you can buy it", _open_section.bind(id), "Open" + id.capitalize())
		opener.custom_minimum_size = Vector2(0, 54)
		TowerUI.neon(opener, KEY)
		all.add_child(opener)
		var grid: GridContainer = game._tile_grid()
		all.add_child(grid)
		sections[id] = {"all": all, "open": opener, "grid": grid}
	for id: String in GameSettings.TOWER_VAULT.keys() + GameSettings.tower_power_ids():
		var button: Button = game._bare_button(_look.bind(id), "Vault_" + id.replace("/", "_"))
		var info: Dictionary = GameSettings.tower_power_info(id) if GameSettings.tower_is_power(id) else GameSettings.TOWER_VAULT[id]
		var grid: GridContainer = sections[info["section"]]["grid"]
		var small := id.contains("/") # a row of three for each enemy
		button.custom_minimum_size = Vector2((TowerUI.INSIDE - TowerUI.GAP * 2.0) / 3.0 if small else game.TILE_WIDTH, 66)
		button.add_theme_font_size_override("font_size", 14 if small else 16)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		buttons[id] = button
		if small:
			grid.columns = 3
		grid.add_child(button)

	respec_button = game._small_button("Get all your keys back (works once)", "Undoes everything in the Vault, so you can choose again", _ask_respec, "Respec")
	respec_button.custom_minimum_size = Vector2(0, 50)
	TowerUI.neon(respec_button, TowerUI.PINK, 0.7)
	column.add_child(respec_button)

	box = game._make_popup("", "", [["Buy", _buy]], close_box)
	add_child(box)
	buy_button = box.get_node("%Buy")
	TowerUI.neon(buy_button, KEY)
	box_facts = _centred(18, Color("52e6ff"))
	box_note = _centred(16, Color("ffa79c"))
	box_choices = HFlowContainer.new()
	box_choices.custom_minimum_size = Vector2(404, 0)
	box_choices.alignment = FlowContainer.ALIGNMENT_CENTER
	box_choices.add_theme_constant_override("h_separation", 10)
	box_choices.add_theme_constant_override("v_separation", 8)
	var text: Label = box.get_node("%Text")
	for part: Control in [box_note, box_choices, box_facts]:
		text.add_sibling(part)


func _centred(font_size: int, colour: Color) -> Label:
	var label: Label = game._label("", font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

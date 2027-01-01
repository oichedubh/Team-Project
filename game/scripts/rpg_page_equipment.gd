extends RpgPage
## Game 7, Lanternmoor: the Equipment screen. Pick a slot, then pick what goes in
## it. The numbers on the right show what the lit choice would change.

var slots := {} # slot -> its button
var slot := "weapon" # the one whose list is showing
var rows: GridContainer
var about: Label
var numbers := {} # stat -> [the number now, the arrow, the number after]
var optimise: Button


func build() -> void:
	heading("Equipment")
	optimise = RpgUi.button("Optimise", _optimise)
	optimise.position = Vector2(LEFT + 330, 22)
	optimise.size = Vector2(170, 42)
	optimise.focus_entered.connect(func() -> void:
		_compare(hero.best_equipment())
		about.text = "Puts on the best you own, going by all its numbers added up.")
	add_child(optimise)
	var bare := RpgUi.button("Remove all", _remove_all)
	bare.position = Vector2(LEFT + 510, 22)
	bare.size = Vector2(170, 42)
	bare.focus_entered.connect(func() -> void:
		_compare(_nothing())
		about.text = "Takes everything off.")
	add_child(bare)
	for button: Button in [optimise, bare]:
		button.mouse_entered.connect(button.grab_focus)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 7)
	panel(Rect2(LEFT, 78, 444, 324)).add_child(left)
	for id: String in GameSettings.RPG_SLOTS:
		var button := RpgUi.row("empty", "", GameSettings.RPG_SLOTS[id], _pick_slot.bind(id), 20)
		button.find_child("End", true, false).add_theme_color_override("font_color", RpgUi.SKY)
		button.focus_entered.connect(_show_slot.bind(id))
		left.add_child(button)
		slots[id] = button

	var right := GridContainer.new()
	right.columns = 4
	right.add_theme_constant_override("h_separation", 12)
	right.add_theme_constant_override("v_separation", 14)
	panel(Rect2(LEFT + 456, 78, 372, 324)).add_child(right)
	for id: String in GameSettings.RPG_STATS:
		var title := RpgUi.label(GameSettings.RPG_STATS[id], 21, RpgUi.SKY)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_child(title)
		var parts := []
		for part: Array in [["", 46], [">", 16], ["", 46]]:
			var label := RpgUi.label(part[0], 25, RpgUi.PAPER, true)
			label.custom_minimum_size.x = part[1]
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			right.add_child(label)
			parts.append(label)
		numbers[id] = parts

	about = words("", 20)
	about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel(Rect2(LEFT, 412, WIDTH, 78)).add_child(about)
	rows = list(Rect2(LEFT, 500, WIDTH, 196), 2)


func open() -> void:
	slot = "weapon"
	_refresh()
	slots[slot].grab_focus()


## From the list, back to the slots.
func back() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	if focused and rows.is_ancestor_of(focused):
		slots[slot].grab_focus()
		return true
	return false


func _refresh() -> void:
	for id: String in slots:
		var wearing: String = hero.equipped[id]
		RpgUi.set_icon(slots[id].find_children("*", "TextureRect", true, false)[0], wearing if wearing != "" else "empty")
		slots[id].find_child("Name", true, false).text = GameSettings.RPG_EQUIPMENT[wearing]["name"] if wearing != "" else "Nothing"
	_show_slot(slot)


func _show_slot(id: String) -> void:
	slot = id
	var wearing: String = hero.equipped[id]
	about.text = _about(wearing)
	_compare(hero.equipped)
	empty(rows)
	for thing: String in hero.fits(id):
		_add(thing, "Worn" if thing == wearing else "")
	if wearing != "":
		_add("", "")
	if rows.get_child_count() == 0:
		rows.add_child(RpgUi.label("You have no accessories to put here. Fenn sells them in the market.", 20, RpgUi.SOFT))


func _add(thing: String, end: String) -> void:
	var button := add_row(rows, RpgUi.row(thing if thing != "" else "empty", GameSettings.RPG_EQUIPMENT[thing]["name"] if thing != "" else "Take it off", end, _wear.bind(thing)))
	button.focus_entered.connect(func() -> void:
		about.text = _about(thing)
		_compare(hero.wearing_with(slot, thing)))


func _about(thing: String) -> String:
	if thing == "":
		return "Nothing in this slot."
	return "%s (%s)" % [GameSettings.RPG_EQUIPMENT[thing]["about"], RpgHero.bonus_text(thing)]


func _compare(after: Dictionary) -> void:
	var now := hero.stats()
	var then := hero.stats(after)
	for id: String in numbers:
		var before := roundi(now[id])
		var changed := roundi(then[id])
		numbers[id][0].text = str(before)
		numbers[id][1].modulate.a = 1.0 if changed != before else 0.0
		numbers[id][2].text = str(changed) if changed != before else ""
		numbers[id][2].add_theme_color_override("font_color", RpgUi.BETTER if changed > before else RpgUi.WORSE)


func _pick_slot(id: String) -> void:
	_show_slot(id)
	if rows.get_child(0) is Button:
		rows.get_child(0).grab_focus()


func _wear(thing: String) -> void:
	hero.equip(slot, thing)
	_changed()
	slots[slot].grab_focus()


func _optimise() -> void:
	hero.equipped = hero.best_equipment()
	_changed()
	_compare(hero.equipped)


func _remove_all() -> void:
	hero.equipped = _nothing()
	_changed()
	_compare(hero.equipped)


func _nothing() -> Dictionary:
	var bare := {}
	for id: String in GameSettings.RPG_SLOTS:
		bare[id] = ""
	return bare


func _changed() -> void:
	Sound.play("sword_clang")
	_refresh()
	menu.hero_changed.emit()

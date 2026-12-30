extends Control
## The box that says what something is: an upgrade, an ultimate weapon, a perk
## or a piece of research. Research also gets its price, its time and two
## buttons, so nothing starts by accident.
## tower_game.gd makes it; `game` is that screen, which lends its boxes.

const NUMBER := Color("52e6ff")
const WORDS_WIDTH := 372.0

var game: Control

var box: Control
var small_title: Label
var title: Label
var change: Label
var about: Label
var facts: VBoxContainer
var price_row: HBoxContainer
var price: Label
var time: Label
var adjust_row: HBoxContainer
var less: Button
var more: Button
var adjust_text: Label
var note: Label
var choices: HBoxContainer
var cancel_button: Button
var action_button: Button
var cross: Button

var _action := Callable()
var _adjust := Callable()
var _back_to: Control # gets the controller's frame back


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


## What to show. Only "title" and "text" are needed:
##   small    a line above the title
##   change   "×1.00 » ×1.02"
##   facts    [[name, value], ...]
##   price, time   coins, and how long it takes
##   adjust   a function that takes -1, 0 or 1, for a - and + row; it changes
##            something and returns the words to show between them
##   note     why it can't be done now
##   just_read   starts on the cross, not the green button
##   button, action   what the green button says and does (it's faint with a note)
func open(what: Dictionary, back_to: Control = null) -> void:
	_back_to = back_to
	small_title.text = what.get("small", "")
	title.text = what["title"]
	change.text = what.get("change", "")
	about.text = what["text"]
	note.text = what.get("note", "")
	for label: Label in [small_title, change, note]:
		label.visible = label.text != ""
	for old in facts.get_children():
		facts.remove_child(old)
		old.queue_free()
	for fact: Array in what.get("facts", []):
		facts.add_child(_fact(fact[0], fact[1]))
	facts.visible = facts.get_child_count() > 0
	price_row.visible = what.has("price")
	price.text = what.get("price", "")
	time.text = what.get("time", "")
	_adjust = what.get("adjust", Callable())
	adjust_row.visible = _adjust.is_valid()
	if adjust_row.visible:
		_change(0)
	_action = what.get("action", Callable())
	choices.visible = _action.is_valid()
	action_button.text = what.get("button", "")
	action_button.modulate.a = 1.0 if note.text == "" else 0.45
	show()
	box.show()
	(cross if not choices.visible or what.has("just_read") else action_button if note.text == "" else cancel_button).grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	hide()
	if is_instance_valid(_back_to) and _back_to.is_visible_in_tree():
		_back_to.grab_focus.call_deferred()


func _change(by: int) -> void:
	adjust_text.text = _adjust.call(by)


func _act() -> void:
	if note.text != "":
		return
	var action := _action
	close()
	action.call()


func _fact(called: String, value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var name_label: Label = game._label(called, 18, Color.WHITE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(game._label(value, 18, NUMBER))
	return row


func _build() -> void:
	box = game._make_popup("", "", [], close)
	add_child(box)
	box.get_child(0).gui_input.connect(func(event: InputEvent) -> void: # a press outside
		if event is InputEventMouseButton and event.pressed:
			close())
	box.get_child(1).mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross = box.get_node("%Cross")
	title = box.get_node("%Title")
	about = box.get_node("%Text")
	about.add_theme_font_size_override("font_size", 19)
	about.custom_minimum_size = Vector2(WORDS_WIDTH, 110)
	for label: Label in [title]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(WORDS_WIDTH - 40, 0)
		label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var column := title.get_parent()
	small_title = _centred(20, TowerUI.LILAC)
	column.add_child(small_title)
	column.move_child(small_title, 0)
	change = _centred(20, NUMBER)
	title.add_sibling(change)

	facts = VBoxContainer.new()
	facts.custom_minimum_size = Vector2(290, 0)
	facts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	facts.add_theme_constant_override("separation", 8)
	column.add_child(facts)

	adjust_row = HBoxContainer.new()
	adjust_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	adjust_row.add_theme_constant_override("separation", 12)
	column.add_child(adjust_row)
	less = game._bare_button(_change.bind(-1), "Less")
	more = game._bare_button(_change.bind(1), "More")
	for part: Array in [[less, "minus"], [more, "add"]]:
		part[0].custom_minimum_size = Vector2(44, 44)
		TowerUI.neon(part[0], TowerUI.LIME)
		TowerUI.put_on(part[0], TowerIcon.new(part[1], Color.WHITE, 22))
	adjust_text = _centred(18, Color.WHITE)
	adjust_text.custom_minimum_size = Vector2(220, 0)
	for part: Control in [less, adjust_text, more]:
		adjust_row.add_child(part)

	price_row = HBoxContainer.new()
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 26)
	column.add_child(price_row)
	var coins: HBoxContainer = game._icon_label("coin", game.GOLD, 30, 22, true)
	price = coins.get_child(0)
	price_row.add_child(coins)
	var clock: HBoxContainer = game._icon_label("clock", Color.WHITE, 30, 22)
	time = clock.get_child(1)
	price_row.add_child(clock)
	note = _centred(16, Color("ffa79c"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)

	choices = HBoxContainer.new()
	choices.add_theme_constant_override("separation", 22)
	column.add_child(choices)
	cancel_button = _choice("Cancel", close, "Cancel", TowerUI.PINK)
	action_button = _choice("", _act, "Action", TowerUI.LIME)
	var space := Control.new() # a little room at the bottom
	space.custom_minimum_size = Vector2(0, 2)
	column.add_child(space)


func _centred(font_size: int, colour: Color) -> Label:
	var label: Label = game._label("", font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _choice(text: String, action: Callable, node_name: String, colour: Color) -> Button:
	var button: Button = game._bare_button(action, node_name)
	button.text = text
	button.add_theme_font_size_override("font_size", 20)
	button.custom_minimum_size = Vector2(0, 58)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TowerUI.neon(button, colour)
	choices.add_child(button)
	return button

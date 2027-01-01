extends PanelContainer
## Game 7, Lanternmoor: the talking box. Shows one page of words at a time,
## then the buttons to choose from.

signal chosen(action: String)

var pages: Array = []
var choices: Array = []
var page := 0
var name_label: Label
var words: Label
var buttons: VBoxContainer

var _reveal: Tween


func _ready() -> void:
	add_theme_stylebox_override("panel", RpgUi.frame())
	add_to_group("pad_screen")
	custom_minimum_size = Vector2(610, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	name_label = RpgUi.label("", 25, RpgUi.GOLD, true)
	column.add_child(name_label)
	words = RpgUi.label("", 22)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(570, 66)
	column.add_child(words)
	buttons = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	column.add_child(buttons)
	hide()


func open(talk: Dictionary) -> void:
	name_label.text = talk["name"]
	pages = talk["pages"]
	choices = talk["choices"]
	page = 0
	show()
	_show_page()


func _show_page() -> void:
	words.text = pages[page]
	words.visible_ratio = 0.0
	if _reveal:
		_reveal.kill()
	_reveal = create_tween()
	_reveal.tween_property(words, "visible_ratio", 1.0, words.text.length() * 0.012)
	for old in buttons.get_children():
		buttons.remove_child(old)
		old.queue_free()
	if page < pages.size() - 1:
		_add_button("Next", _next)
	else:
		for choice: Array in choices:
			_add_button(choice[0], func() -> void: chosen.emit(choice[1]))
	buttons.get_child(0).grab_focus()
	# Sit in the bottom left corner, however tall the words and buttons are.
	reset_size()
	position = Vector2(28, GameSettings.WINDOW_SIZE.y - 28 - get_combined_minimum_size().y)


func _add_button(text: String, action: Callable) -> void:
	var button := RpgUi.button(text, action, 20)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	buttons.add_child(button)


func _next() -> void:
	page += 1
	_show_page()


## Controller B or Esc: leave.
func pad_back() -> void:
	chosen.emit(choices.back()[1])

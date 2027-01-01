class_name RpgPage
extends Control
## Game 7, Lanternmoor: what every screen of the menu shares. The screens are
## rpg_page_*.gd; rpg_menu.gd shows them one at a time.

const LEFT := 24.0 # the screens fill the space left of the hero's picture
const WIDTH := 828.0

var menu: Control # rpg_menu.gd
var hero: RpgHero:
	get:
		return menu.hero


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("pad_screen")
	hide()
	build()


## Makes the parts that never change. Called once.
func build() -> void:
	pass


## Fills in everything from the hero. Called each time the screen opens.
func open() -> void:
	pass


## Go back one step inside this screen. False means leave it.
func back() -> bool:
	return false


func pad_back() -> void:
	menu.back()


# --- Parts ---

func heading(text: String, with_back := true) -> Label:
	var title := RpgUi.label(text, 36, RpgUi.GOLD, true)
	title.add_theme_constant_override("outline_size", 9)
	title.position = Vector2(LEFT + 12, 16)
	add_child(title)
	if with_back:
		var button := RpgUi.button("Back", menu.back)
		button.position = Vector2(LEFT + WIDTH - 100, 22)
		button.size = Vector2(100, 42)
		add_child(button)
	return title


func panel(rect: Rect2) -> PanelContainer:
	var made := RpgUi.panel(rect.position, rect.size)
	add_child(made)
	made.size = rect.size
	return made


## A panel holding a list that scrolls when it's too long. Returns the list.
func list(rect: Rect2, columns := 1) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel(rect).add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	return grid


func words(text: String, size: int, colour := RpgUi.PAPER, bold := false) -> Label:
	var label := RpgUi.label(text, size, colour, bold)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func empty(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## Adds a button to a list. Pointing at it with the mouse lights it up, like
## moving to it with the keyboard or a controller.
static func add_row(to: Node, button: Button) -> Button:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_entered.connect(button.grab_focus)
	to.add_child(button)
	return button

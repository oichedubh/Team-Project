extends Control
## Game 7, Lanternmoor: the menu you open with Esc or Start. This is its main
## screen (buttons, the hero's numbers and what to do next); the other screens
## are rpg_page_*.gd. Everything works with keys, mouse or controller.

signal closed
signal save_wanted(file: int)
signal load_wanted(file: int)
signal quit_wanted
signal hero_changed # something was used or worn: save it
signal options_changed

const STATUS := preload("res://scripts/rpg_status.gd")
const PAGES := {
	"item": ["Item", preload("res://scripts/rpg_page_bag.gd")],
	"skill": ["Skill", preload("res://scripts/rpg_page_bag.gd")],
	"equipment": ["Equipment", preload("res://scripts/rpg_page_equipment.gd")],
	"mission": ["Mission", preload("res://scripts/rpg_page_missions.gd")],
	"option": ["Option", preload("res://scripts/rpg_page_options.gd")],
	"save": ["Save", preload("res://scripts/rpg_page_files.gd")],
}

var hero: RpgHero
var page := "" # "" is the main screen
var loading := false # only here to pick a file to load, from the title screen
## Turns a file number into its path: set by rpg_game.gd. 0 is the autosave.
var path_of: Callable

var pages := {}
var main: Control
var buttons := {}
var status: Control
var objective: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	_build_main()
	for id: String in PAGES:
		var screen: RpgPage = PAGES[id][1].new()
		screen.menu = self
		screen.name = id.capitalize()
		pages[id] = screen
		add_child(screen)


func open(the_hero: RpgHero) -> void:
	hero = the_hero
	loading = false
	show()
	show_page("")


## Straight to the list of files, to load one. Closing it closes the menu.
func open_files(the_hero: RpgHero) -> void:
	hero = the_hero
	loading = true
	show()
	show_page("save")


func show_page(id: String) -> void:
	var from := page
	page = id
	main.visible = id == ""
	for other: String in pages:
		pages[other].visible = other == id
	if id != "":
		pages[id].open()
		return
	status.hero = hero
	status.snap()
	objective.text = RpgStory.quest_text(hero)
	buttons[from if buttons.has(from) else "item"].grab_focus()


## Esc, B or a Back button: one step back.
func back() -> void:
	if page != "" and pages[page].back():
		return
	if page == "" or loading:
		closed.emit()
	else:
		Sound.play("tower_select")
		show_page("")


func _build_main() -> void:
	main = Control.new()
	main.set_script(preload("res://scripts/rpg_page.gd"))
	main.menu = self
	add_child(main)
	var at := 46.0
	var entries: Array = PAGES.keys()
	entries.append("quit")
	for id: String in entries:
		var button := RpgUi.banner(PAGES[id][0] if PAGES.has(id) else "Quit", _pressed.bind(id))
		button.position = Vector2(0, at)
		button.size = Vector2(226, 62)
		button.mouse_entered.connect(button.grab_focus)
		button.focus_entered.connect(_grow.bind(button, 268.0))
		button.focus_exited.connect(_grow.bind(button, 226.0))
		main.add_child(button)
		buttons[id] = button
		at += 88
	status = STATUS.new()
	main.add_child(status)
	var card: PanelContainer = main.panel(Rect2(292, 504, 560, 178))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.add_child(RpgUi.icon("objective", 42))
	top.add_child(RpgUi.label("Current objective", 27, RpgUi.GOLD, true))
	column.add_child(top)
	objective = RpgUi.label("", 22)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(objective)


func _grow(button: Button, width: float) -> void:
	create_tween().tween_property(button, "size:x", width, 0.09)


func _pressed(id: String) -> void:
	Sound.play("tower_select")
	if id == "quit":
		quit_wanted.emit()
	else:
		show_page(id)

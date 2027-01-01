extends RpgPage
## Game 7, Lanternmoor: the Item and Skill screens. A list on the left, what the
## lit one does on the right, and the bars below so you can see it work.

const STATUS := preload("res://scripts/rpg_status.gd")

var skills := false # which of the two screens this is
var rows: GridContainer
var status: Control
var picture: TextureRect
var title: Label
var about: Label
var note: Label


func build() -> void:
	skills = name == "Skill"
	heading("Skill" if skills else "Item")
	rows = list(Rect2(LEFT, 84, 404, 380))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel(Rect2(LEFT + 416, 84, 412, 380)).add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	picture = RpgUi.icon("empty", 64)
	title = words("", 28, RpgUi.GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(picture)
	top.add_child(title)
	column.add_child(top)
	about = words("", 22)
	column.add_child(about)
	note = words("", 20, RpgUi.SKY)
	column.add_child(note)
	panel(Rect2(LEFT, 476, WIDTH, 210))
	status = STATUS.new()
	status.compact = true
	add_child(status)


func open() -> void:
	status.hero = hero
	status.snap()
	_fill(0)


func _fill(lit: int) -> void:
	empty(rows)
	var all: Dictionary = GameSettings.RPG_SKILLS if skills else GameSettings.RPG_ITEMS
	for id: String in all:
		var thing: Dictionary = all[id]
		var end := ""
		if skills:
			end = "%d MP" % thing["mp"] if thing.has("mp") else "%d TP" % thing["tp"]
		else:
			end = "x %d" % hero.items[id]
		var button := add_row(rows, RpgUi.row(id, thing["name"], end, _use.bind(id)))
		if not _can(id): # still lights up, so you can read about it
			button.modulate = Color(1, 1, 1, 0.6)
		button.focus_entered.connect(_show.bind(id))
	rows.get_child(lit).grab_focus()
	_show(all.keys()[lit])


func _can(id: String) -> bool:
	return hero.can_cast(id) if skills else hero.can_use(id)


func _show(id: String) -> void:
	var thing: Dictionary = GameSettings.RPG_SKILLS[id] if skills else GameSettings.RPG_ITEMS[id]
	RpgUi.set_icon(picture, id)
	title.text = thing["name"]
	about.text = thing["about"]
	if _can(id):
		note.text = "Press to use it now."
	elif skills:
		note.text = "For battles only." if not thing.has("heal") else ("You're at full health." if hero.hp >= hero.max_hp() else "Not enough MP.")
	else:
		note.text = "You have none. Fenn sells them in the market." if hero.items[id] <= 0 else "You don't need it right now."


func _use(id: String) -> void:
	if not (hero.cast(id) if skills else hero.use(id)):
		Sound.play("hit_thwack")
		return
	Sound.play("stone_ward_shimmer")
	menu.hero_changed.emit()
	_fill((GameSettings.RPG_SKILLS if skills else GameSettings.RPG_ITEMS).keys().find(id))

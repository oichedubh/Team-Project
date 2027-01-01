extends RpgPage
## Game 7, Lanternmoor: the save files, for saving and (from the title screen)
## for loading. The autosave is always first; the game writes that one itself.

const WORLD := preload("res://scripts/rpg_world.gd")
const STATUS := preload("res://scripts/rpg_status.gd")
const VIEW := Vector2i(176, 96) # the little picture of the place
const ZOOM := 0.42

var title: Label
var rows: GridContainer


func build() -> void:
	title = heading("")
	rows = list(Rect2(LEFT, 84, WIDTH, 606))


func open() -> void:
	title.text = "Which file would you like to load?" if menu.loading else "Which file would you like to save to?"
	_fill(0 if menu.loading else 1)


## Call this after saving, to show what's in the file now.
func saved(file: int) -> void:
	_fill(file)


func _fill(lit: int) -> void:
	empty(rows)
	for file in GameSettings.RPG_SAVE_FILES + 1:
		var inside := RpgHero.load_saved(menu.path_of.call(file))
		var button := add_row(rows, RpgUi.row("", "", "", _pick.bind(file)))
		button.name = "File%d" % file
		button.custom_minimum_size.y = 112
		empty(button)
		_describe(button, file, inside)
		if (menu.loading and inside == null) or (not menu.loading and file == 0):
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
	var first: Button = rows.get_child(lit)
	if first.disabled:
		for other: Button in rows.get_children():
			if not other.disabled:
				first = other
				break
	first.grab_focus()


func _pick(file: int) -> void:
	if menu.loading:
		menu.load_wanted.emit(file)
	else:
		menu.save_wanted.emit(file)


func _describe(button: Button, file: int, inside: RpgHero) -> void:
	_put(button, RpgUi.label("Autosave" if file == 0 else "File %d" % file, 25, RpgUi.GOLD, true), Vector2(88, 8))
	if inside == null:
		_put(button, RpgUi.label("Empty", 21, RpgUi.SOFT), Vector2(88, 48))
		return
	var sprite := TextureRect.new()
	var frame := AtlasTexture.new()
	frame.atlas = load("res://assets/images/rpg/walk_hero.png")
	frame.region = Rect2(0, 0, 48, 72)
	sprite.texture = frame
	_put(button, sprite, Vector2(24, 20))
	_put(button, RpgUi.label("Lv. %d" % inside.level, 23, RpgUi.PAPER, true), Vector2(200, 9))
	_put(button, RpgUi.label("%d coins" % inside.coins, 20, RpgUi.GOLD), Vector2(286, 12))
	_put(button, RpgUi.label(RpgStory.goal(inside), 20), Vector2(88, 43))
	_put(button, RpgUi.label(RpgMaps.MAPS[inside.map]["name"], 19, RpgUi.SKY), Vector2(88, 74))
	_put(button, RpgUi.label("Playtime " + STATUS.playtime_text(inside.playtime), 19, RpgUi.SKY), Vector2(290, 74))
	_put(button, _view_of(inside), Vector2(580, 8))


func _put(button: Button, part: Control, at: Vector2) -> void:
	part.position = at
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(part)


## A small picture of where she was standing, drawn from the real map.
func _view_of(inside: RpgHero) -> Control:
	var holder := SubViewportContainer.new()
	holder.size = VIEW
	var view := SubViewport.new()
	view.size = VIEW
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	holder.add_child(view)
	var world := WORLD.new()
	world.paused = true
	holder.ready.connect(func() -> void:
		world.open(inside.map, inside.place, inside.quest == RpgHero.Quest.BOSS)
		var seen := Vector2(VIEW) / ZOOM
		var corner: Vector2 = (world.hero_at - seen * Vector2(0.5, 0.6)).clamp(Vector2.ZERO, RpgMaps.pixels(RpgMaps.MAPS[inside.map]["size"]) - seen)
		world.scale = Vector2(ZOOM, ZOOM)
		world.position = -corner * ZOOM)
	view.add_child(world)
	var edge := Panel.new()
	edge.add_theme_stylebox_override("panel", _edge())
	edge.size = VIEW
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(edge)
	return holder


func _edge() -> StyleBoxFlat:
	var style := RpgUi.box(Color.TRANSPARENT, RpgUi.COPPER, 0)
	style.draw_center = false
	style.set_corner_radius_all(0)
	return style

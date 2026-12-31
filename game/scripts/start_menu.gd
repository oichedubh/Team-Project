extends Control
## The start menu: a 3 by 3 grid of game boxes. Box 1 opens Gatewarden, box 2
## opens Snake, box 3 opens Brick Smash, box 4 opens Runestack,
## box 5 opens The Tower, box 6 opens Polyglow, box 7 opens Lanternmoor, and the others are locked
## ("Coming soon").
## The boxes are made in code from GameSettings.START_MENU_GAMES, so a new game
## only needs a line there.

const BOX_SIZE := Vector2(304, 180)
const LOCK_ICON := preload("res://assets/images/icons/menu_lock.png")

@onready var title: Label = $Title
@onready var grid: GridContainer = $Grid


func _ready() -> void:
	Sound.play_music("menu")
	Game.in_game = false
	add_to_group("pad_screen")
	title.text = GameSettings.START_MENU_TITLE
	grid.columns = GameSettings.START_MENU_COLUMNS
	var games := games_by_box()
	for number in range(1, GameSettings.START_MENU_BOXES + 1):
		if games.has(number):
			grid.add_child(_make_game_box(number, games[number]))
		else:
			grid.add_child(_make_locked_box(number))
	# So Enter (or a gamepad) can start the first game straight away.
	grid.get_child(0).grab_focus.call_deferred()


## Which game goes in which box, by box number (1 is the top-left). A game
## goes in the box after the one before it, unless it names a box ("box": 4).
static func games_by_box() -> Dictionary:
	var games := {}
	var number := 0
	for game: Dictionary in GameSettings.START_MENU_GAMES:
		number = int(game.get("box", number + 1))
		games[number] = game
	return games


## Controller support: what gets focus first.
func pad_first_focus() -> Control:
	return grid.get_child(0)


## A box the player can click to start that game.
func _make_game_box(number: int, game: Dictionary) -> Button:
	var box := _make_box(Color(1, 0.84, 0.3))
	box.tooltip_text = "Play %s" % game["name"]
	box.pressed.connect(_on_game_chosen.bind(game["scene"]))

	var picture := TextureRect.new()
	picture.texture = load(game["picture"])
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = 6
	picture.offset_top = 6
	picture.offset_right = -6
	picture.offset_bottom = -6
	box.add_child(picture)

	box.add_child(_make_caption(number, game["name"], "Play", Color(1, 0.84, 0.3)))
	return box


## A greyed-out box for a game that isn't made yet.
func _make_locked_box(number: int) -> Button:
	var box := _make_box(Color(0.35, 0.37, 0.45))
	box.disabled = true
	box.tooltip_text = "Locked: coming soon"
	box.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN

	var lock := TextureRect.new()
	lock.texture = LOCK_ICON
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.modulate = Color(1, 1, 1, 0.8)
	lock.position = Vector2((BOX_SIZE.x - 64) / 2.0, 34)
	lock.size = Vector2(64, 64)
	box.add_child(lock)

	box.add_child(_make_caption(number, "Locked", "Coming soon", Color(0.6, 0.62, 0.7)))
	return box


## An empty box with a coloured border that lights up on hover.
func _make_box(border: Color) -> Button:
	var box := Button.new()
	box.custom_minimum_size = BOX_SIZE
	box.add_theme_stylebox_override("normal", _box_style(Color(0.12, 0.13, 0.2, 0.92), border.darkened(0.3)))
	box.add_theme_stylebox_override("hover", _box_style(Color(0.16, 0.17, 0.26, 0.95), border.lightened(0.2)))
	box.add_theme_stylebox_override("pressed", _box_style(Color(0.1, 0.1, 0.16, 0.95), border))
	box.add_theme_stylebox_override("focus", _box_style(Color(0, 0, 0, 0), border.lightened(0.4), 5))
	box.add_theme_stylebox_override("disabled", _box_style(Color(0.08, 0.08, 0.12, 0.9), border))
	return box


func _box_style(fill: Color, border: Color, width := 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(10)
	return style


## The strip along the bottom of a box: "1  Gatewarden" and "Play".
func _make_caption(number: int, name_text: String, action_text: String, colour: Color) -> Control:
	var strip := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.1, 0.8)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	strip.add_theme_stylebox_override("panel", style)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = 10
	strip.offset_right = -10
	strip.offset_top = -56
	strip.offset_bottom = -10

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(row)

	var name_label := Label.new()
	name_label.text = "%d  %s" % [number, name_text]
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", colour)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)

	var action := Label.new()
	action.text = action_text
	action.add_theme_font_size_override("font_size", 18)
	action.add_theme_color_override("font_color", colour.darkened(0.15))
	row.add_child(action)
	return strip


func _on_game_chosen(scene_path: String) -> void:
	Sound.play("upgrade_ding")
	get_tree().change_scene_to_file(scene_path)

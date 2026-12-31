extends Control
## Game 7, Lanternmoor (docs/RPG_DESIGN.md). Reached from box 7 on the start menu.
##
## A top-down RPG: walk round the town, talk to people, take a job from the
## notice board and fight monsters on the moor in turn-based battles. The big
## portrait of the hero stays on the right, with her bars below it.
##
## This script joins the parts together:
##   rpg_world.gd          the map and everyone on it
##   rpg_hud.gd            HP, MP, TP and gear
##   rpg_talk.gd           the talking box (the words are in rpg_story.gd)
##   rpg_battle_screen.gd  battles (the rules are in rpg_battle.gd)
##   rpg_hero.gd           the hero's numbers, and saving

enum State { MENU, WALKING, TALKING, BATTLE, PAUSED }

const WORLD := preload("res://scripts/rpg_world.gd")
const HUD := preload("res://scripts/rpg_hud.gd")
const TALK := preload("res://scripts/rpg_talk.gd")
const BATTLE := preload("res://scripts/rpg_battle_screen.gd")
const PORTRAIT := preload("res://assets/images/rpg/portrait_hero.png")
const PORTRAIT_AT := Vector2(862, 56)
const PORTRAIT_SIZE := Vector2(428, 700)

const MOVE_KEYS := {
	KEY_W: Vector2.UP, KEY_UP: Vector2.UP, KEY_S: Vector2.DOWN, KEY_DOWN: Vector2.DOWN,
	KEY_A: Vector2.LEFT, KEY_LEFT: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_RIGHT: Vector2.RIGHT,
}
const PAD_MOVES := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}

var state := State.MENU
var hero := RpgHero.new()
## Tests point this somewhere else.
var save_path := GameSettings.RPG_SAVE_PATH

var world: Node2D
var portrait: TextureRect
var hud: Control
var talk: PanelContainer
var battle_screen: Control
var quest_panel: PanelContainer
var place_label: Label
var quest_label: Label
var prompt: PanelContainer
var prompt_label: Label
var menu_box: Control
var pause_box: Control
var note_box: Control
var fade: ColorRect

var _held := {} # move keys and d-pad buttons held down
var _fighting := -1 # which monster on the map
var _using_pad := false


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("rpg_town")
	_build()
	_show_menu()


func _exit_tree() -> void:
	Pad.enabled = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and state != State.MENU:
		_save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held.clear() # or she'd keep walking when you come back


# --- Starting ---

func _show_menu() -> void:
	var saved := RpgHero.load_saved(save_path)
	hero = saved if saved else RpgHero.new()
	hud.hero = hero
	hud.snap()
	_open_world()
	var buttons := []
	if saved:
		buttons.append(["Continue", _begin])
	buttons.append(["New game", _ask_new_game if saved else _new_game])
	buttons.append(["All games", _to_all_games])
	_fill_popup(menu_box, "Lanternmoor", "Level %d, %d coins" % [hero.level, hero.coins] if saved else "Lamps are going out on the Moor Road, and it's your job to light them again.", buttons)
	_set_state(State.MENU)


## A new game writes over the old save, so check first.
func _ask_new_game() -> void:
	_fill_popup(menu_box, "Start again?", "This replaces your saved game: level %d, %d coins." % [hero.level, hero.coins], [["Keep my game", _show_menu], ["Start again", _new_game]])


func _new_game() -> void:
	hero = RpgHero.new()
	hud.hero = hero
	hud.snap()
	_open_world()
	_begin()
	_save()


func _begin() -> void:
	_set_state(State.WALKING)


func _open_world() -> void:
	world.open(hero.map, hero.place, hero.quest == RpgHero.Quest.BOSS)
	Sound.play_music(RpgMaps.MAPS[hero.map]["music"])


func _set_state(new_state: State) -> void:
	state = new_state
	_held.clear()
	world.push = Vector2.ZERO
	world.paused = state != State.WALKING
	menu_box.visible = state == State.MENU
	pause_box.visible = state == State.PAUSED
	talk.visible = state == State.TALKING
	battle_screen.visible = state == State.BATTLE
	quest_panel.visible = state in [State.WALKING, State.TALKING]
	hud.visible = state != State.MENU
	prompt.hide()
	# While walking, the arrow keys and d-pad move the hero, not a menu.
	Pad.enabled = state != State.WALKING
	place_label.text = RpgMaps.MAPS[hero.map]["name"]
	quest_label.text = RpgStory.quest_text(hero)


func _save() -> void:
	hero.place = world.hero_at
	hero.save(save_path)


# --- Walking ---

func _process(_delta: float) -> void:
	if state != State.WALKING:
		return
	var push := Vector2.ZERO
	for way: Vector2 in _held.values():
		push += way
	push = push.limit_length(1.0)
	if Input.get_connected_joypads().size() > 0:
		var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if stick.length() > 0.3:
			push = stick
			_using_pad = true
	world.push = push
	_show_prompt()


# "E  Talk to Bram", above whoever is near.
func _show_prompt() -> void:
	var near: Dictionary = world.nearest()
	prompt.visible = not near.is_empty()
	if near.is_empty():
		return
	prompt_label.text = "%s   %s" % ["A" if _using_pad else "E", RpgStory.NAMES[near["id"]]]
	prompt.reset_size()
	var at: Vector2 = world.on_screen(RpgMaps.pixels(near["at"]))
	prompt.position = (at - Vector2(prompt.get_combined_minimum_size().x / 2.0, 118)).max(Vector2(8, 8))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_E and not event.echo and state in [State.TALKING, State.BATTLE]:
		# E also presses the lit button, so you can talk with one key.
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button and focused.is_visible_in_tree() and not focused.disabled:
			get_viewport().set_input_as_handled()
			focused.pressed.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_using_pad = true
	elif event is InputEventKey:
		_using_pad = false
	if event.is_action_pressed("pause") and _on_pause():
		get_viewport().set_input_as_handled()
		return
	if state != State.WALKING:
		return
	var way := Vector2.ZERO
	if event is InputEventKey and not event.echo:
		way = MOVE_KEYS.get(event.physical_keycode, Vector2.ZERO)
	elif event is InputEventJoypadButton:
		way = PAD_MOVES.get(event.button_index, Vector2.ZERO)
	if way != Vector2.ZERO:
		var key: Variant = event.physical_keycode if event is InputEventKey else "pad%d" % event.button_index
		if event.is_pressed():
			_held[key] = way
		else:
			_held.erase(key)
		get_viewport().set_input_as_handled()
	elif (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E) or (event.is_action_pressed("ui_accept") and not event.is_echo()):
		var near: Dictionary = world.nearest()
		if not near.is_empty():
			get_viewport().set_input_as_handled()
			start_talk(near["id"])


## Esc, or Start on a controller. Returns true if it did something.
func _on_pause() -> bool:
	match state:
		State.WALKING:
			_save()
			_set_state(State.PAUSED)
			_fill_popup(pause_box, "Paused", _bag_text(), [["Carry on", _begin], ["Use a Red Tonic", _use_tonic], ["Use a Repair Kit", _use_kit], ["All games", _to_all_games]])
		State.PAUSED:
			_begin()
		State.TALKING:
			talk.pad_back()
		State.BATTLE:
			battle_screen.pad_back()
		_:
			return false
	return true


func _bag_text() -> String:
	var bag: Array = []
	for id: String in GameSettings.RPG_ITEMS:
		bag.append("%s: %d" % [GameSettings.RPG_ITEMS[id]["name"], hero.items[id]])
	return "%s\n%s" % ["     ".join(bag), "Walk: WASD, arrows or left stick     Talk: E or A\nYour game saves by itself."]


func _use_tonic() -> void:
	_use_from_bag("tonic")


func _use_kit() -> void:
	_use_from_bag("repair_kit")


func _use_from_bag(id: String) -> void:
	Sound.play("stone_ward_shimmer" if hero.use(id) else "hit_thwack")
	pause_box.get_node("%Text").text = _bag_text()
	_save()


func _on_exit(exit: Dictionary) -> void:
	hero.map = exit["to"]
	hero.place = RpgMaps.pixels(exit["at"])
	_open_world()
	_set_state(State.WALKING)
	_save()
	_blink()


# --- Talking ---

func start_talk(id: String) -> void:
	_set_state(State.TALKING)
	talk.open(RpgStory.talk(id, hero))


func _on_chosen(action: String) -> void:
	var coins_before := hero.coins
	var next := RpgStory.act(action, hero)
	if hero.coins != coins_before:
		Sound.play("coin_clink")
	quest_label.text = RpgStory.quest_text(hero)
	if next.is_empty():
		_set_state(State.WALKING)
		_save()
	else:
		talk.open(next)


# --- Battles ---

func _on_met(index: int) -> void:
	_fighting = index
	var battle := RpgBattle.new(hero, world.monsters[index]["id"])
	Sound.play("monster_grunt")
	Sound.play_music("rpg_battle", 0.3)
	_set_state(State.BATTLE)
	battle_screen.start(battle)
	_blink()


func _on_battle_over(result: RpgBattle.State) -> void:
	var foe := battle_screen.battle.monster as Dictionary
	match result:
		RpgBattle.State.WON:
			hero.count_win(battle_screen.battle.id)
			hero.coins += foe["coins"]
			var levels := hero.add_xp(foe["xp"])
			world.remove_monster(_fighting)
			Sound.play("away_fanfare" if levels > 0 else "coin_clink")
			var words := "+%d XP     +%d coins" % [foe["xp"], foe["coins"]]
			if levels > 0:
				words += "\nLevel %d! You're stronger, and fully healed." % hero.level
			_after_battle("Victory", words, "Carry on")
		RpgBattle.State.LOST:
			var lost := hero.knocked_out()
			hero.map = "town"
			hero.place = Vector2.ZERO
			_open_world()
			_after_battle("Beaten", "You wake on the church steps, sore but safe.\nYou dropped %d coins on the way." % lost, "Get up")
		RpgBattle.State.RAN:
			_back_to_map()


func _after_battle(title: String, words: String, button: String) -> void:
	_fill_popup(note_box, title, words, [[button, _back_to_map]])
	note_box.show()


func _back_to_map() -> void:
	note_box.hide()
	Sound.play_music(RpgMaps.MAPS[hero.map]["music"])
	_set_state(State.WALKING)
	world.safe = world.SAFE_TIME
	_save()


func _to_all_games() -> void:
	Pad.enabled = true
	get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE)


# --- Building the screen ---

func _build() -> void:
	clip_contents = true
	world = WORLD.new()
	world.met_monster.connect(_on_met)
	world.took_exit.connect(_on_exit)
	add_child(world)
	battle_screen = BATTLE.new()
	battle_screen.finished.connect(_on_battle_over)
	add_child(battle_screen)

	portrait = TextureRect.new()
	portrait.texture = PORTRAIT
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # she is drawn at twice this size
	portrait.position = PORTRAIT_AT
	portrait.size = PORTRAIT_SIZE
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	battle_screen.portrait = portrait

	hud = HUD.new()
	add_child(hud)
	battle_screen.hud = hud

	quest_panel = RpgUi.panel(Vector2(20, 18), Vector2(380, 0))
	quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	quest_panel.add_child(column)
	place_label = RpgUi.label("", 25, RpgUi.GOLD, true)
	quest_label = RpgUi.label("", 19)
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_label.custom_minimum_size = Vector2(344, 0)
	column.add_child(place_label)
	column.add_child(quest_label)
	add_child(quest_panel)

	prompt = PanelContainer.new()
	prompt.add_theme_stylebox_override("panel", RpgUi.box(RpgUi.PANEL, RpgUi.BRONZE, 8))
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_label = RpgUi.label("", 19, RpgUi.PAPER, true)
	prompt.add_child(prompt_label)
	add_child(prompt)

	talk = TALK.new()
	talk.chosen.connect(_on_chosen)
	add_child(talk)
	menu_box = _make_popup()
	pause_box = _make_popup()
	note_box = _make_popup()

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fade)


# A quick fade up from black, when the scene changes.
func _blink() -> void:
	fade.color.a = 1.0
	create_tween().tween_property(fade, "color:a", 0.0, 0.45)


## A card in the space left of the portrait, over a dimmed screen.
func _make_popup() -> Control:
	var popup := Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_to_group("pad_screen")
	popup.hide()
	add_child(popup)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.07, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.offset_right = -400
	popup.add_child(centre)
	var card := RpgUi.panel(Vector2.ZERO, Vector2(480, 0))
	centre.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	for part in [["Title", 46, RpgUi.GOLD, true], ["Text", 21, RpgUi.PAPER, false]]:
		var label := RpgUi.label("", part[1], part[2], part[3])
		label.name = part[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(440, 0)
		column.add_child(label)
		label.owner = popup
		label.unique_name_in_owner = true
	var buttons := VBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	buttons.owner = popup
	buttons.unique_name_in_owner = true
	return popup


func _fill_popup(popup: Control, title: String, text: String, buttons: Array) -> void:
	popup.get_node("%Title").text = title
	popup.get_node("%Text").text = text
	var column: Node = popup.get_node("%Buttons")
	for old in column.get_children():
		column.remove_child(old)
		old.queue_free()
	for entry: Array in buttons:
		column.add_child(RpgUi.button(entry[0], entry[1], 23))
	# A moment later, because the box may not be on screen yet.
	var focus := func() -> void:
		if column.get_child_count() > 0 and column.get_child(0).is_visible_in_tree():
			column.get_child(0).grab_focus()
	focus.call_deferred()

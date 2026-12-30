extends Control
## Game 6, Polyglow (docs/POLYGLOW_DESIGN.md). Reached from box 6 on the
## start menu.
##
## Swap two neighbouring neon shapes to line up three or more. It opens on
## its own main menu (polyglow_menu.gd): Campaign, Endless, Daily challenge,
## Options and Quit. Esc (or Start on a controller) pauses.
##
## This script builds the playing screen and runs a turn step by step: swap,
## burst, fall, and again until nothing matches. The rules are in
## polyglow_rules.gd, the drawing in polyglow_board.gd, and the levels and
## saved results in polyglow_levels.gd. The look comes from The Tower
## (tower_ui.gd).

enum State { MENU, PLAYING, PAUSED, OVER }
enum Phase { IDLE, SWAP, CLEAR, FALL, SHUFFLE, ENDING }

const BOARD_SCRIPT := preload("res://scripts/polyglow_board.gd")
const MENU_SCRIPT := preload("res://scripts/polyglow_menu.gd")
const SOUND_SWAP := preload("res://assets/sounds/polyglow_swap.wav")
const SOUND_NOPE := preload("res://assets/sounds/polyglow_nope.wav")
const SOUND_BLAST := preload("res://assets/sounds/polyglow_blast.wav")
const SOUND_PRISM := preload("res://assets/sounds/polyglow_prism.wav")
const SOUND_POPS: Array[AudioStream] = [
	preload("res://assets/sounds/polyglow_pop_1.wav"), preload("res://assets/sounds/polyglow_pop_2.wav"),
	preload("res://assets/sounds/polyglow_pop_3.wav"), preload("res://assets/sounds/polyglow_pop_4.wav"),
	preload("res://assets/sounds/polyglow_pop_5.wav"),
]
const SOFT := Color(0.72, 0.74, 0.88)
const GOLD := Color("ffd65c")
const SIDE_WIDTH := 288.0
const END_PAUSE := 0.8 # seconds to see the board before the end box
const STICK_DEADZONE := 0.5

const KEYS := {
	KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right",
	KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down",
	KEY_SPACE: "pick", KEY_ENTER: "pick", KEY_KP_ENTER: "pick", KEY_H: "hint",
}
const PAD_BUTTONS := {
	JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right",
	JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down",
	JOY_BUTTON_A: "pick", JOY_BUTTON_B: "drop", JOY_BUTTON_X: "hint",
}
const WAYS := {"left": Vector2i.LEFT, "right": Vector2i.RIGHT, "up": Vector2i.UP, "down": Vector2i.DOWN}

var rules := PolyglowRules.new()
var state := State.MENU
var phase := Phase.IDLE
var mode := "campaign" # or "endless" or "daily"
var level_index := 0
var day := "" # the date of the Daily challenge being played
var level := {}
var stars_won := 0

var menu: Control
var board: Control
var screen: Control # the playing screen
var mode_label: Label
var name_label: Label
var moves_label: Label
var goals_title: Label
var goals_box: VBoxContainer
var goal_labels := {} # goal -> its Label
var charge_bar: ProgressBar
var charge_label: Label
var score_label: Label
var best_title: Label
var best_label: Label
var note_label: Label
var pause_box: Control
var won_box: Control
var lost_box: Control
var shown_box: Control # the end box, once it shows

var _phase_timer := 0.0
var _idle_time := 0.0
var _held := "" # the direction being held, for repeats
var _repeat_timer := 0.0
var _stick := ""


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("polyglow")
	_build_screen()
	show_menu()


func _exit_tree() -> void:
	Pad.enabled = true


# --- Starting and stopping ---

func show_menu(page := "main") -> void:
	_keep_endless()
	menu.open(page)
	_set_state(State.MENU)


func play_level(index: int) -> void:
	mode = "campaign"
	level_index = index
	_start(PolyglowLevels.LEVELS[index])


func play_endless() -> void:
	mode = "endless"
	_start(PolyglowLevels.endless())


func play_daily() -> void:
	mode = "daily"
	day = PolyglowLevels.today()
	_start(PolyglowLevels.daily(day))


# Leaving an Endless run part way still counts its score.
func _keep_endless() -> void:
	if mode == "endless" and state == State.PAUSED:
		PolyglowLevels.save_endless(rules.score, rules.stage)


func _restart() -> void:
	_keep_endless()
	match mode:
		"campaign": play_level(level_index)
		"endless": play_endless()
		"daily": play_daily()


func _start(chosen: Dictionary) -> void:
	level = chosen
	if level.has("seed"):
		rules.rng.seed = level["seed"]
	else:
		rules.rng.randomize()
	rules.start(level)
	stars_won = 0
	phase = Phase.IDLE
	_idle_time = 0.0
	_held = ""
	shown_box = null
	note_label.hide()
	board.reset()
	board.cursor = Vector2i(3, 3)
	mode_label.text = {"campaign": "CAMPAIGN", "endless": "ENDLESS", "daily": "DAILY CHALLENGE"}[mode]
	name_label.text = {"campaign": "%d. %s" % [level_index + 1, level["name"]], "endless": "", "daily": menu.nice_date(day) if mode == "daily" else ""}[mode]
	name_label.visible = name_label.text != ""
	_build_goals()
	_set_state(State.PLAYING)
	_refresh()


func _set_state(new_state: State) -> void:
	state = new_state
	menu.visible = state == State.MENU
	screen.visible = state != State.MENU
	pause_box.visible = state == State.PAUSED
	won_box.visible = state == State.OVER and shown_box == won_box
	lost_box.visible = state == State.OVER and shown_box == lost_box
	board.playing = state == State.PLAYING and phase != Phase.ENDING
	board.dimmed = state == State.PAUSED or state == State.OVER
	board.queue_redraw()
	# While playing, the controller's menu frame is off so the d-pad and A
	# only move the board's own cursor. Menus and boxes switch it back on.
	Pad.enabled = state != State.PLAYING
	_held = ""
	if state == State.PAUSED:
		pause_box.get_node("%Resume").grab_focus.call_deferred()


func _pause() -> void:
	if state == State.PLAYING and phase != Phase.ENDING:
		_set_state(State.PAUSED)


func _resume() -> void:
	_set_state(State.PLAYING)


func _to_all_games() -> void:
	Pad.enabled = true
	get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE)


## Controller B button on a box.
func pad_back() -> void:
	if state == State.PAUSED:
		_resume()
	elif state == State.OVER:
		show_menu("levels" if mode == "campaign" else "main")


# --- A turn, step by step ---

func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	if Input.get_connected_joypads().size() > 0:
		_poll_stick()
	if _held != "":
		_repeat_timer -= delta
		if _repeat_timer <= 0.0:
			_repeat_timer = GameSettings.POLYGLOW_REPEAT
			_move_cursor(WAYS[_held])

	var quick := delta * (GameSettings.POLYGLOW_FAST if Prefs.get_value(GameSettings.POLYGLOW_FAST_KEY, false) else 1.0)
	board.animate(quick)
	if phase == Phase.IDLE:
		_idle_time += delta
		if _idle_time >= GameSettings.POLYGLOW_HINT_AFTER and board.hint.is_empty() and Prefs.get_value(GameSettings.POLYGLOW_HINTS_KEY, true):
			_show_hint()
		return
	_phase_timer -= quick
	if _phase_timer > 0.0:
		return
	match phase:
		Phase.SWAP, Phase.FALL:
			_burst()
		Phase.CLEAR:
			var before: Dictionary = board.places()
			var arrivals := rules.drop()
			_set_phase(Phase.FALL, board.slide_falls(before, arrivals))
		Phase.SHUFFLE:
			note_label.hide()
			_set_phase(Phase.IDLE)
		Phase.ENDING:
			_show_end()


func _set_phase(new_phase: Phase, time := 0.0) -> void:
	phase = new_phase
	_phase_timer = time
	_idle_time = 0.0


func _on_swap_asked(a: Vector2i, b: Vector2i) -> void:
	if state != State.PLAYING or phase != Phase.IDLE:
		return
	_clear_hint()
	if rules.swap(a, b):
		board.slide_swap(a, b, false)
		Sound.play(SOUND_SWAP, true)
		_set_phase(Phase.SWAP, GameSettings.POLYGLOW_SWAP_TIME)
		_refresh()
	else:
		board.slide_swap(a, b, true)
		Sound.play(SOUND_NOPE)


func _burst() -> void:
	var step := rules.resolve_step()
	if step.is_empty():
		_settled()
		return
	board.show_step(step)
	Sound.play(SOUND_POPS[mini(rules.chain, SOUND_POPS.size()) - 1])
	if not step["blasts"].is_empty():
		var prism: bool = step["blasts"].any(func(blast: Array) -> bool: return blast[1] == PolyglowRules.Special.PRISM)
		Sound.play(SOUND_PRISM if prism else SOUND_BLAST)
	_set_phase(Phase.CLEAR, GameSettings.POLYGLOW_CLEAR_TIME)
	_refresh()


# Everything has stopped moving.
func _settled() -> void:
	var gained := rules.take_charge()
	if gained > 0:
		Sound.play("upgrade_ding")
		board.add_float(Vector2.ONE * board.cell * rules.size / 2.0, "Stage %d   +%d moves" % [rules.stage, gained], 40)
		_refresh()
	if rules.won() or rules.lost():
		_set_phase(Phase.ENDING, END_PAUSE)
		board.playing = false
		return
	if rules.possible_swaps().is_empty():
		rules.shuffle()
		note_label.show()
		_set_phase(Phase.SHUFFLE, GameSettings.POLYGLOW_SHUFFLE_TIME)
		return
	_set_phase(Phase.IDLE)


func _show_end() -> void:
	phase = Phase.IDLE
	if rules.won():
		stars_won = PolyglowLevels.stars(level, rules.moves_left)
		rules.score += rules.moves_left * GameSettings.POLYGLOW_MOVE_POINTS
		shown_box = won_box
		var last := mode != "campaign" or level_index + 1 >= PolyglowLevels.LEVELS.size()
		won_box.get_node("%NextLevel").visible = not last
		won_box.get_node("%Levels").visible = mode == "campaign"
		won_box.get_node("%Title").text = "Level %d cleared" % (level_index + 1) if mode == "campaign" else "Daily challenge done"
		var lines := "Score %d   ·   %s to spare" % [rules.score, _moves_text(rules.moves_left)]
		if mode == "campaign":
			PolyglowLevels.save_stars(level_index, stars_won)
		else:
			PolyglowLevels.save_daily(day, rules.score, stars_won)
			var streak := PolyglowLevels.streak(day)
			lines += "\n%d %s in a row. A new one comes at midnight." % [streak, "day" if streak == 1 else "days"]
		won_box.get_node("%Text").text = lines
		var row: HBoxContainer = won_box.get_node("%Stars")
		for i in 3:
			row.get_child(i).colour = GOLD if i < stars_won else TowerUI.NAV_ICON
		Sound.play("away_fanfare")
	else:
		shown_box = lost_box
		var text := "Score %d" % rules.score
		if mode == "endless":
			var better := PolyglowLevels.save_endless(rules.score, rules.stage)
			text += "   ·   Stage %d\n%s" % [rules.stage, "New best score!" if better else "Best: %d" % PolyglowLevels.best_endless()["score"]]
			Sound.play("away_fanfare" if better else "hit_thwack")
		else:
			text = "So close! Still to clear:\n" + ", ".join(_left_over())
			Sound.play("hit_thwack")
		lost_box.get_node("%Text").text = text
		lost_box.get_node("%Levels").visible = mode == "campaign"
	_set_state(State.OVER)
	_refresh()
	var first := "%PlayAgain" if shown_box == lost_box else "%NextLevel" if won_box.get_node("%NextLevel").visible else "%MainMenu"
	shown_box.get_node(first).grab_focus.call_deferred()


func _left_over() -> Array:
	var words := []
	for key: String in rules.goals:
		var left: int = rules.goals[key] - rules.done[key]
		if left > 0:
			words.append("%d %s" % [left, goal_word(key, left)])
	return words


## "circle" -> "circles", but "lenses" and "static".
static func goal_word(key: String, count: int) -> String:
	if key == "static":
		return "static"
	if key == "blocks":
		return "block" if count == 1 else "blocks"
	if count == 1:
		return key
	return "lenses" if key == "lens" else key + "s"


static func _moves_text(count: int) -> String:
	return "%d %s" % [count, "move" if count == 1 else "moves"]


# --- Hints ---

func _show_hint() -> void:
	var swaps := rules.possible_swaps()
	if not swaps.is_empty():
		board.hint = swaps.pick_random()


func _clear_hint() -> void:
	board.hint = []
	_idle_time = 0.0


# --- Input: keys and controller (the mouse and touch are in the board) ---

func _input(event: InputEvent) -> void:
	if state == State.PAUSED and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_resume()
		return
	if state != State.PLAYING:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_pause()
		return
	var intent := ""
	if event is InputEventKey and not event.echo:
		intent = KEYS.get(event.physical_keycode, "")
	elif event is InputEventJoypadButton:
		intent = PAD_BUTTONS.get(event.button_index, "")
	if intent != "" or event is InputEventKey:
		get_viewport().set_input_as_handled()
	if intent != "":
		_act(intent, event.is_pressed())


func _poll_stick() -> void:
	var x := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	var now := ""
	if maxf(absf(x), absf(y)) > STICK_DEADZONE:
		now = ("left" if x < 0 else "right") if absf(x) > absf(y) else ("up" if y < 0 else "down")
	if now != _stick:
		if _stick != "":
			_act(_stick, false)
		_stick = now
		if now != "":
			_act(now, true)


func _act(intent: String, pressed: bool) -> void:
	if WAYS.has(intent):
		if pressed:
			_held = intent
			_repeat_timer = GameSettings.POLYGLOW_REPEAT_DELAY
			_move_cursor(WAYS[intent])
		elif _held == intent:
			_held = ""
		return
	if not pressed:
		return
	_clear_hint()
	match intent:
		"pick":
			if not board.show_cursor:
				board.show_cursor = true
			elif board.picked == board.cursor:
				board.picked = Vector2i(-1, -1)
			else:
				board.picked = board.cursor
		"drop":
			board.picked = Vector2i(-1, -1)
		"hint":
			if phase == Phase.IDLE:
				_show_hint()


# With a piece picked, a direction swaps it that way; otherwise the cursor moves.
func _move_cursor(way: Vector2i) -> void:
	_clear_hint()
	if not board.show_cursor:
		board.show_cursor = true # the first press only shows where it is
		board.picked = Vector2i(-1, -1)
		return
	if rules.inside(board.picked):
		if phase == Phase.IDLE:
			var from: Vector2i = board.picked
			board.picked = Vector2i(-1, -1)
			_held = ""
			if rules.inside(from + way):
				_on_swap_asked(from, from + way)
		return
	board.cursor = (board.cursor + way).clamp(Vector2i.ZERO, Vector2i.ONE * (rules.size - 1))


# --- The numbers beside the board ---

func _refresh() -> void:
	moves_label.text = str(rules.moves_left)
	moves_label.add_theme_color_override("font_color", TowerUI.PINK if rules.moves_left <= 3 else Color.WHITE)
	score_label.text = str(rules.score)
	for key: String in goal_labels:
		var left: int = rules.goals[key] - rules.done[key]
		goal_labels[key].text = str(left) if left > 0 else "Done"
		goal_labels[key].add_theme_color_override("font_color", Color.WHITE if left > 0 else TowerUI.TEAL)
	if mode == "endless":
		var need := GameSettings.polyglow_charge(rules.stage)
		charge_bar.max_value = need
		charge_bar.value = rules.charge
		charge_label.text = "Stage %d   %d / %d" % [rules.stage, mini(rules.charge, need), need]
		best_label.text = str(maxi(PolyglowLevels.best_endless()["score"], rules.score))


func _build_goals() -> void:
	for child in goals_box.get_children():
		goals_box.remove_child(child)
		child.queue_free()
	goal_labels.clear()
	var endless := mode == "endless"
	goals_title.text = "Charge" if endless else "Clear"
	charge_bar.visible = endless
	charge_label.visible = endless
	best_title.visible = endless
	best_label.visible = endless
	if endless:
		var tip := make_label("Fill the bar for a new stage and %d more moves." % GameSettings.POLYGLOW_STAGE_MOVES, 17, SOFT)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		goals_box.add_child(tip)
	for key: String in rules.goals:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.add_child(PolyglowIcon.new(key, 50))
		var word := make_label(goal_word(key, 2).capitalize(), 19, SOFT)
		word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(word)
		goal_labels[key] = make_label("", 28, Color.WHITE)
		row.add_child(goal_labels[key])
		goals_box.add_child(row)


# --- Building the screen ---

func _build_screen() -> void:
	theme = TowerUI.theme()
	add_to_group("pad_screen")
	var background := ColorRect.new()
	background.color = TowerUI.NIGHT.darkened(0.35)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	var across := float(GameSettings.POLYGLOW_SIZE * GameSettings.POLYGLOW_CELL)
	var window := Vector2(GameSettings.WINDOW_SIZE)
	board = BOARD_SCRIPT.new()
	board.name = "Board"
	board.rules = rules
	board.position = (window - Vector2.ONE * across) / 2.0
	board.size = Vector2.ONE * across
	board.swap_asked.connect(_on_swap_asked)
	board.touched.connect(_clear_hint)
	screen.add_child(board)

	var top := board.position.y - 6.0
	var side_gap := (board.position.x - SIDE_WIDTH) / 2.0
	var left := _side(Vector2(side_gap, top))
	mode_label = make_label("", 19, TowerUI.LILAC)
	name_label = make_label("", 25, Color.WHITE)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_card(TowerUI.HEADER, [mode_label, name_label]))
	moves_label = make_label("", 62, Color.WHITE)
	moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var moves_title := make_label("Moves left", 19, SOFT)
	moves_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_card(TowerUI.TILE, [moves_title, moves_label]))
	goals_title = make_label("", 21, TowerUI.LILAC)
	goals_box = VBoxContainer.new()
	charge_bar = ProgressBar.new()
	charge_bar.show_percentage = false
	charge_bar.custom_minimum_size = Vector2(0, 26)
	charge_bar.add_theme_stylebox_override("background", TowerUI.box(TowerUI.DARK_TILE, TowerUI.EDGE, 2))
	charge_bar.add_theme_stylebox_override("fill", TowerUI.flat(TowerUI.TEAL))
	charge_label = make_label("", 19, Color.WHITE)
	left.add_child(_card(TowerUI.TILE, [goals_title, charge_label, charge_bar, goals_box]))

	var right := _side(Vector2(window.x - side_gap - SIDE_WIDTH, top))
	score_label = make_label("0", 34, Color.WHITE)
	best_title = make_label("Best", 19, SOFT)
	best_label = make_label("0", 26, GOLD)
	right.add_child(_card(TowerUI.TILE, [make_label("Score", 19, SOFT), score_label, best_title, best_label]))
	var guide := [make_label("Specials", 21, TowerUI.LILAC)]
	for entry in [["row", "4 in a line: a Beam clears a whole line"], ["nova", "An L or T: a Nova clears all round it"], ["prism", "5 in a line: a Prism clears one colour"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(PolyglowIcon.new(entry[0], 52))
		var words := make_label(entry[1], 16, SOFT)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		guide.append(row)
	right.add_child(_card(TowerUI.TILE, guide))
	right.add_child(_card(TowerUI.TILE, [make_label("Controls", 21, TowerUI.LILAC),
		make_label("Mouse or touch: drag a piece\nKeys: arrows, Space, then a way\nController: d-pad, A, then a way\nH or X: hint", 16, SOFT)]))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	for button: Button in [make_button("Hint", func() -> void:
			if phase == Phase.IDLE:
				_show_hint(), TowerUI.LIME), make_button("Pause", _pause, TowerUI.BLUE)]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE # keys go to the board
		buttons.add_child(button)
	right.add_child(buttons)

	note_label = make_label("No moves: mixing them up", 30, Color.WHITE)
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_label.add_theme_stylebox_override("normal", TowerUI.box(Color(TowerUI.NIGHT, 0.92), TowerUI.EDGE, 16))
	note_label.position = Vector2(window.x / 2.0 - 220, window.y / 2.0 - 36)
	note_label.size = Vector2(440, 72)
	note_label.hide()
	screen.add_child(note_label)

	menu = MENU_SCRIPT.new()
	menu.game = self
	add_child(menu)

	var leave := func() -> void: show_menu()
	var levels := func() -> void: show_menu("levels")
	pause_box = _make_popup("Paused", "", [["Resume", _resume], ["Restart", _restart], ["Main menu", leave]])
	won_box = _make_popup("", "", [["Next level", func() -> void: play_level(level_index + 1)], ["Play again", _restart], ["Levels", levels], ["Main menu", leave]])
	var stars := HBoxContainer.new()
	stars.name = "Stars"
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.add_theme_constant_override("separation", 14)
	for i in 3:
		stars.add_child(TowerIcon.new("star", GOLD, 60))
	won_box.get_node("%Text").add_sibling(stars)
	stars.owner = won_box
	stars.unique_name_in_owner = true
	stars.get_parent().move_child(stars, 1)
	lost_box = _make_popup("Out of moves", "", [["Play again", _restart], ["Levels", levels], ["Main menu", leave]])
	for box in [pause_box, won_box, lost_box]:
		add_child(box)


func _side(at: Vector2) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.position = at
	column.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(column)
	return column


func _card(fill: Color, rows: Array) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TowerUI.box(fill, TowerUI.EDGE, 12))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	for row: Control in rows:
		column.add_child(row)
	return card


func make_label(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func make_button(text: String, action: Callable, colour := TowerUI.PURPLE, height := 50.0) -> Button:
	var button := Button.new()
	button.text = text
	if text != "":
		button.name = text.to_pascal_case()
	button.custom_minimum_size = Vector2(0, height)
	button.add_theme_font_size_override("font_size", 21)
	TowerUI.neon(button, colour)
	button.pressed.connect(func() -> void:
		Sound.play("tower_select")
		action.call())
	return button


## A dimmed screen with a glowing card in the middle: a heading, some text
## and buttons, each [text, what it does]. Find them with %Title, %Text and
## the button's text in PascalCase ("Play again" is %PlayAgain).
func _make_popup(heading: String, text: String, buttons: Array) -> Control:
	var popup := Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_to_group("pad_screen")
	popup.set_script(preload("res://scripts/polyglow_popup.gd"))
	popup.back.connect(pad_back)
	popup.hide()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(middle)
	var card := PanelContainer.new()
	var style := TowerUI.box(TowerUI.POPUP, TowerUI.EDGE, 26, Color(TowerUI.GLOW, 0.6))
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(460, 0)
	middle.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	var title := make_label(heading, 32, Color.WHITE)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var body := make_label(text, 20, SOFT)
	body.name = "Text"
	body.visible = text != "" or buttons[0][0] != "Resume"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(400, 0)
	var parts: Array[Control] = [title, body]
	for entry in buttons:
		parts.append(make_button(entry[0], entry[1]))
	for part in parts:
		column.add_child(part)
		part.owner = popup
		part.unique_name_in_owner = true
	return popup

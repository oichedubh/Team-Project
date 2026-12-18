extends Control
## Game 4, Runestack (docs/RUNESTACK_DESIGN.md). Reached from box 4 on the
## start menu.
##
## Carved runestones fall into a well. Slide and turn them so they fill whole
## rows; a full row clears. Stones fall faster every 10 rows. The run ends
## when a new stone has no room at the top. Esc (or Start on a controller)
## pauses. The best score is kept in settings.cfg.
##
## The screen is built in code: a "Hold" box on the left, the well
## (runestack_board.gd) in the middle, "Next" and the scores on the right,
## and three pop-ups (ready, paused, game over). The rules are in
## runestack_rules.gd.

enum State { READY, PLAYING, PAUSED, OVER }

const BOARD_SCRIPT := preload("res://scripts/runestack_board.gd")
const PREVIEW_SCRIPT := preload("res://scripts/runestack_preview.gd")
const SOUND_TURN := preload("res://assets/sounds/runestack_turn.wav")
const SOUND_LAND := preload("res://assets/sounds/runestack_land.wav")
const SOUND_CLEAR := preload("res://assets/sounds/runestack_clear.wav")
const SOUND_FOUR := preload("res://assets/sounds/runestack_four.wav")
const SOUND_RUBBLE := preload("res://assets/sounds/runestack_rubble.wav")
const BACKGROUND := Color("0e0f1c")
const PANEL := Color(0.12, 0.13, 0.2, 0.96)
const GOLD := Color(1, 0.84, 0.3)
const SOFT := Color(0.78, 0.8, 0.9)
const OVER_PAUSE := 1.0 # seconds to see the full well before the game over box
const STICK_DEADZONE := 0.5

## What each press does while playing. Keys are physical keys, so they sit in
## the same place on any keyboard layout. The arrow keys and the controller
## come through the ui_* actions (see _intent_of).
const KEYS := {
	KEY_LEFT: "left", KEY_A: "left",
	KEY_RIGHT: "right", KEY_D: "right",
	KEY_DOWN: "soft", KEY_S: "soft",
	KEY_UP: "turn_right", KEY_W: "turn_right", KEY_X: "turn_right",
	KEY_Z: "turn_left",
	KEY_SPACE: "drop",
	KEY_C: "hold", KEY_SHIFT: "hold",
}
const PAD_BUTTONS := {
	JOY_BUTTON_A: "turn_right", JOY_BUTTON_B: "turn_left", JOY_BUTTON_X: "hold",
	JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right",
	JOY_BUTTON_DPAD_DOWN: "soft", JOY_BUTTON_DPAD_UP: "drop",
}

var rules := RunestackRules.new()
var state := State.READY
var best := 0
var new_best := false

var board: Control
var hold_box: Control
var next_box: Control
var score_label: Label
var best_label: Label
var level_label: Label
var lines_label: Label
var rubble_label: Label
var ready_box: Control
var pause_box: Control
var over_box: Control
var over_score: Label
var over_note: Label

var _fall_timer := 0.0
var _lock_timer := 0.0
var _clear_timer := 0.0 # counts down while full rows glow
var _over_timer := 0.0
var _shift_dir := 0 # -1 or 1 while Left or Right is held
var _shift_timer := 0.0
var _soft_drop := false
var _stick_x := 0
var _stick_down := false


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("runestack")
	best = int(Prefs.get_value(GameSettings.RUNESTACK_BEST_KEY, 0))
	_build_screen()
	_restart()


func _exit_tree() -> void:
	Pad.enabled = true


# --- Playing ---

## Back to an empty well, waiting for a press to start.
func _restart() -> void:
	rules.reset()
	new_best = false
	board.topped_out = false
	board.flash = 0.0
	_fall_timer = 0.0
	_lock_timer = 0.0
	_clear_timer = 0.0
	_over_timer = 0.0
	_shift_dir = 0
	_soft_drop = false
	_set_state(State.READY)
	_refresh()


func _set_state(new_state: State) -> void:
	state = new_state
	ready_box.visible = state == State.READY
	pause_box.visible = state == State.PAUSED
	over_box.visible = state == State.OVER and _over_timer <= 0.0
	# While playing, the controller's menu frame is switched off so the d-pad
	# and A/B only move the stones. The pop-ups with buttons switch it back on.
	Pad.enabled = state == State.PAUSED or state == State.OVER
	if state == State.PAUSED:
		_shift_dir = 0
		_soft_drop = false
		pause_box.get_node("%Resume").grab_focus.call_deferred()


func _process(delta: float) -> void:
	if state == State.OVER and _over_timer > 0.0:
		_over_timer -= delta
		if _over_timer <= 0.0:
			_show_game_over()
		return
	if state != State.PLAYING:
		return

	# Full rows glow for a moment, then go.
	if _clear_timer > 0.0:
		_clear_timer -= delta
		board.flash = 1.0 - maxf(0.0, _clear_timer) / GameSettings.RUNESTACK_CLEAR_FLASH
		board.queue_redraw()
		if _clear_timer <= 0.0:
			_finish_clear()
		return

	if Input.get_connected_joypads().size() > 0:
		_poll_stick()

	# Holding Left or Right slides the stone again and again after a moment.
	if _shift_dir != 0:
		_shift_timer -= delta
		while _shift_timer <= 0.0 and _shift_dir != 0:
			_shift_timer += GameSettings.RUNESTACK_SHIFT_REPEAT
			if not _shift(_shift_dir):
				_shift_timer = GameSettings.RUNESTACK_SHIFT_REPEAT
				break

	# Falling, faster while Down is held.
	var interval := rules.fall_time()
	if _soft_drop:
		interval = minf(interval, GameSettings.RUNESTACK_SOFT_DROP)
	_fall_timer += delta
	while _fall_timer >= interval:
		_fall_timer -= interval
		if rules.fall():
			if _soft_drop:
				rules.score += GameSettings.RUNESTACK_SOFT_DROP_POINTS
				_update_labels()
			board.queue_redraw()
		else:
			_fall_timer = 0.0
			break

	# A landed stone settles after a short wait (moving it restarts the wait).
	if rules.landed():
		_lock_timer += delta
		if _lock_timer >= GameSettings.RUNESTACK_LOCK_DELAY:
			_settle(rules.lock())
	else:
		_lock_timer = 0.0


## Reacts to a stone settling.
func _settle(result: RunestackRules.Result) -> void:
	_fall_timer = 0.0
	_lock_timer = 0.0
	match result:
		RunestackRules.Result.LOCKED:
			Sound.play(SOUND_LAND, true)
		RunestackRules.Result.CLEARED:
			Sound.play(SOUND_LAND, true)
			Sound.play(SOUND_FOUR if rules.full_rows.size() >= 4 else SOUND_CLEAR)
			_clear_timer = GameSettings.RUNESTACK_CLEAR_FLASH
			board.flash = 0.0
		RunestackRules.Result.TOPPED_OUT:
			_game_over()
	_rubble_sound()
	_refresh()


func _rubble_sound() -> void:
	if rules.rubble_rose:
		rules.rubble_rose = false
		Sound.play(SOUND_RUBBLE)


func _finish_clear() -> void:
	var level_before := rules.level
	rules.clear_full_rows()
	board.flash = 0.0
	if rules.level > level_before:
		Sound.play("upgrade_ding")
	_rubble_sound()
	if not rules.alive:
		_game_over()
	_refresh()


func _shift(dx: int) -> bool:
	if not rules.shift(dx):
		return false
	_moved_while_landed()
	board.queue_redraw()
	return true


func _turn(way: int) -> void:
	if rules.turn(way):
		Sound.play(SOUND_TURN, true)
		_moved_while_landed()
		board.queue_redraw()


# Moving or turning a landed stone gives the player a little more time,
# up to RUNESTACK_LOCK_RESETS times per stone, so it can't hover for ever.
func _moved_while_landed() -> void:
	if rules.moves_while_landed < GameSettings.RUNESTACK_LOCK_RESETS:
		rules.moves_while_landed += 1
		_lock_timer = 0.0


func _hard_drop() -> void:
	_settle(rules.hard_drop())


func _hold() -> void:
	if rules.hold():
		Sound.play(SOUND_TURN)
		_fall_timer = 0.0
		_lock_timer = 0.0
		if not rules.alive:
			_game_over()
		_refresh()


func _game_over() -> void:
	if rules.score > best:
		best = rules.score
		new_best = true
		Prefs.set_value(GameSettings.RUNESTACK_BEST_KEY, best)
	Sound.play("hit_thwack")
	board.topped_out = true
	_shift_dir = 0
	_soft_drop = false
	_over_timer = OVER_PAUSE
	_set_state(State.OVER)


func _show_game_over() -> void:
	_over_timer = 0.0
	over_score.text = "Score %d\nRows %d   ·   Level %d" % [rules.score, rules.lines, rules.level]
	over_note.text = "New best score!" if new_best else "Best: %d" % best
	if new_best:
		Sound.play("away_fanfare")
	_set_state(State.OVER)
	over_box.get_node("%PlayAgain").grab_focus.call_deferred()


## Redraws the well and side boxes and updates the numbers.
func _refresh() -> void:
	board.queue_redraw()
	next_box.kinds = rules.next.duplicate()
	hold_box.kinds = [rules.held]
	hold_box.dimmed = not rules.can_hold
	_update_labels()


func _update_labels() -> void:
	score_label.text = str(rules.score)
	best_label.text = str(maxi(best, rules.score))
	level_label.text = str(rules.level)
	lines_label.text = str(rules.lines)
	rubble_label.text = str(rules.stones_until_rubble)


# --- Input ---

func _input(event: InputEvent) -> void:
	if state == State.PLAYING or state == State.READY:
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_set_state(State.PAUSED)
			return
		var intent := _intent_of(event)
		if intent == "":
			return
		get_viewport().set_input_as_handled()
		if state == State.READY:
			# The first press just starts the run.
			if event.is_pressed():
				_set_state(State.PLAYING)
			return
		_act(intent, event.is_pressed())
	elif state == State.PAUSED and event.is_action_pressed("pause"):
		# Esc or Start again carries on. (B on a controller goes through
		# pad_back below.)
		get_viewport().set_input_as_handled()
		_resume()


## What an event asks for ("left", "turn_right", "drop" and so on), or "" if
## it isn't one of the game's presses. Key repeats are ignored: holding a
## direction repeats in _process instead.
func _intent_of(event: InputEvent) -> String:
	if event is InputEventKey:
		if event.echo:
			return ""
		if KEYS.has(event.physical_keycode):
			return KEYS[event.physical_keycode]
		if state == State.READY and event.pressed and event.is_action("ui_accept"):
			return "start"
		return ""
	if event is InputEventJoypadButton:
		return PAD_BUTTONS.get(event.button_index, "")
	return ""


# The left stick is read directly each frame (pressing it is a "press",
# letting it go back to the middle a "let-go"): sideways slides, down falls faster.
func _poll_stick() -> void:
	var x := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	var stick_x := 0 if absf(x) < STICK_DEADZONE else int(signf(x))
	var stick_down := y > STICK_DEADZONE
	if stick_x != _stick_x:
		if _stick_x != 0:
			_act("left" if _stick_x < 0 else "right", false)
		if stick_x != 0:
			_act("left" if stick_x < 0 else "right", true)
		_stick_x = stick_x
	if stick_down != _stick_down:
		_stick_down = stick_down
		_act("soft", stick_down)


## Does what a press (or a let-go, for held moves) asks.
func _act(intent: String, pressed: bool) -> void:
	match intent:
		"left", "right":
			var dx := -1 if intent == "left" else 1
			if pressed and _shift_dir != dx:
				_shift_dir = dx
				_shift_timer = GameSettings.RUNESTACK_SHIFT_DELAY
				_shift(dx)
			elif not pressed and _shift_dir == dx:
				_shift_dir = 0
		"soft":
			if pressed != _soft_drop:
				_soft_drop = pressed
				_fall_timer = 0.0
		_:
			if not pressed or _clear_timer > 0.0:
				return
			match intent:
				"turn_right": _turn(1)
				"turn_left": _turn(-1)
				"drop": _hard_drop()
				"hold": _hold()


## Controller B button on the pause or game over box.
func pad_back() -> void:
	if state == State.PAUSED:
		_resume()
	elif state == State.OVER:
		_to_all_games()


func _resume() -> void:
	_set_state(State.PLAYING)


func _to_all_games() -> void:
	Pad.enabled = true
	get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE)


# --- Building the screen ---

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var cell := GameSettings.RUNESTACK_CELL
	var well_size := Vector2(GameSettings.RUNESTACK_COLUMNS, GameSettings.RUNESTACK_ROWS) * cell
	var screen := Vector2(GameSettings.WINDOW_SIZE)
	var well_left := (screen.x - well_size.x) / 2.0
	var well_top := 96.0

	var title := _label("Runestack", 40, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(well_left - 100, 22)
	title.size = Vector2(well_size.x + 200, 48)
	add_child(title)

	board = BOARD_SCRIPT.new()
	board.name = "Board"
	board.rules = rules
	board.position = Vector2(well_left, well_top)
	board.size = well_size
	add_child(board)

	# Left: the held stone and the controls.
	var left_x := well_left - 40 - 260
	hold_box = PREVIEW_SCRIPT.new()
	hold_box.custom_minimum_size = Vector2(200, PREVIEW_SCRIPT.SLOT_HEIGHT)
	add_child(_side_panel("Hold", hold_box, Vector2(left_x, well_top - 12), 260))
	var controls := _label(
		"←  →   slide\n↓   fall faster\nSpace   drop\n↑ or X   turn right\nZ   turn left\nC or Shift   hold\nEsc   pause\n\nController: d-pad slides,\nA / B turn, up drops,\nX holds, Start pauses", 17, SOFT)
	var controls_panel := _panel(Vector2(left_x, well_top + 170), 260)
	controls_panel.get_child(0).add_child(_label("Controls", 24, GOLD))
	controls_panel.get_child(0).add_child(controls)
	add_child(controls_panel)

	# Right: the next stones and the numbers.
	var right_x := well_left + well_size.x + 40
	next_box = PREVIEW_SCRIPT.new()
	next_box.custom_minimum_size = Vector2(200, PREVIEW_SCRIPT.SLOT_HEIGHT * (1 + 0.8 * (GameSettings.RUNESTACK_PREVIEW - 1)))
	add_child(_side_panel("Next", next_box, Vector2(right_x, well_top - 12), 260))
	var stats := _panel(Vector2(right_x, well_top + 230), 260)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 6)
	stats.get_child(0).add_child(grid)
	score_label = _stat(grid, "Score", Color.WHITE)
	best_label = _stat(grid, "Best", GOLD)
	level_label = _stat(grid, "Level", Color.WHITE)
	lines_label = _stat(grid, "Rows", Color.WHITE)
	rubble_label = _stat(grid, "Rubble in", Color("b0acb8"))
	add_child(stats)

	ready_box = _make_popup("Ready?", "Press any game key to start.\nFill a whole row with stones to clear it. Rubble pushes up from below every few stones. Don't let the stones reach the top!", [])
	pause_box = _make_popup("Paused", "", [["Resume", _resume], ["Restart", _restart], ["All games", _to_all_games]])
	over_box = _make_popup("The well is full", "", [["Play again", _restart], ["All games", _to_all_games]])
	over_score = over_box.get_node("%Text")
	over_note = _label("", 24, GOLD)
	over_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var over_column: Node = over_score.get_parent()
	over_column.add_child(over_note)
	over_column.move_child(over_note, over_score.get_index() + 1)
	for box in [ready_box, pause_box, over_box]:
		add_child(box)


## A dark card at `at`, `width` wide, holding a column (its first child).
func _panel(at: Vector2, width: float) -> PanelContainer:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = Color("4a4658")
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel", style)
	card.position = at
	card.custom_minimum_size = Vector2(width, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	return card


func _side_panel(heading: String, content: Control, at: Vector2, width: float) -> PanelContainer:
	var card := _panel(at, width)
	card.get_child(0).add_child(_label(heading, 24, GOLD))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.get_child(0).add_child(content)
	return card


## A "name   number" row in the stats grid. Returns the number's label.
func _stat(grid: GridContainer, name_text: String, colour: Color) -> Label:
	grid.add_child(_label(name_text, 22, SOFT))
	var value := _label("0", 28, colour)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(value)
	return value


## A dimmed screen with a card in the middle: a heading, some text and buttons.
## Each button is [text, what it does]; its node name is the text in PascalCase ("Play again" is PlayAgain).
func _make_popup(heading: String, text: String, buttons: Array) -> Control:
	var popup := Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_to_group("pad_screen")
	popup.hide()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(centre)

	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = GOLD.darkened(0.2)
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(440, 0)
	centre.add_child(card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)

	var title := _label(heading, 40, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var body := _label(text, 22, Color.WHITE)
	body.name = "Text"
	body.unique_name_in_owner = true
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(380, 0)
	column.add_child(body)
	body.owner = popup

	for entry in buttons:
		var button := Button.new()
		button.text = entry[0]
		button.name = String(entry[0]).to_pascal_case()
		button.custom_minimum_size = Vector2(0, 52)
		button.add_theme_font_size_override("font_size", 24)
		button.pressed.connect(func() -> void:
			Sound.play("upgrade_ding")
			entry[1].call())
		column.add_child(button)
		button.unique_name_in_owner = true
		button.owner = popup
	return popup


func _label(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	label.add_theme_constant_override("outline_size", 6)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

extends Control
## Game 3, Brick Smash (docs/BRICKS_DESIGN.md). Reached from box 3 on the start menu.
## Broken bricks sometimes drop power-up capsules to catch with the paddle.
##
## Move the paddle with the arrow keys, A and D, the d-pad, the left stick or
## the mouse. Space, Up, Enter, A on a controller or a click launches the
## ball. Break every brick to clear the level; let the ball fall past the
## paddle and you lose a life. Esc (or Start) pauses. The best score is kept
## in settings.cfg.
##
## The screen is built in code: a top bar, the play area (bricks_board.gd) and
## three pop-ups (paused, level cleared, game over). The rules are in bricks_rules.gd.

enum State { PLAYING, PAUSED, CLEARED, OVER }

const BOARD_SCRIPT := preload("res://scripts/bricks_board.gd")
const BACKGROUND := Color("141428")
const GOLD := Color(1, 0.84, 0.3)
const END_PAUSE := 0.8 # seconds to see the last brick or lost ball before the pop-up
const LAUNCH_KEYS := [KEY_SPACE, KEY_UP, KEY_W]
const LEFT_KEYS := [KEY_A]
const RIGHT_KEYS := [KEY_D]

var rules := BricksRules.new()
var state := State.PLAYING
var best := 0
var new_best := false

var board: Control
var score_label: Label
var best_label: Label
var level_label: Label
var lives_label: Label
var pause_box: Control
var cleared_box: Control
var over_box: Control
var cleared_text: Label
var over_score: Label
var over_note: Label

var _end_timer := 0.0


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("village")
	best = int(Prefs.get_value(GameSettings.BRICKS_BEST_KEY, 0))
	_build_screen()
	_restart()


func _exit_tree() -> void:
	Pad.enabled = true


# --- Playing ---

## A brand-new game from level 1.
func _restart() -> void:
	rules.new_game()
	new_best = false
	_end_timer = 0.0
	board.clear_effects()
	_set_state(State.PLAYING)
	_update_labels()
	board.queue_redraw()


func _set_state(new_state: State) -> void:
	state = new_state
	var showing_end := _end_timer <= 0.0
	pause_box.visible = state == State.PAUSED
	cleared_box.visible = state == State.CLEARED and showing_end
	over_box.visible = state == State.OVER and showing_end
	# While playing, the controller's menu frame is switched off so the d-pad
	# only moves the paddle. The pop-ups with buttons switch it back on.
	Pad.enabled = state != State.PLAYING
	if state == State.PAUSED:
		pause_box.get_node("%Resume").grab_focus.call_deferred()


func _process(delta: float) -> void:
	if _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0:
			_show_end_box()
		return
	if state != State.PLAYING:
		return
	rules.move_paddle(_paddle_direction(), delta)
	var events := rules.step(delta)
	board.add_broken(rules.just_broken)
	board.add_caught(rules.just_caught)
	_react(events)
	board.queue_redraw()


## Plays sounds and moves between screens for what happened this frame.
func _react(events: Array[BricksRules.Event]) -> void:
	if events.is_empty():
		return
	if events.has(BricksRules.Event.BRICK_BROKEN):
		Sound.play("hit_thwack", true)
	elif events.has(BricksRules.Event.BRICK_HIT):
		Sound.play("sword_clang", true)
	elif events.has(BricksRules.Event.PADDLE):
		Sound.play("arrow_thwip", true)
	if events.has(BricksRules.Event.CAUGHT_BALL):
		Sound.play("arrow_thwip", true)
	for kind in rules.just_caught:
		Sound.play("coin_clink" if kind == "life" else "stone_ward_shimmer")
	if events.has(BricksRules.Event.BALL_LOST):
		Sound.play("smoke_poof")
		board.flash_paddle()
	if events.has(BricksRules.Event.GAME_OVER):
		_game_over()
	elif events.has(BricksRules.Event.LEVEL_CLEARED):
		Sound.play("away_fanfare")
		_end_timer = END_PAUSE
		_set_state(State.CLEARED)
	_update_labels()


func _game_over() -> void:
	if rules.score > best:
		best = rules.score
		new_best = true
		Prefs.set_value(GameSettings.BRICKS_BEST_KEY, best)
	_end_timer = END_PAUSE
	_set_state(State.OVER)


## The level cleared or game over box, once the short pause is up.
func _show_end_box() -> void:
	_end_timer = 0.0
	if state == State.CLEARED:
		cleared_text.text = "Level %d done! +%d bonus\nScore %d" % [rules.level, GameSettings.BRICKS_LEVEL_BONUS * rules.level, rules.score]
		_set_state(State.CLEARED)
		cleared_box.get_node("%NextLevel").grab_focus.call_deferred()
	elif state == State.OVER:
		over_score.text = "Score %d   ·   Level %d" % [rules.score, rules.level]
		over_note.text = "New best score!" if new_best else "Best: %d" % best
		if new_best:
			Sound.play("upgrade_ding")
		_set_state(State.OVER)
		over_box.get_node("%PlayAgain").grab_focus.call_deferred()


func _next_level() -> void:
	rules.start_level(rules.level + 1)
	board.clear_effects()
	_set_state(State.PLAYING)
	_update_labels()
	board.queue_redraw()


func _update_labels() -> void:
	score_label.text = "Score  %d" % rules.score
	best_label.text = "Best  %d" % maxi(best, rules.score)
	level_label.text = "Level %d: %s" % [rules.level, rules.level_name]
	lives_label.text = "Balls  %d" % maxi(rules.lives, 0)


# --- Input ---

## -1 for left, 1 for right, from the arrow keys, A/D, the d-pad or the stick.
func _paddle_direction() -> float:
	var direction := Input.get_axis("ui_left", "ui_right")
	for key in LEFT_KEYS:
		if Input.is_physical_key_pressed(key):
			direction -= 1.0
	for key in RIGHT_KEYS:
		if Input.is_physical_key_pressed(key):
			direction += 1.0
	return clampf(direction, -1.0, 1.0)


func _input(event: InputEvent) -> void:
	if state == State.PLAYING:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			_set_state(State.PAUSED)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion:
			rules.set_paddle_x(board.get_local_mouse_position().x)
			board.queue_redraw()
		elif _is_launch(event):
			get_viewport().set_input_as_handled()
			rules.launch()
	elif state == State.PAUSED and (event.is_action_pressed("pause") or (event is InputEventKey and event.is_action_pressed("ui_cancel"))):
		# Esc or Start again carries on. (B on a controller goes through
		# pad_back below.)
		get_viewport().set_input_as_handled()
		_resume()


func _is_launch(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventKey and event.pressed and not event.echo and LAUNCH_KEYS.has(event.physical_keycode):
		return true
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_up")


## Controller B button on a pop-up.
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

	var field := GameSettings.BRICKS_FIELD
	var screen := Vector2(GameSettings.WINDOW_SIZE)
	var left := (screen.x - field.x) / 2.0

	# Top bar: name and level on the left, balls, score and best on the right.
	var bar := HBoxContainer.new()
	bar.position = Vector2(left - 12, 14)
	bar.size = Vector2(field.x + 24, 48)
	bar.add_theme_constant_override("separation", 28)
	add_child(bar)
	bar.add_child(_label("Brick Smash", 34, GOLD))
	level_label = _label("", 20, Color(0.8, 0.82, 0.95))
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(level_label)
	lives_label = _label("", 26, Color(0.75, 0.9, 1.0))
	bar.add_child(lives_label)
	score_label = _label("", 26, Color.WHITE)
	bar.add_child(score_label)
	best_label = _label("", 26, GOLD)
	bar.add_child(best_label)

	board = BOARD_SCRIPT.new()
	board.name = "Board"
	board.rules = rules
	board.position = Vector2(left, 88)
	board.size = field
	add_child(board)

	var hint := _label("Arrows, A/D, d-pad, stick or mouse to move   ·   Esc or Start to pause", 16, Color(0.75, 0.75, 0.85))
	hint.position = Vector2(left, 88 + field.y + 4)
	hint.size = Vector2(field.x, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)

	pause_box = _make_popup("Paused", "", [["Resume", _resume], ["Restart", _restart], ["All games", _to_all_games]])
	cleared_box = _make_popup("Level cleared!", "", [["Next level", _next_level], ["All games", _to_all_games]])
	cleared_text = cleared_box.get_node("%Text")
	over_box = _make_popup("Game over", "", [["Play again", _restart], ["All games", _to_all_games]])
	over_score = over_box.get_node("%Text")
	over_note = _label("", 24, GOLD)
	over_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var over_column: Node = over_score.get_parent()
	over_column.add_child(over_note)
	over_column.move_child(over_note, over_score.get_index() + 1)
	for box in [pause_box, cleared_box, over_box]:
		add_child(box)


## A dimmed screen with a card in the middle: a heading, some text and buttons.
## Each button is [text, what it does]; its node name is the text in PascalCase ("Play again" is PlayAgain).
func _make_popup(heading: String, text: String, buttons: Array) -> Control:
	var popup := Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_to_group("pad_screen")
	popup.hide()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(centre)

	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.13, 0.2, 0.96)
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
	return label

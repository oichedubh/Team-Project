extends Control
## Game 2, Snake (docs/SNAKE_DESIGN.md). Reached from the Snake menu
## (snake_menu.gd), which sets SnakeMode to a normal game, a level or the maze.
##
## Steer with the arrow keys, WASD, the d-pad or the left stick. Eat apples to
## grow and score; running into a wall or your own body ends the run. Going off
## one edge brings you back in on the other side (unless walls are solid in
## Options). Now and then a golden pear appears for a few seconds, worth 3.
## Esc (or Start on a controller) pauses. Best scores are kept in settings.cfg.
##
## The screen is built in code: a top bar, the board (snake_board.gd) and
## four pop-ups (ready, paused, game over, level complete). The rules are in snake_rules.gd.

enum State { READY, PLAYING, PAUSED, OVER, CLEARED }

const BOARD_SCRIPT := preload("res://scripts/snake_board.gd")
const SNAKE_MENU_SCENE := "res://scenes/snake_menu.tscn"
const BACKGROUND := Color("1e3320")
const GOLD := Color(1, 0.84, 0.3)
const CRASH_PAUSE := 0.8 # seconds to see the crash before the game over box

## Keys that steer besides the arrow keys (which come from ui_up and friends,
## along with the d-pad and stick).
const WASD := {KEY_W: Vector2i.UP, KEY_A: Vector2i.LEFT, KEY_S: Vector2i.DOWN, KEY_D: Vector2i.RIGHT}
const DIRECTION_ACTIONS := {"ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN, "ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT}

var rules := SnakeRules.new()
var state := State.READY
var best := 0
var new_best := false
var started := false # has this run's snake set off yet?

var board: Control
var score_label: Label
var best_label: Label
var ready_box: Control
var pause_box: Control
var over_box: Control
var over_score: Label
var over_note: Label
var clear_box: Control
var title_label: Label

var _step_timer := 0.0
var _crash_timer := 0.0


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("village")
	rules.use_layout(SnakeMode.layout())
	rules.wrap_walls = SnakeMode.wrap_walls()
	rules.speed_scale *= GameSettings.SNAKE_SPEEDS[SnakeMode.speed()]
	rules.bonus_enabled = SnakeMode.bonus_fruit()
	var key := SnakeMode.best_key()
	best = int(Prefs.get_value(key, 0)) if key != "" else 0
	_build_screen()
	_restart()


func _exit_tree() -> void:
	Pad.enabled = true


# --- Playing ---

## Back to a fresh snake, waiting for the first direction press.
func _restart() -> void:
	rules.reset()
	new_best = false
	started = false
	board.crashed = false
	_step_timer = 0.0
	_set_state(State.READY)
	_update_labels()
	board.queue_redraw()


func _set_state(new_state: State) -> void:
	state = new_state
	if state == State.PLAYING:
		started = true
	ready_box.visible = state == State.READY
	pause_box.visible = state == State.PAUSED
	over_box.visible = state == State.OVER and _crash_timer <= 0.0
	clear_box.visible = state == State.CLEARED
	# While steering, the controller's menu frame is switched off so the d-pad
	# only moves the snake. The pop-ups with buttons switch it back on.
	Pad.enabled = state == State.PAUSED or state == State.OVER or state == State.CLEARED
	if state == State.PAUSED:
		pause_box.get_node("%Resume").grab_focus.call_deferred()


func _process(delta: float) -> void:
	if state == State.OVER and _crash_timer > 0.0:
		_crash_timer -= delta
		if _crash_timer <= 0.0:
			_show_game_over()
		return
	if state != State.PLAYING:
		return
	if rules.has_bonus():
		rules.advance(delta)
		board.queue_redraw() # the bonus fruit's ring runs down
	_step_timer += delta
	while state == State.PLAYING and _step_timer >= rules.step_time():
		_step_timer -= rules.step_time()
		_do_step()


## Moves the snake one square and reacts to what happened.
func _do_step() -> void:
	match rules.step():
		SnakeRules.Result.ATE:
			Sound.play("coin_clink", true)
			_update_labels()
		SnakeRules.Result.ATE_BONUS:
			Sound.play("stone_ward_shimmer")
			_update_labels()
		SnakeRules.Result.CLEARED:
			Sound.play("away_fanfare")
			_level_cleared()
		SnakeRules.Result.FILLED_BOARD:
			Sound.play("away_fanfare")
			_game_over()
		SnakeRules.Result.CRASHED:
			Sound.play("hit_thwack")
			board.crashed = true
			_game_over()
	board.queue_redraw()


func _game_over() -> void:
	var key := SnakeMode.best_key()
	if key != "" and rules.score > best:
		best = rules.score
		new_best = true
		Prefs.set_value(key, best)
	_update_labels()
	_crash_timer = CRASH_PAUSE
	_set_state(State.OVER)


func _show_game_over() -> void:
	_crash_timer = 0.0
	if rules.goal > 0:
		over_score.text = "Score %d of %d   ·   Length %d" % [rules.score, rules.goal, rules.length()]
	else:
		over_score.text = "Score %d   ·   Length %d" % [rules.score, rules.length()]
	if rules.apple.x < 0:
		over_note.text = "You filled the whole garden!"
	elif new_best:
		over_note.text = "New best score!"
	elif rules.goal > 0:
		over_note.text = "%d more to clear the level" % (rules.goal - rules.score)
	else:
		over_note.text = "Best: %d" % best
	if new_best:
		Sound.play("upgrade_ding")
	_set_state(State.OVER)
	over_box.get_node("%PlayAgain").grab_focus.call_deferred()


## A level's goal is reached: open the next level and show the box.
func _level_cleared() -> void:
	SnakeMode.unlock_after(SnakeMode.level)
	_update_labels()
	var next_button: Button = clear_box.get_node("%NextLevel")
	next_button.visible = SnakeMode.has_next_level()
	var text: Label = clear_box.get_node("%Text")
	if SnakeMode.has_next_level():
		text.text = "Level %d is open." % (SnakeMode.level + 1)
	else:
		text.text = "You've cleared every level!"
	_set_state(State.CLEARED)
	(next_button if next_button.visible else clear_box.get_node("%PlayAgain")).grab_focus.call_deferred()


func _next_level() -> void:
	SnakeMode.level += 1
	get_tree().reload_current_scene()


func _update_labels() -> void:
	if rules.goal > 0:
		score_label.text = "Score  %d / %d" % [rules.score, rules.goal]
		best_label.hide()
	else:
		score_label.text = "Score  %d" % rules.score
		best_label.text = "Best  %d" % maxi(best, rules.score)


# --- Input ---

func _input(event: InputEvent) -> void:
	if state == State.READY or state == State.PLAYING:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			_set_state(State.PAUSED)
			get_viewport().set_input_as_handled()
			return
		var direction := _direction_of(event)
		if direction != Vector2i.ZERO:
			get_viewport().set_input_as_handled()
			if state == State.READY:
				# The first press starts the run. Going left from a snake that
				# faces right would mean an instant crash, so that just starts it.
				rules.turn(direction)
				_set_state(State.PLAYING)
			else:
				rules.turn(direction)
		elif state == State.READY and event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_set_state(State.PLAYING)
	elif state == State.PAUSED and (event.is_action_pressed("pause") or (event is InputEventKey and event.is_action_pressed("ui_cancel"))):
		# Esc or Start again carries on. (B on a controller goes through
		# pad_back below.)
		get_viewport().set_input_as_handled()
		_resume()


## Which way an event steers, or ZERO if it isn't a steering press.
func _direction_of(event: InputEvent) -> Vector2i:
	if event is InputEventKey and event.pressed and not event.echo and WASD.has(event.physical_keycode):
		return WASD[event.physical_keycode]
	for action in DIRECTION_ACTIONS:
		if event.is_action_pressed(action):
			return DIRECTION_ACTIONS[action]
	return Vector2i.ZERO


## Controller B button on the pause or game over box.
func pad_back() -> void:
	if state == State.PAUSED:
		_resume()
	elif state == State.OVER or state == State.CLEARED:
		_to_snake_menu()


func _resume() -> void:
	# Back to steering; a snake that hadn't set off yet waits for a press again.
	_set_state(State.PLAYING if started else State.READY)


func _to_snake_menu() -> void:
	Pad.enabled = true
	get_tree().change_scene_to_file(SNAKE_MENU_SCENE)


# --- Building the screen ---

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var board_size := Vector2(GameSettings.SNAKE_COLUMNS, GameSettings.SNAKE_ROWS) * GameSettings.SNAKE_CELL
	var screen := Vector2(GameSettings.WINDOW_SIZE)

	# Top bar: name on the left, score and best on the right, controls between.
	var bar := HBoxContainer.new()
	bar.position = Vector2((screen.x - board_size.x) / 2.0, 18)
	bar.size = Vector2(board_size.x, 48)
	bar.add_theme_constant_override("separation", 28)
	add_child(bar)
	title_label = _label(SnakeMode.title(), 34, GOLD)
	bar.add_child(title_label)
	var hint := _label("Arrows, WASD or d-pad to steer   ·   Esc or Start to pause", 16, Color(0.8, 0.85, 0.75))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(hint)
	score_label = _label("", 26, Color.WHITE)
	bar.add_child(score_label)
	best_label = _label("", 26, GOLD)
	bar.add_child(best_label)

	board = BOARD_SCRIPT.new()
	board.name = "Board"
	board.rules = rules
	board.position = Vector2((screen.x - board_size.x) / 2.0, 82)
	board.size = board_size
	add_child(board)

	ready_box = _make_popup(SnakeMode.title() if SnakeMode.mode != "normal" else "Ready?", _ready_text(), [])
	pause_box = _make_popup("Paused", "", [["Resume", _resume], ["Restart", _restart], ["Snake menu", _to_snake_menu]])
	over_box = _make_popup("Game over", "", [["Play again", _restart], ["Snake menu", _to_snake_menu]])
	clear_box = _make_popup("Level complete!", "", [["Next level", _next_level], ["Play again", _restart], ["Snake menu", _to_snake_menu]])
	over_score = over_box.get_node("%Text")
	over_note = _label("", 24, GOLD)
	over_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var over_column: Node = over_score.get_parent()
	over_column.add_child(over_note)
	over_column.move_child(over_note, over_score.get_index() + 1)
	for box in [ready_box, pause_box, over_box, clear_box]:
		add_child(box)


func _ready_text() -> String:
	var lines: Array[String] = ["Press a direction to start."]
	if rules.goal > 0:
		lines.append("Score %d points to clear this level." % rules.goal)
	lines.append("Eat apples to grow. Golden pears are worth %d, but only for a few seconds." % GameSettings.SNAKE_BONUS_POINTS if rules.bonus_enabled else "Eat apples to grow.")
	if rules.wrap_walls:
		lines.append("Go off an open edge to come back on the other side. Don't hit stone walls or your own tail.")
	else:
		lines.append("Don't hit the walls or your own tail.")
	return "\n".join(lines)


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
	card.custom_minimum_size = Vector2(520, 0)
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
	body.custom_minimum_size = Vector2(460, 0)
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

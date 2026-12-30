extends Control
## Game 6, Polyglow (docs/POLYGLOW_DESIGN.md). Reached from box 6 on the
## start menu.
##
## Swap two neighbouring neon shapes to line up three or more. It opens on
## its own main menu (polyglow_menu.gd): Campaign, Endless, Daily challenge,
## Options and Quit. Esc (or Start on a controller) pauses.
##
## The screen has the level, moves, star bar and goals along the top, the
## board in the middle and the settings button along the bottom. It fits
## itself to a wide window or a tall one, like a phone's.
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
const TALL_SCREEN := Vector2i(540, 960) # what a window taller than it's wide shows, at least
const TOP_HEIGHT := {false: 112.0, true: 156.0} # by whether the screen is tall
const BOTTOM_HEIGHT := {false: 66.0, true: 92.0}
const SLOTS := 5 # places along the bottom for boosters
const BOOSTER_SLOTS := {"nudge": 0, "zap": 2, "paint": 4} # the rest are for later
# What each is called, more than one of them, and what it does.
const BOOSTER_WORDS := {
	"zap": ["Zap", "Zaps", "Clears any one piece, or a layer of a barrier or block. It doesn't use a move."],
	"nudge": ["Nudge", "Nudges", "Swaps any two neighbours, even if they don't match. It doesn't use a move."],
	"paint": ["Brush", "Brushes", "Turns any plain shape into a Beam, and you choose which way it points. It doesn't use a move."],
}
const HARD_COLOURS: Array[Color] = [Color("ff9433"), Color("ff3a4c")] # for a level marked hard, and very hard
const END_PAUSE := 0.8 # seconds to see the board before the end box
const STICK_DEADZONE := 0.5

const KEYS := {
	KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right",
	KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down",
	KEY_SPACE: "pick", KEY_ENTER: "pick", KEY_KP_ENTER: "pick", KEY_H: "hint",
	KEY_Z: "zap", KEY_N: "nudge", KEY_B: "paint",
}
const PAD_BUTTONS := {
	JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right",
	JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down",
	JOY_BUTTON_A: "pick", JOY_BUTTON_B: "drop", JOY_BUTTON_X: "hint", JOY_BUTTON_Y: "zap",
	JOY_BUTTON_LEFT_SHOULDER: "nudge", JOY_BUTTON_RIGHT_SHOULDER: "paint",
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
var backdrop: PolyglowBackdrop
var board: Control
var screen: Control # the playing screen
var top_bar: Panel
var bottom_bar: Panel
var level_label: Label
var moves_label: Label
var bar: PolyglowBar # the stars, or Endless's charge
var goals_panel: PanelContainer
var goals_box: HBoxContainer
var goal_labels := {} # goal -> its Label
var charge_label: Label # Endless only, in place of the goals
var emblem: Panel
var score_label: Label
var settings_button: Button
var slots: Array[Panel] = []
var booster_buttons := {} # "zap", "nudge" and "paint" -> the Button
var in_hand := "" # the booster about to be used
var gift_box: Control
var cards := {} # a key of POLYGLOW_CARD_KEYS -> the box that says how it works
var booster_box: Control # what a booster does, and buying more
var aim_label: Label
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
var _with_pad := false # the last press was on a controller
var _settings: SettingsPanel
var _paints := PolyglowRules.Special.ROW # which way the Brush's Beam will point
var _offered := "" # the booster that booster_box is about
var _booster_pictures: CenterContainer
var _tally := {} # done since the last settle, for the Daily Lights
var _card: Control # paused to show this box, not the pause box


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("polyglow")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fit_window()
	get_window().size_changed.connect(_fit_window)
	_build_screen()
	apply_options()
	resized.connect(_arrange)
	show_menu()


func _exit_tree() -> void:
	Pad.enabled = true
	for id: String in ["music", "effects"]: # the other games have their own sound
		Prefs.apply_volume(id)
	var window := get_window()
	window.size_changed.disconnect(_fit_window)
	window.content_scale_size = GameSettings.WINDOW_SIZE
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


## Puts Polyglow's own Options to work.
func apply_options() -> void:
	for entry: Array in [["music", GameSettings.POLYGLOW_MUSIC_KEY], ["effects", GameSettings.POLYGLOW_SOUNDS_KEY]]:
		Prefs.apply_volume(entry[0])
		var bus := AudioServer.get_bus_index(Prefs.VOLUMES[entry[0]]["bus"])
		if bus >= 0 and not Prefs.get_value(entry[1], true):
			AudioServer.set_bus_mute(bus, true)
	board.calm = not Prefs.get_value(GameSettings.POLYGLOW_FLASH_KEY, true)
	board.plain = Prefs.get_value(GameSettings.POLYGLOW_PLAIN_KEY, false)
	backdrop.still = board.calm
	backdrop.plain = board.plain


# A short buzz on a phone, or the controller in use.
func _buzz(seconds: float) -> void:
	if not Prefs.get_value(GameSettings.POLYGLOW_VIBRATE_KEY, true):
		return
	Input.vibrate_handheld(int(seconds * 1000))
	if _with_pad:
		for device in Input.get_connected_joypads():
			Input.start_joy_vibration(device, 0.4, 0.2, seconds)


# The other games are always 1280 by 720. This one fills the window, and
# shows a tall screen when the window is taller than it's wide.
func _fit_window() -> void:
	var window := get_window()
	window.content_scale_size = TALL_SCREEN if window.size.y > window.size.x else GameSettings.WINDOW_SIZE
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND


func is_tall() -> bool:
	return size.y > size.x


# --- Starting and stopping ---

func show_menu(page := "main") -> void:
	_keep_endless()
	var gift := PolyglowLevels.take_gift()
	menu.open(page)
	_set_state(State.MENU)
	if gift:
		gift_box.show()
		gift_box.get_node("%Thanks").grab_focus.call_deferred()


func play_level(index: int) -> void:
	mode = "campaign"
	level_index = index
	_start(PolyglowLevels.LEVELS[index])
	var brought := ""
	for booster: String in GameSettings.POLYGLOW_BOOSTERS:
		if brought == "" and index + 1 >= GameSettings.POLYGLOW_BOOSTERS[booster]["level"] and PolyglowLevels.boosters(booster) < 0:
			brought = booster
	if brought != "":
		PolyglowLevels.add_boosters(brought, GameSettings.POLYGLOW_BOOSTERS[brought]["gift"])
		_show_booster_box(brought, true)
	else:
		for what: String in cards:
			if rules.count_left(what) > 0 and not Prefs.get_value(GameSettings.POLYGLOW_CARD_KEYS[what], false):
				Prefs.set_value(GameSettings.POLYGLOW_CARD_KEYS[what], true)
				_card = cards[what]
				_set_state(State.PAUSED)
				break
	_refresh()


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
	level_label.text = {"campaign": "Level %d" % (level_index + 1), "endless": "Endless", "daily": "Daily"}[mode]
	var hard: int = level.get("hard", 0)
	if hard > 0:
		level_label.text = "%d · %s" % [level_index + 1, ["Hard", "Very hard"][hard - 1]]
	var tint: Color = HARD_COLOURS[hard - 1] if hard > 0 else TowerUI.TEAL
	level_label.add_theme_color_override("font_color", tint.lightened(0.3) if hard > 0 else TowerUI.LILAC.lightened(0.3))
	level_label.add_theme_font_size_override("font_size", 21 if hard == 0 else 17)
	top_bar.add_theme_stylebox_override("panel", _bar_look(tint, 0.18 if hard > 0 else 0.0))
	pause_box.get_node("%Text").text = level["name"] + ("   ·   " + menu.nice_date(day) if mode == "daily" else "")
	pause_box.get_node("%Text").visible = mode != "endless"
	_build_goals()
	_arrange()
	_set_state(State.PLAYING)
	_refresh()


func _set_state(new_state: State) -> void:
	state = new_state
	menu.visible = state == State.MENU
	screen.visible = state != State.MENU
	if state != State.PAUSED:
		_card = null
	if state != State.PLAYING:
		_take("")
	pause_box.visible = state == State.PAUSED and _card == null
	for box: Control in [booster_box] + cards.values():
		box.visible = state == State.PAUSED and _card == box
	won_box.visible = state == State.OVER and shown_box == won_box
	lost_box.visible = state == State.OVER and shown_box == lost_box
	board.playing = state == State.PLAYING and phase != Phase.ENDING
	board.dimmed = state == State.PAUSED or state == State.OVER
	board.queue_redraw()
	# While playing, the controller's menu frame is off so the d-pad and A
	# only move the board's own cursor. Menus and boxes switch it back on.
	Pad.enabled = state != State.PLAYING
	_held = ""
	if pause_box.visible:
		pause_box.get_node("%Resume").grab_focus.call_deferred()
	elif state == State.PAUSED:
		_card.get_node("%CarryOn").grab_focus.call_deferred()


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
	if gift_box.visible:
		_close_gift()
	elif state == State.PAUSED:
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
			_set_phase(Phase.FALL, board.slide_falls(rules.drop()))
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
	var nudging := in_hand == "nudge" and PolyglowLevels.boosters("nudge") > 0
	if rules.nudge(a, b) if nudging else rules.swap(a, b):
		if nudging:
			_use_up()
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
	_tally["pieces"] = _tally.get("pieces", 0) + step["cleared"].size()
	_tally["made"] = _tally.get("made", 0) + step["made"].size()
	_tally["prisms"] = _tally.get("prisms", 0) + step["made"].filter(func(entry: Array) -> bool: return entry[1].special == PolyglowRules.Special.PRISM).size()
	Sound.play(SOUND_POPS[mini(rules.chain, SOUND_POPS.size()) - 1])
	if not step["blasts"].is_empty():
		var prism: bool = step["blasts"].any(func(blast: Array) -> bool: return blast[1] == PolyglowRules.Special.PRISM)
		Sound.play(SOUND_PRISM if prism else SOUND_BLAST)
		_buzz(0.09 if prism else 0.04)
	_set_phase(Phase.CLEAR, GameSettings.POLYGLOW_CLEAR_TIME)
	_refresh()


# Counts what's been done towards the Daily Lights. Returns some words if
# that lit a lamp.
func _light_lamps() -> String:
	if _tally.is_empty():
		return ""
	var lit := PolyglowLights.add(_tally, PolyglowLevels.today())
	_tally.clear()
	return "" if lit.is_empty() else "Lamp lit: %s" % " and ".join(lit)


# Everything has stopped moving.
func _settled() -> void:
	var lit := _light_lamps()
	if lit != "":
		Sound.play("upgrade_ding")
		board.add_float(board.size * Vector2(0.5, 0.35), lit, 30)
	var gained := rules.take_charge()
	if gained > 0:
		Sound.play("upgrade_ding")
		board.add_float(board.size / 2.0, "Stage %d   +%d moves" % [rules.stage, gained], 40)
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
		rules.score += rules.moves_left * GameSettings.POLYGLOW_MOVE_POINTS
		stars_won = PolyglowLevels.stars(level, rules.score)
		shown_box = won_box
		var last := mode != "campaign" or level_index + 1 >= PolyglowLevels.LEVELS.size()
		won_box.get_node("%NextLevel").visible = not last
		won_box.get_node("%Levels").visible = mode == "campaign"
		won_box.get_node("%Title").text = "Level %d cleared" % (level_index + 1) if mode == "campaign" else "Daily challenge done"
		var lines := "Score %d   ·   %s to spare" % [rules.score, _moves_text(rules.moves_left)]
		var earned := 0
		if mode == "campaign":
			earned = maxi(0, stars_won - PolyglowLevels.saved_stars()[level_index]) * GameSettings.POLYGLOW_LUMENS_STAR
			PolyglowLevels.save_stars(level_index, stars_won)
		else:
			earned = 0 if PolyglowLevels.daily_done(day) else GameSettings.POLYGLOW_LUMENS_DAILY
			PolyglowLevels.save_daily(day, rules.score, stars_won)
			var streak := PolyglowLevels.streak(day)
			lines += "\n%d %s in a row. A new one comes at midnight." % [streak, "day" if streak == 1 else "days"]
		PolyglowLevels.earn(earned)
		if earned > 0:
			lines += "\n+%d Lumens" % earned
		_tally = {"wins": 1}
		if mode == "daily":
			_tally["daily"] = 1
		var lit := _light_lamps()
		if lit != "":
			lines += "\n" + lit
		if mode == "campaign" and PolyglowRace.step(level_index, Time.get_unix_time_from_system()):
			lines += "\n" + _race_words()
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
		var more: Button = lost_box.get_node("%MoreMoves")
		more.visible = mode == "campaign"
		more.disabled = PolyglowLevels.lumens() < GameSettings.POLYGLOW_MOVES_PRICE
		more.text = "%d more moves and a Prism: %d Lumens" % [GameSettings.POLYGLOW_MORE_MOVES, GameSettings.POLYGLOW_MOVES_PRICE]
		if mode == "campaign":
			lost_box.get_node("%Text").text += "\nYou have %d Lumens." % PolyglowLevels.lumens()
	_set_state(State.OVER)
	_refresh()
	var first := "%PlayAgain" if shown_box == lost_box else "%NextLevel" if won_box.get_node("%NextLevel").visible else "%MainMenu"
	shown_box.get_node(first).grab_focus.call_deferred()


func _race_words() -> String:
	var time := Time.get_unix_time_from_system()
	var place: String = menu.EVENTS.PLACES[PolyglowRace.place(time) - 1]
	if PolyglowRace.is_over(time):
		return "Race finished: %s! See Events for your prize." % place
	return "Race: %d of %d, %s place" % [PolyglowRace.state()["cleared"].size(), PolyglowRace.STEPS, place]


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
	if key == "vortexes":
		return "vortex" if count == 1 else key
	if key in ["blocks", "barriers", "bulbs", "comets", "sparks"]:
		return key.trim_suffix("s") if count == 1 else key
	if count == 1:
		return key
	return "lenses" if key == "lens" else key + "s"


static func _moves_text(count: int) -> String:
	return "%d %s" % [count, "move" if count == 1 else "moves"]


# --- Lumens and boosters ---

func _close_gift() -> void:
	gift_box.hide()
	menu.pad_first_focus().grab_focus.call_deferred()


func _has(booster: String) -> bool:
	return mode == "campaign" and PolyglowLevels.boosters(booster) >= 0


# A booster's button: take it in hand, put it away, or offer more when there
# are none. The Brush turns from sideways to up and down before it's put away.
func _press_booster(booster: String) -> void:
	if state != State.PLAYING or not _has(booster) or phase == Phase.ENDING:
		return
	_clear_hint()
	if PolyglowLevels.boosters(booster) == 0:
		_show_booster_box(booster, false)
	elif in_hand != booster:
		_paints = PolyglowRules.Special.ROW
		_take(booster)
	elif booster == "paint" and _paints == PolyglowRules.Special.ROW:
		_paints = PolyglowRules.Special.COLUMN
		_take(booster)
	else:
		_take("")


# Puts a booster in hand, or "" for none.
func _take(booster: String) -> void:
	in_hand = booster
	board.aiming = booster in ["zap", "paint"] # the Nudge uses the board's own way of picking two
	board.picked = Vector2i(-1, -1)
	aim_label.visible = booster != ""
	aim_label.text = {"zap": "Choose what to zap", "nudge": "Swap any two neighbours",
			"paint": "Paint a %s Beam. Press the brush to turn it" % ("sideways" if _paints == PolyglowRules.Special.ROW else "up and down")}.get(booster, "")
	aim_label.size = Vector2(0, 34)
	aim_label.size.x = aim_label.get_minimum_size().x
	aim_label.position.x = (size.x - aim_label.size.x) / 2.0


# The board says which square the Zap or the Brush goes on.
func _on_square_chosen(square: Vector2i) -> void:
	if state != State.PLAYING or phase != Phase.IDLE or in_hand == "" or PolyglowLevels.boosters(in_hand) <= 0:
		return
	if in_hand == "zap" and rules.zap(square):
		_use_up()
		board.show_zap(square)
		Sound.play(SOUND_BLAST)
		_burst()
	elif in_hand == "paint" and rules.paint(square, _paints):
		_use_up()
		board.show_new(square)
		Sound.play(SOUND_PRISM)
		_refresh()


func _use_up() -> void:
	PolyglowLevels.add_boosters(in_hand, -1)
	_take("")


func _show_booster_box(booster: String, is_new: bool) -> void:
	_offered = booster
	_card = booster_box
	var title: String = BOOSTER_WORDS[booster][0]
	var about: Dictionary = GameSettings.POLYGLOW_BOOSTERS[booster]
	booster_box.get_node("%Title").text = "New booster: %s" % title if is_new else "No %s left" % BOOSTER_WORDS[booster][1]
	booster_box.get_node("%Text").text = BOOSTER_WORDS[booster][2] + "\n" + (
			"You have %d free." % about["gift"] if is_new else "You have %d Lumens." % PolyglowLevels.lumens())
	for picture: Control in _booster_pictures.get_children():
		picture.visible = picture.name == booster
	var buy: Button = booster_box.get_node("%Buy")
	buy.visible = not is_new
	buy.text = "Buy one for %d Lumens" % about["price"]
	buy.disabled = PolyglowLevels.lumens() < about["price"]
	_set_state(State.PAUSED)


func _buy_booster() -> void:
	if PolyglowLevels.spend(GameSettings.POLYGLOW_BOOSTERS[_offered]["price"]):
		PolyglowLevels.add_boosters(_offered, 1)
		_resume()
		_refresh()
		_press_booster(_offered)


# Out of moves: pay to carry on with the same board, and a Prism on it.
func _buy_moves() -> void:
	if state == State.OVER and shown_box == lost_box and mode == "campaign" and PolyglowLevels.spend(GameSettings.POLYGLOW_MOVES_PRICE):
		rules.moves_left += GameSettings.POLYGLOW_MORE_MOVES
		board.show_new(rules.add_prism())
		shown_box = null
		_set_phase(Phase.IDLE)
		_set_state(State.PLAYING)
		_refresh()
		_settled()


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
	if is_instance_valid(_settings):
		return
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
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		_with_pad = false
	elif event is InputEventJoypadButton:
		_with_pad = true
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
			elif board.aiming:
				_on_square_chosen(board.cursor)
			elif board.picked == board.cursor:
				board.picked = Vector2i(-1, -1)
			else:
				board.picked = board.cursor
		"drop":
			_take("")
		"zap", "nudge", "paint":
			_press_booster(intent)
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
	# Over any gap to the next square that way, if there is one.
	for step in range(1, maxi(rules.columns, rules.rows)):
		if rules.inside(board.cursor + way * step):
			board.cursor += way * step
			return


# --- The numbers along the top ---

func _refresh() -> void:
	moves_label.text = str(rules.moves_left)
	moves_label.add_theme_color_override("font_color", TowerUI.PINK if rules.moves_left <= 3 else Color.WHITE)
	score_label.text = str(rules.score)
	for booster: String in booster_buttons:
		booster_buttons[booster].visible = _has(booster)
		slots[BOOSTER_SLOTS[booster]].get_node("Lock").visible = not _has(booster)
		booster_buttons[booster].get_node("Count").text = str(PolyglowLevels.boosters(booster)) if PolyglowLevels.boosters(booster) > 0 else "+"
	for key: String in goal_labels:
		var left: int = rules.goals[key] - rules.done[key]
		goal_labels[key].text = str(left)
		goal_labels[key].visible = left > 0
		goal_labels[key].get_parent().get_node("Done").visible = left <= 0
	if mode == "endless":
		var need := GameSettings.polyglow_charge(rules.stage)
		bar.share = float(rules.charge) / need
		charge_label.text = "Stage %d   ·   %d / %d\nBest %d" % [rules.stage, mini(rules.charge, need), need, maxi(PolyglowLevels.best_endless()["score"], rules.score)]
	else:
		bar.share = float(rules.score) / PolyglowLevels.star_score(level)
		bar.stars = maxi(stars_won, floori(bar.share * 3.0 + 0.001))


# Each goal is a picture with how many are left beside it, or a tick.
func _build_goals() -> void:
	for child in goals_box.get_children():
		goals_box.remove_child(child)
		child.queue_free()
	goal_labels.clear()
	bar.show_stars = mode != "endless"
	charge_label.visible = mode == "endless"
	goals_box.visible = mode != "endless"
	for key: String in rules.goals:
		var goal := HBoxContainer.new()
		goal.name = key.to_pascal_case()
		goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		goal.add_child(PolyglowIcon.new(key))
		goal.get_child(0).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var count := make_label("", 30, Color.WHITE)
		goal.add_child(count)
		var tick := TowerIcon.new("tick", TowerUI.TEAL, 32)
		tick.name = "Done"
		goal.add_child(tick)
		goal_labels[key] = count
		goals_box.add_child(goal)


# Makes the goals as big as there's room for.
func _size_goals(width: float) -> void:
	var room := (width - 12.0) / maxi(1, goals_box.get_child_count())
	goals_box.add_theme_constant_override("separation", 22 if room > 130.0 else 2)
	for goal in goals_box.get_children():
		goal.add_theme_constant_override("separation", 6 if room > 130.0 else 1)
		goal.get_child(0).custom_minimum_size = Vector2.ONE * clampf(room * 0.42, 24.0, 50.0)
		goal.get_child(1).add_theme_font_size_override("font_size", int(clampf(room * 0.27, 16.0, 30.0)))
		goal.get_child(2).custom_minimum_size = Vector2.ONE * clampf(room * 0.3, 18.0, 32.0)


# --- Building the screen ---

func _build_screen() -> void:
	theme = TowerUI.theme()
	add_to_group("pad_screen")
	backdrop = PolyglowBackdrop.new()
	add_child(backdrop)

	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	board = BOARD_SCRIPT.new()
	board.name = "Board"
	board.rules = rules
	board.swap_asked.connect(_on_swap_asked)
	board.square_chosen.connect(_on_square_chosen)
	board.touched.connect(_clear_hint)
	screen.add_child(board)
	_build_top()
	_build_bottom()

	note_label = make_label("No moves: mixing them up", 30, Color.WHITE)
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_label.add_theme_stylebox_override("normal", TowerUI.box(Color(TowerUI.NIGHT, 0.92), TowerUI.EDGE, 16))
	note_label.size = Vector2(440, 72)
	note_label.hide()
	screen.add_child(note_label)

	aim_label = make_label("", 20, Color.WHITE)
	aim_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aim_label.add_theme_stylebox_override("normal", TowerUI.box(TowerUI.NIGHT, TowerUI.PINK, 4, Color(TowerUI.PINK, 0.4)))
	aim_label.hide()
	screen.add_child(aim_label)

	menu = MENU_SCRIPT.new()
	menu.game = self
	add_child(menu)

	var leave := func() -> void: show_menu()
	var levels := func() -> void: show_menu("levels")
	pause_box = _make_popup("Paused", "", [["Resume", _resume], ["Restart", _restart], ["Settings", _open_settings], ["Main menu", leave]])
	_add_guide(pause_box.get_node("%Text"))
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
	lost_box = _make_popup("Out of moves", "", [["More moves", _buy_moves], ["Play again", _restart], ["Levels", levels], ["Main menu", leave]])
	booster_box = _make_popup("", "", [["Buy", _buy_booster], ["Carry on", _resume]])
	gift_box = _make_popup("Welcome to Polyglow", "Here are %d Lumens to start with. Spend them on boosters, or on extra moves when you run out.\nNew stars and Daily challenges earn more." % GameSettings.POLYGLOW_LUMEN_GIFT, [["Thanks", _close_gift]])
	var coins := HBoxContainer.new()
	coins.alignment = BoxContainer.ALIGNMENT_CENTER
	coins.add_child(PolyglowIcon.new("lumen", 90))
	coins.add_child(make_label(str(GameSettings.POLYGLOW_LUMEN_GIFT), 48, GOLD))
	gift_box.get_node("%Text").add_sibling(coins)
	coins.get_parent().move_child(coins, 1)
	_booster_pictures = CenterContainer.new()
	for booster: String in BOOSTER_SLOTS:
		var picture := _booster_picture(booster, 72.0)
		picture.name = booster
		_booster_pictures.add_child(picture)
	booster_box.get_node("%Text").add_sibling(_booster_pictures)
	_booster_pictures.get_parent().move_child(_booster_pictures, 1)
	cards["bulbs"] = _make_card("Bulbs", [["bulbs", "Match beside a bulb to knock off one of its corner plates."], ["bulb_last", "Knock off the last plate and it bursts, hitting all eight squares round it."]])
	cards["clamps"] = _make_card("The Lockbox", [["clamps", "A clamp is one more layer on a barrier. Match beside it to knock it off."], ["lockbox", "The number is how many layers are left. Clear them all to open the box and free the star."]])
	cards["comets"] = _make_card("Comets", [["comets", "Clear the shapes under a comet to bring it down. You can swap it, but nothing breaks it."], ["exit", "It flies home when it reaches the arrows at the foot of a column."]])
	cards["covers"] = _make_card("Behind Glass", [["covers", "Whatever is shut in glass can't be moved. A shape in glass can still be matched where it is."], ["dart", "A match with it or beside it breaks the glass, and so does a special piece. What's inside is then free."]])
	cards["generators"] = _make_card("Generators", [["generators", "Match beside a generator, or hit it with a special piece, and it gives a spark."], ["sparks", "Each generator can give as many as you need. They switch off once you have them all."]])
	cards["locks"] = _make_card("Locks", [["locks", "A piece behind a lock can't be moved. A match beside it does nothing."], ["row", "Match a locked shape with its own kind, or hit the lock with a special piece, to open it."]])
	cards["portals"] = _make_card("Portals", [["portals", "What falls into one end of a portal comes out of the other end of the same colour."]])
	cards["vortexes"] = _make_card("Vortexes", [["vortexes", "You can swap a vortex, but it never matches. Match beside it to clear it."], ["row", "It swallows a Beam: the vortex goes, and nothing past it is hit."]])
	for box: Control in [pause_box, won_box, lost_box, booster_box, gift_box] + cards.values():
		add_child(box)


# A "How they work" card: rows of a picture and some words.
func _make_card(heading: String, entries: Array) -> Control:
	var card := _make_popup(heading, "How it works", [["Carry on", _resume]])
	var steps := VBoxContainer.new()
	steps.add_theme_constant_override("separation", 14)
	for entry: Array in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.add_child(PolyglowIcon.new(entry[0], 92))
		var words := make_label(entry[1], 20, SOFT)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		steps.add_child(row)
	card.get_node("%Text").add_sibling(steps)
	return card


# See-through dark glass with a glowing edge, for the bars.
func _bar_look(edge := TowerUI.TEAL, tinted := 0.0) -> StyleBoxFlat:
	var look := TowerUI.box(Color(Color(0.05, 0.045, 0.15).lerp(edge, tinted), 0.82), edge, 0, Color(edge, 0.35))
	look.shadow_size = 10
	return look


func _build_top() -> void:
	top_bar = Panel.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_stylebox_override("panel", _bar_look())
	screen.add_child(top_bar)
	level_label = make_label("", 21, TowerUI.LILAC.lightened(0.3))
	moves_label = make_label("", 54, Color.WHITE)
	moves_label.add_theme_constant_override("outline_size", 12)
	moves_label.add_theme_color_override("font_outline_color", TowerUI.NIGHT)
	score_label = make_label("0", 21, Color.WHITE)
	for label: Label in [level_label, moves_label, score_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top_bar.add_child(label)

	goals_panel = PanelContainer.new()
	goals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := TowerUI.box(Color("1c1a4a"), TowerUI.LILAC, 4, Color(TowerUI.PURPLE, 0.35))
	frame.set_corner_radius_all(12)
	goals_panel.add_theme_stylebox_override("panel", frame)
	top_bar.add_child(goals_panel)
	goals_box = HBoxContainer.new()
	goals_box.add_theme_constant_override("separation", 14)
	goals_box.alignment = BoxContainer.ALIGNMENT_CENTER
	goals_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goals_panel.add_child(goals_box)
	charge_label = make_label("", 19, Color.WHITE)
	charge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goals_panel.add_child(charge_label)
	bar = PolyglowBar.new()
	top_bar.add_child(bar)

	emblem = _round_panel(TowerUI.BODY, TowerUI.EDGE)
	var prism := PolyglowIcon.new("prism", 0)
	prism.moving = true
	prism.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	emblem.add_child(prism)
	top_bar.add_child(emblem)


func _build_bottom() -> void:
	bottom_bar = Panel.new()
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := _bar_look()
	look.set_corner_radius_all(18)
	look.set_border_width_all(2)
	bottom_bar.add_theme_stylebox_override("panel", look)
	screen.add_child(bottom_bar)
	settings_button = make_button("", _pause, TowerUI.PINK)
	settings_button.name = "Settings"
	settings_button.tooltip_text = "Pause, help and settings"
	settings_button.focus_mode = Control.FOCUS_NONE # keys go to the board
	TowerUI.put_on(settings_button, TowerIcon.new("settings", Color.WHITE, 34))
	bottom_bar.add_child(settings_button)
	var divider := ColorRect.new()
	divider.name = "Divider"
	divider.color = Color(TowerUI.EDGE, 0.5)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_bar.add_child(divider)
	for i in SLOTS:
		var slot := _round_panel(TowerUI.BODY, TowerUI.CELL_EDGE)
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.tooltip_text = "Locked"
		var lock := Control.new()
		lock.name = "Lock"
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		TowerUI.put_on(lock, TowerIcon.new("lock", TowerUI.LILAC, 28))
		slot.add_child(lock)
		slots.append(slot)
		bottom_bar.add_child(slot)
	var looks := []
	for fill: Color in [TowerUI.CELL_FILL, TowerUI.CELL_FILL.lightened(0.15), TowerUI.CELL_FILL.darkened(0.3)]:
		var style := TowerUI.box(fill, TowerUI.EDGE, 0, Color(TowerUI.GLOW, 0.7))
		style.set_corner_radius_all(100)
		looks.append(style)
	for booster: String in BOOSTER_SLOTS:
		var words: Array = BOOSTER_WORDS[booster]
		var slot := slots[BOOSTER_SLOTS[booster]]
		slot.tooltip_text = "%s: comes in at level %d of the Campaign" % [words[0], GameSettings.POLYGLOW_BOOSTERS[booster]["level"]]
		var button := Button.new()
		button.name = booster.to_pascal_case()
		button.tooltip_text = "%s: %s" % [words[0], words[2]]
		button.focus_mode = Control.FOCUS_NONE
		button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		TowerUI.dress(button, looks[0], looks[1], looks[2])
		button.pressed.connect(_press_booster.bind(booster))
		TowerUI.put_on(button, _booster_picture(booster, 38.0))
		var count := make_label("", 21, Color.WHITE)
		count.name = "Count"
		count.add_theme_constant_override("outline_size", 9)
		count.add_theme_color_override("font_outline_color", TowerUI.NIGHT)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		count.offset_bottom = 5
		button.add_child(count)
		slot.add_child(button)
		booster_buttons[booster] = button


func _booster_picture(booster: String, width: float) -> Control:
	return TowerIcon.new("arc", GOLD, width) if booster == "zap" else PolyglowIcon.new(booster, width * 1.25)


func _round_panel(fill: Color, edge: Color) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := TowerUI.box(fill, edge, 0)
	style.set_corner_radius_all(100)
	panel.add_theme_stylebox_override("panel", style)
	return panel


# Puts everything in its place for this level's board and this window.
func _arrange() -> void:
	var tall := is_tall()
	var top_height: float = TOP_HEIGHT[tall]
	var bottom_height: float = BOTTOM_HEIGHT[tall]
	top_bar.position = Vector2(-4, -4)
	top_bar.size = Vector2(size.x + 8, top_height + 4)
	var middle := top_bar.size.x / 2.0
	var goals_width := minf(size.x - 256.0, 440.0)
	var side := 116.0 if tall else 150.0 # the parts at each end
	var left := (middle - goals_width / 2.0) - side - (0.0 if tall else 30.0)
	var right := (middle + goals_width / 2.0) + (0.0 if tall else 30.0)
	level_label.position = Vector2(left, 18 if tall else 10)
	level_label.size = Vector2(side, 28)
	moves_label.position = Vector2(left, 52 if tall else 36)
	moves_label.size = Vector2(side, 74)
	bar.position = Vector2(middle - goals_width / 2.0, 18 if tall else 10)
	bar.size = Vector2(goals_width, 28)
	var goals_top := 56.0 if tall else 42.0
	_size_goals(goals_width)
	goals_panel.position = Vector2(middle - goals_width / 2.0, goals_top)
	goals_panel.size = Vector2(goals_width, top_bar.size.y - goals_top - 10.0)
	var across := 84.0 if tall else 66.0
	emblem.position = Vector2(right + (side - across) / 2.0, 22 if tall else 12)
	emblem.size = Vector2.ONE * across
	score_label.position = Vector2(right, emblem.position.y + across + 2)
	score_label.size = Vector2(side, 28)

	bottom_bar.size = Vector2(minf(size.x - 28.0, 560.0), bottom_height)
	bottom_bar.position = Vector2((size.x - bottom_bar.size.x) / 2.0, size.y - bottom_height - (24.0 if tall else 8.0))
	var round := bottom_height - 18.0
	var step := bottom_bar.size.x / (SLOTS + 1)
	settings_button.size = Vector2.ONE * round
	settings_button.position = Vector2((step - round) / 2.0, 9)
	var divider: ColorRect = bottom_bar.get_node("Divider")
	divider.position = Vector2(step, 8)
	divider.size = Vector2(2, bottom_height - 16)
	for i in SLOTS:
		slots[i].size = Vector2.ONE * minf(round, step - 8.0)
		slots[i].position = Vector2(step * (i + 1.5) - slots[i].size.x / 2.0 + 1, (bottom_height - slots[i].size.y) / 2.0)

	# The board takes what's left, with room above it for the dispensers.
	var room := Rect2(0, top_height, size.x, bottom_bar.position.y - top_height).grow_individual(-14, -14, -14, -14)
	var extra := 0.35 if not rules.dispensers.is_empty() else 0.0
	var below := 3.0 if rules.lockbox and rules.lockbox_at.y >= rules.rows else 0.4 if rules.exits else 0.0 # and under it for a lockbox there or exits
	board.cell = floorf(minf(GameSettings.POLYGLOW_CELL, minf(room.size.x / rules.columns, room.size.y / (rules.rows + extra + below))))
	board.size = Vector2(rules.columns, rules.rows) * board.cell
	board.position = (room.get_center() - board.size / 2.0 + Vector2(0, (extra - below) * board.cell / 2.0)).round()
	aim_label.position = Vector2((size.x - aim_label.size.x) / 2.0, bottom_bar.position.y - 20.0)
	note_label.position = board.position + (board.size - note_label.size) / 2.0


# How the special pieces work, and the controls, in the pause box.
func _add_guide(after: Control) -> void:
	var guide := VBoxContainer.new()
	guide.add_theme_constant_override("separation", 4)
	for entry in [["row", "4 in a line: a Beam clears a row or column"], ["nova", "An L or T: a Nova clears all round it, twice"], ["prism", "5 in a line: a Prism clears one colour"], ["dart", "A 2 by 2 square: a Dart flies to what you need"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(PolyglowIcon.new(entry[0], 40))
		row.add_child(make_label(entry[1], 17, SOFT))
		guide.add_child(row)
	guide.add_child(make_label("Mouse or touch: drag a piece\nKeys: arrows, Space, then a way\n     H: hint, Z: Zap, N: Nudge, B: Brush\nController: d-pad, A, then a way\n     X: hint, Y: Zap, LB: Nudge, RB: Brush", 16, SOFT))
	after.add_sibling(guide)


## The shared sound and screen settings, made to fit a tall screen too.
func open_settings_on(parent: Node, then: Callable) -> SettingsPanel:
	var panel := SettingsPanel.open_on(parent)
	# It's made for 1280 by 720, with its card in the middle 700.
	panel.scale = Vector2.ONE * minf(1.0, minf(size.x / 720.0, size.y / GameSettings.WINDOW_SIZE.y))
	panel.position = (size - Vector2(GameSettings.WINDOW_SIZE) * panel.scale) / 2.0
	var dim: Control = panel.get_child(0)
	dim.position = -panel.position / panel.scale
	dim.size = size / panel.scale
	panel.closed.connect(then)
	panel.closed.connect(apply_options)
	return panel


func _open_settings() -> void:
	_settings = open_settings_on(self, func() -> void: pause_box.get_node("%Settings").grab_focus.call_deferred())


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

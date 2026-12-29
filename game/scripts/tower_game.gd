extends Control
## Game 5, The Tower (docs/TOWER_DESIGN.md). Reached from box 5 on the start menu.
## It opens on its own main menu (tower_menu.gd).
##
## The tower shoots by itself. You spend cash on upgrades while waves close
## in, until the tower falls. Coins earned on the way are kept, and buy
## permanent upgrades in the Workshop between runs and research in the Lab.
## Overlords drop cards to equip. What the player keeps, including a run in
## progress, is in tower_progress.gd.
##
## The screen is built in code: a top bar, the play area (tower_board.gd) on
## the left and the upgrade panel on the right. The same panel is the shop in
## a run (cash) and the Workshop (coins). The rules are in tower_rules.gd.

enum State { MENU, WORKSHOP, PLAYING, PAUSED, OVER }

const BOARD_SCRIPT := preload("res://scripts/tower_board.gd")
const MENU_SCRIPT := preload("res://scripts/tower_menu.gd")
const BACKGROUND := Color("090b1a")
const CARD := Color("171b3d")
const BUTTON := Color("2f4f8f")
const GOLD := Color(1, 0.84, 0.3)
const CASH := Color("8ff08a")
const SOFT := Color(0.75, 0.78, 0.92)
const GREY := Color(0.55, 0.57, 0.7)
const DIM_EDGE := Color("39407a")
const TAB_COLOURS := {"attack": Color("4db8ff"), "defence": Color("ff6b8b"), "utility": Color("ffc94d"), "lab": Color("5fe0c0"), "cards": Color("c79bff")}
const TAB_NAMES := {"attack": "Attack", "defence": "Defence", "utility": "Utility", "lab": "Lab", "cards": "Cards"}
const BUTTON_COUNT := 10 # the Cards tab has the most
const PANEL_X := 796.0
const PANEL_WIDTH := 468.0
const TOP := 72.0
const END_PAUSE := 1.0 # seconds to see the tower fall before the pop-up

var rules := TowerRules.new()
var state := State.MENU
var tab := "attack"
var speed_index := 0
var progress: TowerProgress

var menu: Control # the main menu
var play_parts: Array[Control] = [] # everything the main menu hides
var board: Control
var cash_label: Label
var coins_label: Label
var best_label: Label
var health_bar: ProgressBar
var health_label: Label
var stats_label: Label
var wave_bar: ProgressBar
var wave_label: Label
var enemy_label: Label
var speed_label: Label
var tab_heading: Label
var tab_buttons := {}
var upgrade_buttons: Array[Button] = []
var workshop_card: Control
var slot_row: Control
var slot_label: Label
var slot_button: Button
var intro: Label
var continue_button: Button
var start_button: Button
var new_run_box: Control
var new_run_text: Label
var banner: Label
var pause_box: Control
var over_box: Control
var over_text: Label
var over_note: Label

var _banked := 0 # coins from this run already added to `coins`
var _end_timer := 0.0
var _banner_timer := 0.0
var _new_best := false
var _save_timer := 0.0
var _banner_after := "" # shown when the banner now up has had its time


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("tower")
	progress = TowerProgress.new(Prefs)
	rules.workshop = progress.workshop
	rules.labs = progress.labs
	_build_screen()
	_show_menu()
	_check_research()


## Leaving in the middle of a run saves it, and its coins.
func _exit_tree() -> void:
	if progress and state in [State.PLAYING, State.PAUSED]:
		_save_run()


# --- Saving ---

## Moves this run's whole coins into the total, and notes the best wave.
func _bank_coins() -> void:
	var earned := floori(rules.coins_earned)
	if earned > _banked:
		progress.coins += earned - _banked
		_banked = earned
	if progress.reach_wave(rules.tier, rules.wave):
		_new_best = true


## Saves the run exactly as it is, with its coins banked.
func _save_run() -> void:
	_bank_coins()
	_save_timer = GameSettings.TOWER_AUTOSAVE
	progress.saved_run = rules.save_run()
	progress.saved_run["banked"] = _banked
	progress.saved_run["new_best"] = _new_best
	progress.saved_run["speed"] = speed_index
	progress.save()


func _end_run() -> void:
	_bank_coins()
	progress.saved_run = {}
	progress.save()


# --- Moving between screens ---

## The Start run button. Asks first if that would end a saved run.
func _ask_new_run() -> void:
	if progress.saved_run.is_empty():
		_start_run()
		return
	new_run_text.text = "This ends your saved run on tier %d, wave %d.\nYou keep the coins it earned." % [progress.saved_run.get("tier", 1), progress.saved_run["wave"]]
	new_run_box.show()
	new_run_box.get_node("%KeepIt").grab_focus.call_deferred()


func _close_new_run_box() -> void:
	new_run_box.hide()
	(menu.battle_button if state == State.MENU else continue_button).grab_focus.call_deferred()


func _start_run() -> void:
	new_run_box.hide()
	_empty_field()
	_new_best = false
	_enter_run("Wave 1")


func _continue_run() -> void:
	rules.load_run(progress.saved_run)
	progress.tier = rules.tier
	_banked = int(progress.saved_run.get("banked", 0))
	_new_best = bool(progress.saved_run.get("new_best", false))
	speed_index = clampi(int(progress.saved_run.get("speed", 0)), 0, GameSettings.TOWER_SPEEDS.size() - 1)
	_enter_run("Back to wave %d" % rules.wave)


func _enter_run(text: String) -> void:
	_end_timer = 0.0
	board.clear_effects()
	if tab in ["lab", "cards"]:
		tab = "attack"
	_set_state(State.PLAYING)
	_show_banner(text)
	_save_run()


## Pause > Workshop: the run waits, saved, until you press Continue run.
func _save_and_leave() -> void:
	_save_run()
	_show_workshop()


func _give_up() -> void:
	_end_run()
	_show_workshop()


## `open_tab` is attack, defence, utility, lab or cards.
func _show_workshop(open_tab := tab) -> void:
	tab = open_tab
	_leave_field(State.WORKSHOP)


func _show_menu() -> void:
	_leave_field(State.MENU)


## Pause > Main menu: the run waits, saved.
func _save_and_show_menu() -> void:
	_save_run()
	_show_menu()


func _leave_field(new_state: State) -> void:
	_end_timer = 0.0
	banner.text = ""
	_banner_after = ""
	_empty_field()
	_set_state(new_state)


## An empty field, with the tower as it will start the next run.
func _empty_field() -> void:
	rules.tier = progress.tier
	rules.cards = progress.equipped_levels()
	rules.new_run()
	_banked = 0
	board.clear_effects()


func _to_all_games() -> void:
	get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE)


func _set_state(new_state: State) -> void:
	state = new_state
	pause_box.visible = state == State.PAUSED
	over_box.visible = state == State.OVER and _end_timer <= 0.0
	new_run_box.visible = false
	menu.visible = state == State.MENU
	for part in play_parts:
		part.visible = state != State.MENU
	banner.position = Vector2(260, 18) if state == State.MENU else Vector2(16, TOP + 14)
	banner.visible = true
	workshop_card.visible = state == State.WORKSHOP
	continue_button.visible = not progress.saved_run.is_empty()
	intro.visible = not continue_button.visible
	if continue_button.visible:
		continue_button.text = "Continue run (wave %d)" % progress.saved_run["wave"]
	start_button.text = "New run" if continue_button.visible else "Start run"
	if state == State.PAUSED:
		pause_box.get_node("%Resume").grab_focus.call_deferred()
	elif state == State.MENU:
		menu.battle_button.grab_focus.call_deferred()
	elif state == State.WORKSHOP:
		(continue_button if continue_button.visible else start_button).grab_focus.call_deferred()
	elif state == State.PLAYING:
		upgrade_buttons[0].grab_focus.call_deferred()
	_refresh()


func _resume() -> void:
	_set_state(State.PLAYING)


func _process(delta: float) -> void:
	_check_research()
	if state == State.PAUSED:
		return
	var game_delta := delta * speed()
	if state == State.PLAYING:
		var events := rules.step(game_delta)
		board.add_effects()
		_react(events)
		_save_timer -= delta
		if _save_timer <= 0.0 and state == State.PLAYING:
			_save_run()
	elif state == State.OVER and _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0:
			_show_over_box()
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner.text = ""
			if _banner_after != "":
				Sound.play("away_fanfare")
				_show_banner(_banner_after)
				_banner_after = ""
	board.animate(game_delta if state == State.PLAYING else delta)
	_refresh()


## Sounds, banners and saving for what happened this frame.
func _react(events: Array[TowerRules.Event]) -> void:
	if events.has(TowerRules.Event.SHOT):
		Sound.play("tower_shot", true)
	if events.has(TowerRules.Event.KILLED):
		Sound.play("tower_pop", true)
	if events.has(TowerRules.Event.TOWER_HIT):
		Sound.play("tower_hurt", true)
		board.flash_tower()
	if events.has(TowerRules.Event.WAVE_STARTED):
		_show_banner("Wave %d" % rules.wave)
		if rules.wave == GameSettings.TOWER_LAB_WAVE and not progress.lab_open():
			_banner_after = "The Lab is open!"
			_save_run()
		if rules.wave == GameSettings.TOWER_TIER_WAVE and progress.tiers_open() == rules.tier and rules.tier < GameSettings.TOWER_TIERS.size():
			_banner_after = "Tier %d is open! Pick it on the main menu" % (rules.tier + 1)
			_save_run()
	if events.has(TowerRules.Event.FREE_UPGRADE):
		Sound.play("upgrade_ding")
		_show_banner("Wave %d   ·   Free %s!" % [rules.wave, GameSettings.TOWER_UPGRADES[rules.last_free_upgrade]["name"]])
	if events.has(TowerRules.Event.BOSS_ARRIVED):
		Sound.play("boss_war_horn")
		_show_banner("Wave %d: an Overlord is coming!" % rules.wave)
	if events.has(TowerRules.Event.SECOND_WIND):
		Sound.play("stone_ward_shimmer")
		_show_banner("Second wind! The tower stands back up")
	for kill in rules.just_killed:
		if kill["kind"] == "boss":
			_find_card()
	if events.has(TowerRules.Event.GAME_OVER):
		Sound.play("smoke_poof")
		_end_run()
		_end_timer = END_PAUSE
		_set_state(State.OVER)


func _find_card() -> void:
	var found := progress.find_card()
	var card_name: String = GameSettings.TOWER_CARDS[found["id"]]["name"]
	Sound.play("away_fanfare")
	if found["coins"] > 0:
		_show_banner("Spare card: %s (+%d coins)" % [card_name, found["coins"]])
	elif found["new_level"]:
		_show_banner(("New card: %s!" % card_name) if found["level"] == 1 else "Card found: %s is now level %d!" % [card_name, found["level"]])
	else:
		_show_banner("Card found: another %s" % card_name)
	if not rules.over:
		_save_run() # so the Overlord can't be beaten twice for two cards


## Finishes research that's due, even while paused or just after opening.
func _check_research() -> void:
	var done := progress.finish_research()
	if done.is_empty():
		return
	Sound.play("away_fanfare")
	_show_banner("Research done: %s" % ", ".join(done.map(func(id: String) -> String: return GameSettings.TOWER_LABS[id]["name"])))
	if state in [State.MENU, State.WORKSHOP]:
		_empty_field()


func _show_over_box() -> void:
	_end_timer = 0.0
	over_text.text = "You reached wave %d on tier %d\n%s enemies beaten\n+%s coins to spend in the Workshop" % [rules.wave, rules.tier, GameSettings.format_number(rules.kills), GameSettings.format_number(_banked)]
	over_note.text = "New best wave!" if _new_best else "Best: wave %d" % progress.best(rules.tier)
	if _new_best:
		Sound.play("away_fanfare")
	_set_state(State.OVER)
	over_box.get_node("%Workshop").grab_focus.call_deferred()


func _show_banner(text: String) -> void:
	banner.text = text
	_banner_timer = 2.5


# --- Speed, tabs and buying ---

func speed() -> float:
	return GameSettings.TOWER_SPEEDS[speed_index]


func _change_speed(by: int) -> void:
	speed_index = clampi(speed_index + by, 0, GameSettings.TOWER_SPEEDS.size() - 1)
	_refresh()


func _choose_tab(id: String) -> void:
	tab = id
	_refresh()


func _next_tab(by: int) -> void:
	var ids := TAB_NAMES.keys()
	_choose_tab(ids[posmod(ids.find(tab) + by, ids.size())])


## What the open tab lists, in button order: upgrade, research or card ids.
func tab_items() -> Array:
	if tab == "lab":
		return GameSettings.TOWER_LABS.keys()
	if tab == "cards":
		return GameSettings.TOWER_CARDS.keys()
	return GameSettings.TOWER_UPGRADES.keys().filter(func(id: String) -> bool: return GameSettings.TOWER_UPGRADES[id]["tab"] == tab)


## Presses button number `index` on the open tab: buys, researches or equips.
func _buy(index: int) -> void:
	var items := tab_items()
	if index >= items.size() or state not in [State.PLAYING, State.WORKSHOP] or new_run_box.visible:
		return
	var id: String = items[index]
	var worked := false
	if tab == "lab":
		worked = progress.start_research(id)
	elif tab == "cards":
		if state == State.PLAYING:
			_show_banner("Change cards in the Workshop, between runs")
		else:
			worked = progress.toggle_card(id)
	elif state == State.PLAYING:
		worked = rules.buy(id)
	else:
		worked = progress.buy_upgrade(id)
	if worked:
		Sound.play("upgrade_ding")
		if state == State.WORKSHOP:
			_empty_field()
	_refresh()


func _buy_slot() -> void:
	if progress.buy_lab_slot() if tab == "lab" else progress.buy_card_slot():
		_refresh()


# --- Input ---

func _input(event: InputEvent) -> void:
	if menu.settings_open():
		return # the Settings window handles its own keys
	if state == State.OVER:
		if event.is_action_pressed("ui_cancel") and over_box.visible:
			get_viewport().set_input_as_handled()
			_show_workshop()
		return
	if new_run_box.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_close_new_run_box()
		return
	if state == State.MENU:
		if menu.handle_key(event):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if state == State.PLAYING:
			_set_state(State.PAUSED)
		elif state == State.PAUSED:
			_resume()
		else:
			_show_menu()
		return
	if state == State.PAUSED:
		return
	if event.is_action_pressed("menu_prev"):
		_next_tab(-1)
	elif event.is_action_pressed("menu_next"):
		_next_tab(1)
	elif event is InputEventKey and event.pressed:
		if event.physical_keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_change_speed(-1)
		elif event.physical_keycode in [KEY_EQUAL, KEY_KP_ADD]:
			_change_speed(1)
		elif event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
			_buy(event.physical_keycode - KEY_1)
		elif event.physical_keycode == KEY_0:
			_buy(9)
	elif event.is_action_pressed("cheer"): # X on a controller: next speed, then back to ×1
		speed_index = (speed_index + 1) % GameSettings.TOWER_SPEEDS.size()


# --- What the screen shows ---

func _refresh() -> void:
	if state == State.MENU:
		menu.refresh()
		return
	var in_workshop := state == State.WORKSHOP
	cash_label.text = "" if in_workshop else "$ " + GameSettings.format_number(floorf(rules.cash))
	coins_label.text = "Coins  " + GameSettings.format_number(progress.coins + floori(rules.coins_earned) - _banked)
	best_label.text = "Best  wave %d" % progress.best(rules.tier) if progress.best(rules.tier) > 0 else ""

	var full := rules.value("health")
	health_bar.max_value = full
	health_bar.value = rules.health
	health_label.text = "%s / %s" % [GameSettings.format_number(minf(ceilf(rules.health), roundf(full))), GameSettings.format_number(full)]
	stats_label.text = "Damage %s    Regen %s" % [_value_text("damage"), _value_text("regen")]
	wave_label.text = "Workshop" if in_workshop else "Tier %d  ·  Wave %d" % [rules.tier, rules.wave]
	wave_bar.modulate.a = 0.0 if in_workshop else 1.0
	wave_bar.value = 0.0 if in_workshop else rules.wave_progress()
	enemy_label.text = "Upgrades here last forever" if in_workshop else "Enemy hit %s    Health %s" % [
		_short(rules.enemy_damage()), _short(rules.enemy_health())]
	speed_label.text = "Speed  ×%.1f" % speed()

	if tab == "lab":
		tab_heading.text = "Lab"
	elif tab == "cards":
		tab_heading.text = "Cards"
	else:
		tab_heading.text = ("Workshop: %s" if in_workshop else "%s upgrades") % TAB_NAMES[tab]
	tab_heading.add_theme_color_override("font_color", TAB_COLOURS[tab])
	for id: String in tab_buttons:
		tab_buttons[id].add_theme_stylebox_override("normal", _box(CARD if id != tab else CARD.lerp(TAB_COLOURS[id], 0.45), TAB_COLOURS[id], 4))
	_refresh_slots()
	var items := tab_items()
	for i in upgrade_buttons.size():
		upgrade_buttons[i].visible = i < items.size()
		if i >= items.size():
			continue
		if tab == "lab":
			_refresh_lab(upgrade_buttons[i], items[i])
		elif tab == "cards":
			_refresh_card(upgrade_buttons[i], items[i])
		else:
			_refresh_upgrade(upgrade_buttons[i], items[i], in_workshop)


## The line above the Lab and Cards buttons: slots in use, and buying another.
func _refresh_slots() -> void:
	slot_row.visible = tab in ["lab", "cards"]
	if not slot_row.visible:
		return
	var price := 0
	if tab == "lab":
		slot_label.text = "%d of %d researching. Carries on while the game's closed." % [progress.research.size(), progress.lab_slots]
		price = progress.lab_slot_cost()
		if not progress.lab_open():
			slot_label.text = "Reach wave %d on tier 1 to open the Lab." % GameSettings.TOWER_LAB_WAVE
			price = -1
	else:
		slot_label.text = "%d of %d equipped. Each Overlord you beat drops a card." % [progress.equipped.size(), progress.card_slots]
		if state == State.PLAYING:
			slot_label.text = "This run: " + (", ".join(rules.cards.keys().map(func(id: String) -> String: return GameSettings.TOWER_CARDS[id]["name"])) if not rules.cards.is_empty() else "no cards")
		price = progress.card_slot_cost()
	slot_button.visible = price >= 0
	slot_button.text = "+1 slot\n%s coins" % GameSettings.format_number(price)
	slot_button.add_theme_color_override("font_color", GOLD if progress.coins >= price else GREY)


func _refresh_upgrade(button: Button, id: String, in_workshop: bool) -> void:
	var info: Dictionary = GameSettings.TOWER_UPGRADES[id]
	var price := GameSettings.tower_coin_cost(id, progress.workshop[id]) if in_workshop else rules.cost(id)
	var maxed := rules.is_maxed(id)
	var affordable := not maxed and (progress.coins >= price if in_workshop else rules.can_buy(id))
	var next := "" if maxed else "\nNext level: %s" % GameSettings.tower_format(rules.value_at(id, rules.level(id) + 1), info["format"])
	_fill_button(button, info["name"], _value_text(id),
		"Max" if maxed else ("%s coins" if in_workshop else "$ %s") % GameSettings.format_number(price),
		(GOLD if in_workshop else CASH) if affordable else GREY,
		"%s\nNow: %s%s" % [info["tip"], _value_text(id), next],
		TAB_COLOURS[tab] if affordable else DIM_EDGE)


func _refresh_lab(button: Button, id: String) -> void:
	var info: Dictionary = GameSettings.TOWER_LABS[id]
	var level: int = progress.labs[id]
	var running := progress.is_researching(id)
	var maxed: bool = level >= info["max"]
	var can := progress.can_research(id)
	var price_text := "Max"
	if running:
		price_text = GameSettings.tower_time_text(progress.time_left(id)) + " left"
	elif not maxed:
		price_text = "%s coins" % GameSettings.format_number(GameSettings.tower_lab_cost(id, level))
	var tip := "%s\nLevel %d of %d" % [info["tip"], level, info["max"]]
	if not maxed:
		tip += "\nNext level: %s, takes %s" % [GameSettings.tower_lab_text(id, level + 1), GameSettings.tower_time_text(progress.research_time(id))]
	_fill_button(button, info["name"], GameSettings.tower_lab_text(id, level), price_text,
		TAB_COLOURS["lab"] if running else GOLD if can else GREY, tip,
		TAB_COLOURS["lab"] if can or running else DIM_EDGE, TAB_COLOURS["lab"] if running else Color.BLACK)


func _refresh_card(button: Button, id: String) -> void:
	var info: Dictionary = GameSettings.TOWER_CARDS[id]
	var rarity: Dictionary = GameSettings.TOWER_CARD_RARITIES[info["rarity"]]
	var level := progress.card_level(id)
	var on: bool = rules.cards.has(id) if state == State.PLAYING else progress.equipped.has(id)
	var tip := "%s card\n%s" % [rarity["name"], info["tip"]]
	var level_text := "Not found"
	if level > 0:
		level_text = "Level %d" % level
		if level < GameSettings.TOWER_CARD_COPIES.size():
			tip += "\nLevel %d: %s, at %d copies (you have %d)" % [level + 1, GameSettings.tower_card_text(id, level + 1), GameSettings.TOWER_CARD_COPIES[level], progress.copies[id]]
		else:
			tip += "\nTop level"
		tip += "\nEquipped" if on else ""
	_fill_button(button, info["name"], GameSettings.tower_card_text(id, maxi(level, 1)), level_text,
		GOLD if on else SOFT if level > 0 else GREY, tip,
		rarity["colour"] if level > 0 else DIM_EDGE, rarity["colour"] if on else Color.BLACK)


## Sets a button's words and colours. A `glow` colour fills it in, for
## equipped cards and running research.
func _fill_button(button: Button, title: String, value: String, price: String, price_colour: Color, tip: String, border: Color, glow := Color.BLACK) -> void:
	button.get_node("%Name").text = title
	button.get_node("%Value").text = value
	button.get_node("%Price").text = price
	button.get_node("%Price").add_theme_color_override("font_color", price_colour)
	button.tooltip_text = tip
	# Not "disabled", so tooltips and the controller frame still work on it.
	if button.get_meta("look", []) != [border, glow]:
		button.set_meta("look", [border, glow])
		var fill := CARD if glow == Color.BLACK else CARD.lerp(glow, 0.3)
		button.add_theme_stylebox_override("normal", _box(fill, border, 4))
		button.add_theme_stylebox_override("hover", _box(fill.lightened(0.1), border.lightened(0.2), 4))
		button.add_theme_stylebox_override("pressed", _box(fill.darkened(0.2), border, 4))


func _value_text(id: String) -> String:
	return GameSettings.tower_format(rules.value(id), GameSettings.TOWER_UPGRADES[id]["format"])


## One decimal place while numbers are small.
func _short(value: float) -> String:
	return "%.1f" % value if value < 100.0 else GameSettings.format_number(value)


# --- Building the screen ---

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	# Top bar: name on the left, then cash, coins and the best wave.
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 12)
	bar.size = Vector2(1240, 48)
	bar.add_theme_constant_override("separation", 36)
	add_child(bar)
	var title := _label("The Tower", 34, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	cash_label = _label("", 28, CASH)
	bar.add_child(cash_label)
	coins_label = _label("", 24, GOLD)
	bar.add_child(coins_label)
	best_label = _label("", 24, SOFT)
	bar.add_child(best_label)

	board = BOARD_SCRIPT.new()
	board.name = "Board"
	board.rules = rules
	board.position = Vector2(16, TOP)
	board.size = GameSettings.TOWER_FIELD
	add_child(board)

	banner = _label("", 26, GOLD)
	banner.position = Vector2(16, TOP + 14)
	banner.size = Vector2(GameSettings.TOWER_FIELD.x, 36)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(banner)

	var hint := _label("1 to 9 and 0 buy   ·   Q / E or LB / RB change tab   ·   - / + or X change speed   ·   Esc or Start pause", 15, SOFT)
	hint.position = Vector2(16, TOP + GameSettings.TOWER_FIELD.y + 10)
	hint.size = Vector2(GameSettings.TOWER_FIELD.x, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)

	_build_panel()
	play_parts.append_array([bar, board, hint])
	menu = MENU_SCRIPT.new()
	menu.game = self
	add_child(menu)
	move_child(banner, menu.get_index()) # messages show over the main menu
	_build_workshop_card()

	pause_box = _make_popup("Paused", "Your run is saved if you leave.\nGiving up ends it, but you keep its coins.", [["Resume", _resume], ["Workshop", _save_and_leave], ["Give up", _give_up], ["Main menu", _save_and_show_menu]])
	over_box = _make_popup("The tower has fallen", "", [["Workshop", _show_workshop], ["Play again", _start_run], ["Main menu", _show_menu]])
	over_text = over_box.get_node("%Text")
	over_note = _label("", 24, GOLD)
	over_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_text.get_parent().add_child(over_note)
	over_text.get_parent().move_child(over_note, over_text.get_index() + 1)
	add_child(pause_box)
	add_child(over_box)
	new_run_box = _make_popup("Start a new run?", "", [["Keep it", _close_new_run_box], ["Start new run", _start_run]])
	new_run_text = new_run_box.get_node("%Text")
	add_child(new_run_box)


## The right side: tower health, wave, speed, 6 upgrade buttons and the tabs.
func _build_panel() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(PANEL_X, TOP)
	column.size = Vector2(PANEL_WIDTH, 632)
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	play_parts.append(column)

	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 8)
	column.add_child(status)
	stats_label = _label("", 14, SOFT)
	health_bar = _bar(Color("2fcf9a"), 28)
	health_label = _label("", 18, Color.WHITE)
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	health_bar.add_child(health_label)
	status.add_child(_status_card([_label("Tower", 20, Color.WHITE), stats_label, health_bar]))
	wave_label = _label("", 20, Color.WHITE)
	enemy_label = _label("", 14, SOFT)
	wave_bar = _bar(Color("ff9a4d"), 28)
	wave_bar.max_value = 1.0
	status.add_child(_status_card([wave_label, enemy_label, wave_bar]))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	tab_heading = _label("", 22, Color.WHITE)
	tab_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tab_heading)
	row.add_child(_small_button("-", "Slower", _change_speed.bind(-1), "Slower"))
	speed_label = _label("", 18, SOFT)
	speed_label.custom_minimum_size = Vector2(104, 0)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(speed_label)
	row.add_child(_small_button("+", "Faster", _change_speed.bind(1), "Faster"))

	slot_row = HBoxContainer.new()
	slot_row.add_theme_constant_override("separation", 8)
	column.add_child(slot_row)
	slot_label = _label("", 15, SOFT)
	slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_row.add_child(slot_label)
	slot_button = _small_button("", "Buy another slot", _buy_slot, "BuySlot")
	slot_button.custom_minimum_size = Vector2(120, 50)
	slot_button.add_theme_font_size_override("font_size", 14)
	for look in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = slot_button.get_theme_stylebox(look).duplicate()
		style.set_content_margin_all(3)
		slot_button.add_theme_stylebox_override(look, style)
	slot_row.add_child(slot_button)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for i in BUTTON_COUNT:
		var button := _upgrade_button(i)
		upgrade_buttons.append(button)
		grid.add_child(button)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	column.add_child(tabs)
	for id: String in TAB_NAMES:
		var button := Button.new()
		button.text = TAB_NAMES[id]
		button.name = TAB_NAMES[id]
		button.custom_minimum_size = Vector2(0, 54)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_stylebox_override("hover", _box(CARD.lerp(TAB_COLOURS[id], 0.3), TAB_COLOURS[id], 4))
		button.add_theme_stylebox_override("pressed", _box(CARD.lerp(TAB_COLOURS[id], 0.6), TAB_COLOURS[id], 4))
		button.pressed.connect(_choose_tab.bind(id))
		tab_buttons[id] = button
		tabs.add_child(button)


func _status_card(rows: Array) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(CARD, Color("39407a")))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2((PANEL_WIDTH - 8) / 2, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	card.add_child(column)
	for item: Control in rows:
		column.add_child(item)
	return card


## An upgrade: its name on the left, value and price on the right.
func _upgrade_button(index: int) -> Button:
	var button := Button.new()
	button.name = "Upgrade%d" % (index + 1)
	button.custom_minimum_size = Vector2((PANEL_WIDTH - 8) / 2, 0)
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_buy.bind(index))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	row.offset_top = 3
	row.offset_bottom = -3
	button.add_child(row)
	var name_label := _label("", 16, Color.WHITE)
	name_label.name = "Name"
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(name_label)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size = Vector2(94, 0)
	column.add_theme_constant_override("separation", 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	var value_label := _label("", 20, Color.WHITE)
	value_label.name = "Value"
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(value_label)
	var price_label := _label("", 16, CASH)
	price_label.name = "Price"
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(price_label)
	for label: Label in [name_label, value_label, price_label]:
		label.owner = button
		label.unique_name_in_owner = true
	return button


## Shown over the play area between runs.
func _build_workshop_card() -> void:
	workshop_card = VBoxContainer.new()
	workshop_card.position = Vector2(16 + GameSettings.TOWER_FIELD.x / 2 - 200, TOP + 400)
	workshop_card.size = Vector2(400, 0)
	workshop_card.add_theme_constant_override("separation", 10)
	add_child(workshop_card)
	var text := _label("Your tower shoots by itself. Buy upgrades to hold out as long as you can.", 17, SOFT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	workshop_card.add_child(text)
	intro = text
	continue_button = _small_button("Continue run", "", _continue_run, "ContinueRun")
	workshop_card.add_child(continue_button)
	start_button = _small_button("Start run", "", _ask_new_run, "StartRun")
	workshop_card.add_child(start_button)
	workshop_card.add_child(_small_button("Main menu", "", _show_menu, "MainMenu"))


func _small_button(text: String, tip: String, action: Callable, node_name: String) -> Button:
	var button := Button.new()
	button.text = text
	button.name = node_name
	button.tooltip_text = tip
	button.custom_minimum_size = Vector2(44, 44)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", _box(BUTTON, BUTTON.lightened(0.35)))
	button.add_theme_stylebox_override("hover", _box(BUTTON.lightened(0.12), BUTTON.lightened(0.6)))
	button.add_theme_stylebox_override("pressed", _box(BUTTON.darkened(0.25), BUTTON.lightened(0.35)))
	button.pressed.connect(func() -> void:
		Sound.play("upgrade_ding")
		action.call())
	return button


func _bar(colour: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.0
	bar.custom_minimum_size = Vector2(0, height)
	for part in [["background", Color("0b0d20")], ["fill", colour]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		style.set_corner_radius_all(5)
		bar.add_theme_stylebox_override(part[0], style)
	return bar


func _box(fill: Color, border: Color, margin := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(margin)
	return style


## A dimmed screen with a card in the middle: a heading, some text and buttons.
## Each button is [text, what it does]; its node name is the text in PascalCase.
func _make_popup(heading: String, text: String, buttons: Array) -> Control:
	var popup := Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_to_group("pad_screen")
	popup.hide()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(centre)
	var card := PanelContainer.new()
	var style := _box(CARD, GOLD.darkened(0.2))
	style.set_border_width_all(4)
	style.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(460, 0)
	centre.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)

	var title := _label(heading, 38, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var body := _label(text, 20, Color.WHITE)
	body.name = "Text"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(body)
	body.owner = popup
	body.unique_name_in_owner = true
	for entry in buttons:
		var button := _small_button(entry[0], "", entry[1], String(entry[0]).to_pascal_case())
		button.custom_minimum_size = Vector2(0, 52)
		column.add_child(button)
		button.owner = popup
		button.unique_name_in_owner = true
	return popup


func _label(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

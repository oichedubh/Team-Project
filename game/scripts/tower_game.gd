extends Control
## Game 5, The Tower (docs/TOWER_DESIGN.md). Reached from box 5 on the start menu.
##
## The tower shoots by itself. You spend cash on upgrades while waves close
## in, until the tower falls. Coins earned on the way are kept, and buy
## permanent upgrades in the Workshop between runs. Coins, Workshop levels and
## the best wave are kept in settings.cfg.
##
## The screen is built in code: a top bar, the play area (tower_board.gd) on
## the left and the upgrade panel on the right. The same panel is the shop in
## a run (cash) and the Workshop (coins). The rules are in tower_rules.gd.

enum State { WORKSHOP, PLAYING, PAUSED, OVER }

const BOARD_SCRIPT := preload("res://scripts/tower_board.gd")
const BACKGROUND := Color("090b1a")
const CARD := Color("171b3d")
const BUTTON := Color("2f4f8f")
const GOLD := Color(1, 0.84, 0.3)
const CASH := Color("8ff08a")
const SOFT := Color(0.75, 0.78, 0.92)
const TAB_COLOURS := {"attack": Color("4db8ff"), "defence": Color("ff6b8b"), "utility": Color("ffc94d")}
const PANEL_X := 796.0
const PANEL_WIDTH := 468.0
const TOP := 72.0
const END_PAUSE := 1.0 # seconds to see the tower fall before the pop-up

var rules := TowerRules.new()
var state := State.WORKSHOP
var tab := "attack"
var speed_index := 0
var coins := 0
var best := 0
var workshop := {}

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
var start_button: Button
var banner: Label
var pause_box: Control
var over_box: Control
var over_text: Label
var over_note: Label

var _banked := 0 # coins from this run already added to `coins`
var _end_timer := 0.0
var _banner_timer := 0.0
var _new_best := false


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("tower")
	_load_progress()
	rules.workshop = workshop
	rules.new_run()
	_build_screen()
	_set_state(State.WORKSHOP)


## Leaving in the middle of a run still keeps its coins.
func _exit_tree() -> void:
	_bank_coins()


# --- Saved progress ---

func _load_progress() -> void:
	coins = maxi(0, int(Prefs.get_value(GameSettings.TOWER_COINS_KEY, 0)))
	best = int(Prefs.get_value(GameSettings.TOWER_BEST_KEY, 0))
	var saved: Variant = Prefs.get_value(GameSettings.TOWER_WORKSHOP_KEY, {})
	workshop = {}
	for id in GameSettings.TOWER_UPGRADES:
		var level := int(saved.get(id, 0)) if saved is Dictionary else 0
		workshop[id] = clampi(level, 0, GameSettings.TOWER_UPGRADES[id]["max"])


## Moves this run's whole coins into the saved total, and notes the best wave.
func _bank_coins() -> void:
	var earned := floori(rules.coins_earned)
	if earned > _banked:
		coins += earned - _banked
		_banked = earned
		Prefs.set_value(GameSettings.TOWER_COINS_KEY, coins)
	if state != State.WORKSHOP and rules.wave > best:
		best = rules.wave
		_new_best = true
		Prefs.set_value(GameSettings.TOWER_BEST_KEY, best)


# --- Moving between screens ---

func _start_run() -> void:
	_bank_coins()
	rules.new_run()
	_banked = 0
	_new_best = false
	_end_timer = 0.0
	board.clear_effects()
	_set_state(State.PLAYING)
	_show_banner("Wave 1")


func _to_workshop() -> void:
	_bank_coins()
	_banked = 0
	_end_timer = 0.0
	rules.new_run() # an empty field with the tower as it will start
	rules.coins_earned = 0.0
	board.clear_effects()
	banner.text = ""
	_set_state(State.WORKSHOP)


func _to_all_games() -> void:
	get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE)


func _set_state(new_state: State) -> void:
	state = new_state
	pause_box.visible = state == State.PAUSED
	over_box.visible = state == State.OVER and _end_timer <= 0.0
	workshop_card.visible = state == State.WORKSHOP
	if state == State.PAUSED:
		pause_box.get_node("%Resume").grab_focus.call_deferred()
	elif state == State.WORKSHOP:
		start_button.grab_focus.call_deferred()
	elif state == State.PLAYING:
		upgrade_buttons[0].grab_focus.call_deferred()
	_refresh()


func _resume() -> void:
	_set_state(State.PLAYING)


func _process(delta: float) -> void:
	if state == State.PAUSED:
		return
	var game_delta := delta * speed()
	if state == State.PLAYING:
		var events := rules.step(game_delta)
		board.add_effects()
		_react(events)
	elif state == State.OVER and _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0:
			_show_over_box()
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner.text = ""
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
		_bank_coins()
		_show_banner("Wave %d" % rules.wave)
	if events.has(TowerRules.Event.FREE_UPGRADE):
		Sound.play("upgrade_ding")
		_show_banner("Wave %d   ·   Free %s!" % [rules.wave, GameSettings.TOWER_UPGRADES[rules.last_free_upgrade]["name"]])
	if events.has(TowerRules.Event.BOSS_ARRIVED):
		Sound.play("boss_war_horn")
		_show_banner("Wave %d: an Overlord is coming!" % rules.wave)
	if events.has(TowerRules.Event.GAME_OVER):
		Sound.play("smoke_poof")
		_bank_coins()
		_end_timer = END_PAUSE
		_set_state(State.OVER)


func _show_over_box() -> void:
	_end_timer = 0.0
	over_text.text = "You reached wave %d\n%s enemies beaten\n+%s coins to spend in the Workshop" % [rules.wave, GameSettings.format_number(rules.kills), GameSettings.format_number(_banked)]
	over_note.text = "New best wave!" if _new_best else "Best: wave %d" % best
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
	var ids := GameSettings.TOWER_TABS.keys()
	_choose_tab(ids[posmod(ids.find(tab) + by, ids.size())])


## The upgrade ids on the tab that's open, in button order.
func tab_upgrades() -> Array:
	return GameSettings.TOWER_UPGRADES.keys().filter(func(id: String) -> bool: return GameSettings.TOWER_UPGRADES[id]["tab"] == tab)


## Buys upgrade number `index` on the open tab, with cash or coins.
func _buy(index: int) -> void:
	var id: String = tab_upgrades()[index]
	var bought := false
	if state == State.PLAYING:
		bought = rules.buy(id)
	elif state == State.WORKSHOP:
		bought = _buy_in_workshop(id)
	if bought:
		Sound.play("upgrade_ding")
	_refresh()


func _buy_in_workshop(id: String) -> bool:
	var price := GameSettings.tower_coin_cost(id, workshop[id])
	if coins < price or workshop[id] >= GameSettings.TOWER_UPGRADES[id]["max"]:
		return false
	coins -= price
	workshop[id] += 1
	rules.health = rules.value("health")
	Prefs.set_value(GameSettings.TOWER_COINS_KEY, coins)
	Prefs.set_value(GameSettings.TOWER_WORKSHOP_KEY, workshop)
	return true


# --- Input ---

func _input(event: InputEvent) -> void:
	if state == State.OVER:
		if event.is_action_pressed("ui_cancel") and over_box.visible:
			get_viewport().set_input_as_handled()
			_to_workshop()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if state == State.PLAYING:
			_set_state(State.PAUSED)
		elif state == State.PAUSED:
			_resume()
		else:
			_to_all_games()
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
		elif event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_6:
			_buy(event.physical_keycode - KEY_1)
	elif event.is_action_pressed("cheer"): # X on a controller: next speed, then back to ×1
		speed_index = (speed_index + 1) % GameSettings.TOWER_SPEEDS.size()


# --- What the screen shows ---

func _refresh() -> void:
	var in_workshop := state == State.WORKSHOP
	cash_label.text = "" if in_workshop else "$ " + GameSettings.format_number(floorf(rules.cash))
	coins_label.text = "Coins  " + GameSettings.format_number(coins + floori(rules.coins_earned) - _banked)
	best_label.text = "Best  wave %d" % best if best > 0 else ""

	var full := rules.value("health")
	health_bar.max_value = full
	health_bar.value = rules.health
	health_label.text = "%s / %s" % [GameSettings.format_number(minf(ceilf(rules.health), roundf(full))), GameSettings.format_number(full)]
	stats_label.text = "Damage %s    Regen %s" % [_value_text("damage"), _value_text("regen")]
	wave_label.text = "Workshop" if in_workshop else "Wave %d" % rules.wave
	wave_bar.modulate.a = 0.0 if in_workshop else 1.0
	wave_bar.value = 0.0 if in_workshop else rules.wave_progress()
	enemy_label.text = "Upgrades here last forever" if in_workshop else "Enemy hit %s    Health %s" % [
		_short(GameSettings.tower_enemy_damage(rules.wave)), _short(GameSettings.tower_enemy_health(rules.wave))]
	speed_label.text = "Speed  ×%.1f" % speed()

	tab_heading.text = ("Workshop: %s" if in_workshop else "%s upgrades") % GameSettings.TOWER_TABS[tab]
	tab_heading.add_theme_color_override("font_color", TAB_COLOURS[tab])
	for id: String in tab_buttons:
		tab_buttons[id].add_theme_stylebox_override("normal", _box(CARD if id != tab else CARD.lerp(TAB_COLOURS[id], 0.45), TAB_COLOURS[id]))
	var ids := tab_upgrades()
	for i in upgrade_buttons.size():
		_refresh_upgrade(upgrade_buttons[i], ids[i], in_workshop)


func _refresh_upgrade(button: Button, id: String, in_workshop: bool) -> void:
	var info: Dictionary = GameSettings.TOWER_UPGRADES[id]
	var price := GameSettings.tower_coin_cost(id, workshop[id]) if in_workshop else rules.cost(id)
	var maxed := rules.is_maxed(id)
	var affordable := not maxed and (coins >= price if in_workshop else rules.can_buy(id))
	button.get_node("%Name").text = info["name"]
	button.get_node("%Value").text = _value_text(id)
	var price_label: Label = button.get_node("%Price")
	price_label.text = "Max" if maxed else ("%s coins" if in_workshop else "$ %s") % GameSettings.format_number(price)
	price_label.add_theme_color_override("font_color", (GOLD if in_workshop else CASH) if affordable else Color(0.55, 0.57, 0.7))
	var next := "" if maxed else "\nNext level: %s" % GameSettings.tower_value_text(id, rules.level(id) + 1)
	button.tooltip_text = "%s\nNow: %s%s" % [info["tip"], _value_text(id), next]
	# Not "disabled", so tooltips and the controller frame still work on it.
	var border: Color = TAB_COLOURS[tab] if affordable else Color("39407a")
	if button.get_meta("border", Color.BLACK) != border:
		button.set_meta("border", border)
		button.add_theme_stylebox_override("normal", _box(CARD, border))
		button.add_theme_stylebox_override("hover", _box(CARD.lightened(0.1), border.lightened(0.2)))
		button.add_theme_stylebox_override("pressed", _box(CARD.darkened(0.2), border))


func _value_text(id: String) -> String:
	return GameSettings.tower_value_text(id, rules.level(id))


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

	var hint := _label("1 to 6 buy   ·   Q / E or LB / RB change tab   ·   - / + or X change speed   ·   Esc or Start pause", 15, SOFT)
	hint.position = Vector2(16, TOP + GameSettings.TOWER_FIELD.y + 10)
	hint.size = Vector2(GameSettings.TOWER_FIELD.x, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)

	_build_panel()
	_build_workshop_card()

	pause_box = _make_popup("Paused", "Giving up ends this run. You keep its coins.", [["Resume", _resume], ["Give up", _to_workshop], ["All games", _to_all_games]])
	over_box = _make_popup("The tower has fallen", "", [["Workshop", _to_workshop], ["Play again", _start_run], ["All games", _to_all_games]])
	over_text = over_box.get_node("%Text")
	over_note = _label("", 24, GOLD)
	over_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_text.get_parent().add_child(over_note)
	over_text.get_parent().move_child(over_note, over_text.get_index() + 1)
	add_child(pause_box)
	add_child(over_box)


## The right side: tower health, wave, speed, 6 upgrade buttons and the tabs.
func _build_panel() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(PANEL_X, TOP)
	column.size = Vector2(PANEL_WIDTH, 632)
	column.add_theme_constant_override("separation", 8)
	add_child(column)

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

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for i in 6:
		var button := _upgrade_button(i)
		upgrade_buttons.append(button)
		grid.add_child(button)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	column.add_child(tabs)
	for id: String in GameSettings.TOWER_TABS:
		var button := Button.new()
		button.text = GameSettings.TOWER_TABS[id]
		button.name = GameSettings.TOWER_TABS[id]
		button.custom_minimum_size = Vector2(0, 54)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_stylebox_override("hover", _box(CARD.lerp(TAB_COLOURS[id], 0.3), TAB_COLOURS[id]))
		button.add_theme_stylebox_override("pressed", _box(CARD.lerp(TAB_COLOURS[id], 0.6), TAB_COLOURS[id]))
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
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	button.add_child(row)
	var name_label := _label("", 18, Color.WHITE)
	name_label.name = "Name"
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(name_label)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size = Vector2(104, 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	var value_label := _label("", 22, Color.WHITE)
	value_label.name = "Value"
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(value_label)
	var price_label := _label("", 18, CASH)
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
	start_button = _small_button("Start run", "", _start_run, "StartRun")
	workshop_card.add_child(start_button)
	workshop_card.add_child(_small_button("All games", "", _to_all_games, "AllGames"))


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


func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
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

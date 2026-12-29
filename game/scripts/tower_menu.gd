extends Control
## The Tower's main menu: money on top, the tower, Milestones, the total coin
## bonus, the difficulty tier and Start or Resume battle, with small buttons
## down each side. tower_game.gd makes it, with the tabs along the bottom, and
## shows it in its MENU state; `game` is that screen, which also lends its
## buttons and boxes. Milestones is a screen of its own on top.

const PREVIEW_SCRIPT := preload("res://scripts/tower_preview.gd")
const TICK := Color("43e86a")
const ROW_HEIGHT := 128.0
const PILL := Color("8a12a8") # a wave that's been reached...
const PILL_AHEAD := Color("3f10b0") # ...and one that hasn't

var game: Control

var preview: Control
var header: Dictionary
var coins_label: Label
var milestones_button: Button
var missions_button: Button
var event_button: Button
var bonus_label: Label
var tier_label: Label
var tier_down: Button
var tier_up: Button
var highest_label: Label
var tier_info: Label
var tier_coins: Label
var battle_button: Button
var new_run_button: Button
var gems_button: Button # free gems in the Store
var gems_note: Label
var settings_button: Button
var history_button: Button # once More round stats is researched
var history_box: Control
var vault_button: Button # once it's open
var relics_button: Button
var perks_button: Button # once Unlock perks is researched
var milestone_box: Control
var milestone_header: Dictionary
var milestone_back: Button
var milestone_wave: Label
var milestone_heading: Label
var milestone_list: ScrollContainer
var milestone_rows: Array[Dictionary] = [] # row, line, pill, and free and bonus: [icon, text, mark]
var milestone_down: Button
var milestone_up: Button
var claim_button: Button
var _settings: SettingsPanel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		preview.animate(delta)


func settings_open() -> bool:
	return is_instance_valid(_settings) and not _settings.is_queued_for_deletion()


## Keys on the menu. True if this one did something.
func handle_key(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		if milestone_box.visible:
			_close_milestones()
		elif history_box.visible:
			_close_history()
		else:
			game._to_all_games()
		return true
	if event.is_action_pressed("menu_prev"):
		_change_tier(-1)
		return true
	if event.is_action_pressed("menu_next"):
		_change_tier(1)
		return true
	return false


func _battle() -> void:
	if game.progress.saved_run.is_empty():
		game._start_run()
	else:
		game._continue_run()


func _change_tier(by: int) -> void:
	game.progress.choose_tier(game.progress.tier + by)
	game._empty_field()
	refresh()
	if milestone_box.visible:
		_scroll_to_best()


func _open_settings() -> void:
	_settings = SettingsPanel.open_on(game)
	# It's made for 1280 by 720, with its card in the middle 700.
	var room: Vector2 = game.size
	_settings.scale = Vector2.ONE * minf(room.x / 720.0, room.y / GameSettings.WINDOW_SIZE.y)
	_settings.position = (room - Vector2(GameSettings.WINDOW_SIZE) * _settings.scale) / 2.0
	_settings.closed.connect(settings_button.grab_focus.call_deferred)


func _open_history() -> void:
	var lines: Array = game.progress.history.map(func(run: Dictionary) -> String:
		return "Tier %d, wave %d  ·  %s\n%s coins  ·  %s beaten" % [run["tier"], run["wave"], GameSettings.tower_time_text(run["time"]), GameSettings.tower_number(run["coins"]), GameSettings.tower_number(run["kills"])])
	history_box.get_node("%Text").text = "\n\n".join(lines) if not lines.is_empty() else "No runs yet."
	history_box.show()
	history_box.get_node("%Back").grab_focus.call_deferred()


func _close_history() -> void:
	history_box.hide()
	history_button.grab_focus.call_deferred()


# --- Milestones ---

func _open_milestones() -> void:
	milestone_box.show()
	refresh()
	_scroll_to_best()
	(claim_button if claim_button.visible else milestone_back).grab_focus.call_deferred()


func _close_milestones() -> void:
	milestone_box.hide()
	milestones_button.grab_focus.call_deferred()


## The list goes upwards from wave 10. Shows how far you've got near the middle.
func _scroll_to_best() -> void:
	await get_tree().process_frame # the list needs a frame to get its size
	var reached := 0
	for milestone: Dictionary in GameSettings.TOWER_MILESTONES:
		reached += 1 if milestone["wave"] <= game.progress.best(game.progress.tier) else 0
	milestone_list.scroll_vertical = roundi((milestone_rows.size() - reached) * ROW_HEIGHT - milestone_list.size.y * 0.45)


func _claim() -> void:
	var won: Dictionary = game.progress.claim_milestones()
	Sound.play("away_fanfare")
	var text := "%s coins" % GameSettings.tower_number(won["coins"])
	for money: String in ["gems", "stones", "keys"]:
		if won[money] > 0:
			text += ", %d %s" % [won[money], money]
	if won["relics"] > 0:
		text += " and %s" % ("a relic" if won["relics"] == 1 else "%d relics" % won["relics"])
	game._show_banner("You got %s!" % text)
	refresh()
	milestone_back.grab_focus.call_deferred()


# --- What it shows ---

func refresh() -> void:
	var progress: TowerProgress = game.progress
	var tier := progress.tier
	game.fill_header(header)
	bonus_label.text = "×%.2f" % game.rules.coin_rate()

	tier_label.text = "Tier %d" % tier
	_enable(tier_down, tier > 1)
	_enable(tier_up, tier < progress.tiers_open())
	highest_label.text = "Highest wave: %d" % progress.best(tier) if progress.best(tier) > 0 else "Highest wave: none yet"
	var info: Dictionary = GameSettings.TOWER_TIERS[tier - 1]
	tier_coins.text = "×%s" % _times(info["coins"])
	tier_info.text = "Enemy health ×%s, hits ×%s" % [GameSettings.tower_number(info["health"]) if info["health"] >= 100 else _times(info["health"]), GameSettings.tower_number(info["damage"]) if info["damage"] >= 100 else _times(info["damage"])] if tier > 1 else ""
	if tier == progress.tiers_open() and tier < GameSettings.TOWER_TIERS.size():
		tier_info.text += ("\n" if tier_info.text != "" else "") + "Reach wave %d to open tier %d" % [GameSettings.tower_unlock_wave(tier + 1), tier + 1]

	history_button.visible = progress.labs["round_stats"] > 0
	vault_button.visible = progress.vault_open()
	relics_button.visible = progress.events.is_open(progress) or not progress.relics.bonuses.is_empty()
	perks_button.visible = progress.labs["unlock_perks"] > 0
	var saved := progress.saved_run
	battle_button.text = "START BATTLE" if saved.is_empty() else "RESUME BATTLE\nTier %d, wave %d" % [saved.get("tier", 1), saved["wave"]]
	new_run_button.visible = not saved.is_empty()
	new_run_button.text = "New run on tier %d" % tier

	var free := progress.gems_ready()
	gems_note.text = "Free!" if free else GameSettings.tower_time_text(progress.next_gems_in())
	gems_button.modulate.a = 1.0 if free else 0.6
	var ready := progress.milestones_ready().size()
	milestones_button.text = "MILESTONES" if ready == 0 else "MILESTONES (%d)" % ready
	var goals := progress.events.ready()
	event_button.text = "EVENT\nwave %d" % GameSettings.TOWER_EVENT_WAVE if not progress.events.is_open(progress) else "EVENT\n%d done" % goals if goals > 0 else "EVENT\n%s" % GameSettings.tower_time_text(progress.event_ends_in())
	TowerUI.neon_if_new(event_button, Color("ffb45a") if goals == 0 else TowerUI.LIME)
	var done := progress.missions_ready()
	missions_button.text = "MISSIONS\n%d/%d" % [progress.missions.size(), GameSettings.TOWER_MISSION_LIMIT] if done == 0 else "MISSIONS\n%d done" % done
	if not progress.missions_open():
		missions_button.text = "MISSIONS\nafter %d runs" % GameSettings.TOWER_MISSION_RUNS
	TowerUI.neon_if_new(missions_button, Color(0.8, 0.8, 0.9) if done == 0 else TowerUI.LIME)
	if milestone_box.visible:
		_refresh_milestones(progress, ready)


func _refresh_milestones(progress: TowerProgress, ready: int) -> void:
	var tier := progress.tier
	game.fill_header(milestone_header)
	milestone_heading.text = "Tier %d" % tier
	milestone_wave.text = str(progress.best(tier))
	_enable(milestone_down, tier > 1)
	_enable(milestone_up, tier < progress.tiers_open())
	for i in milestone_rows.size():
		var milestone: Dictionary = GameSettings.TOWER_MILESTONES[i]
		var row := milestone_rows[i]
		var reached: bool = progress.best(tier) >= milestone["wave"]
		var claimed: bool = progress.claimed[tier - 1] >= milestone["wave"]
		row["line"].color = Color("f6dcff") if reached else Color("3a1a92")
		row["pill"].add_theme_stylebox_override("panel", _pill_look(reached))
		for column in ["free", "bonus"]:
			var reward := GameSettings.tower_milestone_reward(milestone, column, tier)
			var icon: TowerIcon = row[column][0]
			var text: Label = row[column][1]
			var mark: TowerIcon = row[column][2]
			icon.show_kind("coin" if reward.has("coins") else "gem" if reward.has("gems") else "stone" if reward.has("stones") else "battle" if reward.get("opens") == "tier" else "module" if reward.get("opens") in ["modules", "assist"] else "cards" if reward.get("opens") == "mastery" or GameSettings.TOWER_CARDS.has(reward.get("opens")) else "lab")
			icon.colour = game.GOLD if reward.has("coins") else game.GEM if reward.has("gems") else game.STONE if reward.has("stones") else game.LAB_COLOUR
			text.text = GameSettings.tower_reward_text(reward, tier).to_upper()
			var keys := GameSettings.tower_milestone_keys(milestone["wave"], tier)
			if column == "bonus" and keys > 0:
				text.text += "\n+%d KEYS%s" % [keys, " + VAULT" if [tier, milestone["wave"]] == GameSettings.TOWER_VAULT_MILESTONE else ""]
			if column == "bonus" and milestone["wave"] == GameSettings.TOWER_RELIC_WAVE:
				text.text += "\n+ A RELIC"
			mark.show_kind("tick" if claimed else "lock")
			mark.colour = TICK if claimed else Color.WHITE
			mark.modulate.a = 0.0 if reached and not claimed else 1.0 # nothing beside one that's ready
			icon.modulate.a = 1.0 if reached and not claimed else 0.4
			text.modulate.a = icon.modulate.a
			row[column][3].modulate = Color(icon.colour, icon.modulate.a)
	claim_button.visible = ready > 0
	claim_button.text = "Claim all (%d)" % ready


func _times(value: float) -> String:
	return str(value).trim_suffix(".0")


func _enable(button: Button, on: bool) -> void:
	button.modulate.a = 1.0 if on else 0.35


# --- Building it ---

func _build() -> void:
	header = game.make_header(self, "BATTLE")
	coins_label = header["coin"]
	header["row"].add_child(game._head_button("All games", "Back to the nine boxes", game._to_all_games, "AllGames", TowerUI.BLUE))

	# The middle, as tall as there's room for.
	var column := VBoxContainer.new()
	TowerUI.fill(column, 124, TowerUI.HEADER_HEIGHT + 16, 124, TowerUI.NAV_HEIGHT + 18)
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.add_child(_centred("THE TOWER", 38, TowerUI.LILAC))
	preview = PREVIEW_SCRIPT.new()
	preview.rules = game.rules
	preview.custom_minimum_size = Vector2(0, 150)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.size_flags_stretch_ratio = 2.0
	column.add_child(preview)
	milestones_button = _neon_button("Milestones", 19, 44, _open_milestones)
	column.add_child(milestones_button)
	column.add_child(_space(6))

	bonus_label = game._label("", 19, Color.WHITE)
	var bonus_card := _card([_centred("Total Coin Bonus", 23, TowerUI.LILAC), _coin_row(bonus_label)])
	bonus_card.tooltip_text = "Every coin you earn is multiplied by this.\nIt comes from the Coins card, Store packs, modules, relics and the difficulty tier.\nCoins from enemies are multiplied by Coins / kill as well."
	column.add_child(bonus_card)

	var picker := HBoxContainer.new()
	tier_down = _arrow("left", "Easier tier (Q or LB)", -1, "TierDown")
	tier_up = _arrow("right", "Harder tier (E or RB)", 1, "TierUp")
	tier_label = _centred("", 22, Color.WHITE)
	tier_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [tier_down, tier_label, tier_up]:
		picker.add_child(part)
	highest_label = _centred("", 18, Color.WHITE)
	tier_coins = game._label("", 19, Color.WHITE)
	tier_info = _centred("", 14, game.SOFT)
	tier_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tier_info.custom_minimum_size = Vector2(0, 34)
	column.add_child(_card([_centred("Difficulty", 23, TowerUI.LILAC), picker, highest_label, _coin_row(tier_coins), tier_info]))
	var below := _space(6)
	below.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(below)

	battle_button = _neon_button("Start battle", 24, 84, _battle)
	battle_button.name = "Battle"
	column.add_child(battle_button)
	new_run_button = game._small_button("New run", "", game._ask_new_run, "NewRun")
	new_run_button.custom_minimum_size = Vector2(0, 38)
	new_run_button.add_theme_font_size_override("font_size", 16)
	column.add_child(new_run_button)

	# Down the left: free gems, then what research has opened.
	var left := _side(10, "left")
	gems_button = game._small_button("%d" % GameSettings.TOWER_DAILY_GEMS, "%d free gems a day, in the Store" % GameSettings.TOWER_DAILY_GEMS, game._show_store, "FreeGems")
	gems_button.custom_minimum_size = Vector2(96, 52)
	gems_button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	TowerUI.neon(gems_button, Color("3fd8ff"))
	var gem := TowerIcon.new("gem", game.GEM, 28)
	gem.position = Vector2(14, 12)
	gem.size = Vector2(28, 28)
	gems_button.add_child(gem)
	left.add_child(gems_button)
	gems_note = _centred("", 14, Color.WHITE)
	left.add_child(gems_note)
	perks_button = _picture_button("up", Color("ffd84d"), "Perks", "Ban perks, rank them, and choose the first", game._show_perk_plan)
	left.add_child(perks_button)
	vault_button = _picture_button("key", Color("ffcf5a"), "Vault", "Upgrades bought with keys", game._show_vault)
	left.add_child(vault_button)
	relics_button = _picture_button("relic", Color("4bb4ff"), "Relics", "Small bonuses that last for good", game._show_relics)
	left.add_child(relics_button)

	# Down the right: missions, settings and past runs.
	var right := _side(10, "right")
	missions_button = game._small_button("Missions", "Daily missions, and the weekly challenge", game._show_missions, "Missions")
	missions_button.custom_minimum_size = Vector2(92, 50)
	missions_button.add_theme_font_size_override("font_size", 14)
	right.add_child(missions_button)
	event_button = game._small_button("Event", "Two weeks of missions that pay medals", game._show_event, "Event")
	event_button.custom_minimum_size = Vector2(92, 50)
	event_button.add_theme_font_size_override("font_size", 14)
	right.add_child(event_button)
	settings_button = _picture_button("settings", Color.WHITE, "", "Settings", _open_settings)
	settings_button.name = "Settings"
	right.add_child(settings_button)
	history_button = _picture_button("clock", Color.WHITE, "", "Your last %d runs" % GameSettings.TOWER_HISTORY_LENGTH, _open_history)
	history_button.name = "RunHistory"
	right.add_child(history_button)

	history_box = game._make_popup("Your last runs", "", [["Back", _close_history]], _close_history)
	history_box.get_node("%Text").add_theme_font_size_override("font_size", 15)
	_build_milestones()


## Added to the phone rather than here, so it covers the tabs along the bottom.
func add_boxes() -> void:
	game.phone.add_child(milestone_box)
	game.phone.add_child(history_box)


func _build_milestones() -> void:
	milestone_box = Control.new()
	milestone_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	milestone_box.add_to_group("pad_screen")
	milestone_box.hide()
	for half in [[0.0, 0.5, TowerUI.BODY], [0.5, 1.0, TowerUI.BODY_LIGHT]]:
		var back := ColorRect.new()
		back.color = half[2]
		back.anchor_left = half[0]
		back.anchor_right = half[1]
		back.anchor_bottom = 1.0
		milestone_box.add_child(back)

	var bar_height := 76.0
	milestone_list = ScrollContainer.new()
	milestone_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TowerUI.fill(milestone_list, 0, TowerUI.HEADER_HEIGHT, 0, TowerUI.NAV_HEIGHT + bar_height)
	milestone_box.add_child(milestone_list)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 0)
	milestone_list.add_child(rows)
	for milestone: Dictionary in GameSettings.TOWER_MILESTONES:
		var row := _milestone_row(milestone["wave"])
		milestone_rows.append(row)
		rows.add_child(row["row"])
		rows.move_child(row["row"], 0) # wave 10 at the bottom, like climbing a tower
	rows.add_child(_space(96)) # room for the pill below

	milestone_header = game.make_header(milestone_box, "MILESTONES")
	claim_button = game._head_button("Claim all", "Both columns are free", _claim, "ClaimAll")
	milestone_header["row"].add_child(claim_button)

	# How far you've got, over the bottom of the line.
	var pill := PanelContainer.new()
	var look := _pill_look(true)
	look.set_border_width_all(4)
	look.set_corner_radius_all(16)
	pill.add_theme_stylebox_override("panel", look)
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.anchor_top = 1.0
	pill.anchor_bottom = 1.0
	pill.offset_left = -92
	pill.offset_right = 92
	pill.offset_bottom = -TowerUI.NAV_HEIGHT - bar_height - 12
	pill.offset_top = pill.offset_bottom - 78
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -6)
	words.add_child(_centred("wave", 18, Color.WHITE))
	milestone_wave = _centred("", 34, Color.WHITE)
	words.add_child(milestone_wave)
	pill.add_child(words)
	milestone_box.add_child(pill)

	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", TowerUI.flat(TowerUI.HEADER, 6))
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_top = -TowerUI.NAV_HEIGHT - bar_height
	strip.offset_bottom = -TowerUI.NAV_HEIGHT
	var picker := HBoxContainer.new()
	picker.alignment = BoxContainer.ALIGNMENT_CENTER
	milestone_down = _arrow("left", "Easier tier (Q or LB)", -1, "MilestoneDown")
	milestone_up = _arrow("right", "Harder tier (E or RB)", 1, "MilestoneUp")
	milestone_heading = _centred("", 28, Color.WHITE)
	milestone_heading.custom_minimum_size = Vector2(200, 0)
	for part: Control in [milestone_down, milestone_heading, milestone_up]:
		picker.add_child(part)
	strip.add_child(picker)
	milestone_box.add_child(strip)
	milestone_back = game.make_footer(milestone_box, _close_milestones)


func _pill_look(reached: bool) -> StyleBoxFlat:
	var look := TowerUI.box(PILL if reached else PILL_AHEAD, Color("ffd9ff") if reached else Color("8a62ff"), 2, Color(TowerUI.PURPLE, 0.6 if reached else 0.25))
	look.set_corner_radius_all(9)
	return look


## A reward each side of the wave number, which sits on the line up the middle.
func _milestone_row(wave: int) -> Dictionary:
	var row := Control.new()
	row.custom_minimum_size = Vector2(TowerUI.WIDTH, ROW_HEIGHT)
	var made := {"row": row, "free": _reward_cell(row, 0.0), "bonus": _reward_cell(row, TowerUI.WIDTH - 200.0)}
	var line := ColorRect.new()
	line.position = Vector2(TowerUI.WIDTH / 2.0 - 5, 0)
	line.size = Vector2(10, ROW_HEIGHT)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	var pill := PanelContainer.new()
	pill.position = Vector2(TowerUI.WIDTH / 2.0 - 55, 42)
	pill.size = Vector2(110, 44)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(_centred(str(wave), 25, Color.WHITE))
	row.add_child(pill)
	made["line"] = line
	made["pill"] = pill
	return made


## The picture, words, tick or lock, and glow of a reward.
func _reward_cell(row: Control, left: float) -> Array:
	var glow := TowerIcon.new("glow", Color.WHITE, 110)
	var icon := TowerIcon.new("coin", Color.WHITE, 62)
	var text := _centred("", 18, Color.WHITE)
	var mark := TowerIcon.new("tick", Color.WHITE, 40)
	glow.position = Vector2(left + 45, -8)
	glow.size = Vector2(110, 110)
	icon.position = Vector2(left + 69, 16)
	icon.size = Vector2(62, 62)
	text.position = Vector2(left, 78)
	text.size = Vector2(200, 44)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	mark.position = Vector2(left + 104, 40)
	mark.size = Vector2(36, 36)
	for part: Control in [glow, icon, text, mark]:
		row.add_child(part)
	return [icon, text, mark, glow]


func _side(top: float, side: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.position = Vector2(10.0 if side == "left" else TowerUI.WIDTH - 106.0, TowerUI.HEADER_HEIGHT + top)
	column.size = Vector2(96, 0)
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	return column


## A small framed picture, or a bigger one with a word under it.
func _picture_button(icon: String, colour: Color, word: String, tip: String, action: Callable) -> Button:
	var button: Button = game._small_button("", tip, action, word if word != "" else "Picture")
	if word == "":
		button.custom_minimum_size = Vector2(46, 46)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		TowerUI.neon(button, Color(0.8, 0.8, 0.9), 0.8)
		TowerUI.put_on(button, TowerIcon.new(icon, colour, 30))
		return button
	button.custom_minimum_size = Vector2(96, 78)
	TowerUI.dress(button, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.1)), TowerUI.flat(Color(1, 1, 1, 0.2)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	stack.add_child(TowerIcon.new(icon, colour, 50))
	stack.add_child(_centred(word, 15, colour))
	TowerUI.put_on(button, stack)
	return button


func _arrow(icon: String, tip: String, by: int, called: String) -> Button:
	var button: Button = game._bare_button(_change_tier.bind(by), called)
	button.tooltip_text = tip
	button.custom_minimum_size = Vector2(52, 44)
	TowerUI.dress(button, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.1)), TowerUI.flat(Color(1, 1, 1, 0.2)))
	TowerUI.put_on(button, TowerIcon.new(icon, Color.WHITE, 32))
	return button


func _card(rows: Array) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TowerUI.flat(TowerUI.HEADER, 8))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	card.add_child(column)
	for row: Control in rows:
		column.add_child(row)
	return card


func _coin_row(label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(TowerIcon.new("coin", game.GOLD, 26))
	row.add_child(label)
	return row


func _space(height: float) -> Control:
	var space := Control.new()
	space.custom_minimum_size = Vector2(0, height)
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return space


func _centred(text: String, font_size: int, colour: Color) -> Label:
	var label: Label = game._label(text, font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _neon_button(text: String, font_size: int, height: float, action: Callable) -> Button:
	var button: Button = game._small_button(text, "", action, text.to_pascal_case())
	button.custom_minimum_size = Vector2(0, height)
	button.add_theme_font_size_override("font_size", font_size)
	TowerUI.neon(button, TowerUI.PURPLE)
	return button

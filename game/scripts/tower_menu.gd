extends Control
## The Tower's main menu: coins, a big view of the tower, Milestones, the
## total coin bonus, the difficulty tier, Start or Resume battle, and tabs to
## the Workshop, Lab and Cards. tower_game.gd makes it and shows it in its
## MENU state; `game` is that screen, which also lends its button and box looks.

const PREVIEW_SCRIPT := preload("res://scripts/tower_preview.gd")
const PURPLE := Color("6a4fd6")
const RIGHT := 716.0 # the column with all the buttons
const RIGHT_WIDTH := 500.0
const REACHED := Color("d65cff")
const AHEAD := Color("4a3fb0")
const TICK := Color("5ff08a")
const ROW_HEIGHT := 60.0
const TABS := [["Battle", "battle", ""], ["Workshop", "workshop", "attack"], ["Cards", "cards", "cards"], ["Lab", "lab", "lab"], ["Store", "store", "store"]]

var game: Control

var preview: Control
var coins_label: Label
var gems_label: Label
var stones_label: Label
var milestones_button: Button
var missions_button: Button
var bonus_label: Label
var tier_label: Label
var tier_down: Button
var tier_up: Button
var highest_label: Label
var tier_info: Label
var battle_button: Button
var new_run_button: Button
var store_label: Label
var settings_button: Button
var history_button: Button # once More round stats is researched
var history_box: Control
var modules_button: Button # once modules are open
var perks_button: Button # once Unlock perks is researched
var milestone_box: Control
var milestone_note: Label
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
	_settings = SettingsPanel.open_on(self)
	_settings.closed.connect(settings_button.grab_focus.call_deferred)


func _open_history() -> void:
	var lines: Array = game.progress.history.map(func(run: Dictionary) -> String:
		return "Tier %d, wave %d   ·   %s   ·   %s coins   ·   %s beaten" % [run["tier"], run["wave"], GameSettings.tower_time_text(run["time"]), GameSettings.format_number(run["coins"]), GameSettings.format_number(run["kills"])])
	history_box.get_node("%Text").text = "\n".join(lines) if not lines.is_empty() else "No runs yet."
	history_box.show()
	history_box.get_node("%Back").grab_focus.call_deferred()


func _close_history() -> void:
	history_box.hide()
	history_button.grab_focus.call_deferred()


# --- Milestones ---

func _open_milestones() -> void:
	milestone_note.text = "One-off rewards for reaching a wave. Both columns are free."
	milestone_box.show()
	refresh()
	_scroll_to_best()
	(claim_button if claim_button.visible else milestone_box.get_node("%Back")).grab_focus.call_deferred()


func _close_milestones() -> void:
	milestone_box.hide()
	milestones_button.grab_focus.call_deferred()


## The list goes upwards from wave 10. Shows how far you've got near the middle.
func _scroll_to_best() -> void:
	await get_tree().process_frame # the list needs a frame to get its size
	var reached := 0
	for milestone: Dictionary in GameSettings.TOWER_MILESTONES:
		reached += 1 if milestone["wave"] <= game.progress.best(game.progress.tier) else 0
	milestone_list.scroll_vertical = roundi((milestone_rows.size() - reached) * ROW_HEIGHT - milestone_list.size.y / 2.0)


func _claim() -> void:
	var won: Dictionary = game.progress.claim_milestones()
	Sound.play("away_fanfare")
	var text := "%s coins" % GameSettings.format_number(won["coins"])
	for money: String in ["gems", "stones"]:
		if won[money] > 0:
			text += ", %d %s" % [won[money], money]
	milestone_note.text = "You got %s!" % text
	refresh()
	milestone_box.get_node("%Back").grab_focus.call_deferred()


# --- What it shows ---

func refresh() -> void:
	var progress: TowerProgress = game.progress
	var tier := progress.tier
	coins_label.text = GameSettings.format_number(progress.coins)
	gems_label.text = GameSettings.format_number(progress.gems)
	stones_label.text = GameSettings.format_number(progress.stones)
	bonus_label.text = "×%.2f" % game.rules.coin_rate()

	tier_label.text = "Tier %d" % tier
	_enable(tier_down, tier > 1)
	_enable(tier_up, tier < progress.tiers_open())
	highest_label.text = "Highest wave: %d" % progress.best(tier) if progress.best(tier) > 0 else "Highest wave: none yet"
	var info: Dictionary = GameSettings.TOWER_TIERS[tier - 1]
	tier_info.text = "Coins ×%s" % _times(info["coins"])
	if tier > 1:
		tier_info.text += "   ·   Enemy health ×%s, hits ×%s" % [_times(info["health"]), _times(info["damage"])]
	if tier == progress.tiers_open() and tier < GameSettings.TOWER_TIERS.size():
		tier_info.text += "\nReach wave %d to open tier %d" % [GameSettings.tower_unlock_wave(tier + 1), tier + 1]

	game.banner.visible = not milestone_box.visible and not history_box.visible # it would cover the heading
	history_button.visible = progress.labs["round_stats"] > 0
	modules_button.visible = progress.modules.opened
	modules_button.text = "Modules" if progress.modules.tickets == 0 else "Modules (%d)" % progress.modules.tickets
	perks_button.visible = progress.labs["unlock_perks"] > 0
	var saved := progress.saved_run
	battle_button.text = "Start battle" if saved.is_empty() else "Resume battle\nTier %d, wave %d" % [saved.get("tier", 1), saved["wave"]]
	new_run_button.visible = not saved.is_empty()
	new_run_button.text = "New run on tier %d" % tier

	store_label.text = "Store: free gems!" if progress.gems_ready() else "Store"
	var ready := progress.milestones_ready().size()
	milestones_button.text = "Milestones" if ready == 0 else "Milestones  (%d to claim)" % ready
	var done := progress.missions_ready()
	missions_button.text = "Missions" if done == 0 else "Missions  (%d to claim)" % done
	if milestone_box.visible:
		_refresh_milestones(progress, ready)


func _refresh_milestones(progress: TowerProgress, ready: int) -> void:
	var tier := progress.tier
	milestone_heading.text = "Tier %d   ·   highest wave %d" % [tier, progress.best(tier)]
	_enable(milestone_down, tier > 1)
	_enable(milestone_up, tier < progress.tiers_open())
	for i in milestone_rows.size():
		var milestone: Dictionary = GameSettings.TOWER_MILESTONES[i]
		var row := milestone_rows[i]
		var reached: bool = progress.best(tier) >= milestone["wave"]
		var claimed: bool = progress.claimed[tier - 1] >= milestone["wave"]
		row["line"].color = Color.WHITE if reached else AHEAD
		row["pill"].add_theme_stylebox_override("panel", game._box(PURPLE.lerp(REACHED, 0.45).darkened(0.25) if reached else AHEAD.darkened(0.45), Color.WHITE if reached else AHEAD.lightened(0.3), 4))
		for column in ["free", "bonus"]:
			var reward := GameSettings.tower_milestone_reward(milestone, column, tier)
			var icon: TowerIcon = row[column][0]
			var text: Label = row[column][1]
			var mark: TowerIcon = row[column][2]
			icon.show_kind("coin" if reward.has("coins") else "gem" if reward.has("gems") else "stone" if reward.has("stones") else "battle" if reward.get("opens") == "tier" else "module" if reward.get("opens") in ["modules", "assist"] else "lab")
			icon.colour = game.GOLD if reward.has("coins") else game.GEM if reward.has("gems") else game.STONE if reward.has("stones") else game.LAB_COLOUR
			text.text = GameSettings.tower_reward_text(reward, tier)
			mark.show_kind("tick" if claimed else "lock")
			mark.colour = TICK if claimed else game.GREY
			mark.modulate.a = 0.0 if reached and not claimed else 1.0 # nothing beside one that's ready
			icon.modulate.a = 1.0 if reached and not claimed else 0.45
			text.modulate.a = icon.modulate.a
	claim_button.visible = ready > 0
	claim_button.text = "Claim all (%d)" % ready


func _times(value: float) -> String:
	return str(value).trim_suffix(".0")


func _enable(button: Button, on: bool) -> void:
	button.modulate.a = 1.0 if on else 0.35


# --- Building it ---

func _build() -> void:
	# Top bar.
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 12)
	bar.size = Vector2(1240, 48)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	bar.add_child(TowerIcon.new("coin", game.GOLD, 36))
	coins_label = game._label("", 28, game.GOLD)
	bar.add_child(coins_label)
	bar.add_child(TowerIcon.new("gem", game.GEM, 34))
	gems_label = game._label("", 28, game.GEM)
	bar.add_child(gems_label)
	bar.add_child(TowerIcon.new("stone", game.STONE, 34))
	stones_label = game._label("", 28, game.STONE)
	stones_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(stones_label)
	history_button = game._small_button("Run history", "Your last %d runs" % GameSettings.TOWER_HISTORY_LENGTH, _open_history, "RunHistory")
	bar.add_child(history_button)
	perks_button = game._small_button("Perks", "Ban perks, rank them, and choose the first", game._show_perk_plan, "Perks")
	bar.add_child(perks_button)
	modules_button = game._small_button("Modules", "Draw, merge and equip modules. The number is your tickets.", game._show_modules, "Modules")
	bar.add_child(modules_button)
	settings_button = game._small_button("", "Settings", _open_settings, "Settings")
	settings_button.custom_minimum_size = Vector2(52, 48)
	_put_icon(settings_button, TowerIcon.new("settings", Color.WHITE))
	bar.add_child(settings_button)
	bar.add_child(game._small_button("All games", "", game._to_all_games, "AllGames"))

	# Left: the tower, close up.
	preview = PREVIEW_SCRIPT.new()
	preview.rules = game.rules
	preview.position = Vector2(40, 150)
	preview.size = Vector2(640, 456)
	add_child(preview)
	var title: Label = game._label("THE TOWER", 54, Color.WHITE)
	title.add_theme_color_override("font_outline_color", PURPLE)
	title.add_theme_constant_override("outline_size", 14)
	title.position = Vector2(40, 88)
	title.size = Vector2(640, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	# Right: everything you can press.
	var column := VBoxContainer.new()
	column.position = Vector2(RIGHT, 90)
	column.size = Vector2(RIGHT_WIDTH, 0)
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	milestones_button = _purple_button("Milestones", 24, 56, _open_milestones)
	missions_button = _purple_button("Missions", 24, 56, game._show_missions)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for button: Button in [milestones_button, missions_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 20)
		row.add_child(button)
	column.add_child(row)

	var bonus := HBoxContainer.new()
	bonus.add_theme_constant_override("separation", 10)
	var bonus_name: Label = game._label("Total coin bonus", 22, Color.WHITE)
	bonus_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bonus.add_child(bonus_name)
	bonus.add_child(TowerIcon.new("coin", game.GOLD, 28))
	bonus_label = game._label("", 26, game.GOLD)
	bonus.add_child(bonus_label)
	var bonus_card: PanelContainer = game._status_card([bonus])
	bonus_card.tooltip_text = "Every coin you earn is multiplied by this.\nIt comes from Coin bonus in the Workshop, Coins in the Lab,\nthe Coins card, Store packs, modules and the difficulty tier."
	column.add_child(bonus_card)

	var picker := HBoxContainer.new()
	tier_down = game._small_button("<", "Easier tier (Q or LB)", _change_tier.bind(-1), "TierDown")
	tier_up = game._small_button(">", "Harder tier (E or RB)", _change_tier.bind(1), "TierUp")
	tier_label = _centred("", 30, Color.WHITE)
	tier_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [tier_down, tier_label, tier_up]:
		picker.add_child(part)
	highest_label = _centred("", 22, game.GOLD)
	tier_info = _centred("", 17, game.SOFT)
	tier_info.custom_minimum_size = Vector2(0, 52)
	column.add_child(game._status_card([_centred("Difficulty", 20, game.SOFT), picker, highest_label, tier_info]))

	battle_button = _purple_button("Start battle", 30, 92, _battle)
	battle_button.name = "Battle"
	column.add_child(battle_button)
	new_run_button = game._small_button("New run", "", game._ask_new_run, "NewRun")
	column.add_child(new_run_button)

	_build_tabs()
	_build_milestones()
	history_box = game._make_popup("Your last runs", "", [["Back", _close_history]])
	history_box.get_node("%Text").add_theme_font_size_override("font_size", 17)
	add_child(history_box)


func _build_tabs() -> void:
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(180, 628)
	tabs.size = Vector2(920, 76)
	tabs.add_theme_constant_override("separation", 10)
	add_child(tabs)
	for entry in TABS:
		var here: bool = entry[2] == ""
		var looks := {"": [battle_button.grab_focus, PURPLE.lightened(0.4)], "attack": [game._show_workshop.bind("attack"), game.GOLD], "cards": [game._show_cards, game.GEM],
			"lab": [game._show_lab, game.LAB_COLOUR], "store": [game._show_store, Color("ff9a5c")]}
		var action: Callable = looks[entry[2]][0]
		var colour: Color = looks[entry[2]][1]
		var button: Button = game._small_button("", "You are here" if here else "", action, entry[0])
		button.custom_minimum_size = Vector2(0, 76)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_colour_button(button, game.CARD.lerp(PURPLE, 0.6) if here else game.CARD, colour)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		box.add_child(TowerIcon.new(entry[1], colour, 36))
		var label := _centred(entry[0], 17, Color.WHITE)
		box.add_child(label)
		if entry[2] == "store":
			store_label = label
		_put_icon(button, box)
		tabs.add_child(button)


func _build_milestones() -> void:
	milestone_box = game._make_popup("Milestones", "", [["Claim all", _claim], ["Back", _close_milestones]])
	add_child(milestone_box)
	claim_button = milestone_box.get_node("%ClaimAll")
	milestone_note = milestone_box.get_node("%Text")
	milestone_note.add_theme_font_size_override("font_size", 17)

	var picker := HBoxContainer.new()
	milestone_down = game._small_button("<", "Easier tier (Q or LB)", _change_tier.bind(-1), "MilestoneDown")
	milestone_up = game._small_button(">", "Harder tier (E or RB)", _change_tier.bind(1), "MilestoneUp")
	milestone_heading = _centred("", 22, Color.WHITE)
	milestone_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [milestone_down, milestone_heading, milestone_up]:
		picker.add_child(part)
	milestone_note.add_sibling(picker)

	milestone_list = ScrollContainer.new()
	milestone_list.custom_minimum_size = Vector2(700, 340)
	milestone_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	picker.add_sibling(milestone_list)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 0)
	milestone_list.add_child(rows)
	for milestone: Dictionary in GameSettings.TOWER_MILESTONES:
		var row := _milestone_row(milestone["wave"])
		milestone_rows.append(row)
		rows.add_child(row["row"])
		rows.move_child(row["row"], 0) # wave 10 at the bottom, like climbing a tower


## A reward each side of the wave number, which sits on the line up the middle.
func _milestone_row(wave: int) -> Dictionary:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	var made := {"row": row, "free": _reward_cell(), "bonus": _reward_cell()}
	var middle := Control.new()
	middle.custom_minimum_size = Vector2(110, ROW_HEIGHT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := ColorRect.new()
	line.position = Vector2(52, 0)
	line.size = Vector2(6, ROW_HEIGHT)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(line)
	var pill := PanelContainer.new()
	pill.position = Vector2(5, 12)
	pill.size = Vector2(100, 36)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(_centred(str(wave), 20, Color.WHITE))
	middle.add_child(pill)
	made["line"] = line
	made["pill"] = pill
	row.add_child(made["free"][0].get_parent())
	row.add_child(middle)
	row.add_child(made["bonus"][0].get_parent())
	return made


func _reward_cell() -> Array:
	var cell := HBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.size_flags_stretch_ratio = 1.0
	cell.custom_minimum_size = Vector2(280, 0)
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_theme_constant_override("separation", 10)
	var parts := [TowerIcon.new("coin", Color.WHITE, 34), game._label("", 19, Color.WHITE), TowerIcon.new("tick", Color.WHITE, 22)]
	parts[1].custom_minimum_size = Vector2(178, 0)
	for part: Control in parts:
		cell.add_child(part)
	return parts


func _centred(text: String, font_size: int, colour: Color) -> Label:
	var label: Label = game._label(text, font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _purple_button(text: String, font_size: int, height: float, action: Callable) -> Button:
	var button: Button = game._small_button(text, "", action, text.to_pascal_case())
	button.custom_minimum_size = Vector2(0, height)
	button.add_theme_font_size_override("font_size", font_size)
	_colour_button(button, PURPLE, PURPLE.lightened(0.45))
	return button


func _colour_button(button: Button, fill: Color, border: Color) -> void:
	button.add_theme_stylebox_override("normal", game._box(fill, border, 6))
	button.add_theme_stylebox_override("hover", game._box(fill.lightened(0.12), border.lightened(0.2), 6))
	button.add_theme_stylebox_override("pressed", game._box(fill.darkened(0.25), border, 6))


## Centres a picture on a button, without it catching the mouse.
func _put_icon(button: Button, icon: Control) -> void:
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(icon)
	button.add_child(centre)

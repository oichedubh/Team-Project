extends Control
## The Tower's Daily missions screen: the weekly challenge with its boxes on
## top, and the missions held now below. tower_game.gd makes it and shows it in
## its MISSIONS state; `game` is that screen, which also lends its button and
## box looks. What missions there are is in GameSettings.TOWER_MISSIONS.

const BOX_WIDTH := 104.0
const WEEK_HEIGHT := 242.0
const TICK := Color("43e86a")

var game: Control

var header: Dictionary
var week_list: ScrollContainer
var week_label: Label
var done_label: Label
var week_bar: ProgressBar
var boxes: Array[Dictionary] = [] # icon, mark and prize
var count_label: Label
var next_label: Label
var empty_label: Label
var cards: Array[Dictionary] = [] # card, icon, text, bar, amount and claim
var back_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	refresh()
	_focus()
	await get_tree().process_frame # so the row of boxes has its size
	week_list.scroll_horizontal = roundi(game.progress.week_done / 5.0 * BOX_WIDTH - 200.0)


func _focus() -> void:
	for card in cards:
		if card["claim"].is_visible_in_tree():
			card["claim"].grab_focus.call_deferred()
			return
	back_button.grab_focus.call_deferred()


func _claim(index: int) -> void:
	var held: Array[Dictionary] = game.progress.missions
	if index >= held.size() or not game.progress.mission_done(held[index]):
		return
	var won: Dictionary = game.progress.claim_mission(held[index]["id"])
	var text := "+%s coins, +%d gems" % [GameSettings.tower_short(won["coins"]), won["gems"]]
	if won["medals"] > 0:
		text += ", +%d medals" % won["medals"]
	if won["stones"] > 0:
		text += ", +%d stones" % won["stones"]
	if won["keys"] > 0:
		text += ", +%d keys" % won["keys"]
	if won["shards"] > 0:
		text += ", +%d %s shards" % [won["shards"], GameSettings.TOWER_MODULE_KINDS[won["kind"]]["name"]]
	Sound.play("away_fanfare" if won["boxes"] > 0 else "upgrade_ding")
	game._show_banner(("Box opened!  " if won["boxes"] > 0 else "") + text)
	refresh()
	_focus()


func _swap(index: int) -> void:
	var held: Array[Dictionary] = game.progress.missions
	if index < held.size() and game.progress.swap_mission(held[index]["id"]):
		Sound.play("tower_select")
	refresh()


## Called every frame while the screen shows, so the clocks tick.
func refresh() -> void:
	var progress: TowerProgress = game.progress
	game.fill_header(header)
	var top: int = GameSettings.TOWER_BOXES.back()["missions"]
	week_label.text = "Reset in %s" % GameSettings.tower_time_text(progress.week_ends_in())
	done_label.text = "completed %d/%d" % [mini(progress.week_done, top), top]
	week_bar.value = progress.week_done
	for i in boxes.size():
		var opened: bool = progress.week_done >= GameSettings.TOWER_BOXES[i]["missions"]
		boxes[i]["mark"].show_kind("tick" if opened else "lock")
		boxes[i]["mark"].colour = TICK if opened else Color.WHITE
		boxes[i]["icon"].colour = Color("6f6a80") if opened else Color("8d7fa8")
		boxes[i]["prize"].text = _prize(i, progress)
		boxes[i]["prize"].modulate.a = 0.5 if opened else 1.0

	count_label.text = "%d/%d Missions" % [progress.missions.size(), GameSettings.TOWER_MISSION_LIMIT]
	var next := GameSettings.tower_time_text(progress.next_missions_in())
	var room: int = mini(GameSettings.TOWER_MISSION_BATCH, GameSettings.TOWER_MISSION_LIMIT - progress.missions.size())
	next_label.text = "Full. Next ones in %s" % next if room == 0 else "%d new mission%s in %s" % [room, "" if room == 1 else "s", next]
	empty_label.visible = progress.missions.is_empty()
	empty_label.text = "New ones arrive at 00:00, 08:00 and 16:00, even while the game's closed."
	if not progress.missions_open():
		next_label.text = ""
		empty_label.text = "Missions start once you've started %d runs on tier 1. You've started %d." % [GameSettings.TOWER_MISSION_RUNS, progress.mission_runs]
	for i in cards.size():
		var parts := cards[i]
		parts["card"].visible = i < progress.missions.size()
		if i >= progress.missions.size():
			continue
		var mission := progress.missions[i]
		var info: Dictionary = GameSettings.TOWER_MISSIONS[mission["id"]]
		var done := progress.mission_done(mission)
		parts["icon"].show_kind(info["icon"])
		parts["icon"].colour = TICK if done else Color.WHITE
		parts["text"].text = GameSettings.tower_mission_text(mission["id"], mission["target"])
		parts["bar"].max_value = mission["target"]
		parts["bar"].value = mission["have"]
		parts["amount"].text = "%d/%d" % [mission["have"], mission["target"]]
		parts["claim"].visible = done
		parts["prize"].visible = not done
		parts["swap"].visible = not done and progress.can_swap()
		parts["swap"].text = "Swap" if progress.swap_cost() == 0 else "Swap\n%d gems" % progress.swap_cost()
		parts["swap"].modulate.a = 1.0 if progress.gems >= progress.swap_cost() else 0.45
		parts["prize"].text = "%s coins\n%d gems" % [GameSettings.tower_short(progress.mission_coins()), GameSettings.TOWER_MISSION_GEMS]
		if progress.vault_open():
			parts["prize"].text += "\n%d keys" % GameSettings.TOWER_MISSION_KEYS


func _prize(index: int, progress: TowerProgress) -> String:
	var box: Dictionary = GameSettings.TOWER_BOXES[index]
	var text := "%s coins\n%d gems" % [GameSettings.tower_short(box["coins"] * progress.mission_coins()), box["gems"]]
	return text + ("\n%d medals" % box["medals"] if box["medals"] > 0 else "") + ("\n%d stones" % box["stones"] if box["stones"] > 0 else "") + ("\n%d keys" % GameSettings.TOWER_BOX_KEYS if progress.vault_open() else "") + "\n"


func _build() -> void:
	header = game.make_header(self, "DAILY MISSIONS")
	back_button = game.make_footer(self, game._show_menu)

	# The weekly challenge: a row of boxes on a line, which scrolls sideways.
	var panel := Panel.new()
	panel.position = Vector2(0, TowerUI.HEADER_HEIGHT)
	panel.size = Vector2(TowerUI.WIDTH, WEEK_HEIGHT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", TowerUI.flat(Color("1c1238")))
	add_child(panel)
	week_label = _text(panel, Vector2(14, 6), 250, 15, TowerUI.LILAC, HORIZONTAL_ALIGNMENT_LEFT)
	done_label = _text(panel, Vector2(TowerUI.WIDTH - 264, 6), 250, 15, TowerUI.LILAC, HORIZONTAL_ALIGNMENT_RIGHT)
	var heading := _text(panel, Vector2(0, 28), TowerUI.WIDTH, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	heading.text = "WEEKLY CHALLENGE"
	week_list = ScrollContainer.new()
	week_list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	week_list.position = Vector2(0, 62)
	week_list.size = Vector2(TowerUI.WIDTH, WEEK_HEIGHT - 64)
	panel.add_child(week_list)
	var wide := BOX_WIDTH * GameSettings.TOWER_BOXES.size()
	var row := Control.new()
	row.custom_minimum_size = Vector2(wide, WEEK_HEIGHT - 74)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	week_list.add_child(row)
	week_bar = game._bar(Color.WHITE, 12)
	week_bar.add_theme_stylebox_override("background", TowerUI.flat(Color("43105a")))
	week_bar.max_value = GameSettings.TOWER_BOXES.back()["missions"]
	week_bar.position = Vector2(-BOX_WIDTH / 2.0, 36)
	week_bar.size = Vector2(wide, 12)
	row.add_child(week_bar)
	for i in GameSettings.TOWER_BOXES.size():
		var middle := BOX_WIDTH * (i + 0.5)
		var glow := TowerIcon.new("glow", TowerUI.PURPLE, 104)
		var backing := ColorRect.new() # so the line doesn't show through
		var icon := TowerIcon.new("box", TowerUI.PURPLE, 72)
		var mark := TowerIcon.new("lock", Color.WHITE, 32)
		backing.color = Color("241046")
		for part in [[glow, 104.0], [backing, 48.0], [icon, 72.0], [mark, 32.0]]:
			part[0].position = Vector2(middle - part[1] / 2.0, 42 - part[1] / 2.0)
			part[0].size = Vector2(part[1], part[1])
			part[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(part[0])
		var number := _text(row, Vector2(middle - BOX_WIDTH / 2.0, 76), BOX_WIDTH, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		number.text = str(GameSettings.TOWER_BOXES[i]["missions"])
		var prize := _text(row, Vector2(middle - BOX_WIDTH / 2.0, 100), BOX_WIDTH, 14, game.SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		prize.add_theme_constant_override("line_spacing", -2)
		boxes.append({"icon": icon, "mark": mark, "prize": prize})

	# The missions held now.
	var strip := Panel.new()
	strip.position = Vector2(0, TowerUI.HEADER_HEIGHT + WEEK_HEIGHT)
	strip.size = Vector2(TowerUI.WIDTH, 42)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", TowerUI.flat(TowerUI.STRIP))
	add_child(strip)
	count_label = _text(strip, Vector2(14, 8), 200, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	next_label = _text(strip, Vector2(TowerUI.WIDTH - 344, 10), 330, 16, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	var column: VBoxContainer = game.make_list(self, TowerUI.HEADER_HEIGHT + WEEK_HEIGHT + 42)
	empty_label = game._label("", 18, game.SOFT)
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_label.custom_minimum_size = Vector2(0, 140)
	column.add_child(empty_label)
	for i in GameSettings.TOWER_MISSION_LIMIT:
		var made := _mission_card(i)
		cards.append(made)
		column.add_child(made["card"])


func _mission_card(index: int) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var icon := TowerIcon.new("battle", game.SOFT, 40)
	row.add_child(icon)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 6)
	row.add_child(middle)
	var text: Label = game._label("", 17, Color.WHITE)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	middle.add_child(text)
	var bar: ProgressBar = game._bar(TowerUI.TEAL, 26)
	middle.add_child(bar)
	var amount: Label = game._bar_label(bar, 15)
	var prize: Label = game._label("", 15, game.GOLD)
	prize.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prize.custom_minimum_size = Vector2(100, 56)
	row.add_child(prize)
	var swap: Button = game._small_button("Swap", "Swap it for another mission", _swap.bind(index), "Swap%d" % (index + 1))
	swap.custom_minimum_size = Vector2(64, 44)
	swap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swap.add_theme_font_size_override("font_size", 15)
	row.add_child(swap)
	var claim: Button = game._small_button("Claim", "", _claim.bind(index), "Claim%d" % (index + 1))
	claim.custom_minimum_size = Vector2(100, 56)
	TowerUI.neon(claim, TowerUI.LIME)
	row.add_child(claim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.TILE, TowerUI.EDGE, 10))
	card.add_child(row)
	return {"card": card, "icon": icon, "text": text, "bar": bar, "amount": amount, "prize": prize, "swap": swap, "claim": claim}


func _text(parent: Control, at: Vector2, width: float, font_size: int, colour: Color, side: HorizontalAlignment) -> Label:
	var label: Label = game._label("", font_size, colour)
	label.position = at
	label.size = Vector2(width, 0)
	label.horizontal_alignment = side
	parent.add_child(label)
	return label

extends Control
## The Tower's Daily missions screen: the weekly challenge with its boxes on
## top, and the missions held now below. tower_game.gd makes it and shows it in
## its MISSIONS state; `game` is that screen, which also lends its button and
## box looks. What missions there are is in GameSettings.TOWER_MISSIONS.

const LEFT := 24.0
const WIDTH := 1232.0
const BOX_WIDTH := 176.0
const PURPLE := Color("6a4fd6")
const TICK := Color("5ff08a")

var game: Control

var coins_label: Label
var gems_label: Label
var stones_label: Label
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
	var text := "+%s coins, +%d gems" % [GameSettings.format_number(won["coins"]), won["gems"]]
	if won["stones"] > 0:
		text += ", +%d stones" % won["stones"]
	if won["shards"] > 0:
		text += ", +%d %s shards" % [won["shards"], GameSettings.TOWER_MODULE_KINDS[won["kind"]]["name"]]
	Sound.play("away_fanfare" if won["boxes"] > 0 else "upgrade_ding")
	game._show_banner(("Box opened!  " if won["boxes"] > 0 else "") + text)
	refresh()
	_focus()


## Called every frame while the screen shows, so the clocks tick.
func refresh() -> void:
	var progress: TowerProgress = game.progress
	coins_label.text = GameSettings.format_number(progress.coins)
	gems_label.text = GameSettings.format_number(progress.gems)
	stones_label.text = GameSettings.format_number(progress.stones)
	var top: int = GameSettings.TOWER_BOXES.back()["missions"]
	week_label.text = "Starts again in %s" % GameSettings.tower_time_text(progress.week_ends_in())
	done_label.text = "Claimed %d/%d" % [mini(progress.week_done, top), top]
	week_bar.value = progress.week_done
	for i in boxes.size():
		var opened: bool = progress.week_done >= GameSettings.TOWER_BOXES[i]["missions"]
		boxes[i]["mark"].show_kind("tick" if opened else "lock")
		boxes[i]["mark"].colour = TICK if opened else Color.WHITE
		boxes[i]["icon"].colour = game.GREY if opened else PURPLE.lightened(0.35)
		boxes[i]["prize"].text = _prize(i, progress)
		boxes[i]["prize"].modulate.a = 0.5 if opened else 1.0

	count_label.text = "%d/%d missions" % [progress.missions.size(), GameSettings.TOWER_MISSION_LIMIT]
	var next := GameSettings.tower_time_text(progress.next_missions_in())
	var room: int = mini(GameSettings.TOWER_MISSION_BATCH, GameSettings.TOWER_MISSION_LIMIT - progress.missions.size())
	next_label.text = "Full. Claim one to make room before the next arrive in %s" % next if room == 0 else "%d new mission%s in %s" % [room, "" if room == 1 else "s", next]
	empty_label.visible = progress.missions.is_empty()
	for i in cards.size():
		var parts := cards[i]
		parts["card"].visible = i < progress.missions.size()
		if i >= progress.missions.size():
			continue
		var mission := progress.missions[i]
		var info: Dictionary = GameSettings.TOWER_MISSIONS[mission["id"]]
		var done := progress.mission_done(mission)
		parts["icon"].show_kind(info["icon"])
		parts["icon"].colour = TICK if done else game.SOFT
		parts["text"].text = info["text"]
		parts["bar"].max_value = info["target"]
		parts["bar"].value = mission["have"]
		parts["amount"].text = "%d/%d" % [mission["have"], info["target"]]
		parts["claim"].visible = done
		parts["prize"].visible = not done
		parts["prize"].text = "%s coins\n%d gems" % [GameSettings.format_number(progress.mission_coins()), GameSettings.TOWER_MISSION_GEMS]


func _prize(index: int, progress: TowerProgress) -> String:
	var box: Dictionary = GameSettings.TOWER_BOXES[index]
	var text := "%s coins\n%d gems" % [GameSettings.format_number(box["coins"] * progress.mission_coins()), box["gems"]]
	return text + ("\n%d stones" % box["stones"] if box["stones"] > 0 else "\n")


func _build() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 12)
	bar.size = Vector2(1240, 48)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	bar.add_child(game._label("Daily missions", 34, game.GOLD))
	for money in [["coin", game.GOLD], ["gem", game.GEM], ["stone", game.STONE]]:
		bar.add_child(TowerIcon.new(money[0], money[1], 34))
		var label: Label = game._label("", 26, money[1])
		bar.add_child(label)
		match money[0]:
			"coin": coins_label = label
			"gem": gems_label = label
			"stone": stones_label = label
	stones_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_button = game._small_button("Main menu", "", game._show_menu, "MainMenu")
	bar.add_child(back_button)

	# The weekly challenge.
	var panel := Panel.new()
	panel.position = Vector2(LEFT, 72)
	panel.size = Vector2(WIDTH, 244)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", game._box(PURPLE.darkened(0.72), PURPLE.darkened(0.3)))
	add_child(panel)
	var heading := _text(panel, Vector2(0, 8), WIDTH, 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	heading.text = "Weekly challenge"
	week_label = _text(panel, Vector2(16, 12), 400, 18, game.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	done_label = _text(panel, Vector2(WIDTH - 416, 12), 400, 18, game.SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	week_bar = game._bar(Color.WHITE, 14)
	week_bar.max_value = GameSettings.TOWER_BOXES.back()["missions"]
	week_bar.position = Vector2(BOX_WIDTH / 2.0 - BOX_WIDTH, 78)
	week_bar.size = Vector2(BOX_WIDTH * GameSettings.TOWER_BOXES.size(), 14)
	var clip := Control.new() # the line starts at the edge of the panel, before the first box
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(4, 0)
	clip.size = Vector2(WIDTH - 8, 240)
	week_bar.position.x -= 4
	clip.add_child(week_bar)
	panel.add_child(clip)
	for i in GameSettings.TOWER_BOXES.size():
		var middle := BOX_WIDTH * (i + 0.5)
		var icon := TowerIcon.new("box", PURPLE, 76)
		icon.position = Vector2(middle - 38, 47)
		icon.size = Vector2(76, 76)
		var backing := ColorRect.new() # so the line doesn't show through
		backing.color = PURPLE.darkened(0.6)
		backing.position = Vector2(middle - 28, 60)
		backing.size = Vector2(56, 50)
		backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(backing)
		panel.add_child(icon)
		var mark := TowerIcon.new("lock", Color.WHITE, 34)
		mark.position = Vector2(middle - 17, 72)
		mark.size = Vector2(34, 34)
		panel.add_child(mark)
		var number := _text(panel, Vector2(middle - BOX_WIDTH / 2.0, 124), BOX_WIDTH, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		number.text = str(GameSettings.TOWER_BOXES[i]["missions"])
		var prize := _text(panel, Vector2(middle - BOX_WIDTH / 2.0, 154), BOX_WIDTH, 16, game.SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		boxes.append({"icon": icon, "mark": mark, "prize": prize})

	# The missions held now.
	var strip := Panel.new()
	strip.position = Vector2(LEFT, 326)
	strip.size = Vector2(WIDTH, 44)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", game._box(PURPLE.darkened(0.25), PURPLE))
	add_child(strip)
	count_label = _text(strip, Vector2(16, 6), 500, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	next_label = _text(strip, Vector2(WIDTH - 716, 8), 700, 19, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	empty_label = _text(self, Vector2(LEFT, 480), WIDTH, 22, game.SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	empty_label.text = "No missions right now. New ones arrive every 8 hours, even while the game's closed."
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(LEFT, 380)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	for i in GameSettings.TOWER_MISSION_LIMIT:
		var made := _mission_card(i)
		cards.append(made)
		grid.add_child(made["card"])


func _mission_card(index: int) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var icon := TowerIcon.new("battle", game.SOFT, 40)
	row.add_child(icon)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 2)
	row.add_child(middle)
	var text: Label = game._label("", 18, Color.WHITE)
	middle.add_child(text)
	var bar: ProgressBar = game._bar(Color("2fcf9a"), 22)
	middle.add_child(bar)
	var amount: Label = game._label("", 15, Color.WHITE)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.add_child(amount)
	var prize: Label = game._label("", 16, game.GOLD)
	prize.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prize.custom_minimum_size = Vector2(120, 48)
	row.add_child(prize)
	var claim: Button = game._small_button("Claim", "", _claim.bind(index), "Claim%d" % (index + 1))
	claim.custom_minimum_size = Vector2(120, 48)
	row.add_child(claim)
	var card: PanelContainer = game._status_card([row])
	card.custom_minimum_size = Vector2((WIDTH - 12) / 2.0, 74)
	return {"card": card, "icon": icon, "text": text, "bar": bar, "amount": amount, "prize": prize, "claim": claim}


func _text(parent: Control, at: Vector2, width: float, font_size: int, colour: Color, side: HorizontalAlignment) -> Label:
	var label: Label = game._label("", font_size, colour)
	label.position = at
	label.size = Vector2(width, 0)
	label.horizontal_alignment = side
	parent.add_child(label)
	return label

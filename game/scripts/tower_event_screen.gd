extends Control
## The Tower's Event screen: how long the event has left, the medals earned in
## it, and its missions with their three goals. tower_game.gd makes it and shows
## it in its EVENT state; `game` is that screen, which also lends its button and
## box looks. The rules are in tower_events.gd.

const MEDAL := Color("ffb45a")
const TICK := Color("43e86a")
const MOST := GameSettings.TOWER_EVENT_FIRST + GameSettings.TOWER_EVENT_DAILY * GameSettings.TOWER_EVENT_DAYS

var game: Control

var header: Dictionary
var time_label: Label
var earned_label: Label
var held_label: Label
var note: Label
var cards: Array[Dictionary] = [] # card, icon, text, bar, amount, goals and claim
var back_button: Button
var relics_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	refresh()
	_focus()
	var events: TowerEvents = game.progress.events
	if events.late > 0:
		game._show_banner("The last event is over: +%d medals for goals you hadn't claimed" % events.late)
		events.late = 0
		game.progress.save()


func _focus() -> void:
	for card in cards:
		if card["claim"].is_visible_in_tree():
			card["claim"].grab_focus.call_deferred()
			return
	back_button.grab_focus.call_deferred()


## Missions with something to claim come first, and finished ones last.
func _sorted() -> Array[Dictionary]:
	var sorted: Array[Dictionary] = []
	for group in 3:
		for mission: Dictionary in game.progress.events.missions:
			var place := 0 if TowerEvents.reached(mission) > mission["claimed"] else 2 if mission["claimed"] == 3 else 1
			if place == group:
				sorted.append(mission)
	return sorted


func _claim(index: int) -> void:
	var missions := _sorted()
	if index >= missions.size():
		return
	var paid: int = game.progress.events.claim(game.progress, missions[index]["id"])
	if paid > 0:
		Sound.play("away_fanfare")
		var news: Array[int] = game.progress.relics.news
		game._show_banner("+%d medals" % paid if news.is_empty() else TowerRelics.news_text(news.back()))
		news.clear()
	refresh()
	_focus()


## Called every frame while the screen shows, so the clock ticks.
func refresh() -> void:
	var progress: TowerProgress = game.progress
	var events := progress.events
	game.fill_header(header)
	var open_now := events.is_open(progress)
	time_label.text = "Ends in %s" % GameSettings.tower_time_text(progress.event_ends_in()) if open_now else ""
	earned_label.text = "%d medals earned in this event" % events.earned if open_now else ""
	held_label.text = GameSettings.tower_number(progress.medals)
	relics_button.visible = open_now
	relics_button.text = _relics_text(progress)
	var days := floori(progress.event_time() / 86400.0)
	if not open_now:
		note.text = "Events open when you claim the wave %d milestone on tier 1." % GameSettings.TOWER_EVENT_WAVE
	elif days < GameSettings.TOWER_EVENT_DAYS:
		note.text = "%d more missions at 00:00. Spend medals in the Store." % GameSettings.TOWER_EVENT_DAILY
	else:
		note.text = "Every mission is here. Spend medals in the Store."
	var missions := _sorted()
	for i in cards.size():
		var parts := cards[i]
		parts["card"].visible = open_now and i < missions.size()
		if not parts["card"].visible:
			continue
		var mission := missions[i]
		var info: Dictionary = GameSettings.TOWER_EVENT_MISSIONS[mission["id"]]
		var reached := TowerEvents.reached(mission)
		var goal := mini(reached, 2)
		parts["icon"].show_kind(info["icon"])
		parts["icon"].colour = TICK if reached == 3 else Color.WHITE
		parts["text"].text = GameSettings.tower_event_text(mission["id"], goal, mission["tier"])
		parts["bar"].max_value = info["goals"][goal]
		parts["bar"].value = mission["have"]
		parts["amount"].text = "%s/%s" % [GameSettings.tower_event_amount(mission["id"], mission["have"]), GameSettings.tower_event_amount(mission["id"], info["goals"][goal])]
		parts["claim"].visible = reached > mission["claimed"]
		parts["claim"].text = "Claim\n+%d" % TowerEvents.due(mission)
		parts["goals"].visible = not parts["claim"].visible
		for step in 3:
			var mark: TowerIcon = parts["marks"][step]
			mark.show_kind("tick" if step < mission["claimed"] else "medal")
			mark.colour = TICK if step < mission["claimed"] else MEDAL
			parts["prizes"][step].modulate.a = 0.45 if step < mission["claimed"] else 1.0
		parts["card"].modulate.a = 0.6 if mission["claimed"] == 3 else 1.0


func _relics_text(progress: TowerProgress) -> String:
	var now := TowerRelics.event_now(progress)
	var left := TowerRelics.in_event(now).filter(func(number: int) -> bool: return not progress.relics.has(progress, number) and TowerRelics.all()[number]["medals"] > progress.events.earned)
	return "%s\n%s" % [TowerRelics.event_name(now), "You have its relics. See them all" if left.is_empty() else "Next relic at %d medals" % TowerRelics.all()[left[0]]["medals"]]


func _build() -> void:
	header = game.make_header(self, "EVENT")
	var held: HBoxContainer = game._icon_label("medal", MEDAL, 28, 22)
	held.tooltip_text = "Medals"
	held_label = held.get_child(1)
	header["row"].add_child(held)
	back_button = game.make_footer(self, game._show_menu)
	var strip := Panel.new()
	strip.position = Vector2(0, TowerUI.HEADER_HEIGHT)
	strip.size = Vector2(TowerUI.WIDTH, 72)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", TowerUI.flat(TowerUI.STRIP))
	add_child(strip)
	time_label = _text(strip, Vector2(14, 8), 200, 18, HORIZONTAL_ALIGNMENT_LEFT)
	earned_label = _text(strip, Vector2(TowerUI.WIDTH - 334, 8), 320, 17, HORIZONTAL_ALIGNMENT_RIGHT)
	note = _text(strip, Vector2(14, 40), TowerUI.WIDTH - 28, 16, HORIZONTAL_ALIGNMENT_CENTER)
	note.modulate = game.SOFT
	var column: VBoxContainer = game.make_list(self, TowerUI.HEADER_HEIGHT + 72)
	relics_button = game._small_button("", "See this event's relics", game._show_relics, "Relics")
	relics_button.custom_minimum_size = Vector2(0, 58)
	TowerUI.neon(relics_button, MEDAL)
	column.add_child(relics_button)
	for i in MOST:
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
	# What each goal pays, one above the other.
	var goals := VBoxContainer.new()
	goals.custom_minimum_size = Vector2(76, 0)
	goals.add_theme_constant_override("separation", 0)
	row.add_child(goals)
	var marks := []
	var prizes := []
	for medals: int in GameSettings.TOWER_EVENT_MEDALS:
		var line: HBoxContainer = game._icon_label("medal", MEDAL, 22, 16)
		line.get_child(1).text = str(medals)
		goals.add_child(line)
		marks.append(line.get_child(0))
		prizes.append(line)
	var claim: Button = game._small_button("Claim", "", _claim.bind(index), "ClaimGoal%d" % (index + 1))
	claim.custom_minimum_size = Vector2(76, 56)
	claim.add_theme_font_size_override("font_size", 17)
	TowerUI.neon(claim, TowerUI.LIME)
	row.add_child(claim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.TILE, TowerUI.EDGE, 10))
	card.add_child(row)
	return {"card": card, "icon": icon, "text": text, "bar": bar, "amount": amount, "goals": goals, "marks": marks, "prizes": prizes, "claim": claim}


func _text(parent: Control, at: Vector2, width: float, font_size: int, side: HorizontalAlignment) -> Label:
	var label: Label = game._label("", font_size, Color.WHITE)
	label.position = at
	label.size = Vector2(width, 0)
	label.horizontal_alignment = side
	parent.add_child(label)
	return label

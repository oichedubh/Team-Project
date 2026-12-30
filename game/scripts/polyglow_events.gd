extends RefCounted
## Polyglow's event pages: the Events list, the Circuit Race, the Daily Dial,
## the pins and the Daily Lights. polyglow_menu.gd opens them and has the
## parts that every page shares. What the events count and pay is in
## polyglow_race.gd, polyglow_dial.gd, polyglow_pins.gd and polyglow_lights.gd.

const PLACES := ["1st", "2nd", "3rd", "4th", "5th"]
const CHESTS := [Color("ffcf4a"), Color("c8d2e6"), Color("d98a55")] # gold, silver, bronze

var menu: Control # polyglow_menu.gd
var game: Control # polyglow_game.gd

var _said := {} # what the dial gave last, to show on its page


func _init(on: Control) -> void:
	menu = on
	game = on.game


static func now() -> float:
	return Time.get_unix_time_from_system()


## Something is waiting to be collected or opened.
static func anything_ready() -> bool:
	var today := PolyglowLevels.today()
	return PolyglowRace.is_over(now()) or PolyglowDial.ready(today) or PolyglowLights.any_full(today) or PolyglowPins.packs() > 0


## 5400 -> "1 h 30 min", 300 -> "5 min"
static func time_words(seconds: float) -> String:
	var minutes := maxi(1, ceili(seconds / 60.0))
	return "%d min" % minutes if minutes < 60 else "%d h %d min" % [minutes / 60, minutes % 60]


# --- The list of events ---

func build_events() -> void:
	menu._heading("EVENTS")
	menu._back_button()
	var today := PolyglowLevels.today()
	var tall: bool = game.is_tall()
	var column := _body(16)
	var grid := GridContainer.new()
	grid.name = "Events"
	grid.columns = 1 if tall else 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	column.add_child(grid)
	var width := column.size.x if tall else (column.size.x - 16.0) / 2.0

	var race := PolyglowRace.state()
	var race_words := "Clear 15 levels before four computer rivals do"
	var race_button := "Look"
	if PolyglowRace.is_over(now()):
		race_words = "The race is over. See how you did."
		race_button = "See result"
	elif PolyglowRace.running():
		race_words = "You're %s, with %d of %d levels" % [PLACES[PolyglowRace.place(now()) - 1], race["cleared"].size(), PolyglowRace.STEPS]
	elif PolyglowRace.champions_next():
		race_words = "Your Champions Race is open!"
	var dial_ready := PolyglowDial.ready(today)
	var lamps: Array = PolyglowLights.state(today)["cards"].map(func(card: Dictionary) -> int: return card["lit"])
	var full := PolyglowLights.any_full(today)
	var found: int = PolyglowPins.state()["owned"].size()
	var packs := PolyglowPins.packs()
	var first: Button
	for entry: Array in [
			["Circuit Race", "trophy", race_words, "race", race_button, PolyglowRace.is_over(now()), game.GOLD],
			["Daily Dial", "prism", "Today's free booster is ready" if dial_ready else "Next one in %s" % time_words(_till_midnight()), "dial", "Collect" if dial_ready else "Look", dial_ready, TowerUI.PINK],
			["Daily Lights", "lamp_on", "A chest is ready to open" if full else "Lamps lit: %d, %d and %d of 6" % lamps, "lights", "Open chest" if full else "Look", full, TowerUI.TEAL],
			["Pins", "award", "%s to open" % ("1 pack" if packs == 1 else "%d packs" % packs) if packs > 0 else "%d of %d found" % [found, PolyglowPins.total()], "pins", "Open" if packs > 0 else "Look", packs > 0, TowerUI.PURPLE]]:
		var panel := _panel(entry[6], width)
		panel.name = String(entry[0]).to_pascal_case()
		grid.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		panel.add_child(row)
		row.add_child(PolyglowIcon.new(entry[1], 84))
		var stack := VBoxContainer.new()
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stack.add_theme_constant_override("separation", 6)
		row.add_child(stack)
		stack.add_child(game.make_label(entry[0], 26, Color.WHITE))
		var words := _words(entry[2], 18, game.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		words.name = "Status"
		words.custom_minimum_size.y = 50
		stack.add_child(words)
		var button: Button = game.make_button(entry[4], menu.open.bind(entry[3]), game.GOLD if entry[5] else TowerUI.BLUE)
		button.name = "Go"
		stack.add_child(button)
		if first == null or (entry[5] and not first.has_meta("ready")):
			first = button
			if entry[5]:
				first.set_meta("ready", true)
	menu._focus(first)


# --- The Circuit Race ---

func build_race() -> void:
	var race := PolyglowRace.state()
	var on := PolyglowRace.running()
	var over := PolyglowRace.is_over(now())
	var champions: bool = race["champions"] if on else PolyglowRace.champions_next()
	menu._heading("CHAMPIONS" if champions else "CIRCUIT RACE")
	menu._back_button("events")
	var column := _body(14)

	var top := HBoxContainer.new()
	top.name = "Trophies"
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(top)
	for i in PolyglowRace.TROPHIES:
		top.add_child(PolyglowIcon.new("trophy" if i < race["wins"] else "trophy_off", 56))
	top.add_child(PolyglowIcon.new("champion" if champions else "trophy_off", 72))
	var place := PolyglowRace.place(now()) if on else 0
	var words := "Clear %d different Campaign levels before your four computer rivals do. They keep going while you're away. Win three races in a row to open a Champions Race." % PolyglowRace.STEPS
	if champions:
		words = "Three in a row! These rivals are twice as fast, and first place gives twice the Lumens."
	if over:
		words = "You came %s!" % PLACES[place - 1] if race["finished"] > 0.0 else "Three rivals finished before you, so this race is over. Better luck next time!"
	elif on:
		words = "You're %s. Any Campaign level counts, once in each race." % PLACES[place - 1]
	var says := _words(words, 19, Color.WHITE)
	says.name = "Says"
	column.add_child(says)

	if on:
		var tracks := PolyglowTrack.new(race, now())
		tracks.name = "Tracks"
		tracks.custom_minimum_size = Vector2(column.size.x, 380 if game.is_tall() else 270)
		column.add_child(tracks)
	if not over:
		column.add_child(_chests(champions, column.size.x))

	var bonus: int = PolyglowRace.QUICK_LUMENS[int(champions)]
	if on and not over and PolyglowRace.quick_left(now()) > 0.0:
		var clock := _words("", 18, game.GOLD)
		clock.name = "Quick"
		column.add_child(clock)
		_every_second(clock, func() -> void:
			var left := PolyglowRace.quick_left(now())
			clock.text = "Quick finish: win in the next %d:%02d:%02d for %d more Lumens" % [int(left) / 3600, int(left) / 60 % 60, int(left) % 60, bonus] if left > 0.0 else "The quick finish is over, but the race isn't.")
	elif not on:
		column.add_child(_words("Quick finish: win within %d hours for %d more Lumens." % [int(PolyglowRace.QUICK / PolyglowRace.HOUR), bonus], 18, game.GOLD))

	var button: Button
	if over:
		var prize := PolyglowLevels.prize_words(PolyglowLevels.as_given(PolyglowRace.prize(now())))
		if prize != "":
			column.add_child(_words("You get %s." % prize, 20, game.GOLD))
		button = game.make_button("Collect" if prize != "" else "Carry on", func() -> void:
			if not PolyglowRace.collect(now()).is_empty():
				Sound.play("away_fanfare")
			menu.open("race"), game.GOLD, 60.0)
		button.name = "Collect"
	elif on:
		button = game.make_button("Play the next level", func() -> void: game.play_level(next_level()), TowerUI.LIME, 60.0)
		button.name = "Play"
	else:
		button = game.make_button("Start the race", func() -> void:
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			PolyglowRace.join(now(), rng)
			menu.open("race"), TowerUI.LIME, 60.0)
		button.name = "Start"
	column.add_child(button)
	menu._focus(button)


# What first, second and third get.
func _chests(champions: bool, space: float) -> GridContainer:
	var chests := GridContainer.new()
	chests.name = "Chests"
	chests.columns = 1 if game.is_tall() else 3
	chests.add_theme_constant_override("h_separation", 14)
	chests.add_theme_constant_override("v_separation", 10)
	var width := space if game.is_tall() else (space - 28.0) / 3.0
	for i in PolyglowRace.PRIZES.size():
		var prize: Dictionary = PolyglowRace.PRIZES[i].duplicate()
		if i == 0 and champions:
			prize["lumens"] *= 2
		var panel := _panel(CHESTS[i], width)
		chests.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		panel.add_child(row)
		row.add_child(TowerIcon.new("gift", CHESTS[i], 36))
		row.add_child(game.make_label(PLACES[i], 22, CHESTS[i]))
		var inside := _words(PolyglowLevels.prize_words(PolyglowLevels.as_given(prize)), 16, game.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		row.add_child(inside)
	return chests


## The level the race page plays: the newest open one that hasn't counted yet.
static func next_level() -> int:
	var cleared: Array = PolyglowRace.state()["cleared"]
	var open_levels := PolyglowLevels.unlocked()
	for level in range(open_levels - 1, -1, -1):
		if level not in cleared:
			return level
	return open_levels - 1


# --- The Daily Dial ---

func build_dial() -> void:
	menu._heading("DAILY DIAL")
	menu._back_button("events")
	var column := _body(16)
	var today := PolyglowLevels.today()
	var ready := PolyglowDial.ready(today)
	column.add_child(_words("One free booster a day. Each one turns the dial a step, and at Max every day has a 1 in %d chance of the jackpot. Missing a day loses nothing." % roundi(1.0 / PolyglowDial.CHANCE), 18, game.SOFT))
	var dial := PolyglowDialFace.new(PolyglowDial.step(), PolyglowDial.MAX)
	dial.name = "Dial"
	dial.custom_minimum_size = Vector2(0, 460 if game.is_tall() else 290)
	column.add_child(dial)
	var words := "Today's booster is ready."
	if not ready:
		words = "The next one comes in %s." % time_words(_till_midnight())
		if not _said.is_empty():
			words = ("Jackpot! " if _said["jackpot"] else "") + "You got %s.\n" % PolyglowLevels.prize_words(_said["prize"]) + words
	var says := _words(words, 21, game.GOLD if not _said.is_empty() and not ready else Color.WHITE)
	says.name = "Says"
	column.add_child(says)
	column.add_child(_words("Jackpot: %s" % PolyglowLevels.prize_words(PolyglowLevels.as_given(PolyglowDial.JACKPOT)), 17, game.SOFT))
	if ready:
		var button: Button = game.make_button("Collect", func() -> void:
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			var got := PolyglowDial.turn(PolyglowLevels.today(), rng)
			if not got.is_empty():
				_said = got
				Sound.play("away_fanfare" if got["jackpot"] else "upgrade_ding")
			menu.open("dial"), game.GOLD, 60.0)
		column.add_child(button)
		menu._focus(button)
	else:
		menu._focus(menu.get_node("Back"))


# --- The pins ---

func build_pins() -> void:
	menu._heading("PINS")
	menu._back_button("events")
	var tall: bool = game.is_tall()
	var column := _body(12)
	var kept := PolyglowPins.state()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	row.add_child(PolyglowIcon.new("award" if kept["award"] else "trophy_off", 56))
	var counts: Label = game.make_label("%d of %d found" % [kept["owned"].size(), PolyglowPins.total()], 22, Color.WHITE)
	counts.name = "Found"
	row.add_child(counts)
	var packs := PolyglowPins.packs()
	if packs > 0:
		var button: Button = game.make_button("Open a pack (%d)" % packs, _open_pack, game.GOLD)
		button.name = "OpenPack"
		button.custom_minimum_size.x = 220
		row.add_child(button)
		menu._focus(button)
	else:
		menu._focus(menu.get_node("Back"))
	column.add_child(_words("Races, chests and jackpots give packs of pins. All %d give %s, and the crown." % [PolyglowPins.total(), PolyglowLevels.prize_words(PolyglowLevels.as_given(PolyglowPins.ALL_PRIZE))], 16, game.SOFT))
	var sets := GridContainer.new()
	sets.name = "Sets"
	sets.columns = 1 if tall else 3
	sets.add_theme_constant_override("h_separation", 14)
	sets.add_theme_constant_override("v_separation", 10)
	column.add_child(sets)
	var width := column.size.x if tall else (column.size.x - 28.0) / 3.0
	for which in PolyglowPins.SETS.size():
		var about: Dictionary = PolyglowPins.SETS[which]
		var have := PolyglowPins.owned_in(which)
		var panel := _panel([TowerUI.TEAL, TowerUI.PURPLE, game.GOLD][which], width, 10)
		panel.name = about["name"]
		sets.add_child(panel)
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 6)
		panel.add_child(stack)
		var top := HBoxContainer.new()
		stack.add_child(top)
		var title: Label = game.make_label(about["name"], 22, Color.WHITE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)
		var prize := PolyglowLevels.prize_words(PolyglowLevels.as_given(about["prize"]))
		top.add_child(game.make_label("Full" if have == PolyglowPins.EACH else "%d of %d: %s" % [have, PolyglowPins.EACH, prize], 16, game.GOLD))
		var pins := GridContainer.new()
		pins.name = "Pins"
		pins.columns = 5 if tall else 3
		pins.add_theme_constant_override("h_separation", 4)
		pins.add_theme_constant_override("v_separation", 2)
		stack.add_child(pins)
		for i in PolyglowPins.EACH:
			var number := which * PolyglowPins.EACH + i
			pins.add_child(_pin(number, number in kept["owned"], 84.0 if tall else 104.0, (width - 40.0) / pins.columns))


# A pin with its name under it.
func _pin(number: int, owned: bool, width: float, space: float, note := "") -> VBoxContainer:
	var about := PolyglowPins.pin(number)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size = Vector2(space, 0)
	stack.add_theme_constant_override("separation", 0)
	stack.add_child(PolyglowPin.new(about[1], about[2], owned, width))
	var label: Label = game.make_label(about[0] if owned else PolyglowPin.RARITIES[about[2]], 13, PolyglowPin.RIMS[about[2]].lerp(Color.WHITE, 0.5) if owned else TowerUI.NAV_ICON.lightened(0.3))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(label)
	if note != "":
		var under: Label = game.make_label(note, 15, game.GOLD)
		under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(under)
	return stack


# Opens one and shows what was in it, over the page.
func _open_pack() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var got := PolyglowPins.open_pack(rng)
	menu.open("pins")
	if got.is_empty():
		return
	var lines := []
	for which: int in got["sets"]:
		lines.append("%s is full! You get %s." % [PolyglowPins.SETS[which]["name"], PolyglowLevels.prize_words(PolyglowLevels.as_given(PolyglowPins.SETS[which]["prize"]))])
	if got["all"]:
		lines.append("That's every pin! You get %s, and the crown." % PolyglowLevels.prize_words(PolyglowLevels.as_given(PolyglowPins.ALL_PRIZE)))
	if got["lumens"] > 0:
		lines.append("+%d %s for pins you had." % [got["lumens"], "Lumen" if got["lumens"] == 1 else "Lumens"])
	Sound.play("away_fanfare" if not got["sets"].is_empty() else "upgrade_ding")
	var popup: Control = game._make_popup("New pins", "\n".join(lines), [["Carry on", menu.open.bind("pins")]])
	popup.name = "Pack"
	popup.z_index = 2
	popup.back.disconnect(game.pad_back)
	popup.back.connect(menu.open.bind("pins"))
	var grid := GridContainer.new()
	grid.name = "Got"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("v_separation", 10)
	for entry: Array in got["pins"]:
		grid.add_child(_pin(entry[0], true, 104.0, 132.0, "New!" if entry[1] else "Had it"))
	var text: Label = popup.get_node("%Text")
	text.visible = not lines.is_empty()
	text.add_sibling(grid)
	text.get_parent().move_child(grid, text.get_index())
	menu.add_child(popup)
	popup.show()
	menu._focus(popup.get_node("%CarryOn"))


# --- Daily Lights ---

func build_lights() -> void:
	menu._heading("DAILY LIGHTS")
	var today := PolyglowLevels.today()
	var now := PolyglowLights.state(today)
	var tall: bool = game.is_tall()
	var width := minf(menu.size.x - 28.0, 1074.0)
	var column := VBoxContainer.new()
	column.position = Vector2((menu.size.x - width) / 2.0, 100)
	column.size = Vector2(width, menu.size.y - 114.0)
	column.add_theme_constant_override("separation", 14)
	menu.add_child(column)
	var words: Label = game.make_label("Finish a card's task to light a lamp, one a day on each card. Light all six to open its chest.", 18, game.SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.custom_minimum_size = Vector2(width, 0)
	column.add_child(words)
	var grid := GridContainer.new()
	grid.name = "Cards"
	grid.columns = 1 if tall else 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	column.add_child(grid)
	menu._back_button("events")
	menu._focus(menu.get_node("Back"))
	for i in PolyglowLights.CARDS.size():
		var card := _light_card(i, now, today, width if tall else (width - 28.0) / 3.0)
		grid.add_child(card)
		if PolyglowLights.is_full(i, today):
			menu._focus(card.find_child("OpenChest", true, false))


# One card: its lamps, today's task and what's in the chest.
func _light_card(index: int, now: Dictionary, today: String, width: float) -> PanelContainer:
	var card: Dictionary = now["cards"][index]
	var full: bool = card["lit"] >= PolyglowLights.LAMPS
	var colour: Color = [TowerUI.TEAL, TowerUI.PURPLE, game.GOLD][index]
	var panel := PanelContainer.new()
	panel.name = PolyglowLights.CARDS[index]["name"]
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.POPUP, colour, 16, Color(colour, 0.35)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var top := HBoxContainer.new()
	var title: Label = game.make_label(panel.name, 26, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var left := PolyglowLights.days_left(index, today)
	top.add_child(game.make_label("Full" if full else "Last day" if left == 1 else "%d days left" % left, 16, colour.lerp(Color.WHITE, 0.5)))
	stack.add_child(top)
	var lamps := HBoxContainer.new()
	lamps.name = "Lamps"
	lamps.alignment = BoxContainer.ALIGNMENT_CENTER
	lamps.add_theme_constant_override("separation", 4)
	for i in PolyglowLights.LAMPS:
		lamps.add_child(PolyglowIcon.new("lamp_on" if i < card["lit"] else "lamp_off", 44))
	stack.add_child(lamps)

	var prize := PolyglowLights.prize(index)
	var chest := "%d Lumens" % prize[0]
	if prize[1] > 0:
		chest += ", %d %s" % [prize[1], "Zap" if prize[1] == 1 else "Zaps"]
	chest += " and %d pins" % PolyglowLights.CARDS[index]["pins"]
	if full:
		var button: Button = game.make_button("Open chest", func() -> void:
			if PolyglowLights.open_chest(index, today):
				Sound.play("away_fanfare")
			menu.open("lights"), game.GOLD)
		stack.add_child(button)
	else:
		var job := PolyglowLights.task(index, today)
		var lit_today: bool = card["last"] == today
		var words := PolyglowLights.task_words(index, today)
		words += "\n" + ("Lit for today. A new task comes at midnight." if lit_today else "%d of %d" % [mini(now["counts"].get(job[0], 0), job[1]), job[1]])
		var label: Label = game.make_label(words, 18, Color.WHITE)
		label.name = "Task"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(0, 50)
		stack.add_child(label)
	var inside := HBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_child(TowerIcon.new("gift", game.GOLD, 28))
	inside.add_child(game.make_label(chest, 18, game.GOLD))
	stack.add_child(inside)
	return panel


# --- Shared parts ---

# A column down the middle of the page, under the heading. It scrolls if the
# window is too short for it.
func _body(gap: int) -> VBoxContainer:
	var width := minf(menu.size.x - 28.0, 1074.0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.position = Vector2((menu.size.x - width) / 2.0 - 8.0, 86)
	scroll.size = Vector2(width + 16.0, menu.size.y - 86.0)
	menu.add_child(scroll)
	var edges := MarginContainer.new()
	edges.add_theme_constant_override("margin_left", 8)
	edges.add_theme_constant_override("margin_top", 16)
	edges.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(edges)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(width, 0)
	column.size = Vector2(width, 0) # now, for what's measured from it
	column.add_theme_constant_override("separation", gap)
	edges.add_child(column)
	return column


func _panel(colour: Color, width: float, margin := 14) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.POPUP, colour, margin, Color(colour, 0.35)))
	return panel


func _words(text: String, font_size: int, colour: Color, side := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label: Label = game.make_label(text, font_size, colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = side
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


# Does something now, and every second while a label is on the page.
func _every_second(label: Label, what: Callable) -> void:
	var timer := Timer.new()
	timer.autostart = true
	timer.timeout.connect(what)
	label.add_child(timer)
	what.call()


static func _till_midnight() -> float:
	var clock := Time.get_time_dict_from_system()
	return 86400.0 - clock["hour"] * 3600 - clock["minute"] * 60 - clock["second"]

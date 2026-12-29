extends Control
## The box that opens when you press the wave in a run: what each kind of enemy
## is like now, and how the run has gone. The run waits while it's open.
## tower_game.gd makes it; `game` is that screen, which lends its boxes.

const ENEMY_ICON := preload("res://scripts/tower_enemy_icon.gd")
const NUMBER := Color("52e6ff")
const COLUMNS := [["Chance", 66.0], ["Health", 82.0], ["Attack", 72.0], ["Speed", 54.0], ["Mass", 64.0]]

var game: Control

var showing := "wave"
var box: Control
var tabs := {} # wave and stats -> its button
var pages := {} # wave and stats -> what it shows
var rows := {} # enemy kind -> its numbers' labels
var facts := {} # name -> its label
var stats: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func open() -> void:
	show()
	box.show()
	_choose(showing)
	tabs[showing].grab_focus.call_deferred()


func _choose(page: String) -> void:
	showing = page
	for id: String in tabs:
		TowerUI.neon(tabs[id], TowerUI.LIME if id == page else TowerUI.BLUE, 1.0 if id == page else 0.8)
		pages[id].visible = id == page
	_fill()


func _fill() -> void:
	var rules: TowerRules = game.rules
	box.get_node("%Title").text = "Tier %d - Wave %d" % [rules.tier, rules.wave]
	for kind: String in rows:
		var info := rules.enemy_info(kind)
		var chance: float = info["chance"]
		var texts := ["%d%%" % roundi(chance) if is_equal_approx(chance, roundf(chance)) else "%.2f%%" % chance, _short(info["health"]), _short(info["damage"]), "%.2f" % info["speed"], "%.2f" % info["mass"]]
		for i in texts.size():
			rows[kind][i].text = texts[i]
			rows[kind][i].modulate.a = 1.0 if chance > 0.0 else 0.55
	facts["Wave timer"].text = "%d s" % GameSettings.TOWER_WAVE_TIME
	facts["Wave cooldown"].text = "%s s" % str(snappedf(rules.wave_length() - GameSettings.TOWER_WAVE_TIME, 0.1)).trim_suffix(".0")
	facts["Enemies now"].text = str(rules.enemies.size())
	facts["Enemies a wave"].text = str(GameSettings.tower_wave_enemies(rules.wave))
	facts["Bulwark blocks"].text = "%d%%" % roundi(GameSettings.TOWER_BULWARK_BLOCK * 100.0)

	for old in stats.get_children():
		stats.remove_child(old)
		old.queue_free()
	var minutes := maxf(1.0, rules.run_time / 60.0)
	var lines := [["Time", GameSettings.tower_time_text(rules.run_time)], ["Best wave on this tier", str(maxi(rules.wave, game.progress.best(rules.tier)))],
		["Enemies beaten", GameSettings.tower_number(rules.kills)], ["Coins earned", GameSettings.tower_number(floorf(rules.coins_earned))], ["Cells earned", GameSettings.tower_number(floorf(rules.cells_earned))]]
	if game.progress.labs["round_stats"] > 0:
		lines.append_array([["Coins a minute", GameSettings.tower_number(rules.coins_earned / minutes)], ["Cash earned", "$" + GameSettings.tower_number(rules.cash_total)],
			["Damage dealt", GameSettings.tower_number(rules.damage_dealt)], ["Damage taken", GameSettings.tower_number(rules.hurt_total)]])
	else:
		lines.append(["More", "with %s research" % GameSettings.TOWER_LABS["round_stats"]["name"]])
	for line in lines:
		stats.add_child(_fact(line[0], line[1], 17))


func _short(value: float) -> String:
	return "%.2f" % value if value < 1000.0 else GameSettings.tower_number(value)


func _build() -> void:
	box = game._make_popup("", "", [], game._close_info)
	add_child(box)
	box.get_child(0).gui_input.connect(func(event: InputEvent) -> void: # a press outside
		if event is InputEventMouseButton and event.pressed:
			game._close_info())
	box.get_child(1).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text: Label = box.get_node("%Text")
	text.hide()
	var column := text.get_parent()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	for entry in [["wave", "WAVE INFO"], ["stats", "STATS"]]:
		var button: Button = game._small_button(entry[1], "", _choose.bind(entry[0]), String(entry[0]).to_pascal_case())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 40)
		tabs[entry[0]] = button
		row.add_child(button)

	var wave := VBoxContainer.new()
	wave.custom_minimum_size = Vector2(476, 0)
	wave.add_theme_constant_override("separation", 5)
	column.add_child(wave)
	pages["wave"] = wave
	wave.add_child(_row(null, "", COLUMNS.map(func(entry: Array) -> String: return entry[0]), Color.WHITE)[0])
	for kind: String in GameSettings.TOWER_ENEMIES:
		if kind == "shard": # only ever come out of Splitters
			continue
		var icon := ENEMY_ICON.new()
		icon.kind = kind
		icon.rules = game.rules
		var made := _row(icon, GameSettings.TOWER_ENEMIES[kind]["name"], ["", "", "", "", ""], NUMBER)
		rows[kind] = made[1]
		wave.add_child(made[0])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	wave.add_child(grid)
	for fact in ["Wave timer", "Enemies now", "Wave cooldown", "Enemies a wave", "Bulwark blocks"]:
		var made := _fact(fact, "", 14)
		made.custom_minimum_size = Vector2(226, 0)
		facts[fact] = made.get_child(1)
		grid.add_child(made)

	stats = VBoxContainer.new()
	stats.custom_minimum_size = Vector2(476, 420)
	stats.add_theme_constant_override("separation", 12)
	column.add_child(stats)
	pages["stats"] = stats


func _row(icon: Control, called: String, texts: Array, colour: Color) -> Array:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	if icon == null:
		icon = Control.new()
	icon.custom_minimum_size = Vector2(30, 30)
	row.add_child(icon)
	var name_label: Label = game._label(called, 15, Color.WHITE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var labels := []
	for i in texts.size():
		var label: Label = game._label(texts[i], 14, colour)
		label.custom_minimum_size = Vector2(COLUMNS[i][1], 0)
		labels.append(label)
		row.add_child(label)
	return [row, labels]


func _fact(called: String, value: String, font_size: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	var name_label: Label = game._label(called, font_size, Color.WHITE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(game._label(value, font_size, NUMBER))
	return row

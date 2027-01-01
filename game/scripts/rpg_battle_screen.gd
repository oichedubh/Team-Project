extends Control
## Game 7, Lanternmoor: the battle screen. Shows the monster on the moor, a
## menu of what to do, and plays out each turn from rpg_battle.gd step by step.

signal finished(state: RpgBattle.State)

const ART := "res://assets/images/rpg/"
const FOOT := Vector2(420, 500) # where the monster stands
const STEP_TIME := 0.75 # seconds each step of a turn is shown
const SOUNDS := {"slash": "sword_clang", "sunder": "mighty_swing", "flare": "fire_flask", "heal": "stone_ward_shimmer", "guard": "stone_ward_shimmer",
	"bash": "hit_thwack", "charge": "hit_thwack", "spores": "smoke_poof", "warn": "boss_war_horn", "beaten": "smoke_poof", "run": "arrow_thwip", "dodge": "smoke_poof"}

var battle: RpgBattle
var hud: Control # so the bars follow each step
var portrait: Control
var playing := false
## Tests set this to 0 to play turns at once.
var step_time := STEP_TIME
## From the Options screen: start each menu on what was picked last time, and
## show bright flashes.
var remember := false
var light_effects := true

var monster: TextureRect
var log_label: Label
var name_label: Label
var health: ProgressBar
var menu: PanelContainer
var list: VBoxContainer
var flash: ColorRect
var about: Label

var _portrait_home := Vector2.ZERO
var _picked := {} # menu -> the number of the button last pressed in it


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := TextureRect.new()
	back.texture = load(ART + "battle_moor.png")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	monster = TextureRect.new()
	monster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(monster)
	flash = ColorRect.new()
	flash.color = Color(1, 0.95, 0.75, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(flash)

	var top := RpgUi.panel(Vector2(190, 22), Vector2(460, 0))
	var column := VBoxContainer.new()
	top.add_child(column)
	name_label = RpgUi.label("", 25, RpgUi.GOLD, true)
	column.add_child(name_label)
	health = ProgressBar.new()
	health.show_percentage = false
	health.custom_minimum_size = Vector2(0, 14)
	health.add_theme_stylebox_override("background", RpgUi.box(RpgUi.INK, Color("6d5842"), 0, 1))
	health.add_theme_stylebox_override("fill", RpgUi.box(Color("c8472f"), Color("f79a3c"), 0, 1))
	column.add_child(health)
	add_child(top)

	menu = RpgUi.panel(Vector2(28, 0), Vector2(610, 0))
	menu.add_to_group("pad_screen")
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	menu.add_child(stack)
	log_label = RpgUi.label("", 23)
	log_label.custom_minimum_size = Vector2(570, 32)
	stack.add_child(log_label)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	stack.add_child(list)
	about = RpgUi.label("", 18, RpgUi.SOFT)
	about.custom_minimum_size = Vector2(570, 24)
	stack.add_child(about)
	add_child(menu)


func start(new_battle: RpgBattle) -> void:
	battle = new_battle
	monster.texture = load(ART + "monster_%s.png" % battle.id)
	monster.reset_size()
	monster.size = monster.texture.get_size()
	monster.pivot_offset = Vector2(monster.size.x / 2.0, monster.size.y)
	monster.position = _monster_home()
	monster.modulate = Color.WHITE
	monster.scale = Vector2.ONE
	name_label.text = battle.monster["name"]
	health.max_value = battle.monster["hp"]
	health.value = battle.hp
	_portrait_home = portrait.position
	log_label.text = "%s blocks the way!" % battle.monster["name"]
	show()
	show_main()


func _monster_home() -> Vector2:
	return FOOT - Vector2(monster.size.x / 2.0, monster.size.y)


# --- The menus ---

func show_main() -> void:
	_fill([
		["Attack", _choose.bind("attack", ""), true, "A sword blow. Fills TP."],
		["Skills", show_skills, true, "Spend MP or TP on something stronger."],
		["Items", show_items, true, "Use something from your bag."],
		["Guard", _choose.bind("guard", ""), true, "Halve the next hit, and get back a little MP and TP."],
		["Run", _choose.bind("run", ""), true, "Try to get away."],
	], 3, "main")


func show_skills() -> void:
	var rows := []
	for id: String in GameSettings.RPG_SKILLS:
		var skill: Dictionary = GameSettings.RPG_SKILLS[id]
		var cost := "%d MP" % skill["mp"] if skill.has("mp") else "%d TP" % skill["tp"]
		rows.append(["%s (%s)" % [skill["name"], cost], _choose.bind("skill", id), battle.can("skill", id), skill["about"]])
	rows.append(["Back", show_main, true, ""])
	_fill(rows, 2, "skills")


func show_items() -> void:
	var rows := []
	for id: String in GameSettings.RPG_ITEMS:
		var item: Dictionary = GameSettings.RPG_ITEMS[id]
		rows.append(["%s (%d)" % [item["name"], battle.hero.items[id]], _choose.bind("item", id), battle.can("item", id), item["about"]])
	rows.append(["Back", show_main, true, ""])
	_fill(rows, 2, "items")


## Each row: [text, what it does, can it be picked, what it's for].
func _fill(rows: Array, columns: int, which: String) -> void:
	for old in list.get_children():
		list.remove_child(old)
		old.queue_free()
	about.text = ""
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	list.add_child(grid)
	var first: Button = null
	for row: Array in rows:
		var number := grid.get_child_count()
		var button := RpgUi.button(row[0], func() -> void:
			if row[0] != "Back":
				_picked[which] = number
			row[1].call())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not row[2]
		button.focus_mode = Control.FOCUS_ALL if row[2] else Control.FOCUS_NONE
		button.focus_entered.connect(func() -> void: about.text = row[3])
		button.mouse_entered.connect(func() -> void: about.text = row[3])
		grid.add_child(button)
		if first == null and row[2]:
			first = button
	if remember and _picked.has(which):
		var last: Button = grid.get_child(_picked[which])
		if not last.disabled:
			first = last
	first.grab_focus()
	_settle_menu()


func _settle_menu() -> void:
	menu.reset_size()
	menu.position.y = GameSettings.WINDOW_SIZE.y - 28 - menu.get_combined_minimum_size().y


## Esc, or B on a controller: back to the main menu.
func pad_back() -> void:
	if not playing:
		show_main()


# --- Playing a turn ---

func _choose(action: String, what: String) -> void:
	if playing:
		return
	hud.override = {"hp": battle.hero.hp, "mp": battle.hero.mp, "tp": battle.hero.tp, "gear": battle.hero.gear}
	var steps := battle.act(action, what)
	if steps.is_empty():
		hud.override = {}
		return
	playing = true
	list.hide()
	about.text = ""
	_settle_menu()
	for step: Dictionary in steps:
		_show_step(step)
		if step_time > 0.0:
			await get_tree().create_timer(step_time).timeout
			if not is_inside_tree():
				return
	hud.override = {}
	playing = false
	list.show()
	if battle.state == RpgBattle.State.FIGHTING:
		show_main()
	else:
		portrait.position = _portrait_home
		finished.emit(battle.state)


func _show_step(step: Dictionary) -> void:
	log_label.text = step["text"]
	hud.override = step["hero"]
	create_tween().tween_property(health, "value", step["hp"], 0.3)
	var kind: String = step["kind"]
	if SOUNDS.has(kind):
		Sound.play(SOUNDS[kind])
	var amount: int = step["amount"]
	var hurt_hero: bool = step["who"] == "hero"
	if amount != 0:
		_float_number(amount, portrait.position + Vector2(200, 170) if hurt_hero else FOOT - Vector2(0, monster.size.y * 0.75))
	if hurt_hero and amount > 0:
		var lunge := create_tween()
		lunge.tween_property(monster, "position", _monster_home() + Vector2(60, 22), 0.1)
		lunge.tween_property(monster, "position", _monster_home(), 0.25)
		_shake(portrait, _portrait_home, 14 if kind == "charge" else 8)
	elif not hurt_hero and amount > 0:
		_shake(monster, _monster_home(), 16 if kind == "sunder" else 9)
		monster.modulate = Color(1.9, 1.7, 1.5) if light_effects else Color(1.0, 0.75, 0.7)
		create_tween().tween_property(monster, "modulate", Color.WHITE, 0.35)
	match kind:
		"flare":
			flash.color.a = 0.55 if light_effects else 0.0
			create_tween().tween_property(flash, "color:a", 0.0, 0.5)
		"warn":
			monster.modulate = Color(1.7, 0.8, 0.7)
			create_tween().tween_property(monster, "modulate", Color.WHITE, 0.7)
		"beaten":
			if not hurt_hero:
				var fall := create_tween().set_parallel()
				fall.tween_property(monster, "scale", Vector2(1.15, 0.1), 0.45)
				fall.tween_property(monster, "modulate:a", 0.0, 0.5)


func _shake(node: Control, home: Vector2, size: float) -> void:
	var tween := create_tween()
	for push: float in [-1.0, 0.8, -0.5, 0.25]:
		tween.tween_property(node, "position", home + Vector2(push * size, 0), 0.05)
	tween.tween_property(node, "position", home, 0.05)


func _float_number(amount: int, at: Vector2) -> void:
	var number := RpgUi.label(str(absi(amount)) if amount > 0 else "+%d" % -amount, 52, Color("ffd9b0") if amount > 0 else Color("a6f0b4"), true)
	number.position = at
	number.z_index = 5
	add_child(number)
	var tween := create_tween().set_parallel()
	tween.tween_property(number, "position:y", at.y - 70, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(number, "modulate:a", 0.0, 0.4).set_delay(0.45)
	tween.chain().tween_callback(number.queue_free)

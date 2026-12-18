extends Control
## The character screen, opened from the side menu.
##   Left:  Character stats: damage per second, average hit, seconds per
##          attack, Power, Health, crits and coins, then what worn gear adds
##          (offensive, defensive and other attributes).
##   Right: Skills: class, level and XP bar, the attack slots (Default attack
##          plus locked slots for later), the special powers and class
##          passives (coming later).
## Hover a slot for details. The fight carries on behind it, and the numbers
## update as they change.

const INK := Color(0.17, 0.14, 0.25) # dark text on parchment
const GOOD := Color(0.13, 0.45, 0.16) # values
const FADED := Color(0.17, 0.14, 0.25, 0.45) # zero values
const OFFENCE := Color(0.62, 0.22, 0.12)
const DEFENCE := Color(0.12, 0.3, 0.6)
const PARCHMENT := preload("res://assets/images/ui/panel_parchment.png")
const LOCK := preload("res://assets/images/icons/menu_lock.png")
const ATTACK_ICON := preload("res://assets/images/icons/skill_default_attack.png")
const ATTACK_SLOTS := 4 # Default attack + 3 for later
const CARD_POSITION := Vector2(112, 30)
const CARD_SIZE := Vector2(1160, 670)

# What the stats list shows from gear, by attribute id (see GEAR_ATTRIBUTES).
# Old mods that no longer drop are only shown when worn gear has them.
const OFFENSIVE := ["damage", "melee_damage", "ranged_damage", "magic_damage", "attack_speed",
	"crit_chance", "crit_damage", "accuracy", "elemental_damage", "fire_damage", "cold_damage",
	"lightning_damage", "damage_over_time", "life_steal", "power", "power_pct"]
# (Evasion and Energy shield mods are counted in the Armour section above.)
const DEFENSIVE := ["health", "health_pct", "hp_regen", "thorns"]
const MAIN := ["strength", "dexterity", "intelligence"]
const OTHER := ["skill_level", "coin_pct"]
const ATTRIBUTE_NAMES := {
	"damage": "Damage", "melee_damage": "Melee damage", "ranged_damage": "Ranged damage",
	"magic_damage": "Magic damage", "attack_speed": "Attack speed", "crit_chance": "Critical chance",
	"crit_damage": "Critical damage", "accuracy": "Accuracy", "elemental_damage": "Elemental damage",
	"fire_damage": "Fire damage", "cold_damage": "Cold damage", "lightning_damage": "Lightning damage",
	"damage_over_time": "Damage over time", "life_steal": "Life steal",
	"power": "Power", "power_pct": "Power bonus",
	"health": "Health", "health_pct": "Health bonus", "hp_regen": "Health regen",
	"evasion": "Evasion", "energy_shield": "Energy shield", "thorns": "Thorns",
	"strength": "Strength", "dexterity": "Dexterity", "intelligence": "Intelligence",
	"skill_level": "Skill level", "coin_pct": "Coin bonus",
}

var _stats_list := VBoxContainer.new()
var _class_title := Label.new()
var _xp_bar := ProgressBar.new()
var _xp_label := Label.new()
var _attack_row := HBoxContainer.new()
var _power_row := HBoxContainer.new()
var _close_button := Button.new()
var _class_button := Button.new()

@onready var class_picker: Control = $"../ClassPicker"


func _ready() -> void:
	hide()
	add_to_group("pad_screen") # controller focus stays on this screen (controller.gd)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(1280, 720)
	add_child(dim)
	var card := NinePatchRect.new()
	card.name = "Card"
	card.texture = PARCHMENT
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		card.set_patch_margin(side, 24)
	card.position = CARD_POSITION
	card.size = CARD_SIZE
	add_child(card)

	_build_stats(card)
	_build_skills(card)

	Game.coins_changed.connect(_refresh_if_open) # coins can't change stats, but powers bought with them can
	Game.gear_changed.connect(_refresh_if_open)
	Game.upgrades_changed.connect(_refresh_if_open)
	Game.class_changed.connect(_refresh_if_open)
	Game.powers_changed.connect(_refresh_if_open)
	Game.xp_changed.connect(_refresh_if_open)


func open() -> void:
	_refresh()
	show()


func close() -> void:
	hide()


## The controller's B button.
func pad_back() -> void:
	close()


func _refresh_if_open() -> void:
	if visible:
		_refresh()


# --- Building the screen ---

func _build_stats(card: Control) -> void:
	var title := _label("Character stats", 26, INK)
	title.position = Vector2(24, 14)
	title.size = Vector2(440, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.name = "StatsScroll"
	scroll.position = Vector2(30, 60)
	scroll.size = Vector2(440, 590)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	_stats_list.name = "StatsList"
	_stats_list.custom_minimum_size = Vector2(420, 0)
	_stats_list.add_theme_constant_override("separation", 1)
	scroll.add_child(_stats_list)
	# A line down the middle between the two halves.
	var divider := ColorRect.new()
	divider.color = Color(INK, 0.25)
	divider.position = Vector2(490, 24)
	divider.size = Vector2(2, 622)
	card.add_child(divider)


func _build_skills(card: Control) -> void:
	var left := 514.0
	var title := _label("Skills", 26, INK)
	title.position = Vector2(left, 14)
	title.size = Vector2(620, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(title)

	_class_title.name = "ClassTitle"
	_class_title.add_theme_color_override("font_color", INK)
	_class_title.add_theme_font_size_override("font_size", 24)
	_class_title.position = Vector2(left, 64)
	_class_title.size = Vector2(620, 36)
	_class_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(_class_title)

	_xp_bar.name = "XPBar"
	_xp_bar.position = Vector2(left + 110, 104)
	_xp_bar.size = Vector2(400, 30)
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", _flat_style(Color(0.13, 0.12, 0.18), INK))
	_xp_bar.add_theme_stylebox_override("fill", _flat_style(Color(0.33, 0.6, 0.2), Color(0, 0, 0, 0)))
	card.add_child(_xp_bar)
	_xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_xp_label.add_theme_font_size_override("font_size", 17)
	_xp_label.add_theme_color_override("font_outline_color", INK)
	_xp_label.add_theme_constant_override("outline_size", 4)
	_xp_bar.add_child(_xp_label)
	var xp_hint := _label("Beating monsters gives XP. Each class has its own level.", 15, FADED)
	xp_hint.position = Vector2(left, 138)
	xp_hint.size = Vector2(620, 24)
	xp_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(xp_hint)

	var attacks_title := _label("Attacks", 22, INK)
	attacks_title.position = Vector2(left, 182)
	card.add_child(attacks_title)
	_attack_row.name = "Attacks"
	_attack_row.position = Vector2(left, 216)
	_attack_row.add_theme_constant_override("separation", 8)
	card.add_child(_attack_row)

	var powers_title := _label("Special powers", 22, INK)
	powers_title.position = Vector2(left, 310)
	card.add_child(powers_title)
	_power_row.name = "Powers"
	_power_row.position = Vector2(left, 344)
	_power_row.add_theme_constant_override("separation", 8)
	card.add_child(_power_row)
	var powers_hint := _label("Unlock and level them in the panel next to the fight.", 15, FADED)
	powers_hint.position = Vector2(left, 422)
	card.add_child(powers_hint)

	var passives := Button.new()
	passives.name = "PassivesButton"
	passives.text = "Class passives: coming soon"
	passives.disabled = true
	passives.add_theme_font_size_override("font_size", 18)
	passives.position = Vector2(left, 470)
	passives.size = Vector2(320, 50)
	passives.tooltip_text = "Each class will get its own passive bonuses as it levels up."
	card.add_child(passives)

	_class_button.name = "ClassButton"
	_class_button.text = "Change class"
	_class_button.add_theme_font_size_override("font_size", 20)
	_class_button.position = Vector2(left, 604)
	_class_button.size = Vector2(200, 50)
	_class_button.pressed.connect(func() -> void:
		close()
		class_picker.open(false))
	card.add_child(_class_button)

	_close_button.name = "CloseButton"
	_close_button.text = "Close"
	_close_button.add_theme_font_size_override("font_size", 22)
	_close_button.position = Vector2(970, 604)
	_close_button.size = Vector2(166, 50)
	_close_button.pressed.connect(close)
	card.add_child(_close_button)


# --- Showing the current state ---

func _refresh() -> void:
	_refresh_stats()
	_refresh_skills()


func _refresh_stats() -> void:
	for old in _stats_list.get_children():
		_stats_list.remove_child(old)
		old.queue_free()
	_add_stat("Damage per second", _decimal(Game.damage_per_second()),
		"Average damage of normal hits each second, counting critical hits.\nSpecial powers and cheer clicks come on top.")
	_add_stat("Average hit", _decimal(Game.average_hit()), "One normal hit on average, counting critical hits.")
	_add_stat("Seconds per attack", "%.2f s" % Game.hero_attack_time(), "Time between normal hits. Speed upgrades and Attack speed on gear lower it.")
	_add_stat("Power", GameSettings.format_number(Game.hero_power()), "Class Power + Power upgrades + gear.")
	_add_stat("Health", GameSettings.format_number(Game.hero_max_health()), "Class Health + Toughness upgrades + gear.")
	_add_stat("Critical chance", _percent(Game.crit_chance() * 100.0), "Chance for a hit to be critical (at most %d%%)." % roundi(GameSettings.MAX_CRIT_CHANCE * 100))
	_add_stat("Critical damage", _percent(Game.crit_multiplier() * 100.0), "A critical hit does this much of a normal hit.")
	_add_stat("Miss chance (this wave)", _percent(Game.miss_chance() * 100.0),
		"Share of your hits this wave's monsters dodge (bosses dodge more).\nAccuracy on gear lowers it.")
	_add_stat("Coin bonus", "+" + _percent((Game.coin_multiplier() - 1.0) * 100.0), "From your class, Lucky Charm and gear, added together.")
	_add_section("Offensive attributes (gear)", OFFENCE)
	_add_stat("Fighting style", GameSettings.STYLE_NAMES[Game.hero_style()],
		"Your class's way of fighting. Only the matching \"... damage\" mods and main attribute boost it.")
	for id in OFFENSIVE:
		_add_attribute(id)
	_add_section("Armour (gear)", DEFENCE)
	var hit := GameSettings.enemy_damage(Game.wave)
	_add_stat("Armour", GameSettings.format_number(Game.hero_armour()),
		"From all armour, most from heavy. Cuts each monster hit.", Game.hero_armour() <= 0)
	_add_stat("  Damage cut (this wave)", _percent(Game.armour_reduction() * 100.0),
		"How much armour cuts a hit of %d from this wave's monsters (at most %d%%).\nBigger hits, like bosses', are cut less." % [hit, roundi(GameSettings.MAX_ARMOUR_REDUCTION * 100)],
		Game.hero_armour() <= 0)
	_add_stat("Evasion", GameSettings.format_number(Game.hero_evasion()),
		"From medium armour and Evasion mods, raised by Dexterity.\nGives a chance to dodge hits completely.", Game.hero_evasion() <= 0)
	_add_stat("  Dodge chance (this wave)", _percent(Game.evade_chance() * 100.0),
		"Chance to dodge a hit of %d from this wave's monsters (at most %d%%)." % [hit, roundi(GameSettings.MAX_EVADE_CHANCE * 100)],
		Game.hero_evasion() <= 0)
	_add_stat("Energy shield", GameSettings.format_number(Game.hero_energy_shield()),
		"From light armour and Energy shield mods, raised by Intelligence.\nSoaks up damage before health. Full at the start of each fight;\nrefills after %d s without being hit." % roundi(GameSettings.SHIELD_RECHARGE_DELAY),
		Game.hero_energy_shield() <= 0)
	_add_section("Defensive attributes (gear)", DEFENCE)
	for id in DEFENSIVE:
		_add_attribute(id)
	_add_section("Main attributes (gear)", INK)
	for id in MAIN:
		_add_attribute(id)
	_add_section("Other attributes (gear)", INK)
	for id in OTHER:
		_add_attribute(id)


func _refresh_skills() -> void:
	var hero_class := Game.hero_class_data()
	var level := Game.hero_level()
	_class_title.text = "%s  ·  Level %d" % [hero_class.display_name, level]
	var needed := Game.hero_xp_needed()
	if needed > 0:
		_xp_bar.max_value = needed
		_xp_bar.value = Game.hero_xp()
		_xp_label.text = "XP: %s / %s" % [GameSettings.format_number(Game.hero_xp()), GameSettings.format_number(needed)]
	else:
		_xp_bar.max_value = 1
		_xp_bar.value = 1
		_xp_label.text = "Top level!"

	_clear(_attack_row)
	var attack := ItemCell.new(76)
	attack.name = "DefaultAttack"
	attack.icon = ATTACK_ICON
	attack.set_border(GameSettings.GEAR_RARITIES[0]["colour"])
	attack.plain_tooltip = "[center][font_size=22]%s[/font_size]\nYour hero's normal hit.\n\n%s damage every %.2f s[/center]" % [
		_attack_name(), _decimal(Game.average_hit()), Game.hero_attack_time()]
	attack.tooltip_text = " "
	_attack_row.add_child(attack)
	for i in ATTACK_SLOTS - 1:
		_attack_row.add_child(_locked_cell("More attacks are coming in a later update."))

	_clear(_power_row)
	for slot in GameSettings.POWER_SLOTS:
		var id := Game.power_in_slot(slot)
		var power: Dictionary = GameSettings.POWERS[id]
		var level_now := Game.power_level(id)
		if level_now <= 0:
			var why := "Reach wave %d, then unlock it in the panel." % power["unlock_wave"] if not Game.is_power_available(id) else "Ready to unlock in the panel next to the fight."
			var locked := _locked_cell("[center][font_size=22]%s[/font_size]\nLocked\n\n%s[/center]" % [power["name"], why])
			locked.icon = load(power["icon"])
			_power_row.add_child(locked)
			continue
		var cell := ItemCell.new(76)
		cell.icon = load(power["icon"])
		cell.set_border(GameSettings.GEAR_RARITIES[2]["colour"])
		var bonus := Game.skill_level_bonus()
		cell.set_badge(str(level_now + bonus))
		var from_gear := "\n(%d bought + %d from Skill level on gear)" % [level_now, bonus] if bonus > 0 else ""
		cell.plain_tooltip = "[center][font_size=22]%s[/font_size]\nLevel %d%s[/center]" % [power["name"], level_now + bonus, from_gear]
		cell.tooltip_text = " "
		_power_row.add_child(cell)


## The name of the hero's attack skill.
func _attack_name() -> String:
	return GameSettings.SKILLS[Game.hero_skill()]["name"]


# --- Helpers ---

func _add_stat(name_text: String, value: String, tip := "", faded := false) -> void:
	var row := HBoxContainer.new()
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var name_label := _label(name_text, 19, FADED if faded else INK)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(name_label)
	var value_label := _label(value, 19, FADED if faded else GOOD)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(value_label)
	_stats_list.add_child(row)


func _add_section(text: String, colour: Color) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	_stats_list.add_child(gap)
	_stats_list.add_child(_label(text, 21, colour))
	var line := ColorRect.new()
	line.color = Color(colour, 0.6)
	line.custom_minimum_size = Vector2(0, 2)
	_stats_list.add_child(line)


## One gear attribute: its total from worn gear.
func _add_attribute(id: String) -> void:
	var value := Game.gear_stat(id)
	var info: Dictionary = GameSettings.GEAR_ATTRIBUTES[id]
	if value <= 0.0 and not info.get("drops", true):
		return # an old mod nobody's wearing
	var shown := GameSettings.attribute_text(id, value).replace("Adds ", "+").get_slice(" ", 0) # "+4.5% Attack speed" -> "+4.5%"
	var tip := "%s\nAdded up from everything your hero wears." % info.get("help", "")
	var faded := value <= 0.0
	# Mods for another class's fighting style do nothing for this one.
	for style in GameSettings.STYLE_NAMES:
		if id == style + "_damage" and style != Game.hero_style():
			tip += "\nYour class doesn't fight this way, so it does nothing now."
			faded = true
	_add_stat(ATTRIBUTE_NAMES.get(id, id), shown, tip, faded)


func _locked_cell(tip: String) -> ItemCell:
	var cell := ItemCell.new(76)
	cell.icon = LOCK
	cell.modulate_icon(Color(1, 1, 1, 0.35))
	cell.plain_tooltip = tip
	cell.tooltip_text = " "
	return cell


func _clear(row: Control) -> void:
	for old in row.get_children():
		row.remove_child(old)
		old.queue_free()


func _label(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", colour)
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _flat_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	return style


static func _decimal(value: float) -> String:
	return GameSettings.format_number(value) if value >= 1000.0 else ("%.1f" % value)


static func _percent(value: float) -> String:
	return ("%.1f" % value).trim_suffix(".0") + "%"

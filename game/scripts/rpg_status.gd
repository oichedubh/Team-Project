extends "res://scripts/rpg_hud.gd"
## Game 7, Lanternmoor: the hero's numbers in the menu. Full size on the main
## menu; `compact` leaves only the bars, for the Item and Skill screens.

var compact := false


func _draw() -> void:
	if hero == null or _shown.is_empty():
		return
	if compact:
		_bars(Vector2(66, 528))
		return
	draw_style_box(RpgUi.frame(), Rect2(292, 34, 560, 452))
	_words(GameSettings.RPG_HERO_NAME, Vector2(326, 92), 44, RpgUi.PAPER)
	_words("Lv. %d" % hero.level, Vector2(470, 92), 30, RpgUi.GOLD)
	var end := _right("%d" % (GameSettings.rpg_xp_needed(hero.level) - hero.xp), Vector2(820, 92), 30, RpgUi.PAPER)
	_right("XP needed", Vector2(812 - end, 92), 20, RpgUi.SKY)
	_bars(Vector2(336, 144))
	_line(308)
	var now := hero.stats()
	var column := 0
	for id: String in ["attack", "defence", "agility", "magic", "magic_defence"]:
		_stat(GameSettings.RPG_STATS[id], "%d" % roundi(now[id]), column)
		column += 1
	_stat("Coins", "%d" % hero.coins, column, RpgUi.GOLD)
	_line(441)
	_words(RpgMaps.MAPS[hero.map]["name"], Vector2(326, 466), 20, RpgUi.SOFT)
	_right("Playtime  " + playtime_text(hero.playtime), Vector2(820, 466), 20, RpgUi.SOFT)


## "1:04:09"
static func playtime_text(seconds: float) -> String:
	var whole := int(seconds)
	return "%d:%02d:%02d" % [floori(whole / 3600.0), floori(whole / 60.0) % 60, whole % 60]


func _bars(at: Vector2) -> void:
	var width := 740.0 if compact else 474.0
	var hp := roundi(_shown["hp"])
	_words("HP", at + Vector2(0, 0), 30, RpgUi.PAPER)
	_number("%d" % hp, hero.max_hp(), at + Vector2(width, 0), 36, RpgUi.PAPER if hp > hero.max_hp() * 0.3 else Color("ff8a70"))
	var bar := Rect2(at + Vector2(0, 13), Vector2(width, 18))
	_bar(bar, _shown["hp"] / hero.max_hp(), LOW, Color("f79a3c"))
	_ends(bar)
	var half := (width - 40.0) / 2.0
	_small("MP", _shown["mp"], hero.max_mp(), Rect2(at + Vector2(0, 78), Vector2(half, 5)), Color("5aa9f0"))
	_small("TP", _shown["tp"], GameSettings.RPG_TP_MAX, Rect2(at + Vector2(width - half, 78), Vector2(half, 5)), Color("5fd08a"))
	_small("Gear durability", _shown["gear"], GameSettings.RPG_GEAR_MAX, Rect2(at + Vector2(0, 130), Vector2(width, 5)), Color("e0c27c") if _shown["gear"] > GameSettings.RPG_GEAR_WORN else Color("f07a5a"))


func _stat(title: String, number: String, which: int, colour := RpgUi.PAPER) -> void:
	var at := Vector2(326 + (which % 3) * 174, 336 + floori(which / 3.0) * 57)
	_words(title, at, 18, RpgUi.SKY)
	_words(number, at + Vector2(0, 32), 31, colour)


func _line(y: float) -> void:
	draw_line(Vector2(322, y), Vector2(822, y), Color(RpgUi.COPPER, 0.55), 1.5)
	_diamond(Vector2(572, y), 5, RpgUi.COPPER)

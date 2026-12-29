extends Control
## The Tower's Modules screen: the four slots on the left, the modules you have
## of that kind in the middle, and the one you picked on the right. What the
## modules do is in tower_modules.gd. tower_game.gd makes this and shows it in
## its MODULES state; `game` is that screen, which also lends its button and
## box looks.

const LEFT_WIDTH := 372.0
const MIDDLE := 408.0
const MIDDLE_WIDTH := 396.0
const RIGHT := 820.0
const RIGHT_WIDTH := 440.0
const TOP := 104.0
const AUTO_TIME := 0.08 # seconds between automatic rerolls

var game: Control
var modules: TowerModules

var kind := "cannon" # the kind that's open...
var slot := "cannon" # ...and which of its slots: the main one or the assist one
var assist := false
var picked := 0 # uid of the module on the right
var money := {} # coins, gems, stones... -> its label
var message: Label
var draw_one: Button
var draw_ten: Button
var set_button: Button
var ban_button: Button
var slot_buttons := {} # kind -> its button
var assist_button: Button
var assist_row: Control
var assist_parts := {} # main, sub and unique -> its button
var level_button: Button
var far_button: Button
var restore_button: Button
var list_heading: Label
var list: VBoxContainer
var shatter_commons: Button
var details: VBoxContainer
var title: Label
var about: Label
var sub_buttons: Array[Button] = []
var equip_button: Button
var keep_button: Button
var merge_button: Button
var shatter_button: Button
var unmerge_button: Button
var reroll_button: Button
var auto_button: Button
var auto_effect: OptionButton
var auto_tier: OptionButton
var ask_box: Control
var ban_box: Control
var ban_grid: GridContainer
var found_box: Control

var _agreed := Callable() # what the "Are you sure?" box does
var _auto := false
var _auto_wait := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modules = game.progress.modules
	_build()


func open() -> void:
	_auto = false
	for box: Control in [ask_box, ban_box, found_box]:
		box.hide()
	message.text = game.progress.modules_stuck()
	_choose_kind(kind)
	(draw_one if modules.items.is_empty() else slot_buttons[kind]).grab_focus.call_deferred()


## Esc: closes a box first. False when there was nothing to close.
func close_box() -> bool:
	for box: Control in [ask_box, ban_box, found_box]:
		if box.visible:
			box.hide()
			slot_buttons[kind].grab_focus.call_deferred()
			return true
	return false


func _process(delta: float) -> void:
	if not _auto or not is_visible_in_tree():
		return
	_auto_wait -= delta
	if _auto_wait > 0.0:
		return
	_auto_wait = AUTO_TIME
	var item := modules.find(picked)
	if item.is_empty() or not modules.reroll(item):
		_stop_auto("Out of reroll shards.")
	elif modules.has_sub(item, _wanted_effect(), auto_tier.selected):
		Sound.play("away_fanfare")
		_stop_auto("Found it!")
	refresh()


func _stop_auto(text: String) -> void:
	_auto = false
	message.text = text
	game.progress.save()


# --- Pressing things ---

func _choose_kind(new_kind: String) -> void:
	_auto = false
	kind = new_kind
	assist = assist and game.progress.assists_open()
	slot = kind + (TowerModules.ASSIST if assist else "")
	var here := modules.find(picked)
	if here.is_empty() or modules.kind_of(here) != kind:
		picked = modules.equipped[slot]
	auto_effect.clear()
	auto_effect.add_item("Any effect")
	for id: String in GameSettings.TOWER_MODULE_EFFECTS[kind]:
		auto_effect.add_item(GameSettings.TOWER_MODULE_EFFECTS[kind][id]["name"])
	refresh()


func _pick(uid: int) -> void:
	_auto = false
	picked = uid
	refresh()


func _draw_modules(count: int) -> void:
	if modules.is_full(count):
		message.text = "There's only room for %d modules. Shatter or merge some first." % GameSettings.TOWER_MODULE_LIMIT
		return
	var found: Array[Dictionary] = game.progress.draw_modules(count)
	if found.is_empty():
		message.text = "You need %d gems, or tickets, for that." % modules.draw_cost(count)
		return
	Sound.play("away_fanfare")
	var row: GridContainer = found_box.get_node("%Text").get_parent().get_node("Found")
	for old in row.get_children():
		row.remove_child(old)
		old.queue_free()
	row.columns = mini(5, found.size())
	for item in found:
		var info := _item_button(item, func() -> void: _see(item))
		info.custom_minimum_size = Vector2(180, 78)
		row.add_child(info)
	found_box.get_node("%Text").text = "An epic is certain within %d more draws." % (GameSettings.TOWER_MODULE_PITY - modules.since_epic)
	refresh()
	found_box.show()
	found_box.get_node("%Close").grab_focus.call_deferred()


## From the box of what was just drawn: closes it and picks that one.
func _see(item: Dictionary) -> void:
	found_box.hide()
	picked = item["uid"]
	_choose_kind(modules.kind_of(item))
	slot_buttons[kind].grab_focus.call_deferred()


func _toggle_assist() -> void:
	assist = not assist
	picked = 0
	message.text = "A second module of each kind, at a share of its strength, with a different name." if assist else ""
	_choose_kind(kind)


func _improve(part: String) -> void:
	if game.progress.buy_assist(kind, part):
		Sound.play("away_fanfare")
		message.text = ""
	else:
		message.text = "You need more stones for that."
	refresh()


func _level(far: bool) -> void:
	if assist and modules.assists[kind]["open"] == 0:
		_improve("open")
		return
	var levels: int = game.progress.level_slot_far(slot) if far else int(game.progress.level_slot(slot))
	if levels > 0:
		Sound.play("upgrade_ding")
		message.text = "%s slot is now level %d." % [GameSettings.TOWER_MODULE_KINDS[kind]["name"], modules.levels[slot]]
	else:
		message.text = "You need more shards or coins for that."
	refresh()


func _ask_restore() -> void:
	_ask("Restore this slot?", "The %s slot goes back to level 0. You get back\n%s shards and %s coins, all it has cost." % [GameSettings.TOWER_MODULE_KINDS[kind]["name"], GameSettings.format_number(modules.spent[slot][0]), GameSettings.format_number(modules.spent[slot][1])],
		func() -> void: game.progress.restore_slot(slot))


func _equip() -> void:
	message.text = game.progress.modules_stuck()
	if message.text == "":
		message.text = modules.equip(picked, slot)
		game.progress.save()
	refresh()


func _keep() -> void:
	var item := modules.find(picked)
	item["kept"] = not item["kept"]
	game.progress.save()
	refresh()


func _ask_merge() -> void:
	var item := modules.find(picked)
	var recipe := modules.recipe(item)
	if not modules.can_merge(item):
		message.text = "This takes %s. Favourites and modules in use don't count." % _recipe_text(item, recipe)
		return
	var uses := ", ".join(modules.materials(item).map(func(other: Dictionary) -> String: return "%s (%s)" % [modules.title(other), GameSettings.TOWER_MODULE_RARITIES[other["rarity"]]["name"]]))
	_ask("Merge into %s?" % GameSettings.TOWER_MODULE_RARITIES[item["rarity"] + 1]["name"], "%s becomes %s.\nThis uses up: %s." % [modules.title(item), GameSettings.TOWER_MODULE_RARITIES[item["rarity"] + 1]["name"], uses],
		func() -> void: modules.merge(item))


func _recipe_text(item: Dictionary, recipe: Array) -> String:
	return "%d more %s %s" % [recipe[0], GameSettings.TOWER_MODULE_RARITIES[recipe[1]]["name"], modules.title(item) if recipe[2] == "same" else "%s module%s" % [GameSettings.TOWER_MODULE_KINDS[kind]["name"], "" if recipe[0] == 1 else "s"]]


func _ask_shatter() -> void:
	var item := modules.find(picked)
	_ask("Shatter it?", "%s is gone for good.\nYou get %d %s shards." % [modules.title(item), modules.shatter_value(item), GameSettings.TOWER_MODULE_KINDS[kind]["name"]],
		func() -> void: modules.shatter(item))


func _ask_shatter_commons() -> void:
	_ask("Shatter every common?", "All common modules, of every kind, turn into shards.\nFavourites and ones in use stay.", func() -> void: modules.shatter_commons())


func _ask_unmerge() -> void:
	var item := modules.find(picked)
	var gives: Dictionary = GameSettings.TOWER_UNMERGES[item["rarity"]]
	var back := "%d shards" % modules.unmerge_shards(item) if gives.has("shards") else "%d %s" % [gives["copies"], GameSettings.TOWER_MODULE_RARITIES[gives["rarity"]]["name"]]
	_ask("Undo this merge?", "It costs %d gems. It goes back to %s and you get %s,\nwith new sub-effects." % [GameSettings.TOWER_UNMERGE_GEMS, GameSettings.TOWER_MODULE_RARITIES[item["rarity"] - 1]["name"], back],
		func() -> void:
			if not game.progress.unmerge(item):
				message.text = "You need %d gems, and room for what comes back." % GameSettings.TOWER_UNMERGE_GEMS)


func _ask(heading: String, text: String, action: Callable) -> void:
	_agreed = action
	ask_box.get_node("%Text").text = text
	ask_box.get_node("%Text").get_parent().get_child(0).text = heading
	ask_box.show()
	ask_box.get_node("%Cancel").grab_focus.call_deferred()


func _agree() -> void:
	ask_box.hide()
	message.text = ""
	_agreed.call()
	game.progress.save()
	Sound.play("away_fanfare")
	refresh()
	slot_buttons[kind].grab_focus.call_deferred()


func _lock(index: int) -> void:
	_auto = false
	modules.toggle_lock(modules.find(picked), index)
	game.progress.save()
	refresh()


func _reroll() -> void:
	_auto = false
	if modules.reroll(modules.find(picked)):
		message.text = ""
		game.progress.save()
	else:
		message.text = "You need more reroll shards, and a sub-effect that isn't locked."
	refresh()


func _wanted_effect() -> String:
	return "" if auto_effect.selected <= 0 else GameSettings.TOWER_MODULE_EFFECTS[kind].keys()[auto_effect.selected - 1]


func _toggle_auto() -> void:
	if _auto:
		_stop_auto("Stopped.")
	elif auto_effect.selected > 0 and GameSettings.TOWER_MODULE_EFFECTS[kind][_wanted_effect()]["values"][auto_tier.selected] == 0:
		message.text = "%s is never %s." % [auto_effect.get_item_text(auto_effect.selected), auto_tier.get_item_text(auto_tier.selected)]
	else:
		_auto = modules.can_reroll(modules.find(picked))
		message.text = "Rerolling..." if _auto else "You need more reroll shards, and a sub-effect that isn't locked."
	refresh()


func _next_set() -> void:
	message.text = game.progress.modules_stuck()
	if message.text == "":
		modules.use_set((modules.set_now + 1) % modules.sets.size())
		game.progress.save()
		picked = modules.equipped[slot]
	refresh()


func _open_bans() -> void:
	for old in ban_grid.get_children():
		ban_grid.remove_child(old)
		old.queue_free()
	for id: String in GameSettings.TOWER_MODULE_EFFECTS[kind]:
		var button: Button = game._small_button("", "", _ban.bind(id), id.validate_node_name())
		button.add_theme_font_size_override("font_size", 16)
		button.custom_minimum_size = Vector2(250, 38)
		button.set_meta("effect", id)
		ban_grid.add_child(button)
	_refresh_bans()
	ban_box.show()
	ban_box.get_node("%Close").grab_focus.call_deferred()


func _ban(id: String) -> void:
	modules.toggle_ban(kind, id)
	game.progress.save()
	_refresh_bans()


func _refresh_bans() -> void:
	ban_box.get_node("%Text").text = "Rerolls of %s modules never give a banned one. %d of %d used." % [GameSettings.TOWER_MODULE_KINDS[kind]["name"], modules.bans[kind].size(), game.progress.labs["ban_" + kind]]
	for button: Button in ban_grid.get_children():
		var banned: bool = modules.bans[kind].has(button.get_meta("effect"))
		button.text = GameSettings.TOWER_MODULE_EFFECTS[kind][button.get_meta("effect")]["name"] + ("  (banned)" if banned else "")
		button.add_theme_color_override("font_color", Color("ff7a9a") if banned else Color.WHITE)


# --- What it shows ---

func refresh() -> void:
	var progress: TowerProgress = game.progress
	money["coin"].text = GameSettings.format_number(progress.coins)
	money["gem"].text = GameSettings.format_number(progress.gems)
	money["reroll"].text = GameSettings.format_number(modules.rerolls)
	money["ticket"].text = str(modules.tickets)
	draw_one.text = "Draw 1: %s" % _draw_price(1)
	draw_ten.text = "Draw 10: %s" % _draw_price(10)
	set_button.visible = progress.labs["presets"] > 0
	set_button.text = "Set %d of %d" % [modules.set_now + 1, modules.sets.size()]
	ban_button.visible = progress.labs["ban_" + kind] > 0
	for each: String in slot_buttons:
		_refresh_slot(slot_buttons[each], each)
	var cost := modules.level_cost(slot)
	level_button.text = "Top level" if cost.is_empty() else "Level up: %s shards, %s coins" % [GameSettings.format_number(cost[0]), GameSettings.format_number(cost[1])]
	assist_button.visible = progress.assists_open()
	assist_button.text = "Showing: assist slots" if assist else "Showing: main slots"
	money["stone"].text = GameSettings.format_number(progress.stones)
	var closed: bool = assist and modules.assists[kind]["open"] == 0
	assist_row.visible = assist and not closed
	for part: String in assist_parts:
		var price := modules.assist_cost(kind, part)
		var now := GameSettings.TOWER_SUB_TIERS[modules.assists[kind]["unique"] + 2][0] as String if part == "unique" else "%d%%" % roundi(modules.assist_share(kind, part) * 100.0)
		assist_parts[part].text = "%s: %s\n%s" % [{"main": "Main", "sub": "Subs", "unique": "Unique"}[part], now, "Top" if price < 0 else "%d stones" % price]
	if closed:
		level_button.text = "Open this slot: %s stones" % GameSettings.format_number(GameSettings.TOWER_ASSIST_STONES)
	far_button.visible = not closed
	restore_button.get_parent().visible = not closed
	level_button.modulate.a = 1.0 if progress.can_level_slot(slot) or (closed and progress.stones >= GameSettings.TOWER_ASSIST_STONES) else 0.5
	far_button.modulate.a = level_button.modulate.a
	restore_button.modulate.a = 1.0 if modules.levels[slot] > 0 else 0.5
	_refresh_list()
	_refresh_details()


func _draw_price(count: int) -> String:
	var cost := modules.draw_cost(count)
	return "%d tickets" % count if cost == 0 and count > 1 else "1 ticket" if cost == 0 else "%d gems" % cost


func _refresh_slot(button: Button, each: String) -> void:
	var info: Dictionary = GameSettings.TOWER_MODULE_KINDS[each]
	var each_slot := each + (TowerModules.ASSIST if assist else "")
	var item := modules.find(modules.equipped[each_slot])
	var lines := "%s   ·   level %d   ·   %s shards\n" % ["%s assist" % info["name"] if assist else info["name"], modules.levels[each_slot], GameSettings.format_number(modules.shards[each])]
	if item.is_empty():
		lines += "Not open yet\n" if assist and modules.assists[each]["open"] == 0 else "Empty\n"
	else:
		lines += "%s (%s)\n%s ×%.3f" % [modules.title(item), GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]["name"], info["main_name"], modules.main_effect(item)]
	button.text = lines
	for look in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(look, game._box(game.CARD.lerp(info["colour"], (0.35 if each == kind else 0.05) + (0.1 if look == "hover" else 0.0)), info["colour"]))


func _refresh_list() -> void:
	var here := modules.items.filter(func(item: Dictionary) -> bool: return modules.kind_of(item) == kind)
	here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["rarity"] != b["rarity"]:
			return a["rarity"] > b["rarity"]
		return a["id"] < b["id"] if a["id"] != b["id"] else a["uid"] < b["uid"])
	list_heading.text = "%s modules: %d   ·   %d of %d in all" % [GameSettings.TOWER_MODULE_KINDS[kind]["name"], here.size(), modules.items.size(), GameSettings.TOWER_MODULE_LIMIT]
	shatter_commons.modulate.a = 1.0 if modules.items.any(func(item: Dictionary) -> bool: return item["rarity"] == 0) else 0.5
	var shown := str(here.map(func(item: Dictionary) -> Array: return [item["uid"], item["rarity"], item["kept"], modules.is_used(item), item["uid"] == picked]))
	if list.get_meta("shown", "") == shown:
		return # leaves the buttons, and which one has the focus, alone
	list.set_meta("shown", shown)
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var had: int = focused.get_meta("uid", 0) if focused != null and focused.get_parent() == list else 0
	for old in list.get_children():
		list.remove_child(old)
		old.queue_free()
	for item: Dictionary in here:
		var button := _item_button(item, _pick.bind(item["uid"]))
		button.custom_minimum_size = Vector2(MIDDLE_WIDTH - 16, 56)
		button.set_meta("uid", item["uid"])
		list.add_child(button)
		if item["uid"] == had:
			button.grab_focus.call_deferred()


func _item_button(item: Dictionary, action: Callable) -> Button:
	var rarity: Dictionary = GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]
	var marks := ""
	if modules.equipped.values().has(item["uid"]):
		marks += "   ·   equipped"
	elif modules.is_used(item):
		marks += "   ·   in a set"
	if item["kept"]:
		marks += "   ·   favourite"
	var button: Button = game._small_button("%s\n%s%s" % [modules.title(item), rarity["name"], marks], modules.unique_text(item), action, "Module%d" % item["uid"])
	button.add_theme_font_size_override("font_size", 16)
	for look in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(look, game._box(game.CARD.lerp(rarity["colour"], (0.4 if item["uid"] == picked else 0.12) + (0.1 if look == "hover" else 0.0)), rarity["colour"], 4))
	return button


func _refresh_details() -> void:
	var item := modules.find(picked)
	details.visible = not item.is_empty()
	if item.is_empty():
		return
	modules.fill(item) # its slot may have gone up
	var rarity: Dictionary = GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]
	title.text = "%s   ·   %s" % [modules.title(item), rarity["name"]]
	title.add_theme_color_override("font_color", rarity["colour"])
	about.text = "%s ×%.3f at level %d" % [GameSettings.TOWER_MODULE_KINDS[kind]["main_name"], modules.main_effect(item), modules.level_of(item)]
	if modules.levels[slot] > rarity["level"]:
		about.text += " (%s modules stop there)" % rarity["name"]
	if modules.unique_text(item) != "":
		about.text += "\n" + modules.unique_text(item)
	for i in sub_buttons.size():
		var button := sub_buttons[i]
		button.visible = i < rarity["subs"]
		if i < item["subs"].size() and i < modules.subs_open(item):
			var sub: Array = item["subs"][i]
			button.text = "%s   (%s)%s" % [modules.sub_text(kind, sub), GameSettings.TOWER_SUB_TIERS[sub[1]][0], "   ·   locked" if item["locks"].has(i) else ""]
			button.add_theme_color_override("font_color", GameSettings.TOWER_MODULE_RARITIES[[0, 1, 3, 5, 7, 9][sub[1]]]["colour"])
			button.mouse_filter = Control.MOUSE_FILTER_STOP
			button.focus_mode = Control.FOCUS_ALL
		else:
			button.text = "Opens at slot level %d" % GameSettings.TOWER_SUB_LEVELS[maxi(0, i - (1 if GameSettings.TOWER_MODULES[item["id"]]["rarity"] == "common" else 2))]
			button.add_theme_color_override("font_color", game.GREY)
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.focus_mode = Control.FOCUS_NONE
	equip_button.text = "Take off" if modules.equipped[slot] == picked else "Equip"
	keep_button.text = "Unfavourite" if item["kept"] else "Favourite"
	var recipe := modules.recipe(item)
	merge_button.visible = not recipe.is_empty()
	if not recipe.is_empty():
		merge_button.text = "Merge: needs %s" % _recipe_text(item, recipe)
		merge_button.modulate.a = 1.0 if modules.can_merge(item) else 0.5
	shatter_button.visible = modules.shatter_value(item) > 0
	shatter_button.text = "Shatter: %d shards" % modules.shatter_value(item)
	unmerge_button.visible = modules.can_unmerge(item)
	reroll_button.text = "Reroll: %s shards" % GameSettings.format_number(modules.reroll_cost(item))
	reroll_button.modulate.a = 1.0 if modules.can_reroll(item) else 0.5
	auto_button.text = "Stop" if _auto else "Auto until"
	if auto_tier.item_count != modules.tier_of(item) + 1:
		auto_tier.clear()
		for i in modules.tier_of(item) + 1:
			auto_tier.add_item(GameSettings.TOWER_SUB_TIERS[i][0])
		auto_tier.select(modules.tier_of(item))


# --- Building it ---

func _build() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 12)
	bar.size = Vector2(1240, 48)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	bar.add_child(game._label("Modules", 34, game.GOLD))
	for part: Array in [["coin", game.GOLD], ["gem", game.GEM], ["ticket", Color("ffb36b")], ["reroll", game.LAB_COLOUR], ["stone", game.STONE]]:
		var icon := TowerIcon.new(part[0], part[1], 28)
		icon.tooltip_text = {"coin": "Coins", "gem": "Gems", "ticket": "Tickets, for drawing modules", "reroll": "Reroll shards, from Overlords", "stone": "Stones"}[part[0]]
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		bar.add_child(icon)
		money[part[0]] = game._label("", 18, part[1])
		bar.add_child(money[part[0]])
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(space)
	draw_one = _button("", "Draw one module. Common %s%%, Rare %s%%, Epic %s%%." % GameSettings.TOWER_MODULE_CHANCES.values(), _draw_modules.bind(1), "Draw1")
	draw_ten = _button("", "Draw ten modules. At least one is Rare.", _draw_modules.bind(10), "Draw10")
	bar.add_child(draw_one)
	bar.add_child(draw_ten)
	bar.add_child(_button("Main menu", "", game._show_menu, "MainMenu"))
	message = game._label("", 17, game.SOFT)
	message.position = Vector2(MIDDLE, 66)
	message.size = Vector2(850, 30)
	add_child(message)

	assist_button = _button("", "Switch between your main and assist slots", _toggle_assist, "Assist")
	assist_button.position = Vector2(20, 60)
	assist_button.size = Vector2(LEFT_WIDTH, 38)
	add_child(assist_button)

	var left := _column(Vector2(20, TOP), LEFT_WIDTH, self)
	for each: String in TowerModules.KINDS:
		var button := _button("", "", _choose_kind.bind(each), each.to_pascal_case())
		button.custom_minimum_size = Vector2(LEFT_WIDTH, 92)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		slot_buttons[each] = button
		left.add_child(button)
	level_button = _button("", "Raises this slot. Its levels stay when you change module.", _level.bind(false), "LevelUp")
	far_button = _button("Level to the next sub-effect", "Goes on until the next sub-effect opens, or you run out", _level.bind(true), "LevelFar")
	restore_button = _button("Restore", "Back to level 0. You get all the shards and coins back.", _ask_restore, "Restore")
	ban_button = _button("Ban effects", "Choose sub-effects that rerolls never give", _open_bans, "Bans")
	left.add_child(level_button)
	left.add_child(far_button)
	left.add_child(_row([restore_button, ban_button]))
	for part: Array in [["main", "How much of its main effect the assist module gives"], ["sub", "How much of its sub-effects the assist module gives. Whole things like orbs are rounded down."], ["unique", "The best its unique effect can be"]]:
		assist_parts[part[0]] = _button("", part[1], _improve.bind(part[0]), "Assist" + String(part[0]).to_pascal_case())
		assist_parts[part[0]].add_theme_font_size_override("font_size", 14)
	assist_row = _row(assist_parts.values())
	left.add_child(assist_row)

	var middle := _column(Vector2(MIDDLE, TOP), MIDDLE_WIDTH, self)
	list_heading = game._label("", 17, game.SOFT)
	middle.add_child(list_heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(MIDDLE_WIDTH, 492)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	middle.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	shatter_commons = _button("Shatter all commons", "Turns them into shards", _ask_shatter_commons, "ShatterCommons")
	set_button = _button("", "Switch to your other set of equipped modules", _next_set, "ModuleSet")
	middle.add_child(_row([shatter_commons, set_button]))

	details = _column(Vector2(RIGHT, TOP), RIGHT_WIDTH, self)
	title = game._label("", 22, Color.WHITE)
	details.add_child(title)
	about = game._label("", 16, game.SOFT)
	about.custom_minimum_size = Vector2(RIGHT_WIDTH, 0)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(about)
	for i in GameSettings.TOWER_MODULE_RARITIES.back()["subs"]:
		var button := _button("", "Lock it, so a reroll leaves it alone. Each lock makes rerolls cost more.", _lock.bind(i), "Sub%d" % (i + 1))
		button.custom_minimum_size = Vector2(RIGHT_WIDTH, 28)
		button.add_theme_font_size_override("font_size", 15)
		for look in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(look, game._box(game.CARD.lightened(0.12 if look == "hover" else 0.0), game.DIM_EDGE, 3))
		sub_buttons.append(button)
		details.add_child(button)
	reroll_button = _button("", "New sub-effects in place of the ones that aren't locked, for reroll shards", _reroll, "Reroll")
	auto_button = _button("", "Rerolls until you get what's picked beside this, or run out", _toggle_auto, "AutoReroll")
	auto_effect = OptionButton.new()
	auto_tier = OptionButton.new()
	for options: OptionButton in [auto_effect, auto_tier]:
		options.custom_minimum_size = Vector2(0, 38)
		options.fit_to_longest_item = false
		options.clip_text = true
		options.add_theme_font_size_override("font_size", 15)
		options.add_theme_stylebox_override("normal", game._box(game.CARD, game.DIM_EDGE, 6))
		options.add_theme_stylebox_override("hover", game._box(game.CARD.lightened(0.1), game.SOFT, 6))
		options.add_theme_stylebox_override("pressed", game._box(game.CARD.darkened(0.2), game.SOFT, 6))
	details.add_child(_row([reroll_button, auto_button]))
	details.add_child(_row([auto_effect, auto_tier]))
	equip_button = _button("", "", _equip, "Equip")
	keep_button = _button("", "Favourites are never shattered or used up by a merge", _keep, "Favourite")
	details.add_child(_row([equip_button, keep_button]))
	merge_button = _button("", "Makes it a rarity higher", _ask_merge, "Merge")
	merge_button.add_theme_font_size_override("font_size", 14)
	details.add_child(merge_button)
	shatter_button = _button("", "Breaks it up for shards", _ask_shatter, "Shatter")
	unmerge_button = _button("Unmerge", "Undoes its last merge", _ask_unmerge, "Unmerge")
	details.add_child(_row([shatter_button, unmerge_button]))

	ask_box = game._make_popup("Sure?", "", [["Go ahead", _agree], ["Cancel", close_box]])
	ban_box = game._make_popup("Ban effects", "", [["Close", close_box]])
	found_box = game._make_popup("You found", "", [["Close", close_box]])
	for box: Control in [ask_box, ban_box, found_box]:
		add_child(box)
		box.get_node("%Text").add_theme_font_size_override("font_size", 18)
	ban_grid = GridContainer.new()
	ban_grid.columns = 3
	ban_box.get_node("%Text").add_sibling(ban_grid)
	var found := GridContainer.new()
	found.name = "Found"
	found.add_theme_constant_override("h_separation", 8)
	found.add_theme_constant_override("v_separation", 8)
	found.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	found_box.get_node("%Text").add_sibling(found)


func _column(at: Vector2, width: float, parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.position = at
	column.size = Vector2(width, 0)
	column.add_theme_constant_override("separation", 7)
	parent.add_child(column)
	return column


func _row(parts: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for part: Control in parts:
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(part)
	return row


func _button(text: String, tip: String, action: Callable, called: String) -> Button:
	var button: Button = game._small_button(text, tip, action, called)
	button.custom_minimum_size = Vector2(0, 40)
	button.add_theme_font_size_override("font_size", 16)
	return button

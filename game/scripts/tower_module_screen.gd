extends Control
## The Tower's Modules screen: drawing modules, the four slots, and the modules
## you have of the kind that's picked. Pressing a module opens a box with
## everything about it. What the modules do is in tower_modules.gd.
## tower_game.gd makes this and shows it in its MODULES state; `game` is that
## screen, which also lends its button and box looks.

const AUTO_TIME := 0.08 # seconds between automatic rerolls
const WIDE := 456.0 # the inside of the box about a module

var game: Control
var modules: TowerModules

var kind := "cannon" # the kind that's open...
var slot := "cannon" # ...and which of its slots: the main one or the assist one
var assist := false
var picked := 0 # uid of the module in the box
var header: Dictionary
var money := {} # tickets and reroll shards -> its label
var message: Label
var details_note: Label # the same words, on the box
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
var list: GridContainer
var details_box: Control
var locked_note: Label # before modules are open
var body: Control
var shatter_commons: Button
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
	for box: Control in boxes():
		box.hide()
	locked_note.visible = not modules.opened
	body.visible = modules.opened
	message.text = game.progress.modules_stuck()
	_choose_kind(kind)
	(game.nav_buttons["Modules"] if not modules.opened else draw_one if modules.items.is_empty() else slot_buttons[kind]).grab_focus.call_deferred()


## Esc: closes a box first. False when there was nothing to close.
func close_box() -> bool:
	for box: Control in boxes():
		if box.visible:
			box.hide()
			_auto = false
			(equip_button if details_box.visible else slot_buttons[kind]).grab_focus.call_deferred()
			return true
	return false


## The boxes that open over the screen, the front one first.
func boxes() -> Array[Control]:
	return [ask_box, ban_box, found_box, details_box]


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
	message.text = ""
	refresh()
	details_box.show()
	equip_button.grab_focus.call_deferred()


## The i on a slot, or Y or T: what that kind of module does.
func _about_slot(each: String) -> void:
	var info: Dictionary = GameSettings.TOWER_MODULE_KINDS[each]
	var each_slot := each + (TowerModules.ASSIST if assist else "")
	var item := modules.find(modules.equipped[each_slot])
	var facts := [["Module", "Empty" if item.is_empty() else modules.title(item)], ["Slot level", str(modules.levels[each_slot])]]
	if not item.is_empty():
		facts.append([info["main_name"], "×%.3f" % modules.main_effect(item)])
	game.tip_box.open({"small": "ASSIST SLOT" if assist else "MODULE SLOT", "title": info["name"], "text": info["tip"] + " A higher slot level makes the module in it stronger.", "facts": facts}, slot_buttons[each])


func _draw_modules(count: int) -> void:
	if modules.is_full(count):
		message.text = "There's only room for %d modules. Shatter or merge some first." % GameSettings.TOWER_MODULE_LIMIT
		return
	game.spend("gems", modules.draw_cost(count), _draw_now.bind(count))


func _draw_now(count: int) -> void:
	var found: Array[Dictionary] = game.progress.draw_modules(count)
	if found.is_empty():
		message.text = "You need %d gems, or tickets, for that." % modules.draw_cost(count)
		return
	Sound.play("away_fanfare")
	var row: GridContainer = found_box.get_node("%Text").get_parent().get_node("Found")
	for old in row.get_children():
		row.remove_child(old)
		old.queue_free()
	row.columns = mini(2, found.size())
	for item in found:
		var info := _item_button(item, func() -> void: _see(item))
		info.custom_minimum_size = Vector2(216, 74)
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
	_pick(picked)


func _toggle_assist() -> void:
	assist = not assist
	picked = 0
	message.text = "A second module of each kind, at a share of its strength, with a different name." if assist else ""
	_choose_kind(kind)


func _improve(part: String) -> void:
	game.spend("stones", modules.assist_cost(kind, part), _improve_now.bind(kind, part))


func _improve_now(on: String, part: String) -> void:
	if game.progress.buy_assist(on, part):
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
		Sound.play("tower_select")
		message.text = "%s slot is now level %d." % [GameSettings.TOWER_MODULE_KINDS[kind]["name"], modules.levels[slot]]
	else:
		message.text = "You need more shards or coins for that."
	refresh()


func _ask_restore() -> void:
	_ask("Restore this slot?", "The %s slot goes back to level 0. You get back\n%s shards and %s coins, all it has cost." % [GameSettings.TOWER_MODULE_KINDS[kind]["name"], GameSettings.tower_number(modules.spent[slot][0]), GameSettings.tower_number(modules.spent[slot][1])],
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
		func() -> void:
			if modules.merge(item):
				game.progress.count_missions({"merge": 1}))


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
	if modules.find(picked).is_empty():
		details_box.hide()
	(equip_button if details_box.visible else slot_buttons[kind]).grab_focus.call_deferred()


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
		button.custom_minimum_size = Vector2(216, 40)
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
	game.fill_header(header)
	money["reroll"].text = GameSettings.tower_number(modules.rerolls)
	money["ticket"].text = str(modules.tickets)
	details_note.text = message.text
	details_note.visible = message.text != ""
	message.visible = message.text != ""
	draw_one.text = "Draw 1\n%s" % _draw_price(1)
	draw_ten.text = "Draw 10\n%s" % _draw_price(10)
	set_button.visible = progress.labs["presets"] > 0
	set_button.text = "Set %d of %d" % [modules.set_now + 1, modules.sets.size()]
	ban_button.visible = progress.labs["ban_" + kind] > 0
	for each: String in slot_buttons:
		_refresh_slot(slot_buttons[each], each)
	var cost := modules.level_cost(slot)
	level_button.text = "Top level" if cost.is_empty() else "Level up\n%s shards, %s coins" % [GameSettings.tower_number(cost[0]), GameSettings.tower_number(cost[1])]
	assist_button.visible = progress.assists_open()
	assist_button.text = "Assist slots" if assist else "Main slots"
	var closed: bool = assist and modules.assists[kind]["open"] == 0
	assist_row.visible = assist and not closed
	for part: String in assist_parts:
		var price := modules.assist_cost(kind, part)
		var now := GameSettings.TOWER_SUB_TIERS[modules.assists[kind]["unique"] + 2][0] as String if part == "unique" else "%d%%" % roundi(modules.assist_share(kind, part) * 100.0)
		assist_parts[part].text = "%s: %s\n%s" % [{"main": "Main", "sub": "Subs", "unique": "Unique"}[part], now, "Top" if price < 0 else "%d stones" % price]
	if closed:
		level_button.text = "Open this slot\n%s stones" % GameSettings.tower_number(GameSettings.TOWER_ASSIST_STONES)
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
	var lines := "%s  ·  Lv. %d\n" % ["%s assist" % info["name"] if assist else info["name"], modules.levels[each_slot]]
	if item.is_empty():
		lines += "Not open yet" if assist and modules.assists[each]["open"] == 0 else "Empty"
	else:
		lines += "%s\n%s" % [modules.title(item), GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]["name"]]
	button.get_node("%Words").text = lines
	button.get_node("%Shards").text = "%s shards" % GameSettings.tower_number(modules.shards[each])
	button.get_node("%Icon").colour = info["colour"] if not item.is_empty() else info["colour"].darkened(0.45)
	button.tooltip_text = "" if item.is_empty() else "%s ×%.3f\n%s" % [info["main_name"], modules.main_effect(item), modules.unique_text(item)]
	var edge: Color = GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]["colour"] if not item.is_empty() else TowerUI.DARK_EDGE
	TowerUI.tile_if_new(button, TowerUI.TILE.lerp(info["colour"], 0.3) if each == kind else TowerUI.TILE.darkened(0.3), Color.WHITE if each == kind else edge)


func _refresh_list() -> void:
	var here := modules.items.filter(func(item: Dictionary) -> bool: return modules.kind_of(item) == kind)
	here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["rarity"] != b["rarity"]:
			return a["rarity"] > b["rarity"]
		return a["id"] < b["id"] if a["id"] != b["id"] else a["uid"] < b["uid"])
	list_heading.text = "%s MODULES: %d  ·  %d of %d in all" % [GameSettings.TOWER_MODULE_KINDS[kind]["name"].to_upper(), here.size(), modules.items.size(), GameSettings.TOWER_MODULE_LIMIT]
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
		button.custom_minimum_size = Vector2(game.TILE_WIDTH, 76)
		button.set_meta("uid", item["uid"])
		button.set_meta("about", _pick.bind(item["uid"]))
		list.add_child(button)
		if item["uid"] == had:
			button.grab_focus.call_deferred()


func _item_button(item: Dictionary, action: Callable) -> Button:
	var rarity: Dictionary = GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]
	var marks := ""
	if modules.equipped.values().has(item["uid"]):
		marks += "  ·  equipped"
	elif modules.is_used(item):
		marks += "  ·  in a set"
	if item["kept"]:
		marks += "  ·  favourite"
	var button: Button = game._small_button("%s\n%s%s" % [modules.title(item), rarity["name"], marks], modules.unique_text(item), action, "Module%d" % item["uid"])
	button.add_theme_font_size_override("font_size", 16)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	TowerUI.tile(button, TowerUI.TILE.lerp(rarity["colour"], 0.12), rarity["colour"], 5)
	return button


func _refresh_details() -> void:
	var item := modules.find(picked)
	if item.is_empty():
		details_box.hide()
		return
	modules.fill(item) # its slot may have gone up
	var rarity: Dictionary = GameSettings.TOWER_MODULE_RARITIES[item["rarity"]]
	title.text = "%s\n%s" % [modules.title(item), rarity["name"]]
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
			button.text = "%s   (%s)%s" % [modules.sub_text(kind, sub), GameSettings.TOWER_SUB_TIERS[sub[1]][0], "  ·  locked" if item["locks"].has(i) else ""]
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
	reroll_button.text = "Reroll: %s shards" % GameSettings.tower_number(modules.reroll_cost(item))
	reroll_button.modulate.a = 1.0 if modules.can_reroll(item) else 0.5
	auto_button.text = "Stop" if _auto else "Auto until"
	if auto_tier.item_count != modules.tier_of(item) + 1:
		auto_tier.clear()
		for i in modules.tier_of(item) + 1:
			auto_tier.add_item(GameSettings.TOWER_SUB_TIERS[i][0])
		auto_tier.select(modules.tier_of(item))


# --- Building it ---

func _build() -> void:
	header = game.make_header(self, "MODULES")
	for part: Array in [["ticket", Color("ffb36b"), "Tickets, for drawing modules"], ["reroll", game.LAB_COLOUR, "Reroll shards, from Overlords"]]:
		var pair: HBoxContainer = game._icon_label(part[0], part[1], 24, 19)
		pair.mouse_filter = Control.MOUSE_FILTER_STOP
		pair.tooltip_text = part[2]
		money[part[0]] = pair.get_child(1)
		header["row"].add_child(pair)

	locked_note = game._label("Modules open at wave %d on tier 2.\n\nThey're parts for the tower that make it stronger. You'll start with %d free tickets to draw some." % [GameSettings.TOWER_MODULE_WAVE, GameSettings.TOWER_MODULE_TICKETS], 20, game.SOFT)
	locked_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locked_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	TowerUI.fill(locked_note, 50, TowerUI.HEADER_HEIGHT, 50, TowerUI.NAV_HEIGHT)
	add_child(locked_note)

	var column: VBoxContainer = game.make_list(self)
	body = column.get_parent().get_parent()
	draw_one = _button("", "Draw one module. Common %s%%, Rare %s%%, Epic %s%%." % GameSettings.TOWER_MODULE_CHANCES.values(), _draw_modules.bind(1), "Draw1")
	draw_ten = _button("", "Draw ten modules. At least one is Rare.", _draw_modules.bind(10), "Draw10")
	for button: Button in [draw_one, draw_ten]:
		button.custom_minimum_size = Vector2(0, 58)
		TowerUI.neon(button, TowerUI.PINK)
	column.add_child(_row([draw_one, draw_ten]))
	message = game._label("", 15, game.SOFT)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(message)

	assist_button = _button("", "Switch between your main and assist slots", _toggle_assist, "Assist")
	column.add_child(assist_button)
	var slots: GridContainer = game._tile_grid()
	column.add_child(slots)
	for each: String in TowerModules.KINDS:
		slot_buttons[each] = _slot_button(each)
		var corner := Control.new() # the i, in the top right corner
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		corner.offset_left = -34
		corner.offset_bottom = 34
		slot_buttons[each].add_child(corner)
		TowerUI.put_on(game._name_button(corner, _about_slot.bind(each), slot_buttons[each]), TowerIcon.new("info", Color(1, 1, 1, 0.75), 18))
		slots.add_child(slot_buttons[each])
	level_button = _button("", "Raises this slot. Its levels stay when you change module.", _level.bind(false), "LevelUp")
	far_button = _button("Level to the\nnext sub-effect", "Goes on until the next sub-effect opens, or you run out", _level.bind(true), "LevelFar")
	for button: Button in [level_button, far_button]:
		button.custom_minimum_size = Vector2(0, 54)
	column.add_child(_row([level_button, far_button]))
	for part: Array in [["main", "How much of its main effect the assist module gives"], ["sub", "How much of its sub-effects the assist module gives. Whole things like orbs are rounded down."], ["unique", "The best its unique effect can be"]]:
		assist_parts[part[0]] = _button("", part[1], _improve.bind(part[0]), "Assist" + String(part[0]).to_pascal_case())
		assist_parts[part[0]].custom_minimum_size = Vector2(0, 54)
	assist_row = _row(assist_parts.values())
	column.add_child(assist_row)
	restore_button = _button("Restore", "Back to level 0. You get all the shards and coins back.", _ask_restore, "Restore")
	ban_button = _button("Ban effects", "Choose sub-effects that rerolls never give", _open_bans, "Bans")
	column.add_child(_row([restore_button, ban_button]))

	list_heading = game._label("", 18, Color.WHITE)
	list_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list_heading.custom_minimum_size = Vector2(0, 38)
	column.add_child(list_heading)
	shatter_commons = _button("Shatter all commons", "Turns them into shards", _ask_shatter_commons, "ShatterCommons")
	set_button = _button("", "Switch to your other set of equipped modules", _next_set, "ModuleSet")
	column.add_child(_row([shatter_commons, set_button]))
	list = game._tile_grid()
	column.add_child(list)

	_build_details()
	ask_box = game._make_popup("Sure?", "", [["Go ahead", _agree], ["Cancel", close_box]])
	ban_box = game._make_popup("Ban effects", "", [], close_box)
	found_box = game._make_popup("You found", "", [["Close", close_box]])
	for box: Control in [ban_box, found_box, ask_box]:
		add_child(box)
	ban_grid = GridContainer.new()
	ban_grid.columns = 2
	ban_box.get_node("%Text").add_sibling(ban_grid)
	var found := GridContainer.new()
	found.name = "Found"
	found.add_theme_constant_override("h_separation", 8)
	found.add_theme_constant_override("v_separation", 8)
	found.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	found_box.get_node("%Text").add_sibling(found)


## Everything about one module.
func _build_details() -> void:
	details_box = game._make_popup("", "", [], close_box)
	add_child(details_box)
	title = details_box.get_node("%Title")
	title.add_theme_font_size_override("font_size", 22)
	about = details_box.get_node("%Text")
	about.custom_minimum_size = Vector2(WIDE, 0)
	about.add_theme_font_size_override("font_size", 16)
	var details := about.get_parent()
	details.add_theme_constant_override("separation", 8)
	for i in GameSettings.TOWER_MODULE_RARITIES.back()["subs"]:
		var button := _button("", "Lock it, so a reroll leaves it alone. Each lock makes rerolls cost more.", _lock.bind(i), "Sub%d" % (i + 1))
		button.custom_minimum_size = Vector2(WIDE, 32)
		button.add_theme_font_size_override("font_size", 15)
		TowerUI.tile(button, TowerUI.TILE, TowerUI.CELL_EDGE, 3)
		sub_buttons.append(button)
		details.add_child(button)
	reroll_button = _button("", "New sub-effects in place of the ones that aren't locked, for reroll shards", _reroll, "Reroll")
	auto_button = _button("", "Rerolls until you get what's picked below, or run out", _toggle_auto, "AutoReroll")
	auto_effect = OptionButton.new()
	auto_tier = OptionButton.new()
	for options: OptionButton in [auto_effect, auto_tier]:
		options.custom_minimum_size = Vector2(0, 38)
		options.fit_to_longest_item = false
		options.clip_text = true
		options.add_theme_font_size_override("font_size", 15)
		TowerUI.tile(options, TowerUI.TILE, TowerUI.CELL_EDGE, 6)
	details.add_child(_row([reroll_button, auto_button]))
	details.add_child(_row([auto_effect, auto_tier]))
	equip_button = _button("", "", _equip, "Equip")
	keep_button = _button("", "Favourites are never shattered or used up by a merge", _keep, "Favourite")
	TowerUI.neon(equip_button, TowerUI.LIME)
	details.add_child(_row([equip_button, keep_button]))
	merge_button = _button("", "Makes it a rarity higher", _ask_merge, "Merge")
	details.add_child(merge_button)
	shatter_button = _button("", "Breaks it up for shards", _ask_shatter, "Shatter")
	unmerge_button = _button("Unmerge", "Undoes its last merge", _ask_unmerge, "Unmerge")
	for button: Button in [merge_button, shatter_button, unmerge_button]:
		TowerUI.neon(button, TowerUI.PURPLE)
	details.add_child(_row([shatter_button, unmerge_button]))
	details_note = game._label("", 15, game.GOLD)
	details_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(details_note)


## A slot: its picture in a frame, with what's in it beside that. Pressing the
## one that's already picked opens what's in it.
func _slot_button(each: String) -> Button:
	var button: Button = game._bare_button(func() -> void:
		var inside := modules.find(modules.equipped[each + (TowerModules.ASSIST if assist else "")])
		if each == kind and not inside.is_empty():
			_pick(inside["uid"])
		else:
			_choose_kind(each), each.to_pascal_case())
	button.custom_minimum_size = Vector2(game.TILE_WIDTH, 100)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	TowerUI.fill(row, 10, 6, 6, 6)
	button.add_child(row)
	var icon := TowerIcon.new(GameSettings.TOWER_MODULE_KINDS[each]["icon"], Color.WHITE, 54)
	icon.name = "Icon"
	row.add_child(icon)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	var words: Label = game._label("", 15, Color.WHITE)
	words.name = "Words"
	words.clip_text = true
	words.add_theme_constant_override("line_spacing", 0)
	column.add_child(words)
	var shards: Label = game._label("", 14, game.SOFT)
	shards.name = "Shards"
	column.add_child(shards)
	game._own(button, [icon, words, shards])
	return button


func _row(parts: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for part: Control in parts:
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(part)
	return row


func _button(text: String, tip: String, action: Callable, called: String) -> Button:
	var button: Button = game._small_button(text, tip, action, called)
	button.custom_minimum_size = Vector2(0, 42)
	button.add_theme_font_size_override("font_size", 16)
	button.clip_text = true
	return button

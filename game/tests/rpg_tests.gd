extends SceneTree
## Checks for game 7, Lanternmoor: the hero's numbers, saving, battles, the
## maps (can you reach everyone?), the story, then the real screen with key
## presses, and its box on the start menu.
## Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/rpg_tests.gd
## Prints PASS/FAIL lines and exits with code 1 on any failure.

const SAVE := "user://test_rpg_save.json"

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, what: String) -> void:
	if condition:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func wait_seconds(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await process_frame


func press(key: Key, seconds := 0.0) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
		if pressed:
			await wait_seconds(seconds)


func _run() -> void:
	var prefs: Node = root.get_node("Prefs")
	prefs.path = "user://test_settings.cfg"
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()
	_clear_saves()
	_hero_checks()
	_equipment_checks()
	_battle_checks()
	_balance_checks()
	_map_checks()
	_story_checks()
	await _screen_checks()
	await _menu_checks()
	await _start_menu_checks()
	_clear_saves()
	DirAccess.remove_absolute(prefs.path)
	print("\n", "ALL PASSED: " if failures == 0 else "SOME FAILED: ", failures, " failed")
	quit(1 if failures > 0 else 0)


func _clear_saves() -> void:
	DirAccess.remove_absolute(SAVE)
	for i in range(1, GameSettings.RPG_SAVE_FILES + 1):
		DirAccess.remove_absolute("%s_%d.json" % [SAVE.get_basename(), i])


func pad(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await process_frame


func click(at: Vector2) -> void:
	for step in 3:
		var event: InputEventMouse = InputEventMouseMotion.new() if step == 0 else InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		if step > 0:
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = step == 1
		root.push_input(event, true)
		await process_frame


func lit_text() -> String:
	var focused := root.gui_get_focus_owner()
	if focused is Button and focused.text == "" and focused.find_child("Name", true, false):
		return focused.find_child("Name", true, false).text
	return focused.text if focused is Button else str(focused.name) if focused else ""


func _equipment_checks() -> void:
	var hero := RpgHero.new()
	var start := hero.stats()
	check(start == {"attack": 14.0, "defence": 6.0, "agility": 8.0, "magic": 14.0, "magic_defence": 5.0}, "a new hero in her starting gear has the numbers she always had")
	check(not hero.equip("weapon", "moor_falchion") and not hero.equip("weapon", "wardens_leathers"), "she can't wear what she doesn't own, or armour as a weapon")
	hero.coins = 70
	check(hero.buy_equipment("moor_falchion") and hero.coins == 0 and not hero.buy_equipment("moor_falchion"), "equipment is bought once")
	check(hero.stats(hero.wearing_with("weapon", "moor_falchion"))["attack"] == 18.0 and hero.attack() == 14.0, "you can see what it would do before putting it on")
	check(hero.equip("weapon", "moor_falchion") and hero.attack() == 18.0 and hero.stats()["agility"] == 7.0, "then it does it")
	hero.owned.append_array(["ember_ring", "tusk_charm", "swift_ribbon", "iron_band"])
	hero.equip("charm1", "ember_ring")
	check(not hero.equip("charm2", "ember_ring") and not "ember_ring" in hero.fits("charm3"), "one ring can't be in two places")
	hero.equipped = hero.best_equipment()
	var worn := hero.equipped.values()
	check(worn.size() == 5 and "tusk_charm" in worn and "swift_ribbon" in worn and "ember_ring" in worn and not "iron_band" in worn, "Optimise picks the best three accessories")
	hero.playtime = 3725.0
	hero.save(SAVE)
	check(RpgHero.load_saved(SAVE).to_data() == hero.to_data(), "equipment and playtime are saved")
	# A save from before there was equipment.
	FileAccess.open(SAVE, FileAccess.WRITE).store_string('{"level":3,"xp":12,"coins":88,"hp":100,"mp":20,"tp":5,"gear":60,"items":{"tonic":1,"moonwater":0,"repair_kit":2},"quest":3,"kills":3,"map":"moor","x":960.0,"y":300.0}')
	hero = RpgHero.load_saved(SAVE)
	check(hero.level == 3 and hero.coins == 88 and hero.quest == RpgHero.Quest.BOSS and hero.equipped == GameSettings.RPG_START_EQUIPMENT and hero.owned.size() == 2, "a save from before equipment still loads, in the starting gear")
	hero = RpgHero.from_data({"owned": ["moor_falchion", "crown", 7], "equipped": {"weapon": "crown", "charm1": "ember_ring"}, "playtime": -5})
	check(hero.owned == ["moor_falchion"] and hero.equipped["weapon"] == "" and hero.equipped["charm1"] == "" and hero.playtime == 0.0, "made-up equipment in a save is ignored")
	DirAccess.remove_absolute(SAVE)

	hero = RpgHero.new()
	hero.hp = 20
	check(hero.can_cast("mend") and not hero.can_cast("flare") and hero.cast("mend") and hero.hp == 74 and hero.mp == 20, "Mend works outside battle")
	var dodged := 0
	hero.owned.append("swift_ribbon")
	hero.equip("charm1", "swift_ribbon")
	hero.level = 12 # agility 24, against 7
	for i in 400:
		hero.restore()
		dodged += int(RpgBattle.new(hero, "thornhide", i).act("attack").back()["kind"] == "dodge")
	check(dodged > 45 and dodged < 95, "agility dodges blows: 17 in 100 here (%d in 400)" % dodged)

	# The shops, and the mission log.
	hero = RpgHero.new()
	hero.coins = 500
	RpgStory.act("buy_wear:ember_ring", hero)
	check("ember_ring" in hero.owned and not RpgStory.act("wares:merchant", hero)["choices"].any(func(c: Array) -> bool: return c[1] == "buy_wear:ember_ring"), "what you've bought leaves the shelf")
	var counts := []
	for quest in RpgHero.Quest.values():
		hero.quest = quest
		var all := RpgStory.missions(hero)
		counts.append([all.filter(func(m: Dictionary) -> bool: return not m["done"]).size(), all.size()])
	check(counts == [[1, 1], [1, 2], [1, 2], [1, 3], [1, 3], [0, 3]], "the mission log follows the story %s" % [counts])
	hero.quest = RpgHero.Quest.BOSS_REPORT
	RpgStory.act("finish", hero)
	check("tusk_charm" in hero.owned, "beating Old Thornhide earns the Tusk Charm")


func _hero_checks() -> void:
	var hero := RpgHero.new()
	check(hero.hp == 120 and hero.mp == 30 and hero.gear == 100 and hero.tp == 0, "a new hero is at full health with sound gear")
	check(not hero.can_use("tonic") and not hero.use("tonic") and hero.items["tonic"] == 2, "a tonic isn't wasted at full health")
	hero.hp = 100
	check(hero.use("tonic") and hero.hp == 120 and hero.items["tonic"] == 1, "a tonic heals, but not past full")
	hero.coins = 12
	check(hero.buy("tonic") and hero.coins == 0 and not hero.buy("tonic"), "shopping takes coins, and stops when they run out")
	check(not hero.rest(), "the inn wants paying too")
	hero.hp = 5
	check(hero.add_xp(GameSettings.rpg_xp_needed(1)) == 1 and hero.level == 2 and hero.xp == 0 and hero.hp == hero.max_hp(), "enough XP is a new level, which heals")
	var strong := hero.attack()
	hero.gear = 30
	var worn := hero.attack()
	hero.gear = 0
	check(strong > worn and worn > hero.attack(), "worn gear hits softer, and broken gear softer still")
	hero.coins = 40
	check(hero.repair_cost() == 40 and hero.repair() and hero.gear == 100 and hero.coins == 0 and not hero.repair(), "the smith mends gear for coins")
	hero.coins = 55
	check(hero.knocked_out() == 5 and hero.coins == 50 and hero.hp == ceili(hero.max_hp() / 2.0), "being beaten costs a tenth of your coins and half your HP")

	hero.quest = RpgHero.Quest.HUNT
	hero.kills = 2
	hero.map = "moor"
	hero.place = Vector2(900, 300)
	hero.save(SAVE)
	check(RpgHero.load_saved(SAVE).to_data() == hero.to_data(), "saving and loading gives back the same hero")
	var odd := RpgHero.from_data({"level": -4, "hp": 9999, "gear": -7, "quest": 77, "items": "none", "map": "nowhere"})
	check(odd.level == 1 and odd.hp == 120 and odd.gear == 0 and odd.quest == RpgHero.Quest.DONE and odd.items["tonic"] == 0 and odd.map == "town", "a damaged save falls back to safe values")
	FileAccess.open(SAVE, FileAccess.WRITE).store_string("not a save")
	check(RpgHero.load_saved(SAVE) == null, "an unreadable save counts as no save")
	DirAccess.remove_absolute(SAVE)


func _battle_checks() -> void:
	var hero := RpgHero.new()
	var battle := RpgBattle.new(hero, "bogling", 1)
	var steps := battle.act("attack")
	check(steps.size() == 2 and battle.hp < 42 and hero.hp < 120 and hero.tp == GameSettings.RPG_TP_ATTACK + GameSettings.RPG_TP_HURT, "a turn is your blow, then the monster's, and both fill TP")
	check(hero.gear == 100 - GameSettings.RPG_WEAR_ATTACK - GameSettings.RPG_WEAR_HURT, "fighting wears gear")
	check(not battle.can("skill", "sunder") and battle.act("skill", "sunder").is_empty() and battle.turn == 1, "a skill you can't afford does nothing")
	hero.mp = 7
	check(not battle.can("skill", "flare"), "Lantern Flare needs 8 MP")
	hero.mp = 30
	var before := battle.hp
	battle.act("skill", "flare")
	check(before - battle.hp >= 27 or battle.hp == 0, "a bogling hates lantern light")
	while battle.state == RpgBattle.State.FIGHTING:
		battle.act("attack")
	check(battle.state == RpgBattle.State.WON and battle.act("attack").is_empty(), "the battle ends when the monster is beaten")

	# Guarding: the same hits, with and without.
	var taken := []
	for action in ["guard", "attack"]:
		var fighter := RpgHero.new()
		RpgBattle.new(fighter, "thornhide", 5).act(action)
		taken.append(120 - fighter.hp)
	check(taken[0] < taken[1] * 0.65, "guarding halves the hit (%d, not %d)" % taken)

	hero = RpgHero.new()
	hero.level = 9
	hero.restore()
	battle = RpgBattle.new(hero, "thornhide", 3)
	battle.act("guard")
	battle.act("guard")
	steps = battle.act("guard")
	check(battle.charging and steps.back()["kind"] == "warn", "Old Thornhide warns you on turn 3")
	steps = battle.act("guard")
	check(steps.back()["kind"] == "charge" and not battle.charging, "then charges")

	hero = RpgHero.new()
	hero.hp = 1
	battle = RpgBattle.new(hero, "gloomcap", 3)
	battle.act("attack")
	check(battle.state == RpgBattle.State.LOST and hero.hp == 0, "with no HP left, you lose")
	var ran := 0
	for i in 200:
		battle = RpgBattle.new(RpgHero.new(), "bogling", i)
		battle.act("run")
		ran += int(battle.state == RpgBattle.State.RAN)
	check(ran > 120 and ran < 160, "running works about 7 times in 10 (%d in 200)" % ran)


## A sensible player: heal when low, guard a charge, use light, then the sword.
func play_out(hero: RpgHero, foe: String, rng_seed: int) -> bool:
	var battle := RpgBattle.new(hero, foe, rng_seed)
	while battle.state == RpgBattle.State.FIGHTING:
		if battle.charging:
			battle.act("guard")
		elif hero.hp < hero.max_hp() * 0.4 and battle.can("item", "tonic"):
			battle.act("item", "tonic")
		elif hero.hp < hero.max_hp() * 0.4 and battle.can("skill", "mend"):
			battle.act("skill", "mend")
		elif battle.can("skill", "sunder"):
			battle.act("skill", "sunder")
		elif battle.can("skill", "flare") and hero.mp >= 18:
			battle.act("skill", "flare")
		else:
			battle.act("attack")
	return battle.state == RpgBattle.State.WON


func _balance_checks() -> void:
	var wins := {}
	for test: Array in [[1, "bogling"], [1, "gloomcap"], [1, "thornhide"], [3, "thornhide"], [4, "thornhide"], [5, "thornhide"]]:
		var won := 0
		for i in 200:
			var hero := RpgHero.new()
			hero.level = test[0]
			hero.restore()
			won += int(play_out(hero, test[1], i))
		wins["%s at level %d" % [test[1], test[0]]] = won / 2.0
	print("      wins out of 100: ", wins)
	check(wins["bogling at level 1"] >= 99 and wins["gloomcap at level 1"] >= 90, "a new hero can win the first fights")
	check(wins["thornhide at level 1"] <= 15 and wins["thornhide at level 5"] >= 85, "the boss needs a few levels first")


func _map_checks() -> void:
	var world: Node2D = load("res://scripts/rpg_world.gd").new()
	root.add_child(world)
	for map: String in RpgMaps.MAPS:
		world.open(map, Vector2.ZERO, true)
		var info: Dictionary = RpgMaps.MAPS[map]
		check(world.is_free(RpgMaps.pixels(info["start"])), "%s: the start is clear" % map)
		# Mark every 12-pixel point where her feet would touch something solid.
		var blocked := {}
		for wall: Rect2 in world.solids:
			var grown := Rect2(wall.position - Vector2(12, 0), wall.size + Vector2(24, 14))
			for x in range(floori(grown.position.x / 12.0), ceili(grown.end.x / 12.0) + 1):
				for y in range(floori(grown.position.y / 12.0), ceili(grown.end.y / 12.0) + 1):
					if grown.position.x < x * 12 and x * 12 < grown.end.x and grown.position.y < y * 12 and y * 12 < grown.end.y:
						blocked[Vector2i(x, y)] = true
		# Flood out from the start in those steps to find everywhere you can walk.
		var seen := {}
		var queue: Array[Vector2i] = [Vector2i(RpgMaps.pixels(info["start"]) / 12.0)]
		seen[queue[0]] = true
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			if info["exits"].any(func(e: Dictionary) -> bool: return RpgMaps.patch(e["patch"]).has_point(Vector2(at) * 12.0 / 48.0)):
				continue # she has left the map
			for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next: Vector2i = at + way
				if not seen.has(next) and not blocked.has(next) and absi(next.y) < 400 and absi(next.x) < 400:
					seen[next] = true
					queue.append(next)
		var size := RpgMaps.pixels(info["size"])
		var lost: Array = []
		for entry: Dictionary in info["people"] + info["spots"] + info["monsters"]:
			var spot := RpgMaps.pixels(entry["at"])
			# In reach, and the nearest thing from somewhere you can stand.
			if not seen.keys().any(func(p: Vector2i) -> bool: 
				world.hero_at = Vector2(p) * 12.0
				return world.hero_at.distance_to(spot) < GameSettings.RPG_REACH - 6 and (entry in info["monsters"] or world.nearest() == entry)):
				lost.append(entry["id"])
		check(lost.is_empty(), "%s: everyone and everything can be reached %s" % [map, lost])
		for exit: Dictionary in info["exits"]:
			var patch := RpgMaps.patch(exit["patch"])
			check(seen.keys().any(func(p: Vector2i) -> bool: return patch.has_point(Vector2(p) * 12.0 / 48.0)), "%s: the way out can be reached" % map)
			var arrive := RpgMaps.pixels(exit["at"])
			world.open(exit["to"], arrive, false)
			var back: Array = RpgMaps.MAPS[exit["to"]]["exits"]
			check(world.is_free(arrive) and not back.any(func(e: Dictionary) -> bool: return RpgMaps.patch(e["patch"]).has_point(arrive / 48.0)), "%s: it leads to a clear spot that isn't another way out" % map)
			world.open(map, Vector2.ZERO, true)
		check(not seen.keys().any(func(p: Vector2i) -> bool: return not Rect2(Vector2(0, -96), size + Vector2(0, 192)).has_point(Vector2(p) * 12.0)), "%s: you can't walk off the edge" % map)
	world.queue_free()


func _story_checks() -> void:
	var hero := RpgHero.new()
	for id: String in RpgStory.NAMES:
		for quest in RpgHero.Quest.values():
			hero.quest = quest
			var talk := RpgStory.talk(id, hero)
			if talk.is_empty() or talk["pages"].is_empty() or talk["choices"].is_empty():
				check(false, "%s has something to say at step %d" % [id, quest])
	hero = RpgHero.new()
	RpgStory.act("take_job", hero)
	hero.count_win("bogling")
	hero.count_win("gloomcap")
	check(hero.quest == RpgHero.Quest.HUNT and hero.kills == 2, "the first job counts monsters")
	hero.count_win("bogling")
	check(hero.quest == RpgHero.Quest.REPORT and RpgStory.talk("captain", hero)["choices"][0][1] == "take_boss", "after 3 the captain has a new job")
	RpgStory.act("take_boss", hero)
	check(hero.coins == GameSettings.RPG_START_COINS + GameSettings.RPG_REWARD_FIRST, "and pays you")
	hero.count_win("bogling")
	check(hero.quest == RpgHero.Quest.BOSS, "only Old Thornhide counts now")
	hero.count_win("thornhide")
	RpgStory.act("finish", hero)
	check(hero.quest == RpgHero.Quest.DONE and hero.coins == GameSettings.RPG_START_COINS + GameSettings.RPG_REWARD_FIRST + GameSettings.RPG_REWARD_BOSS, "beating him finishes the chapter, with a reward")


func button_with(node: Node, words: String) -> Button:
	for button: Button in node.find_children("*", "Button", true, false):
		if button.text.begins_with(words) and button.is_visible_in_tree():
			return button
	return null


func _screen_checks() -> void:
	var game: Control = load("res://scenes/rpg.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	current_scene = game
	await process_frame
	check(game.state == game.State.MENU and button_with(game, "Continue") == null, "with no save, the menu has no Continue")
	button_with(game, "New game").pressed.emit()
	await process_frame
	check(game.state == game.State.WALKING and game.hero.map == "town" and FileAccess.file_exists(SAVE), "New game starts in town, and saves")
	var from: Vector2 = game.world.hero_at
	await press(KEY_D, 0.5)
	check(game.world.hero_at.x > from.x + 80 and game.world.facing == "right", "D walks right")
	var stopped: Vector2 = game.world.hero_at
	await wait_seconds(0.2)
	check(game.world.hero_at == stopped, "letting go stops")
	await press(KEY_UP, 2.0)
	check(game.world.is_free(game.world.hero_at) and game.world.hero_at.y > 480, "the church wall stops her")

	# Read the notice board and take the job, with E only.
	game.world.hero_at = RpgMaps.pixels([15, 37.4])
	await process_frame
	await process_frame
	check(game.prompt.visible and game.prompt_label.text.contains("Notice board"), "a sign shows who's near")
	await press(KEY_E)
	check(game.state == game.State.TALKING and game.talk.name_label.text == "Notice board", "E reads the board")
	from = game.world.hero_at
	await press(KEY_S, 0.2)
	check(game.world.hero_at == from, "she stands still while talking")
	await press(KEY_E)
	await press(KEY_E)
	check(game.state == game.State.WALKING and game.hero.quest == RpgHero.Quest.HUNT, "E twice more takes the job")

	# Out of the gate and into a fight.
	game.world.hero_at = RpgMaps.pixels([20, 42.5])
	await press(KEY_DOWN, 0.6)
	check(game.hero.map == "moor" and game.world.monsters.size() == 7, "the south gate leads to the moor, with no boss yet")
	game.world.safe = 0.0
	game.world.hero_at = game.world.monsters[0]["node"].position
	await process_frame
	await process_frame
	check(game.state == game.State.BATTLE and game.battle_screen.battle.id == "bogling", "touching a monster starts a battle")
	game.battle_screen.step_time = 0.0
	await press(KEY_RIGHT)
	check(root.gui_get_focus_owner().text == "Skills", "the arrow keys move round the battle menu")
	button_with(game.battle_screen, "Skills").pressed.emit()
	check(button_with(game.battle_screen, "Sundering").disabled and not button_with(game.battle_screen, "Lantern").disabled, "skills you can't afford are greyed out")
	await press(KEY_ESCAPE)
	check(button_with(game.battle_screen, "Attack") != null, "Esc goes back to the main battle menu")
	for i in 20:
		if game.battle_screen.battle.state != RpgBattle.State.FIGHTING:
			break
		button_with(game.battle_screen, "Attack").pressed.emit()
		await process_frame
	check(game.note_box.visible and game.hero.xp == 16 and game.hero.kills == 1 and game.world.monsters.size() == 6, "winning gives XP, counts for the job and clears the monster")
	button_with(game.note_box, "Carry on").pressed.emit()
	check(game.state == game.State.WALKING and game.world.safe > 0, "then you're back on the moor, safe for a moment")

	# Losing.
	game.hero.hp = 1
	game.hero.coins = 50
	game.world.safe = 0.0
	game.world.hero_at = game.world.monsters[0]["node"].position
	await process_frame
	await process_frame
	button_with(game.battle_screen, "Attack").pressed.emit()
	await process_frame
	check(game.note_box.visible and game.hero.map == "town" and game.hero.coins == 45 and game.hero.hp == 60, "losing wakes you at the church")
	button_with(game.note_box, "Get up").pressed.emit()
	await press(KEY_ESCAPE)
	check(game.state == game.State.PAUSED and game.menu.visible, "Esc opens the menu")
	await press(KEY_ESCAPE)
	check(game.state == game.State.WALKING, "and Esc carries on")
	var coins: int = game.hero.coins
	game.queue_free()
	await process_frame

	game = load("res://scenes/rpg.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	current_scene = game
	await process_frame
	check(button_with(game, "Continue") != null and game.hero.coins == coins and game.hero.kills == 1, "Continue picks up the saved game")
	button_with(game, "New game").pressed.emit()
	check(button_with(game, "Start again") != null and game.state == game.State.MENU, "New game asks before replacing a save")
	button_with(game, "Keep my game").pressed.emit()
	check(button_with(game, "Continue") != null, "and you can change your mind")
	game.queue_free()
	await process_frame


func _menu_checks() -> void:
	_clear_saves()
	var prefs: Node = root.get_node("Prefs")
	var game: Control = load("res://scenes/rpg.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	current_scene = game
	await process_frame
	check(button_with(game, "Load a file") == null, "there's nothing to load before you've saved a file")
	button_with(game, "New game").pressed.emit()
	await process_frame
	var hero: RpgHero = game.hero
	hero.owned.append_array(["moor_falchion", "swift_ribbon"])
	hero.coins = 77
	hero.hp = 30
	var menu: Control = game.menu

	# Only the keyboard.
	await press(KEY_M)
	check(menu.visible and menu.page == "" and lit_text() == "Item" and not game.hud.visible, "M opens the menu on Item")
	await press(KEY_E)
	check(menu.page == "item" and lit_text() == "Red Tonic", "E opens the Item screen")
	await press(KEY_E)
	check(hero.hp == 90 and hero.items["tonic"] == 1 and lit_text() == "Red Tonic", "and uses a tonic")
	await press(KEY_ESCAPE)
	check(menu.page == "" and lit_text() == "Item", "Esc goes back to the button you came from")
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(menu.page == "skill" and lit_text() == "Lantern Flare", "down, Enter: the Skill screen")
	await press(KEY_E)
	check(hero.mp == 30, "battle skills do nothing here")
	await press(KEY_DOWN)
	await press(KEY_E)
	check(hero.hp == 120 and hero.mp == 20, "but Mend heals")
	await press(KEY_ESCAPE)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	var gear: Control = menu.pages["equipment"]
	check(menu.page == "equipment" and lit_text() == "Warden's Blade" and gear.numbers["attack"][2].text == "", "Equipment starts on the weapon")
	await press(KEY_ENTER)
	await press(KEY_RIGHT)
	check(lit_text() == "Moor Falchion" and gear.numbers["attack"][0].text == "14" and gear.numbers["attack"][2].text == "18" and gear.numbers["agility"][2].text == "7", "lighting up a weapon shows attack 14 to 18, agility 8 to 7")
	await press(KEY_ESCAPE)
	check(menu.page == "equipment" and lit_text() == "Warden's Blade" and hero.equipped["weapon"] == "wardens_blade", "Esc goes back to the slots and changes nothing")
	await press(KEY_ENTER)
	await press(KEY_RIGHT)
	await press(KEY_ENTER)
	check(hero.equipped["weapon"] == "moor_falchion" and lit_text() == "Moor Falchion" and RpgHero.load_saved(SAVE).equipped["weapon"] == "moor_falchion", "Enter puts it on, and it's saved")
	await press(KEY_ESCAPE)

	# Only the mouse.
	await click(menu.buttons["equipment"].get_global_rect().get_center())
	await click(button_with(gear, "Remove all").get_global_rect().get_center())
	check(hero.equipped.values().all(func(id: String) -> bool: return id == ""), "mouse: Remove all takes everything off")
	await click(button_with(gear, "Optimise").get_global_rect().get_center())
	check(hero.equipped["weapon"] == "moor_falchion" and hero.equipped["armour"] == "wardens_leathers" and hero.equipped["charm1"] == "swift_ribbon", "mouse: Optimise puts the best back on")
	await click(gear.slots["armour"].get_global_rect().get_center())
	await click(gear.rows.get_child(1).get_global_rect().get_center())
	check(hero.equipped["armour"] == "", "mouse: pick a slot, then Take it off")
	await click(button_with(gear, "Back").get_global_rect().get_center())
	check(menu.page == "", "mouse: Back")

	# Only a controller.
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	var missions: Control = menu.pages["mission"]
	check(menu.page == "mission" and lit_text() == "Report for duty" and missions.tabs[0].text == "In progress (1)", "controller: Mission shows the first job")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(missions.tab == 1 and missions.rows.get_child(0) is Label, "RB changes tab, and an empty one says so")
	await pad(JOY_BUTTON_B)
	check(menu.page == "", "B goes back")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	check(menu.page == "option" and lit_text() == "Always dash", "controller: Option")
	await pad(JOY_BUTTON_A)
	check(prefs.get_value("rpg_always_dash", false), "A turns Always dash on")
	for i in 2:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	check(not game.world.light_effects and not game.world._lights.visible and not game.battle_screen.light_effects, "Light effects off puts the glow and the flashes out")
	await pad(JOY_BUTTON_A)
	check(game.world._lights.visible and game.world._lights.get_child_count() > 10, "and on again lights the lamps")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_LEFT)
	check(lit_text() == "music" and prefs.volume("music") == 75, "left turns the music down (to %d)" % prefs.volume("music"))
	for i in 2:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	check(lit_text() == "Walk up", "controller: Keyboard controls")

	# New keys: G for walking right, then E, which Talk already has.
	var options: Control = menu.pages["option"]
	for i in 3:
		await press(KEY_DOWN)
	check(lit_text() == "Walk right", "down to Walk right")
	await press(KEY_ENTER)
	await press(KEY_G)
	check(prefs.event_name(prefs.binding("rpg_right", "keyboard")) == "G" and menu.page == "option" and root.get_node("Pad").enabled, "Walk right is now G")
	await press(KEY_ENTER)
	await press(KEY_E)
	check(prefs.event_name(prefs.binding("rpg_right", "keyboard")) == "E" and prefs.event_name(prefs.binding("rpg_talk", "keyboard")) == "G", "taking a key that's in use swaps them")
	await press(KEY_ENTER)
	await press(KEY_SPACE)
	check(prefs.event_name(prefs.binding("rpg_right", "keyboard")) == "E" and options.about.text.contains("already has a job"), "Space can't be taken")
	await press(KEY_ENTER)
	await press(KEY_ESCAPE)
	check(menu.page == "option" and options.controls == "keyboard" and prefs.event_name(prefs.binding("rpg_right", "keyboard")) == "E", "Esc while it waits changes nothing")
	options._show_controls("controller", 1)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(prefs.event_name(prefs.binding("rpg_dash", "controller")) == "LB", "Dash is now LB on a controller")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check(game.state == game.State.WALKING, "Esc three times is back in the game")
	var from: float = game.world.hero_at.x
	await press(KEY_E, 0.4)
	var ran: float = game.world.hero_at.x - from
	check(ran > 110, "the new key walks, at a run (%d)" % ran)
	prefs.set_value("rpg_always_dash", false)
	from = game.world.hero_at.x
	await press(KEY_A, 0.4)
	check(from - game.world.hero_at.x < ran * 0.75, "with Always dash off she walks (%d)" % (from - game.world.hero_at.x))
	await press(KEY_M)
	menu.show_page("option")
	options._show_controls("keyboard", 0)
	options._reset()
	check(prefs.event_name(prefs.binding("rpg_right", "keyboard")) == "D" and prefs.event_name(prefs.binding("rpg_dash", "controller")) == "X", "Put them all back does")

	# Command memory.
	var screen: Control = game.battle_screen
	screen.step_time = 0.0
	for on in [false, true]:
		prefs.set_value("rpg_command_memory", on)
		game._use_options()
		hero.restore()
		screen.start(RpgBattle.new(hero, "thornhide", 1))
		button_with(screen, "Skills").pressed.emit()
		button_with(screen, "Lantern").pressed.emit()
		button_with(screen, "Guard").pressed.emit()
		check(lit_text() == ("Guard" if on else "Attack"), "command memory %s: the battle menu starts on %s" % ["on" if on else "off", lit_text()])
	screen.hide()

	# Saving to files, then loading one from the title screen.
	menu.show_page("save")
	check(menu.pages["save"].rows.get_child(0).disabled and root.gui_get_focus_owner().name == &"File1", "Save starts on File 1, and the autosave can't be picked")
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(FileAccess.file_exists(game.path_of(2)) and not FileAccess.file_exists(game.path_of(1)) and not game.ask_box.visible and root.gui_get_focus_owner().name == &"File2", "Enter saves to File 2")
	hero.coins = 500
	await press(KEY_ENTER)
	check(game.ask_box.visible and lit_text() == "Keep it", "saving over it asks first")
	await pad(JOY_BUTTON_B)
	check(not game.ask_box.visible and RpgHero.load_saved(game.path_of(2)).coins == 77 and root.gui_get_focus_owner().name == &"File2", "B says no")
	await press(KEY_ENTER)
	button_with(game, "Replace it").pressed.emit()
	check(RpgHero.load_saved(game.path_of(2)).coins == 500, "Replace it does")
	hero.coins = 9
	await press(KEY_ESCAPE)
	button_with(menu, "Quit").pressed.emit()
	check(game.ask_box.visible, "Quit asks")
	button_with(game, "Title screen").pressed.emit()
	await process_frame
	check(game.state == game.State.MENU and RpgHero.load_saved(SAVE).coins == 9 and button_with(game, "Continue") != null, "the title screen, with the game saved")
	button_with(game, "Load a file").pressed.emit()
	await process_frame
	check(menu.visible and root.gui_get_focus_owner().name == &"File0", "Load a file shows the files")
	await press(KEY_ESCAPE)
	check(not menu.visible and button_with(game, "Continue") != null, "Esc goes back to the title")
	button_with(game, "Load a file").pressed.emit()
	await process_frame
	await press(KEY_DOWN)
	check(root.gui_get_focus_owner().name == &"File2", "empty files are skipped")
	await press(KEY_ENTER)
	check(game.ask_box.visible, "loading over a different autosave asks first")
	button_with(game, "Load it").pressed.emit()
	await process_frame
	check(game.state == game.State.WALKING and game.hero.coins == 500 and not menu.visible and not game.ask_box.visible, "then you're playing File 2")
	game.queue_free()
	await process_frame


func _start_menu_checks() -> void:
	check(root.get_node("Pad").enabled, "leaving the game gives the arrow keys back to the menus")
	var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	var grid: Node = menu.get_node("Grid")
	var box: Button = grid.get_child(6)
	check(not box.disabled and box.tooltip_text == "Play Lanternmoor", "box 7 on the start menu is Lanternmoor, and unlocked")
	check(range(7, 9).all(func(i: int) -> bool: return grid.get_child(i).disabled), "boxes 8 and 9 are still locked")
	menu.queue_free()
	await process_frame

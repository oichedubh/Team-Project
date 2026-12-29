extends Control
## Game 5, The Tower (docs/TOWER_DESIGN.md). Reached from box 5 on the start menu.
## It opens on its own main menu (tower_menu.gd).
##
## The tower shoots by itself. You spend cash on upgrades while waves close
## in, until the tower falls. Coins earned on the way are kept, and buy
## permanent upgrades in the Workshop between runs and research in the Lab
## (tower_lab.gd).
## Gems from Overlords buy cards to equip (tower_cards.gd), and stones buy
## ultimate weapons. What the player keeps, including a run in
## progress, is in tower_progress.gd.
##
## The screen is built in code: a top bar, the play area (tower_board.gd) on
## the left and the upgrade panel on the right. The same panel is the shop in
## a run (cash) and the Workshop (coins). The rules are in tower_rules.gd.

enum State { MENU, CARDS, LAB, MISSIONS, STORE, PERKS, MODULES, WORKSHOP, PLAYING, PAUSED, OVER }

const BOARD_SCRIPT := preload("res://scripts/tower_board.gd")
const MENU_SCRIPT := preload("res://scripts/tower_menu.gd")
const LAB_SCRIPT := preload("res://scripts/tower_lab.gd")
const STORE_SCRIPT := preload("res://scripts/tower_store.gd")
const MISSIONS_SCRIPT := preload("res://scripts/tower_missions.gd")
const PERKS_SCRIPT := preload("res://scripts/tower_perk_plan.gd")
const MODULES_SCRIPT := preload("res://scripts/tower_module_screen.gd")
const CARDS_SCRIPT := preload("res://scripts/tower_cards.gd")
const BACKGROUND := Color("090b1a")
const CARD := Color("171b3d")
const BUTTON := Color("2f4f8f")
const GOLD := Color(1, 0.84, 0.3)
const CASH := Color("8ff08a")
const GEM := Color("e08bff")
const STONE := Color("6fe07a")
const SOFT := Color(0.75, 0.78, 0.92)
const GREY := Color(0.55, 0.57, 0.7)
const DIM_EDGE := Color("39407a")
const TAB_COLOURS := {"attack": Color("4db8ff"), "defence": Color("ff6b8b"), "utility": Color("ffc94d"), "ultimate": Color("6fe07a")}
const LAB_COLOUR := Color("5fe0c0")
const TAB_NAMES := {"attack": "Attack", "defence": "Defence", "utility": "Utility", "ultimate": "Ultimate"}
const BUTTON_COUNT := 10 # the Utility tab has the most
const PANEL_X := 796.0
const PANEL_WIDTH := 468.0
const TOP := 72.0
const END_PAUSE := 1.0 # seconds to see the tower fall before the pop-up

var rules := TowerRules.new()
var state := State.MENU
var tab := "attack"
var speed_index := 0
var progress: TowerProgress

var menu: Control # the main menu
var cards_screen: Control
var lab_screen: Control
var missions_screen: Control
var store_screen: Control
var play_parts: Array[Control] = [] # everything those five hide
var board: Control
var cash_label: Label
var coins_label: Label
var gems_label: Label
var stones_label: Label
var unlock_button: Button
var best_label: Label
var health_bar: ProgressBar
var health_label: Label
var stats_label: Label
var wave_bar: ProgressBar
var wave_label: Label
var enemy_label: Label
var speed_label: Label
var tab_heading: Label
var tab_buttons := {}
var upgrade_buttons: Array[Button] = []
var hide_button: Button
var card_buttons := {} # card id -> its button on the field
var workshop_card: Control
var slot_label: Label
var intro: Label
var continue_button: Button
var start_button: Button
var new_run_box: Control
var new_run_text: Label
var weapon_box: Control
var perk_box: Control
var perk_choices: Array[Button] = []
var perk_taken: Label
var perk_auto: Button
var perk_button: Button # on the field
var perks_screen: Control
var modules_screen: Control
var weapon_buttons: Array[Button] = []
var weapon := "" # the ultimate weapon whose upgrades are open in the Workshop
var banner: Label
var pause_box: Control
var over_box: Control
var over_text: Label
var over_note: Label

var _banked := 0 # coins from this run already added to `coins`
var _end_timer := 0.0
var _banner_timer := 0.0
var _new_best := false
var _save_timer := 0.0
var _banner_after := "" # shown when the banner now up has had its time


func _ready() -> void:
	Game.in_game = false
	Sound.play_music("tower")
	progress = TowerProgress.new(Prefs)
	rules.workshop = progress.workshop
	rules.labs = progress.labs
	rules.unlocks = progress.unlocks
	rules.ultimates = progress.ultimates
	rules.packs = progress.packs
	rules.perk_plan = progress.perk_plan
	_build_screen()
	_show_menu()
	_check_research()


## Leaving in the middle of a run saves it, and its coins.
func _exit_tree() -> void:
	if progress and state in [State.PLAYING, State.PAUSED]:
		_save_run()


# --- Saving ---

## Moves this run's whole coins into the total, and notes the best wave.
func _bank_coins() -> void:
	var earned := floori(rules.coins_earned)
	if earned > _banked:
		progress.coins += earned - _banked
		_banked = earned
	if progress.reach_wave(rules.tier, rules.wave):
		_new_best = true


## Saves the run exactly as it is, with its coins banked.
func _save_run() -> void:
	_bank_coins()
	_save_timer = GameSettings.TOWER_AUTOSAVE
	progress.saved_run = rules.save_run()
	progress.saved_run["banked"] = _banked
	progress.saved_run["new_best"] = _new_best
	progress.saved_run["pace"] = speed()
	progress.save()


func _end_run() -> void:
	_bank_coins()
	progress.add_history({"tier": rules.tier, "wave": rules.wave, "coins": _banked, "kills": rules.kills, "time": rules.run_time})
	progress.saved_run = {}
	progress.save()


# --- Moving between screens ---

## The Start run button. Asks first if that would end a saved run.
func _ask_new_run() -> void:
	if progress.saved_run.is_empty():
		_start_run()
		return
	new_run_text.text = "This ends your saved run on tier %d, wave %d.\nYou keep the coins it earned." % [progress.saved_run.get("tier", 1), progress.saved_run["wave"]]
	new_run_box.show()
	new_run_box.get_node("%KeepIt").grab_focus.call_deferred()


func _close_new_run_box() -> void:
	new_run_box.hide()
	(menu.battle_button if state == State.MENU else continue_button).grab_focus.call_deferred()


func _start_run() -> void:
	new_run_box.hide()
	_empty_field()
	_new_best = false
	progress.modules.new_run()
	_enter_run("Wave 1")


func _continue_run() -> void:
	progress.tier = progress.saved_run.get("tier", 1)
	rules.best_wave = progress.best(progress.tier)
	rules.gear = progress.modules.effects()
	rules.load_run(progress.saved_run)
	_banked = int(progress.saved_run.get("banked", 0))
	_new_best = bool(progress.saved_run.get("new_best", false))
	speed_index = maxi(0, speeds().find(float(progress.saved_run.get("pace", 1.0))))
	_enter_run("Back to wave %d" % rules.wave)


func _enter_run(text: String) -> void:
	_end_timer = 0.0
	board.clear_effects()
	weapon = ""
	if tab == "ultimate":
		tab = "attack"
	_set_state(State.PLAYING)
	_show_banner(text)
	_save_run()


## Pause > Workshop: the run waits, saved, until you press Continue run.
func _save_and_leave() -> void:
	_save_run()
	_show_workshop()


func _give_up() -> void:
	_end_run()
	_show_workshop()


## `open_tab` is attack, defence, utility, or ultimate.
func _show_workshop(open_tab := tab) -> void:
	tab = open_tab
	weapon = ""
	_leave_field(State.WORKSHOP)


func _show_menu() -> void:
	_leave_field(State.MENU)


func _show_cards() -> void:
	_leave_field(State.CARDS)


func _show_lab() -> void:
	_leave_field(State.LAB)


func _show_store() -> void:
	_leave_field(State.STORE)


func _show_perk_plan() -> void:
	_leave_field(State.PERKS)


func _show_modules() -> void:
	_leave_field(State.MODULES)


func _show_missions() -> void:
	_leave_field(State.MISSIONS)


## Pause > Cards: some cards can be changed during a run.
func _save_and_show_cards() -> void:
	_save_run()
	_show_cards()


## Pause > Main menu: the run waits, saved.
func _save_and_show_menu() -> void:
	_save_run()
	_show_menu()


func _leave_field(new_state: State) -> void:
	_end_timer = 0.0
	banner.text = ""
	_banner_after = ""
	_empty_field()
	_set_state(new_state)


## An empty field, with the tower as it will start the next run.
func _empty_field() -> void:
	rules.tier = progress.tier
	rules.cards = progress.equipped_levels()
	rules.best_wave = progress.best(rules.tier)
	rules.gear = progress.modules.effects()
	rules.new_run()
	_banked = 0
	board.clear_effects()


func _to_all_games() -> void:
	get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE)


func _set_state(new_state: State) -> void:
	state = new_state
	pause_box.visible = state == State.PAUSED
	over_box.visible = state == State.OVER and _end_timer <= 0.0
	new_run_box.visible = false
	weapon_box.visible = false
	perk_box.visible = false
	perks_screen.visible = state == State.PERKS
	modules_screen.visible = state == State.MODULES
	menu.visible = state == State.MENU
	cards_screen.visible = state == State.CARDS
	lab_screen.visible = state == State.LAB
	missions_screen.visible = state == State.MISSIONS
	store_screen.visible = state == State.STORE
	for part in play_parts:
		part.visible = state not in [State.MENU, State.CARDS, State.LAB, State.MISSIONS, State.STORE, State.PERKS, State.MODULES]
	banner.position = Vector2(260, 18) if state in [State.MENU, State.CARDS, State.LAB, State.MISSIONS, State.STORE, State.PERKS, State.MODULES] else Vector2(16, TOP + 14)
	banner.visible = true
	workshop_card.visible = state == State.WORKSHOP
	continue_button.visible = not progress.saved_run.is_empty()
	intro.visible = not continue_button.visible
	if continue_button.visible:
		continue_button.text = "Continue run (wave %d)" % progress.saved_run["wave"]
	start_button.text = "New run" if continue_button.visible else "Start run"
	if state == State.PAUSED:
		pause_box.get_node("%Resume").grab_focus.call_deferred()
	elif state == State.MENU:
		menu.battle_button.grab_focus.call_deferred()
	elif state == State.CARDS:
		cards_screen.open()
	elif state == State.LAB:
		lab_screen.open()
	elif state == State.MISSIONS:
		missions_screen.open()
	elif state == State.STORE:
		store_screen.open()
	elif state == State.PERKS:
		perks_screen.open()
	elif state == State.MODULES:
		modules_screen.open()
	elif state == State.WORKSHOP:
		(continue_button if continue_button.visible else start_button).grab_focus.call_deferred()
	elif state == State.PLAYING:
		_focus_upgrades.call_deferred()
	_refresh()


func _resume() -> void:
	_set_state(State.PLAYING)


func _process(delta: float) -> void:
	_check_research()
	_check_missions()
	if state == State.PAUSED or perk_box.visible: # choosing a perk stops the clock
		return
	var game_delta := delta * speed()
	if state == State.PLAYING:
		var events := rules.step(game_delta)
		board.add_effects()
		_react(events)
		_save_timer -= delta
		if _save_timer <= 0.0 and state == State.PLAYING:
			_save_run()
	elif state == State.OVER and _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0:
			_show_over_box()
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner.text = ""
			if _banner_after != "":
				Sound.play("away_fanfare")
				_show_banner(_banner_after)
				_banner_after = ""
	board.animate(game_delta if state == State.PLAYING else delta)
	_refresh()


## Sounds, banners and saving for what happened this frame.
func _react(events: Array[TowerRules.Event]) -> void:
	if events.has(TowerRules.Event.SHOT):
		Sound.play("tower_shot", true)
	if events.has(TowerRules.Event.KILLED):
		Sound.play("tower_pop", true)
	if events.has(TowerRules.Event.TOWER_HIT):
		Sound.play("tower_hurt", true)
		board.flash_tower()
	if events.has(TowerRules.Event.WAVE_STARTED):
		_show_banner("Wave %d" % rules.wave)
		_say_what_opened()
	if events.has(TowerRules.Event.FREE_UPGRADE):
		Sound.play("upgrade_ding")
		_show_banner("Wave %d   ·   Free %s!" % [rules.wave, " and ".join(rules.last_free_upgrades.map(func(id: String) -> String: return GameSettings.TOWER_UPGRADES[id]["name"]))])
	if events.has(TowerRules.Event.PACKAGE):
		Sound.play("upgrade_ding")
		_show_banner("Wave %d   ·   A recovery package repaired the tower" % rules.wave)
	if events.has(TowerRules.Event.WAVE_SKIPPED):
		Sound.play("upgrade_ding")
		_show_banner("Wave %d skipped! You're paid for it anyway" % (rules.wave - 1))
	if events.has(TowerRules.Event.RAY):
		Sound.play("stone_ward_shimmer")
	if events.has(TowerRules.Event.WEAPON):
		Sound.play("stone_ward_shimmer")
	if events.has(TowerRules.Event.BOSS_ARRIVED):
		Sound.play("boss_war_horn")
		_show_banner("Wave %d: an Overlord is coming!" % rules.wave)
	if events.has(TowerRules.Event.PERK):
		Sound.play("away_fanfare")
		_show_banner("Choose a perk! Press P" if not rules.perks.state["offer"].is_empty() else "Wave %d   ·   A perk was picked for you" % rules.wave)
	if events.has(TowerRules.Event.SECOND_WIND):
		Sound.play("stone_ward_shimmer")
		_show_banner("Second wind! The tower stands back up")
	for kill in rules.just_killed:
		if kill["kind"] == "boss":
			_beat_overlord(kill["stones"])
		elif GameSettings.TOWER_ENEMIES[kill["kind"]]["group"] in ["elite", "fleet"] and progress.modules.opened:
			_beat_special(kill["kind"])
	if events.has(TowerRules.Event.PACKAGE):
		_find(progress.modules.drop(rules.tier, rules.wave, GameSettings.TOWER_DROP_SHARE))
	if events.has(TowerRules.Event.GAME_OVER):
		Sound.play("smoke_poof")
		_end_run()
		_end_timer = END_PAUSE
		_set_state(State.OVER)


## Announces what this wave opens. Everything is checked before the save,
## which notes the wave and so opens it.
func _say_what_opened() -> void:
	var news: Array[String] = []
	if rules.wave >= GameSettings.TOWER_LAB_WAVE and rules.tier == 1 and not progress.lab_open():
		news.append("The Lab is open!")
	if rules.tier == 2 and rules.wave >= GameSettings.TOWER_MODULE_WAVE and not progress.modules.opened:
		news.append("Modules are open! You have %d free tickets" % GameSettings.TOWER_MODULE_TICKETS)
	if rules.tier == GameSettings.TOWER_ASSIST_TIER and rules.wave >= GameSettings.TOWER_ASSIST_WAVE and not progress.assists_open():
		news.append("Assist slots are open! See Modules")
	if rules.wave >= GameSettings.tower_unlock_wave(rules.tier + 1) and progress.tiers_open() == rules.tier and rules.tier < GameSettings.TOWER_TIERS.size():
		news.append("Tier %d is open! Pick it on the main menu" % (rules.tier + 1))
	if not news.is_empty():
		_banner_after = news.back()
		_save_run()


func _beat_overlord(stones: int) -> void:
	progress.gems += GameSettings.TOWER_BOSS_GEMS
	progress.stones += stones
	Sound.play("away_fanfare")
	var text := "Overlord beaten: +%d gems" % GameSettings.TOWER_BOSS_GEMS
	if stones > 0:
		text += ", +%d stone%s" % [stones, "" if stones == 1 else "s"]
	_show_banner(text)
	_find(progress.modules.drop(rules.tier, rules.wave))
	if rules.over:
		progress.save()
	else:
		_save_run() # so the Overlord can't be beaten twice for twice the gems


## Fleets drop shards, and they and elites can leave a module.
func _beat_special(kind: String) -> void:
	var fleet: bool = GameSettings.TOWER_ENEMIES[kind]["group"] == "fleet"
	if fleet:
		var amount: int = GameSettings.TOWER_FLEET_SHARDS[0] + GameSettings.TOWER_FLEET_SHARDS[1] * (rules.tier - 1)
		var found: String = progress.modules.find_shards(amount)
		_show_banner("%s beaten: +%d %s shards" % [kind.capitalize(), amount, GameSettings.TOWER_MODULE_KINDS[found]["name"]])
	_find(progress.modules.drop(rules.tier, rules.wave, 1.0 if fleet else GameSettings.TOWER_DROP_SHARE))
	if fleet and not rules.over:
		_save_run()


## Says what was left behind, after whatever the banner is showing now.
func _find(left: Dictionary) -> void:
	if left.has("module"):
		_banner_after = "Module found: %s!" % progress.modules.title(left["module"])
	elif left.has("rerolls"):
		_banner_after = "+%d reroll shards" % left["rerolls"]


## Finishes research that's due, even while paused or just after opening.
func _check_research() -> void:
	var done := progress.finish_research()
	if done.is_empty():
		return
	Sound.play("away_fanfare")
	_show_banner("Research done: %s" % ", ".join(done.map(func(id: String) -> String: return GameSettings.TOWER_LABS[id]["name"])))
	if state in [State.MENU, State.CARDS, State.LAB, State.WORKSHOP]:
		_empty_field()


## Brings in new missions, and counts what the run did towards them.
func _check_missions() -> void:
	progress.update_missions()
	progress.count_missions(rules.did)
	rules.did.clear()
	if not progress.missions_finished.is_empty():
		Sound.play("away_fanfare")
		_show_banner("Mission done: %s" % ", ".join(progress.missions_finished))
		progress.missions_finished.clear()


func _show_over_box() -> void:
	_end_timer = 0.0
	over_text.text = "You reached wave %d on tier %d\n%s enemies beaten\n+%s coins to spend in the Workshop" % [rules.wave, rules.tier, GameSettings.format_number(rules.kills), GameSettings.format_number(_banked)]
	over_note.text = "New best wave!" if _new_best else "Best: wave %d" % progress.best(rules.tier)
	if progress.labs["round_stats"] > 0:
		over_text.text += "\n\nTime %s   ·   %s coins a minute\nDamage dealt %s   ·   Damage taken %s\nCash earned $%s" % [GameSettings.tower_time_text(rules.run_time),
			GameSettings.format_number(_banked / maxf(1.0, rules.run_time / 60.0)), GameSettings.format_number(rules.damage_dealt), GameSettings.format_number(rules.hurt_total), GameSettings.format_number(rules.cash_total)]
	if _new_best:
		Sound.play("away_fanfare")
	_set_state(State.OVER)
	over_box.get_node("%Workshop").grab_focus.call_deferred()


func _show_banner(text: String) -> void:
	banner.text = text
	_banner_timer = 2.5


# --- Speed, tabs and buying ---

## The speeds to choose from. A perk can add more for one run.
func speeds() -> Array:
	var list := GameSettings.TOWER_SPEEDS.duplicate()
	var top: float = list.back() + rules.perks.extra_speed(rules)
	while list.back() < top - 0.001:
		list.append(minf(top, list.back() + 0.5))
	return list


func speed() -> float:
	return speeds()[mini(speed_index, speeds().size() - 1)]


func _change_speed(by: int) -> void:
	speed_index = clampi(mini(speed_index, speeds().size() - 1) + by, 0, speeds().size() - 1)
	_refresh()


func _choose_tab(id: String) -> void:
	tab = id
	weapon = ""
	_refresh()


func _next_tab(by: int) -> void:
	var ids := TAB_NAMES.keys()
	_choose_tab(ids[posmod(ids.find(tab) + by, ids.size())])


## What the open tab lists, in button order: upgrades, ultimate
## weapons, or the parts of the weapon that's open.
func tab_items() -> Array:
	if tab == "ultimate":
		if weapon == "":
			return rules.armoury().keys()
		return GameSettings.TOWER_ULTIMATES[weapon]["parts"].keys().filter(func(part: String) -> bool:
			return not progress.hide_maxed or progress.ultimates[weapon][part] < GameSettings.tower_ultimate_max(weapon, part))
	return GameSettings.TOWER_UPGRADES.keys().filter(func(id: String) -> bool:
		return GameSettings.TOWER_UPGRADES[id]["tab"] == tab and progress.is_open(id) and not (progress.hide_maxed and rules.is_maxed(id)))


## Hide maxed, on the upgrade panel and in the Lab: leaves out what's at its
## top level. Remembered.
func _toggle_hide_maxed() -> void:
	progress.hide_maxed = not progress.hide_maxed
	progress.save()
	_refresh()


func hide_text() -> String:
	return "Show maxed" if progress.hide_maxed else "Hide maxed"


func _focus_upgrades() -> void:
	(upgrade_buttons[0] if upgrade_buttons[0].visible else hide_button).grab_focus()


## Presses button number `index` on the open tab: buys it. The
## number after the last one presses the unlock button.
func _buy(index: int) -> void:
	var items := tab_items()
	if state not in [State.PLAYING, State.WORKSHOP] or new_run_box.visible:
		return
	if index == items.size():
		_buy_unlock()
	if index >= items.size():
		return
	var id: String = items[index]
	var worked := false
	if tab == "ultimate":
		if state == State.PLAYING:
			_toggle_weapon(id)
		elif weapon == "":
			weapon = id
			_focus_upgrades.call_deferred()
		else:
			worked = progress.buy_part(weapon, id)
	elif state == State.PLAYING:
		worked = rules.buy(id)
	else:
		worked = progress.buy_upgrade(id)
	if worked:
		Sound.play("upgrade_ding")
		if state == State.WORKSHOP:
			_empty_field()
	_refresh()


func _toggle_weapon(id: String) -> void:
	var weapon_name: String = GameSettings.TOWER_ULTIMATES[id]["name"]
	if rules.weapons.toggle(rules, id):
		_show_banner("%s switched %s" % [weapon_name, "off" if rules.weapons.state["off"].has(id) else "on"])
	else:
		_show_banner("No switches left this run")


## Demon mode and Nuke, once a run each.
func _use_card(card: String) -> void:
	if state == State.PLAYING and rules.use_card(card):
		Sound.play("boss_war_horn" if card == "demon_mode" else "smoke_poof")
		board.add_effects()
		_focus_upgrades.call_deferred()
	_refresh()


## The wide button under the upgrades: opens more of them, or offers a
## new ultimate weapon.
func _buy_unlock() -> void:
	if state != State.WORKSHOP or not unlock_button.visible:
		return
	if tab == "ultimate" and weapon != "":
		weapon = ""
		_focus_upgrades.call_deferred()
	elif tab == "ultimate":
		_offer_weapons()
	elif progress.buy_unlock(tab):
		Sound.play("away_fanfare")
		_empty_field()
		upgrade_buttons[tab_items().size() - 1].grab_focus.call_deferred()
	_refresh()


# --- Perks ---

func _open_perks() -> void:
	if state != State.PLAYING or not rules.perks.unlocked(rules):
		return
	_refresh_perk_box()
	perk_box.show()
	(perk_choices[0] if perk_choices[0].visible else perk_box.get_node("%Close")).grab_focus.call_deferred()


func _refresh_perk_box() -> void:
	var perks := rules.perks
	var offer: Array = perks.state["offer"]
	var text := "Every perk is taken." if perks.next_wave < 0 else "Next perk at wave %d." % perks.next_wave
	perk_box.get_node("%Text").text = text if offer.is_empty() else "The game waits while you choose. A perk lasts for the whole run."
	for i in perk_choices.size():
		var button := perk_choices[i]
		button.visible = i < offer.size()
		if button.visible:
			var info: Dictionary = GameSettings.TOWER_PERKS[offer[i]]
			var kind: Dictionary = GameSettings.TOWER_PERK_KINDS[info["kind"]]
			var amount := perks.text(rules, offer[i], perks.count(offer[i]) + 1)
			if perks.count(offer[i]) > 0:
				amount = "%s to %s" % [perks.text(rules, offer[i], perks.count(offer[i])), amount]
			button.text = "%s   (%s)\n%s" % [perks.title(offer[i]), kind["name"], amount]
			for look in ["normal", "hover", "pressed"]:
				button.add_theme_stylebox_override(look, _box(CARD.lerp(kind["colour"], 0.3 if look == "hover" else 0.12), kind["colour"]))
	var lines := []
	for id: String in perks.state["taken"]:
		var count := " (%d of %d)" % [perks.count(id), GameSettings.TOWER_PERKS[id]["most"]] if GameSettings.TOWER_PERKS[id]["most"] > 1 else ""
		lines.append("%s%s:  %s" % [perks.title(id), count, perks.text(rules, id, perks.count(id))])
	perk_taken.text = "\n".join(lines) if not lines.is_empty() else "You have no perks yet."
	perk_auto.visible = progress.labs["auto_perk"] > 0
	perk_auto.text = "Auto pick: %s" % ("on" if progress.perk_plan["auto"] else "off")


func _take_perk(index: int) -> void:
	var offer: Array = rules.perks.state["offer"]
	if index >= offer.size() or not rules.perks.take(rules, offer[index]):
		return
	Sound.play("away_fanfare")
	_save_run()
	rules.perks.step(rules, [] as Array[TowerRules.Event]) # another may be due already
	if rules.perks.state["offer"].is_empty():
		_close_perks()
	else:
		_open_perks()


func _toggle_auto_perks() -> void:
	progress.perk_plan["auto"] = not progress.perk_plan["auto"]
	progress.save()
	_refresh_perk_box()


func _close_perks() -> void:
	perk_box.hide()
	_focus_upgrades.call_deferred()
	_refresh()


## Three weapons to pick from. Closing it keeps the same three for next time.
func _offer_weapons() -> void:
	var offered := progress.offer_weapons()
	weapon_box.get_node("%Text").text = "You have %s stones. One costs %s." % [GameSettings.format_number(progress.stones), GameSettings.format_number(progress.weapon_cost())]
	for i in weapon_buttons.size():
		var button: Button = weapon_buttons[i]
		button.visible = i < offered.size()
		if button.visible:
			var info: Dictionary = GameSettings.TOWER_ULTIMATES[offered[i]]
			button.text = "\n\n\n%s\n\n%s" % [info["name"], info["tip"]]
			button.get_node("Icon").show_kind(info["icon"])
	weapon_box.show()
	weapon_buttons[0].grab_focus.call_deferred()


func _pick_weapon(index: int) -> void:
	var id: String = progress.offer_weapons()[index]
	if not progress.buy_weapon(id):
		weapon_box.get_node("%Text").text = "You need %s stones for one, and have %s." % [GameSettings.format_number(progress.weapon_cost()), GameSettings.format_number(progress.stones)]
		return
	Sound.play("away_fanfare")
	weapon_box.hide()
	weapon = id
	_empty_field()
	_focus_upgrades.call_deferred()
	_refresh()


func _close_weapon_box() -> void:
	weapon_box.hide()
	unlock_button.grab_focus.call_deferred()


# --- Input ---

func _input(event: InputEvent) -> void:
	if menu.settings_open():
		return # the Settings window handles its own keys
	if state == State.OVER:
		if event.is_action_pressed("ui_cancel") and over_box.visible:
			get_viewport().set_input_as_handled()
			_show_workshop()
		return
	if new_run_box.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_close_new_run_box()
		return
	if weapon_box.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_close_weapon_box()
		return
	if perk_box.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_P):
			get_viewport().set_input_as_handled()
			_close_perks()
		elif event is InputEventKey and event.pressed and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_4:
			_take_perk(event.physical_keycode - KEY_1)
		return
	if state == State.MENU:
		if menu.handle_key(event):
			get_viewport().set_input_as_handled()
		return
	if state in [State.CARDS, State.LAB, State.MISSIONS, State.STORE, State.PERKS, State.MODULES]:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			if state == State.CARDS and cards_screen.rename_box.visible:
				cards_screen.close_rename()
			elif state != State.MODULES or not modules_screen.close_box():
				_show_menu()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if state == State.PLAYING:
			_set_state(State.PAUSED)
		elif state == State.PAUSED:
			_resume()
		elif tab == "ultimate" and weapon != "":
			_buy_unlock() # back to the list of weapons
		else:
			_show_menu()
		return
	if state == State.PAUSED:
		return
	if event.is_action_pressed("menu_prev"):
		_next_tab(-1)
	elif event.is_action_pressed("menu_next"):
		_next_tab(1)
	elif event is InputEventKey and event.pressed:
		if event.physical_keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_change_speed(-1)
		elif event.physical_keycode in [KEY_EQUAL, KEY_KP_ADD]:
			_change_speed(1)
		elif event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
			_buy(event.physical_keycode - KEY_1)
		elif event.physical_keycode == KEY_0:
			_buy(9)
		elif event.physical_keycode == KEY_F:
			_use_card("demon_mode")
		elif event.physical_keycode == KEY_G:
			_use_card("nuke")
		elif event.physical_keycode == KEY_P:
			_open_perks()
		elif event.physical_keycode == KEY_H:
			_toggle_hide_maxed()
	elif event.is_action_pressed("cheer"): # X on a controller: next speed, then back to ×1
		speed_index = (speed_index + 1) % speeds().size()


# --- What the screen shows ---

func _refresh() -> void:
	if state == State.MENU:
		menu.refresh()
		return
	if state == State.LAB:
		lab_screen.refresh()
	elif state == State.MISSIONS:
		missions_screen.refresh()
	elif state == State.STORE:
		store_screen.refresh()
	if state in [State.CARDS, State.LAB, State.MISSIONS, State.STORE, State.PERKS, State.MODULES]:
		return # Cards changes only when something is pressed
	var in_workshop := state == State.WORKSHOP
	cash_label.text = "" if in_workshop else "$ " + GameSettings.format_number(floorf(rules.cash))
	coins_label.text = "Coins  " + GameSettings.format_number(progress.coins + floori(rules.coins_earned) - _banked)
	gems_label.text = "Gems  " + GameSettings.format_number(progress.gems)
	stones_label.text = "Stones  " + GameSettings.format_number(progress.stones)
	best_label.text = "Best  wave %d" % progress.best(rules.tier) if progress.best(rules.tier) > 0 else ""

	var full := rules.value("health")
	health_bar.max_value = full
	health_bar.value = rules.health
	health_label.text = "%s / %s" % [GameSettings.format_number(minf(ceilf(rules.health), roundf(full))), GameSettings.format_number(full)]
	stats_label.text = "Damage %s    Regen %s" % [_value_text("damage"), _value_text("regen")]
	wave_label.text = "Workshop" if in_workshop else "Tier %d  ·  Wave %d" % [rules.tier, rules.wave]
	wave_bar.modulate.a = 0.0 if in_workshop else 1.0
	wave_bar.value = 0.0 if in_workshop else rules.wave_progress()
	enemy_label.text = "Upgrades here last forever" if in_workshop else "Enemy hit %s    Health %s" % [
		_short(rules.enemy_damage()), _short(rules.enemy_health())]
	speed_label.text = "Speed  ×%s" % (("%.2f" if fmod(speed(), 0.5) > 0.0 else "%.1f") % speed())

	if tab == "ultimate":
		tab_heading.text = "Ultimate weapons"
	else:
		tab_heading.text = ("Workshop: %s" if in_workshop else "%s upgrades") % TAB_NAMES[tab]
	tab_heading.add_theme_color_override("font_color", TAB_COLOURS[tab])
	for id: String in tab_buttons:
		tab_buttons[id].add_theme_stylebox_override("normal", _box(CARD if id != tab else CARD.lerp(TAB_COLOURS[id], 0.45), TAB_COLOURS[id], 4))
	for card: String in card_buttons:
		card_buttons[card].visible = state in [State.PLAYING, State.PAUSED] and rules.can_use(card)
	perk_button.visible = state in [State.PLAYING, State.PAUSED] and rules.perks.unlocked(rules)
	if perk_button.visible:
		var waiting: bool = not rules.perks.state["offer"].is_empty()
		perk_button.text = "Choose a perk! (P)" if waiting else "Perks (P)" if rules.perks.next_wave < 0 else "Perks (P)   next: wave %d" % rules.perks.next_wave
		perk_button.add_theme_color_override("font_color", GOLD if waiting else Color.WHITE)
	var items := tab_items()
	_refresh_slots(items.is_empty())
	hide_button.text = hide_text()
	for i in upgrade_buttons.size():
		if i >= items.size() and upgrade_buttons[i].has_focus(): # it has just been hidden
			(upgrade_buttons[items.size() - 1] if not items.is_empty() else hide_button).grab_focus()
		upgrade_buttons[i].visible = i < items.size()
		if i >= items.size():
			continue
		if tab == "ultimate":
			if weapon == "":
				_refresh_weapon(upgrade_buttons[i], items[i], in_workshop)
			else:
				_refresh_part(upgrade_buttons[i], items[i])
		else:
			_refresh_upgrade(upgrade_buttons[i], items[i], in_workshop)
	_refresh_unlock(in_workshop)


## The line above the buttons, beside Hide maxed.
func _refresh_slots(empty: bool) -> void:
	if empty and progress.hide_maxed and (tab != "ultimate" or weapon != ""):
		slot_label.text = "Everything here is at its top level."
	elif tab != "ultimate":
		slot_label.text = ""
	elif state in [State.PLAYING, State.PAUSED] and not rules.armoury().is_empty():
		slot_label.text = "Press a weapon to switch it on or off. %d switches left this run." % (GameSettings.TOWER_WEAPON_TOGGLES - rules.weapons.state["toggles"])
	elif weapon != "":
		slot_label.text = "%s. %s" % [GameSettings.TOWER_ULTIMATES[weapon]["name"], GameSettings.TOWER_ULTIMATES[weapon]["tip"]]
	else:
		slot_label.text = "Overlords drop stones about every %d waves: one for each tier." % GameSettings.TOWER_STONE_WAVES


func _refresh_upgrade(button: Button, id: String, in_workshop: bool) -> void:
	var info: Dictionary = GameSettings.TOWER_UPGRADES[id]
	var price := progress.upgrade_cost(id) if in_workshop else rules.cost(id)
	var maxed := rules.is_maxed(id)
	var affordable := not maxed and (progress.coins >= price if in_workshop else rules.can_buy(id))
	var next := "" if maxed else "\nNext level: %s" % GameSettings.tower_format(rules.value_at(id, rules.level(id) + 1), info["format"])
	_fill_button(button, info["name"], _value_text(id),
		"Max" if maxed else ("%s coins" if in_workshop else "$ %s") % GameSettings.format_number(price),
		(GOLD if in_workshop else CASH) if affordable else GREY,
		"%s\nNow: %s%s" % [info["tip"], _value_text(id), next],
		TAB_COLOURS[tab] if affordable else DIM_EDGE)


## A weapon you own: opens its upgrades in the Workshop, or switches it on and
## off in a run.
func _refresh_weapon(button: Button, id: String, in_workshop: bool) -> void:
	var info: Dictionary = GameSettings.TOWER_ULTIMATES[id]
	var levels := 0
	var parts: Dictionary = rules.armoury()[id]
	for part: String in parts:
		levels += parts[part]
	var value := "Lv. %d" % levels
	var note := "Upgrade"
	var on := true
	if not in_workshop:
		on = rules.weapons.is_on(rules, id)
		value = "On" if on else "Off"
		note = ""
		if on and rules.weapons.time_left(id) > 0.0:
			value = "%d s" % ceili(rules.weapons.time_left(id))
			note = "working"
		elif on and info["parts"].has("cooldown"):
			note = "in " + GameSettings.tower_time_text(rules.weapons.wait_left(id))
		elif not on and not rules.weapons.state["off"].has(id):
			note = "Gremlin!"
	_fill_button(button, info["name"], value, note, STONE if on else GREY, info["tip"], TAB_COLOURS["ultimate"] if on else DIM_EDGE)


func _refresh_part(button: Button, part: String) -> void:
	var info: Dictionary = GameSettings.TOWER_ULTIMATES[weapon]["parts"][part]
	var level: int = progress.ultimates[weapon][part]
	var top := GameSettings.tower_ultimate_max(weapon, part)
	var maxed := level >= top
	var price := 0 if maxed else GameSettings.tower_ultimate_cost(weapon, part, level)
	var can := not maxed and progress.stones >= price
	var tip := "%s\nLevel %d of %d" % [info["tip"], level, top]
	if not maxed:
		tip += "\nNext level: %s" % GameSettings.tower_format(GameSettings.tower_ultimate_value(weapon, part, level + 1), info["format"])
	_fill_button(button, info["name"], GameSettings.tower_format(GameSettings.tower_ultimate_value(weapon, part, level), info["format"]),
		"Max" if maxed else "%s stones" % GameSettings.format_number(price), STONE if can else GREY, tip, TAB_COLOURS["ultimate"] if can else DIM_EDGE)


## Unlocks are bought between runs, so a run doesn't show the button.
func _refresh_unlock(in_workshop: bool) -> void:
	var text := ""
	var can := false
	if tab == "ultimate":
		if weapon != "":
			text = "Back to all weapons"
			can = true
			unlock_button.tooltip_text = ""
		elif progress.weapon_cost() >= 0:
			text = "Choose a new ultimate weapon\n%s stones" % GameSettings.format_number(progress.weapon_cost())
			can = progress.stones >= progress.weapon_cost()
			unlock_button.tooltip_text = "Pick one of three. The choices stay the same until you buy one."
	elif progress.next_unlock(tab) != "":
		var group := progress.next_unlock(tab)
		var info: Dictionary = GameSettings.TOWER_UNLOCKS[group]
		text = "Unlock %s\n%s coins" % [info["name"], GameSettings.format_number(info["coins"])]
		can = progress.coins >= info["coins"]
		unlock_button.tooltip_text = "\n".join(progress.group_ids(group).map(func(id: String) -> String: return "%s: %s" % [GameSettings.TOWER_UPGRADES[id]["name"], GameSettings.TOWER_UPGRADES[id]["tip"]]))
	unlock_button.visible = text != "" and in_workshop
	unlock_button.text = text
	unlock_button.add_theme_color_override("font_color", (STONE if tab == "ultimate" else GOLD) if can else GREY)


## Sets a button's words and colours.
func _fill_button(button: Button, title: String, value: String, price: String, price_colour: Color, tip: String, border: Color) -> void:
	button.get_node("%Name").text = title
	button.get_node("%Value").text = value
	button.get_node("%Price").text = price
	button.get_node("%Price").add_theme_color_override("font_color", price_colour)
	button.tooltip_text = tip
	# Not "disabled", so tooltips and the controller frame still work on it.
	if button.get_meta("look", Color.BLACK) != border:
		button.set_meta("look", border)
		button.add_theme_stylebox_override("normal", _box(CARD, border, 4))
		button.add_theme_stylebox_override("hover", _box(CARD.lightened(0.1), border.lightened(0.2), 4))
		button.add_theme_stylebox_override("pressed", _box(CARD.darkened(0.2), border, 4))


func _value_text(id: String) -> String:
	return GameSettings.tower_format(rules.value(id), GameSettings.TOWER_UPGRADES[id]["format"])


## One decimal place while numbers are small.
func _short(value: float) -> String:
	return "%.1f" % value if value < 100.0 else GameSettings.format_number(value)


# --- Building the screen ---

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	# Top bar: name on the left, then cash, coins and the best wave.
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 12)
	bar.size = Vector2(1240, 48)
	bar.add_theme_constant_override("separation", 24)
	add_child(bar)
	var title := _label("The Tower", 34, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	cash_label = _label("", 28, CASH)
	bar.add_child(cash_label)
	coins_label = _label("", 22, GOLD)
	bar.add_child(coins_label)
	gems_label = _label("", 20, GEM)
	bar.add_child(gems_label)
	stones_label = _label("", 20, STONE)
	bar.add_child(stones_label)
	best_label = _label("", 20, SOFT)
	bar.add_child(best_label)

	board = BOARD_SCRIPT.new()
	board.name = "Board"
	board.rules = rules
	board.position = Vector2(16, TOP)
	board.size = GameSettings.TOWER_FIELD
	add_child(board)

	banner = _label("", 26, GOLD)
	banner.position = Vector2(16, TOP + 14)
	banner.size = Vector2(GameSettings.TOWER_FIELD.x, 36)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(banner)

	var hint := _label("1 to 9 and 0 buy   ·   Q / E or LB / RB change tab   ·   - / + or X change speed   ·   Esc or Start pause", 15, SOFT)
	hint.position = Vector2(16, TOP + GameSettings.TOWER_FIELD.y + 10)
	hint.size = Vector2(GameSettings.TOWER_FIELD.x, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)

	var uses := HBoxContainer.new()
	uses.position = Vector2(28, TOP + GameSettings.TOWER_FIELD.y - 56)
	uses.add_theme_constant_override("separation", 8)
	add_child(uses)
	play_parts.append(uses)
	for entry in [["demon_mode", "F"], ["nuke", "G"]]:
		var info: Dictionary = GameSettings.TOWER_CARDS[entry[0]]
		card_buttons[entry[0]] = _small_button("%s (%s)" % [info["name"], entry[1]], info["tip"], _use_card.bind(entry[0]), info["name"].to_pascal_case())
		card_buttons[entry[0]].add_theme_font_size_override("font_size", 18)
		uses.add_child(card_buttons[entry[0]])

	perk_button = _small_button("", "Choose perks, and see the ones you have", _open_perks, "Perks")
	perk_button.add_theme_font_size_override("font_size", 18)
	uses.add_child(perk_button)
	_build_panel()
	play_parts.append_array([bar, board, hint])
	menu = MENU_SCRIPT.new()
	menu.game = self
	add_child(menu)
	cards_screen = CARDS_SCRIPT.new()
	cards_screen.game = self
	add_child(cards_screen)
	lab_screen = LAB_SCRIPT.new()
	lab_screen.game = self
	add_child(lab_screen)
	missions_screen = MISSIONS_SCRIPT.new()
	missions_screen.game = self
	add_child(missions_screen)
	store_screen = STORE_SCRIPT.new()
	store_screen.game = self
	add_child(store_screen)
	perks_screen = PERKS_SCRIPT.new()
	perks_screen.game = self
	add_child(perks_screen)
	modules_screen = MODULES_SCRIPT.new()
	modules_screen.game = self
	add_child(modules_screen)
	move_child(banner, cards_screen.get_index()) # messages show over all seven
	_build_workshop_card()

	pause_box = _make_popup("Paused", "Your run is saved if you leave.\nGiving up ends it, but you keep its coins.", [["Resume", _resume], ["Cards", _save_and_show_cards], ["Workshop", _save_and_leave], ["Give up", _give_up], ["Main menu", _save_and_show_menu]])
	over_box = _make_popup("The tower has fallen", "", [["Workshop", _show_workshop], ["Play again", _start_run], ["Main menu", _show_menu]])
	over_text = over_box.get_node("%Text")
	over_note = _label("", 24, GOLD)
	over_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_text.get_parent().add_child(over_note)
	over_text.get_parent().move_child(over_note, over_text.get_index() + 1)
	add_child(pause_box)
	add_child(over_box)
	new_run_box = _make_popup("Start a new run?", "", [["Keep it", _close_new_run_box], ["Start new run", _start_run]])
	new_run_text = new_run_box.get_node("%Text")
	add_child(new_run_box)
	_build_weapon_box()
	_build_perk_box()


func _build_weapon_box() -> void:
	weapon_box = _make_popup("Choose an ultimate weapon", "", [["Not now", _close_weapon_box]])
	add_child(weapon_box)
	weapon_box.get_child(0).gui_input.connect(func(event: InputEvent) -> void: # a click outside the card
		if event is InputEventMouseButton and event.pressed:
			_close_weapon_box())
	weapon_box.get_child(1).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var column: Control = weapon_box.get_node("%Text").get_parent()
	column.add_child(row)
	column.move_child(row, weapon_box.get_node("%Text").get_index() + 1)
	for i in GameSettings.TOWER_WEAPON_CHOICES:
		var button := _small_button("", "", _pick_weapon.bind(i), "Weapon%d" % (i + 1))
		button.custom_minimum_size = Vector2(260, 270)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 18)
		for look in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(look, _box(CARD.lerp(STONE, 0.25 if look == "hover" else 0.1), STONE))
		var icon := TowerIcon.new("shield", STONE, 60)
		icon.name = "Icon"
		icon.position = Vector2(100, 18)
		icon.size = Vector2(60, 60)
		button.add_child(icon)
		weapon_buttons.append(button)
		row.add_child(button)


func _build_perk_box() -> void:
	perk_box = _make_popup("Perks", "", [["Auto pick", _toggle_auto_perks], ["Close", _close_perks]])
	add_child(perk_box)
	perk_auto = perk_box.get_node("%AutoPick")
	for button: Button in [perk_auto, perk_box.get_node("%Close")]:
		button.custom_minimum_size.y = 44
	var text: Label = perk_box.get_node("%Text")
	text.add_theme_font_size_override("font_size", 17)
	var column := text.get_parent()
	for i in GameSettings.TOWER_PERK_CHOICES + GameSettings.TOWER_LABS["perk_options"]["max"]:
		var button := _small_button("", "", _take_perk.bind(i), "Perk%d" % (i + 1))
		button.custom_minimum_size = Vector2(760, 56)
		button.add_theme_font_size_override("font_size", 17)
		column.add_child(button)
		column.move_child(button, text.get_index() + 1 + i)
		perk_choices.append(button)
	var list := ScrollContainer.new()
	list.custom_minimum_size = Vector2(760, 84)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(list)
	column.move_child(list, perk_choices.back().get_index() + 1)
	perk_taken = _label("", 16, SOFT)
	perk_taken.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	perk_taken.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(perk_taken)


## The right side: tower health, wave, speed, 6 upgrade buttons and the tabs.
func _build_panel() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(PANEL_X, TOP)
	column.size = Vector2(PANEL_WIDTH, 632)
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	play_parts.append(column)

	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 8)
	column.add_child(status)
	stats_label = _label("", 14, SOFT)
	health_bar = _bar(Color("2fcf9a"), 28)
	health_label = _label("", 18, Color.WHITE)
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	health_bar.add_child(health_label)
	status.add_child(_status_card([_label("Tower", 20, Color.WHITE), stats_label, health_bar]))
	wave_label = _label("", 20, Color.WHITE)
	enemy_label = _label("", 14, SOFT)
	wave_bar = _bar(Color("ff9a4d"), 28)
	wave_bar.max_value = 1.0
	status.add_child(_status_card([wave_label, enemy_label, wave_bar]))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	tab_heading = _label("", 22, Color.WHITE)
	tab_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tab_heading)
	row.add_child(_small_button("-", "Slower", _change_speed.bind(-1), "Slower"))
	speed_label = _label("", 18, SOFT)
	speed_label.custom_minimum_size = Vector2(104, 0)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(speed_label)
	row.add_child(_small_button("+", "Faster", _change_speed.bind(1), "Faster"))

	slot_label = _label("", 15, SOFT)
	slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hide_button = _small_button("", "Leaves out upgrades and research at their top level (H)", _toggle_hide_maxed, "HideMaxed")
	hide_button.custom_minimum_size = Vector2(112, 30)
	hide_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hide_button.add_theme_font_size_override("font_size", 15)
	for look in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = hide_button.get_theme_stylebox(look).duplicate()
		style.set_content_margin_all(3)
		hide_button.add_theme_stylebox_override(look, style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.add_child(slot_label)
	line.add_child(hide_button)
	column.add_child(line)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for i in BUTTON_COUNT:
		var button := _upgrade_button(i)
		upgrade_buttons.append(button)
		grid.add_child(button)

	unlock_button = _small_button("", "", _buy_unlock, "Unlock")
	unlock_button.custom_minimum_size = Vector2(0, 62)
	unlock_button.add_theme_font_size_override("font_size", 17)
	column.add_child(unlock_button)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	column.add_child(tabs)
	for id: String in TAB_NAMES:
		var button := Button.new()
		button.text = TAB_NAMES[id]
		button.name = TAB_NAMES[id]
		button.custom_minimum_size = Vector2(0, 54)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_stylebox_override("hover", _box(CARD.lerp(TAB_COLOURS[id], 0.3), TAB_COLOURS[id], 4))
		button.add_theme_stylebox_override("pressed", _box(CARD.lerp(TAB_COLOURS[id], 0.6), TAB_COLOURS[id], 4))
		button.pressed.connect(_choose_tab.bind(id))
		tab_buttons[id] = button
		tabs.add_child(button)


func _status_card(rows: Array) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(CARD, Color("39407a")))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2((PANEL_WIDTH - 8) / 2, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	card.add_child(column)
	for item: Control in rows:
		column.add_child(item)
	return card


## An upgrade: its name on the left, value and price on the right.
func _upgrade_button(index: int) -> Button:
	var button := Button.new()
	button.name = "Upgrade%d" % (index + 1)
	button.custom_minimum_size = Vector2((PANEL_WIDTH - 8) / 2, 0)
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_buy.bind(index))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	row.offset_top = 3
	row.offset_bottom = -3
	button.add_child(row)
	var name_label := _label("", 16, Color.WHITE)
	name_label.name = "Name"
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(name_label)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size = Vector2(94, 0)
	column.add_theme_constant_override("separation", 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	var value_label := _label("", 20, Color.WHITE)
	value_label.name = "Value"
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(value_label)
	var price_label := _label("", 16, CASH)
	price_label.name = "Price"
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(price_label)
	for label: Label in [name_label, value_label, price_label]:
		label.owner = button
		label.unique_name_in_owner = true
	return button


## Shown over the play area between runs.
func _build_workshop_card() -> void:
	workshop_card = VBoxContainer.new()
	workshop_card.position = Vector2(16 + GameSettings.TOWER_FIELD.x / 2 - 200, TOP + 400)
	workshop_card.size = Vector2(400, 0)
	workshop_card.add_theme_constant_override("separation", 10)
	add_child(workshop_card)
	var text := _label("Your tower shoots by itself. Buy upgrades to hold out as long as you can.", 17, SOFT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	workshop_card.add_child(text)
	intro = text
	continue_button = _small_button("Continue run", "", _continue_run, "ContinueRun")
	workshop_card.add_child(continue_button)
	start_button = _small_button("Start run", "", _ask_new_run, "StartRun")
	workshop_card.add_child(start_button)
	workshop_card.add_child(_small_button("Main menu", "", _show_menu, "MainMenu"))


func _small_button(text: String, tip: String, action: Callable, node_name: String) -> Button:
	var button := Button.new()
	button.text = text
	button.name = node_name
	button.tooltip_text = tip
	button.custom_minimum_size = Vector2(44, 44)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", _box(BUTTON, BUTTON.lightened(0.35)))
	button.add_theme_stylebox_override("hover", _box(BUTTON.lightened(0.12), BUTTON.lightened(0.6)))
	button.add_theme_stylebox_override("pressed", _box(BUTTON.darkened(0.25), BUTTON.lightened(0.35)))
	button.pressed.connect(func() -> void:
		Sound.play("upgrade_ding")
		action.call())
	return button


func _bar(colour: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.0
	bar.custom_minimum_size = Vector2(0, height)
	for part in [["background", Color("0b0d20")], ["fill", colour]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		style.set_corner_radius_all(5)
		bar.add_theme_stylebox_override(part[0], style)
	return bar


func _box(fill: Color, border: Color, margin := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(margin)
	return style


## A dimmed screen with a card in the middle: a heading, some text and buttons.
## Each button is [text, what it does]; its node name is the text in PascalCase.
func _make_popup(heading: String, text: String, buttons: Array) -> Control:
	var popup := Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_to_group("pad_screen")
	popup.hide()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(centre)
	var card := PanelContainer.new()
	var style := _box(CARD, GOLD.darkened(0.2))
	style.set_border_width_all(4)
	style.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(460, 0)
	centre.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)

	var title := _label(heading, 38, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var body := _label(text, 20, Color.WHITE)
	body.name = "Text"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(body)
	body.owner = popup
	body.unique_name_in_owner = true
	for entry in buttons:
		var button := _small_button(entry[0], "", entry[1], String(entry[0]).to_pascal_case())
		button.custom_minimum_size = Vector2(0, 52)
		column.add_child(button)
		button.owner = popup
		button.unique_name_in_owner = true
	return popup


func _label(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

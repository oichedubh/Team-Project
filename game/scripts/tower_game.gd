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
## The screen is built in code as a tall phone-shaped screen, `phone`, in the
## middle of the window: in a run, the play area (tower_board.gd) on top and
## the upgrades below. The same upgrades are the shop in a run (cash) and the
## Workshop (coins). The look is in tower_ui.gd and the rules in tower_rules.gd.

enum State { MENU, CARDS, LAB, MISSIONS, EVENT, STORE, BOTS, RELICS, PERKS, MODULES, VAULT, WORKSHOP, PLAYING, PAUSED, OVER }

const BOARD_SCRIPT := preload("res://scripts/tower_board.gd")
const MENU_SCRIPT := preload("res://scripts/tower_menu.gd")
const LAB_SCRIPT := preload("res://scripts/tower_lab.gd")
const STORE_SCRIPT := preload("res://scripts/tower_store.gd")
const MISSIONS_SCRIPT := preload("res://scripts/tower_missions.gd")
const EVENT_SCRIPT := preload("res://scripts/tower_event_screen.gd")
const BOTS_SCRIPT := preload("res://scripts/tower_bots_screen.gd")
const RELICS_SCRIPT := preload("res://scripts/tower_relics_screen.gd")
const PERKS_SCRIPT := preload("res://scripts/tower_perk_plan.gd")
const VAULT_SCRIPT := preload("res://scripts/tower_vault.gd")
const MODULES_SCRIPT := preload("res://scripts/tower_module_screen.gd")
const CARDS_SCRIPT := preload("res://scripts/tower_cards.gd")
const INFO_SCRIPT := preload("res://scripts/tower_wave_info.gd")
const TIP_SCRIPT := preload("res://scripts/tower_tip_box.gd")
const GOLD := Color("ffe08a")
const CASH := Color("6fe36a")
const CASH_SIGN := Color("5fa85f") # the $ at the top of a run...
const CASH_FULL := Color("39ff14") # ...and when interest pays the most it can
const GEM := Color("f08cf0")
const STONE := Color("3fe05a")
const CELL := Color("7df0c8")
const SOFT := Color(0.8, 0.8, 0.94)
const GREY := Color(0.58, 0.58, 0.72)
const TAB_COLOURS := {"attack": TowerUI.BLUE, "defence": TowerUI.PINK, "utility": Color("ffd21f"), "ultimate": TowerUI.LIME}
const TAB_ICONS := {"attack": "sword", "defence": "shield", "utility": "star", "ultimate": "stone"}
const LAB_COLOUR := Color("5fe0c0")
const TAB_NAMES := {"attack": "Attack", "defence": "Defence", "utility": "Utility", "ultimate": "Ultimate"}
const BUTTON_COUNT := 23 # the Attack tab has the most, with its Enhancements
const MEDAL := Color("ffb45a")
const TILE_WIDTH := (TowerUI.INSIDE - TowerUI.GAP) / 2.0
const STATUS_HEIGHT := 78.0
const STRIP_HEIGHT := 44.0
const TABS_HEIGHT := 54.0
# The tabs along the bottom: name, picture and what they open.
const NAV := [["Battle", "swords"], ["Workshop", "workshop"], ["Cards", "cards"], ["Modules", "module"], ["Lab", "lab"], ["Store", "store"]]
const NAV_STATES := {State.MENU: "Battle", State.WORKSHOP: "Workshop", State.CARDS: "Cards", State.MODULES: "Modules", State.LAB: "Lab", State.STORE: "Store"}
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
var event_screen: Control
var bots_screen: Control
var relics_screen: Control
var store_screen: Control
var phone: Control # the tall screen in the middle that holds everything
var phone_back: ColorRect
var sides_hint: Label # the keys, beside the phone when the window's wide
var nav: Control
var nav_buttons := {} # name -> its button
var nav_dots := {} # name -> the red dot on it
var run_parts: Array[Control] = [] # shown only in a run
var shop_parts: Array[Control] = [] # shown in a run and in the Workshop
var workshop_header: Dictionary
var field: Control # clips the board
var panel: Control # the upgrades and their tabs
var strip: Panel
var shop_list: ScrollContainer
var weapon_rows := {} # weapon id -> its card in the Workshop, and its three cells
var boss_bar: ProgressBar
var boss_label: Label
var tier_note: Label
var enemy_health_label: Label
var regen_label: Label
var coin_label: Label
var tip_box: Control # what an upgrade, weapon, perk or research does
var info_box: Control # the waves and numbers of this run
var board: Control
var cash_label: Label
var cash_sign: TowerIcon # bright green when interest pays the most it can
var coins_label: Label
var gems_label: Label
var stones_label: Label
var cells_label: Label
var unlock_button: Button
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
var lab_button: Button # on the field
var barrage_button: Button
var orb_row: HBoxContainer # moves the Extra orb card's orbs, once researched
var orb_label: Label
var gift_button: Button # the gem gift
var block_button: Button # the floating gem
var card_buttons := {} # card id -> its button on the field
var workshop_card: Control
var slot_label: Label
var continue_button: Button
var start_button: Button
var ask_box: Control # yes or no: a big purchase, or something that can't be undone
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
var vault_screen: Control
var weapon_buttons: Array[Button] = []
var banner: Label
var pause_box: Control
var over_box: Control
var over_text: Label
var over_note: Label

var lab_in_run := false # the Lab was opened from a run, which waits

var _banked_cells := 0 # the same for cells
var _banked := 0 # coins from this run already added to `coins`
var _blocks := 0 # floating gems pressed this run...
var _block_wave := 0 # ...and the wave of the last
var _block_time := 0.0
var _ask_then := Callable()
var _ask_from: Control # what had the focus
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
	rules.lab_choice = progress.lab_choice
	rules.unlocks = progress.unlocks
	rules.ultimates = progress.ultimates
	rules.pluses = progress.pluses
	rules.packs = progress.packs
	rules.masteries = progress.masteries
	rules.kept_out = progress.kept_out
	rules.vault = progress.vault_choice
	rules.bots.kit = progress.bots
	rules.enhance = progress.enhance
	rules.power = progress.power
	rules.relics = progress.relics.bonuses
	rules.rescues = progress.rescues
	rules.perk_plan = progress.perk_plan
	_go_tall(true)
	_build_screen()
	_show_menu()
	_check_research()


## The other games are 1280 by 720. This one fits a tall screen of at least
## TowerUI.WIDTH by HEIGHT in the window, whatever its shape.
func _go_tall(on: bool) -> void:
	var window := get_window()
	window.content_scale_size = Vector2i(TowerUI.WIDTH, TowerUI.HEIGHT) if on else GameSettings.WINDOW_SIZE
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if on else Window.CONTENT_SCALE_ASPECT_KEEP


## Leaving in the middle of a run saves it, and its coins.
func _exit_tree() -> void:
	_go_tall(false)
	if progress and (state in [State.PLAYING, State.PAUSED] or lab_in_run):
		_save_run()


# --- Saving ---

## Moves this run's whole coins into the total, and notes the best wave.
func _bank_coins() -> void:
	var earned := floori(rules.coins_earned)
	if earned > _banked:
		progress.coins += earned - _banked
		_banked = earned
	var cells := floori(rules.cells_earned)
	if cells > _banked_cells:
		progress.cells += cells - _banked_cells
		_banked_cells = cells
	if progress.reach_wave(rules.tier, rules.wave):
		_new_best = true


## Saves the run exactly as it is, with its coins banked.
func _save_run() -> void:
	_bank_coins()
	_save_timer = GameSettings.TOWER_AUTOSAVE
	progress.saved_run = rules.save_run()
	progress.saved_run["banked"] = _banked
	progress.saved_run["banked_cells"] = _banked_cells
	progress.saved_run["new_best"] = _new_best
	progress.saved_run["pace"] = speed()
	progress.saved_run["blocks"] = [_blocks, _block_wave]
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
	progress.start_run(rules.tier)
	_enter_run("Wave 1" if progress.bests.max() > 0 else "Your tower shoots by itself. Spend cash below to keep it standing.")


func _continue_run() -> void:
	progress.tier = progress.saved_run.get("tier", 1)
	rules.best_wave = progress.best(progress.tier)
	rules.gear = progress.modules.effects()
	rules.load_run(progress.saved_run)
	_banked = int(progress.saved_run.get("banked", 0))
	_banked_cells = int(progress.saved_run.get("banked_cells", 0))
	_new_best = bool(progress.saved_run.get("new_best", false))
	var blocks: Variant = progress.saved_run.get("blocks")
	if blocks is Array and blocks.size() == 2:
		_blocks = int(blocks[0])
		_block_wave = int(blocks[1])
	speed_index = maxi(0, speeds().find(float(progress.saved_run.get("pace", 1.0))))
	_enter_run("Back to wave %d" % rules.wave)


func _enter_run(text: String) -> void:
	_end_timer = 0.0
	board.clear_effects()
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
	_leave_field(State.WORKSHOP)
	if progress.claim_welcome():
		Sound.play("away_fanfare")
		_show_banner("Welcome to the Workshop: +%d coins" % GameSettings.TOWER_WELCOME_COINS)


func _show_menu() -> void:
	_leave_field(State.MENU)


func _show_cards() -> void:
	_leave_field(State.CARDS)


func _show_lab() -> void:
	_leave_field(State.LAB)


## The Lab over a run. The run stays on the field and waits.
func _open_lab_in_run() -> void:
	if state != State.PLAYING or not progress.lab_open():
		return
	_save_run() # which banks its coins, to spend there
	lab_in_run = true
	_set_state(State.LAB)


func _back_to_run() -> void:
	_set_state(State.PLAYING)


func _show_store() -> void:
	_leave_field(State.STORE)


func _show_perk_plan() -> void:
	_leave_field(State.PERKS)


func _show_modules() -> void:
	_leave_field(State.MODULES)


func _show_vault() -> void:
	_leave_field(State.VAULT)


func _show_missions() -> void:
	_leave_field(State.MISSIONS)


func _show_bots() -> void:
	_leave_field(State.BOTS)


func _show_relics() -> void:
	_leave_field(State.RELICS)


func _show_event() -> void:
	_leave_field(State.EVENT)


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
	_clear_banner()
	_banner_after = ""
	lab_in_run = false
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
	_banked_cells = 0
	_blocks = 0
	_block_wave = 0
	board.clear_effects()


func _to_all_games() -> void:
	get_tree().change_scene_to_file(GameSettings.START_MENU_SCENE)


func _set_state(new_state: State) -> void:
	state = new_state
	lab_in_run = lab_in_run and state == State.LAB
	pause_box.visible = state == State.PAUSED
	over_box.visible = state == State.OVER and _end_timer <= 0.0
	new_run_box.visible = false
	ask_box.visible = false
	weapon_box.visible = false
	perk_box.visible = false
	info_box.visible = false
	tip_box.hide()
	perks_screen.visible = state == State.PERKS
	modules_screen.visible = state == State.MODULES
	vault_screen.visible = state == State.VAULT
	menu.visible = state == State.MENU
	cards_screen.visible = state == State.CARDS
	lab_screen.visible = state == State.LAB
	missions_screen.visible = state == State.MISSIONS
	event_screen.visible = state == State.EVENT
	bots_screen.visible = state == State.BOTS
	relics_screen.visible = state == State.RELICS
	store_screen.visible = state == State.STORE
	var in_run := state in [State.PLAYING, State.PAUSED, State.OVER]
	for part in run_parts:
		part.visible = in_run
	for part in shop_parts:
		part.visible = in_run or state == State.WORKSHOP
	workshop_card.visible = state == State.WORKSHOP
	workshop_header["bar"].visible = state == State.WORKSHOP
	phone_back.color = TowerUI.NIGHT if in_run else TowerUI.BODY
	nav.visible = NAV_STATES.has(state) and not lab_in_run
	for name_on: String in nav_buttons:
		var here: bool = NAV_STATES.get(state, "") == name_on
		TowerUI.dress(nav_buttons[name_on], TowerUI.flat(TowerUI.HEADER if here else TowerUI.NAV), TowerUI.flat(TowerUI.HEADER.darkened(0.0 if here else 0.45)), TowerUI.flat(TowerUI.HEADER))
	sides_hint.text = _keys_text()
	_layout()
	continue_button.visible = not progress.saved_run.is_empty()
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
	elif state == State.EVENT:
		event_screen.open()
	elif state == State.BOTS:
		bots_screen.open()
	elif state == State.RELICS:
		relics_screen.open()
	elif state == State.STORE:
		store_screen.open()
	elif state == State.PERKS:
		perks_screen.open()
	elif state == State.MODULES:
		modules_screen.open()
	elif state == State.VAULT:
		vault_screen.open()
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
	if state == State.PAUSED or ask_box.visible and state == State.PLAYING or perk_box.visible or info_box.visible or (tip_box.visible and state == State.PLAYING): # these stop the clock
		return
	var game_delta := delta * speed()
	if state == State.PLAYING:
		var events := rules.step(game_delta)
		if not progress.auto_buy.is_empty():
			rules.auto_buy(progress.auto_buy)
		board.add_effects()
		_react(events)
		progress.play_time(delta)
		_block_time += delta
		_save_timer -= delta
		if _save_timer <= 0.0 and state == State.PLAYING:
			_save_run()
	elif state == State.OVER and _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0 and progress.vault_choice.get("auto_restart", 0) == 1:
			var ended := rules.wave
			_start_run()
			_show_banner("That run ended at wave %d. Here's a new one!" % ended)
		elif _end_timer <= 0.0:
			_show_over_box()
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_clear_banner()
			if _banner_after != "":
				Sound.play("away_fanfare")
				_show_banner(_banner_after)
				_banner_after = ""
	_place_board()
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
		Sound.play("tower_select")
		var names := rules.last_free_upgrades.map(func(id: String) -> String: return GameSettings.TOWER_UPGRADES[id]["name"])
		_show_banner("Wave %d   ·   Free %s!" % [rules.wave, " and ".join(names) if names.size() < 4 else "upgrades: %d" % names.size()])
	if events.has(TowerRules.Event.PACKAGE):
		Sound.play("tower_select")
		_show_banner("Wave %d   ·   A recovery package repaired the tower" % rules.wave)
	if events.has(TowerRules.Event.WAVE_SKIPPED):
		Sound.play("tower_select")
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
		while rules.gift_modules > 0:
			rules.gift_modules -= 1
			_find(progress.modules.gift())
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
	_find(progress.modules.drop(rules.tier, rules.wave, 1.0, rules.foe("boss", "third")))
	if rules.over:
		progress.save()
	else:
		_save_run() # so the Overlord can't be beaten twice for twice the gems


## Fleets can drop both kinds of shards, and they and elites can leave a module.
func _beat_special(kind: String) -> void:
	var fleet: bool = GameSettings.TOWER_ENEMIES[kind]["group"] == "fleet"
	if fleet:
		var found: Dictionary = progress.modules.fleet_shards(rules.tier, rules.wave)
		_show_banner("%s beaten%s" % [kind.capitalize(), "!" if found.is_empty() else ": +%d %s shards" % [found["shards"], GameSettings.TOWER_MODULE_KINDS[found["kind"]]["name"]]])
	_find(progress.modules.drop(rules.tier, rules.wave, 1.0 if fleet else GameSettings.TOWER_DROP_SHARE, 0.0, fleet))
	if not fleet and rules.has_mastery("deep_pockets"):
		_find(progress.modules.scavenge(rules.tier, rules.mastery("deep_pockets")))
	if fleet and not rules.over:
		_save_run()


## Says what was left behind, after whatever the banner is showing now.
func _find(left: Dictionary) -> void:
	var broken := 0
	progress.count_missions({"module": int(left.has("module")), "rerolls": left.get("rerolls", 0)})
	if left.has("module"):
		broken = progress.modules.shatter_new([left["module"]] as Array[Dictionary])
	if broken > 0:
		_banner_after = "Rare module found, and shattered for %d shards" % broken
	elif left.has("module"):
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
	if state in [State.MENU, State.CARDS, State.LAB, State.WORKSHOP] and not lab_in_run:
		_empty_field()


## Brings in new missions, and counts what the run did towards them.
func _check_missions() -> void:
	progress.update_missions()
	if Engine.get_process_frames() % 30 == 0:
		progress.events.update(progress)
	progress.count_missions(rules.did)
	rules.did.clear()
	if not progress.missions_finished.is_empty():
		Sound.play("away_fanfare")
		_show_banner("Mission done: %s" % ", ".join(progress.missions_finished))
		progress.missions_finished.clear()
	if not progress.events.news.is_empty():
		Sound.play("tower_select")
		_show_banner("Event goal: %s" % progress.events.news.back())
		progress.events.news.clear()


func _show_over_box() -> void:
	_end_timer = 0.0
	over_text.text = "You reached wave %d on tier %d\n%s enemies beaten\n+%s coins to spend in the Workshop" % [rules.wave, rules.tier, GameSettings.tower_number(rules.kills), GameSettings.tower_number(_banked)]
	if _banked_cells > 0:
		over_text.text += "\n+%s cells for Lab boosts" % GameSettings.tower_number(_banked_cells)
	over_note.text = "New best wave!" if _new_best else "Best: wave %d" % progress.best(rules.tier)
	if progress.labs["round_stats"] > 0:
		over_text.text += "\n\nTime %s   ·   %s coins a minute\nDamage dealt %s   ·   Damage taken %s\nCash earned $%s" % [GameSettings.tower_time_text(rules.run_time),
			GameSettings.tower_number(_banked / maxf(1.0, rules.run_time / 60.0)), GameSettings.tower_number(rules.damage_dealt), GameSettings.tower_number(rules.hurt_total), GameSettings.tower_number(rules.cash_total)]
	if _new_best:
		Sound.play("away_fanfare")
	_set_state(State.OVER)
	over_box.get_node("%Workshop").grab_focus.call_deferred()


func _show_banner(text: String) -> void:
	banner.text = text
	banner.show()
	_banner_timer = 2.5


func _clear_banner() -> void:
	banner.text = ""
	banner.hide()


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
	shop_list.scroll_vertical = 0
	_refresh()


func _next_tab(by: int) -> void:
	var ids := TAB_NAMES.keys()
	_choose_tab(ids[posmod(ids.find(tab) + by, ids.size())])


## What the open tab lists, in button order: upgrades, or weapons in a run, or
## in the Workshop [weapon, part] for each part of each weapon.
func tab_items() -> Array:
	if tab == "ultimate":
		if state != State.WORKSHOP:
			return rules.armoury().keys()
		var parts := []
		for id: String in progress.ultimates:
			for part: String in GameSettings.TOWER_ULTIMATES[id]["parts"].keys() + (["plus"] if progress.plus_open() and GameSettings.TOWER_ULTIMATES[id].has("plus") else []):
				if not progress.hide_maxed or progress.part_level(id, part) < GameSettings.tower_ultimate_max(id, part):
					parts.append([id, part])
		return parts
	var found := GameSettings.TOWER_UPGRADES.keys().filter(func(id: String) -> bool:
		return GameSettings.TOWER_UPGRADES[id]["tab"] == tab and progress.is_open(id) and not (progress.hide_maxed and rules.is_maxed(id)))
	if state == State.WORKSHOP and progress.enhance_open():
		found.append_array(_enhance_items())
	return found


## The tab's Enhancements, as "enhance/damage": the ones that are open, and the next.
func _enhance_items() -> Array:
	var found := []
	for id: String in GameSettings.TOWER_ENHANCE:
		if GameSettings.TOWER_ENHANCE[id]["tab"] != tab or progress.hide_maxed and progress.enhance_cost(id) < 0:
			continue
		found.append("enhance/" + id)
		if progress.enhance_wait(id) > 0.0:
			break
	return found


## Hide maxed, on the upgrade panel and in the Lab: leaves out what's at its
## top level. Remembered.
func _toggle_hide_maxed() -> void:
	progress.hide_maxed = not progress.hide_maxed
	progress.save()
	_refresh()


## Auto buy for one upgrade on the open tab: it buys itself with cash. If there
## are more, the cheapest goes first. It's remembered.
func _toggle_auto_buy(index: int) -> void:
	var items := tab_items()
	if state != State.PLAYING or tab == "ultimate" or index < 0 or index >= items.size():
		return
	var id: String = items[index]
	if progress.auto_buy.has(id):
		progress.auto_buy.erase(id)
	else:
		progress.auto_buy.append(id)
	progress.save()
	Sound.play("tower_select")
	_refresh()


func hide_text() -> String:
	return "Show maxed" if progress.hide_maxed else "Hide maxed"


func _focus_upgrades() -> void:
	(upgrade_buttons[0] if upgrade_buttons[0].visible else tab_buttons[tab] if not hide_button.visible else hide_button).grab_focus()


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
	if tab == "ultimate" and state == State.WORKSHOP:
		_buy_part(items[index][0], items[index][1])
		return
	var id: String = items[index]
	var worked := false
	if tab == "ultimate":
		_toggle_weapon(id)
	elif id.begins_with("enhance/"):
		worked = progress.buy_enhance(id.get_slice("/", 1))
	elif state == State.PLAYING:
		worked = rules.buy(id)
	else:
		worked = progress.buy_upgrade(id)
	if worked:
		Sound.play("tower_select")
		if state == State.WORKSHOP:
			_empty_field()
	_refresh()


func _buy_part(id: String, part: String) -> void:
	if progress.part_level(id, part) >= GameSettings.tower_ultimate_max(id, part):
		return
	spend("stones", GameSettings.tower_ultimate_cost(id, part, progress.part_level(id, part)), _buy_part_now.bind(id, part))


func _buy_part_now(id: String, part: String) -> void:
	if progress.buy_part(id, part):
		Sound.play("tower_select")
		_empty_field()
	_refresh()


# --- Asking first ---

func ask(title: String, text: String, yes: String, action: Callable) -> void:
	_ask_then = action
	_ask_from = get_viewport().gui_get_focus_owner()
	ask_box.get_node("%Title").text = title
	ask_box.get_node("%Text").text = text
	ask_box.get_node("%Yes").text = yes
	ask_box.show()
	ask_box.get_node("%Cancel").grab_focus.call_deferred()


## Does it at once, unless it's a big purchase and Settings says to ask.
## `money` is gems, stones, cells or medals.
func spend(money: String, price: int, action: Callable) -> void:
	var held: int = progress.get(money)
	if price < GameSettings.TOWER_ASK_FROM[money] or price > held or str(Prefs.get_value(GameSettings.TOWER_ASK_KEY, true)) != "true":
		action.call() # which says so if there isn't enough
		return
	ask("Spend %s %s?" % [GameSettings.tower_number(price), money], "You have %s, and will have %s left.\nYou can stop this question in Settings, under Display." % [GameSettings.tower_number(held), GameSettings.tower_number(held - price)], "Spend", action)


func _ask_yes() -> void:
	var action := _ask_then
	_close_ask()
	action.call()


func _close_ask() -> void:
	ask_box.hide()
	_ask_then = Callable()
	if is_instance_valid(_ask_from) and _ask_from.is_visible_in_tree():
		_ask_from.grab_focus.call_deferred()


# --- Gems on the field ---

## The floating gem, the gem gift, or both.
func _collect_gems() -> void:
	if state != State.PLAYING:
		return
	var got := 0
	if gift_button.visible and progress.claim_gift():
		got += GameSettings.TOWER_GIFT_GEMS
	if block_button.visible:
		got += _press_block()
	_say_gems(got)


func _press_block() -> int:
	progress.press_block()
	progress.count_missions({"block": 1})
	_blocks += 1
	_block_wave = rules.wave
	return GameSettings.TOWER_BLOCK_GEMS


func _say_gems(got: int) -> void:
	if got == 0:
		return
	Sound.play("tower_select")
	_show_banner("+%d gems" % got)
	_save_run() # so they can't be had twice
	_focus_upgrades.call_deferred()
	_refresh()


func _refresh_gems() -> void:
	gift_button.visible = state in [State.PLAYING, State.PAUSED] and progress.gift["ready"] > 0
	gift_button.get_meta("count").text = "×%d" % progress.gift["ready"] if progress.gift["ready"] > 1 else ""
	block_button.visible = state in [State.PLAYING, State.PAUSED] and progress.block_due(rules.wave, _blocks, _block_wave)
	if block_button.visible: # it drifts round the field
		var middle := Vector2(TowerUI.WIDTH / 2.0, field.size.y * 0.46)
		block_button.position = middle + Vector2(cos(_block_time * 0.25) * 190.0, sin(_block_time * 0.25) * field.size.y * 0.16) - block_button.size / 2.0


func _toggle_weapon(id: String) -> void:
	var weapon_name: String = GameSettings.TOWER_ULTIMATES[id]["name"]
	if rules.weapons.toggle(rules, id):
		_show_banner("%s switched %s" % [weapon_name, "off" if rules.weapons.state["off"].has(id) else "on"])


## Demon mode and Nuke, once a run each.
func _use_card(card: String) -> void:
	if state == State.PLAYING and rules.use_card(card):
		Sound.play("boss_war_horn" if card == "demon_mode" else "smoke_poof")
		board.add_effects()
		_focus_upgrades.call_deferred()
	_refresh()


func _barrage() -> void:
	if state == State.PLAYING and rules.weapons.barrage(rules):
		Sound.play("boss_war_horn")
		_focus_upgrades.call_deferred()
	_refresh()


## The wide button under the upgrades: opens more of them, or offers a
## new ultimate weapon.
func _buy_unlock() -> void:
	if state != State.WORKSHOP or not unlock_button.visible:
		return
	if tab == "ultimate":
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
			TowerUI.tile(button, TowerUI.TILE.lerp(kind["colour"], 0.12), kind["colour"], 10)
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
	weapon_box.get_node("%Text").text = "You have %s stones. One costs %s." % [GameSettings.tower_number(progress.stones), GameSettings.tower_number(progress.weapon_cost())]
	for i in weapon_buttons.size():
		var button: Button = weapon_buttons[i]
		button.visible = i < offered.size()
		if button.visible:
			var info: Dictionary = GameSettings.TOWER_ULTIMATES[offered[i]]
			button.text = info["name"]
			button.get_node("Tip").text = info["tip"]
			button.get_node("Icon").show_kind(info["icon"])
	weapon_box.show()
	weapon_buttons[0].grab_focus.call_deferred()


func _pick_weapon(index: int) -> void:
	spend("stones", progress.weapon_cost(), _pick_weapon_now.bind(index))


func _pick_weapon_now(index: int) -> void:
	var id: String = progress.offer_weapons()[index]
	if not progress.buy_weapon(id):
		weapon_box.get_node("%Text").text = "You need %s stones for one, and have %s." % [GameSettings.tower_number(progress.weapon_cost()), GameSettings.tower_number(progress.stones)]
		return
	Sound.play("away_fanfare")
	weapon_box.hide()
	_empty_field()
	_refresh()
	weapon_rows[id]["cells"].values()[0].grab_focus.call_deferred()


func _close_weapon_box() -> void:
	weapon_box.hide()
	unlock_button.grab_focus.call_deferred()


# --- Input ---

func _input(event: InputEvent) -> void:
	if menu.settings_open():
		return # the Settings window handles its own keys
	if ask_box.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_close_ask()
		return
	var asks: bool = event.is_action_pressed("item_options") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T)
	if tip_box.visible:
		if asks or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			tip_box.close()
		return
	var focused := get_viewport().gui_get_focus_owner()
	if asks and focused != null and focused.has_meta("about"): # Y or T: what is this?
		get_viewport().set_input_as_handled()
		focused.get_meta("about").call()
		return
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
	if info_box.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_I):
			get_viewport().set_input_as_handled()
			_close_info()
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
	if state in [State.CARDS, State.LAB, State.MISSIONS, State.EVENT, State.STORE, State.BOTS, State.RELICS, State.PERKS, State.MODULES, State.VAULT]:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			var here: Control = {State.CARDS: cards_screen, State.LAB: lab_screen, State.MODULES: modules_screen, State.VAULT: vault_screen}.get(state)
			if here != null and here.close_box():
				return
			if lab_in_run:
				_back_to_run()
			elif state == State.BOTS:
				_show_store()
			else:
				_show_menu()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if state == State.PLAYING:
			_set_state(State.PAUSED)
		elif state == State.PAUSED:
			_resume()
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
		elif event.physical_keycode == KEY_J:
			_barrage()
		elif event.physical_keycode == KEY_K:
			_collect_gems()
		elif event.physical_keycode == KEY_BRACKETLEFT:
			_shift_orbs(-1)
		elif event.physical_keycode == KEY_BRACKETRIGHT:
			_shift_orbs(1)
		elif event.physical_keycode == KEY_P:
			_open_perks()
		elif event.physical_keycode == KEY_I:
			_open_info()
		elif event.physical_keycode == KEY_H:
			_toggle_hide_maxed()
		elif event.physical_keycode == KEY_B:
			_toggle_auto_buy(upgrade_buttons.find(focused))
		elif event.physical_keycode == KEY_L:
			_open_lab_in_run()
	elif event.is_action_pressed("cheer"): # X on a controller: next speed, then back to ×1
		speed_index = (speed_index + 1) % speeds().size()


# --- What the screen shows ---

func _refresh() -> void:
	nav_dots["Store"].visible = progress.gems_ready()
	nav_dots["Modules"].visible = progress.modules.opened and progress.modules.tickets > 0
	nav_dots["Battle"].visible = state != State.MENU and (progress.missions_ready() > 0 or progress.events.ready() > 0 or not progress.milestones_ready().is_empty())
	for name_on: String in nav_buttons:
		var icon: TowerIcon = nav_buttons[name_on].get_meta("icon")
		icon.colour = TowerUI.LILAC if NAV_STATES.get(state, "") == name_on else TowerUI.NAV_ICON
		if name_on == "Modules":
			icon.show_kind("module" if progress.modules.opened else "lock")
	if state == State.MENU:
		menu.refresh()
	elif state == State.LAB:
		lab_screen.refresh()
	elif state == State.MISSIONS:
		missions_screen.refresh()
	elif state == State.EVENT:
		event_screen.refresh()
	elif state == State.STORE:
		store_screen.refresh()
	elif state == State.RELICS:
		relics_screen.tick()
	elif state not in [State.CARDS, State.PERKS, State.MODULES, State.VAULT]: # those change only when something is pressed
		_refresh_shop()


func _refresh_shop() -> void:
	var in_workshop := state == State.WORKSHOP
	if in_workshop:
		fill_header(workshop_header)
	else:
		_refresh_run()
	tab_heading.text = "%s UPGRADES" % TAB_NAMES[tab].to_upper() if tab != "ultimate" or in_workshop else "ULTIMATE WEAPONS"
	for id: String in tab_buttons:
		TowerUI.neon_if_new(tab_buttons[id], TAB_COLOURS[id], 1.0 if id == tab else 0.75)
		tab_buttons[id].get_meta("icon").colour = TAB_COLOURS[id] if id == tab else Color(TAB_COLOURS[id].darkened(0.3), 0.55)
	strip.add_theme_stylebox_override("panel", TowerUI.flat(Color.TRANSPARENT if in_workshop else TAB_COLOURS[tab].darkened(0.3)))
	var items := tab_items()
	_refresh_slots(items.is_empty())
	hide_button.get_meta("icon").show_kind("box_on" if progress.hide_maxed else "box_off")
	hide_button.visible = tab != "ultimate" or in_workshop
	var cells := tab == "ultimate" and in_workshop
	if cells:
		_refresh_weapon_rows()
	for id: String in weapon_rows:
		weapon_rows[id]["card"].visible = cells and items.any(func(item: Array) -> bool: return item[0] == id)
	for i in upgrade_buttons.size():
		var used := not cells and i < items.size()
		if not used and upgrade_buttons[i].has_focus(): # it has just been hidden
			(upgrade_buttons[items.size() - 1] if not cells and not items.is_empty() else hide_button if hide_button.visible else tab_buttons[tab]).grab_focus()
		upgrade_buttons[i].visible = used
		var can_auto := used and tab != "ultimate" and not in_workshop
		upgrade_buttons[i].custom_minimum_size.y = 104 if can_auto else 84
		upgrade_buttons[i].get_meta("auto").visible = can_auto
		upgrade_buttons[i].get_meta("auto_room").visible = can_auto
		if not used:
			continue
		if can_auto:
			upgrade_buttons[i].get_meta("auto").get_meta("icon").show_kind("box_on" if progress.auto_buy.has(items[i]) else "box_off")
			upgrade_buttons[i].get_meta("auto").modulate.a = 0.35 if rules.is_maxed(items[i]) else 1.0
		if tab == "ultimate":
			_refresh_weapon(upgrade_buttons[i], items[i])
		else:
			_refresh_upgrade(upgrade_buttons[i], items[i], in_workshop)
	_refresh_unlock(in_workshop)


## The top of the screen in a run: money, the tower, the wave and what to press.
func _refresh_run() -> void:
	cash_label.text = GameSettings.tower_number(floorf(rules.cash))
	cash_sign.colour = CASH_FULL if rules.is_interest_full() else CASH_SIGN
	coins_label.text = GameSettings.tower_number(progress.coins + floori(rules.coins_earned) - _banked)
	gems_label.text = GameSettings.tower_number(progress.gems)
	stones_label.text = GameSettings.tower_number(progress.stones)
	stones_label.get_parent().visible = progress.stones > 0
	var cells := progress.cells + floori(rules.cells_earned) - _banked_cells
	cells_label.text = GameSettings.tower_number(cells)
	cells_label.get_parent().visible = cells > 0
	var full := rules.value("health")
	health_bar.max_value = full
	health_bar.value = rules.health
	health_label.text = "%s / %s" % [GameSettings.tower_number(rules.health if rules.health > full + 0.5 else minf(ceilf(rules.health), roundf(full))), GameSettings.tower_number(full)]
	stats_label.text = GameSettings.tower_number(rules.value("damage") + rules.rage())
	regen_label.text = _value_text("regen")
	coin_label.text = "×%s" % (("%.2f" % rules.kill_coin_rate()) if rules.kill_coin_rate() < 100.0 else GameSettings.tower_number(rules.kill_coin_rate()))
	tier_note.text = "Tier %d" % rules.tier
	wave_label.text = "Wave %d" % rules.wave
	wave_bar.value = rules.wave_progress()
	enemy_label.text = _short(rules.enemy_damage())
	enemy_health_label.text = _short(rules.enemy_health())
	speed_label.text = "×%s" % (("%.2f" if fmod(speed(), 0.5) > 0.0 else "%.1f") % speed())
	var bosses := rules.enemies.filter(func(enemy: Dictionary) -> bool: return enemy["kind"] == "boss")
	boss_bar.visible = not bosses.is_empty()
	if boss_bar.visible:
		boss_bar.max_value = bosses[0]["max_health"]
		boss_bar.value = bosses[0]["health"]
		boss_label.text = "%s / %s" % [GameSettings.tower_number(maxf(0.0, bosses[0]["health"])), GameSettings.tower_number(bosses[0]["max_health"])]
	for card: String in card_buttons:
		card_buttons[card].visible = state in [State.PLAYING, State.PAUSED] and rules.can_use(card)
	barrage_button.visible = state in [State.PLAYING, State.PAUSED] and rules.weapons.can_barrage(rules)
	lab_button.visible = state in [State.PLAYING, State.PAUSED] and progress.lab_open()
	_refresh_gems()
	orb_row.visible = state in [State.PLAYING, State.PAUSED] and rules.has_adjuster()
	if orb_row.visible:
		orb_label.text = "Orbs\n%s" % GameSettings.tower_format(rules.extra_reach(), "range")
		for button: Node in orb_row.get_children():
			if button is Button:
				button.disabled = not rules.can_shift_orbs()
	perk_button.visible = state in [State.PLAYING, State.PAUSED] and rules.perks.unlocked(rules)
	if perk_button.visible:
		var waiting: bool = not rules.perks.state["offer"].is_empty()
		perk_button.text = "Choose a perk!" if waiting else "View perks" if rules.perks.next_wave < 0 else "Perks: wave %d" % rules.perks.next_wave
		TowerUI.tile_if_new(perk_button, Color("a03df0") if waiting else Color("4a2a86"), Color("c9a8ff"), 4)


## The Workshop's cards for the ultimate weapons you own.
func _refresh_weapon_rows() -> void:
	for id: String in progress.ultimates:
		for part: String in weapon_rows[id]["cells"]:
			_refresh_part(weapon_rows[id]["cells"][part], id, part)


## The line above the buttons, beside Hide maxed.
func _refresh_slots(empty: bool) -> void:
	slot_label.text = ""
	if empty and progress.hide_maxed and (tab != "ultimate" or not progress.ultimates.is_empty()):
		slot_label.text = "Everything here is at its top level."
	elif tab == "ultimate" and state != State.WORKSHOP:
		slot_label.text = "Press a weapon to switch it on or off." if not empty else "You don't own any yet. Buy one in the Workshop."
	elif tab == "ultimate" and empty:
		slot_label.text = "Every Overlord drops stones: one for each tier."
	slot_label.visible = slot_label.text != ""


func _refresh_enhance(button: Button, id: String) -> void:
	var price := progress.enhance_cost(id)
	var wait := progress.enhance_wait(id)
	var info: Dictionary = GameSettings.TOWER_ENHANCE[id]
	_fill_button(button, "Enhance: %s" % info["name"], _times(id, progress.enhance.get(id, 0)) if wait <= 0.0 else "Locked",
		"Max" if price < 0 else GameSettings.tower_number(price) if wait <= 0.0 else "", "coin" if price >= 0 and wait <= 0.0 else "", wait <= 0.0 and price >= 0 and progress.coins >= price,
		info["tip"] if wait <= 0.0 else "Spend %s more coins on this tab's Enhancements first" % GameSettings.tower_number(wait))


func _refresh_upgrade(button: Button, id: String, in_workshop: bool) -> void:
	if id.begins_with("enhance/"):
		_refresh_enhance(button, id.get_slice("/", 1))
		return
	var info: Dictionary = GameSettings.TOWER_UPGRADES[id]
	var price := progress.upgrade_cost(id) if in_workshop else rules.cost(id)
	var maxed := rules.is_maxed(id)
	var affordable := not maxed and (progress.coins >= price if in_workshop else rules.can_buy(id))
	var next := "\nLevel %d/%d" % [rules.level(id), info["max"]]
	if not maxed:
		next += "\nNext level: %s" % GameSettings.tower_format(rules.value_at(id, rules.level(id) + 1), info["format"])
	_fill_button(button, info["name"], _value_text(id),
		"Max" if maxed else GameSettings.tower_number(price) if in_workshop else "$ " + GameSettings.tower_number(price),
		"coin" if in_workshop and not maxed else "", affordable,
		"%s\nNow: %s%s" % [info["tip"], _value_text(id), next])


## A weapon in a run: press it to switch it on or off.
func _refresh_weapon(button: Button, id: String) -> void:
	var info: Dictionary = GameSettings.TOWER_ULTIMATES[id]
	var on := rules.weapons.is_on(rules, id)
	var value := "On" if on else "Off"
	var note := ""
	if on and rules.weapons.time_left(id) > 0.0:
		value = "%d s" % ceili(rules.weapons.time_left(id))
		note = "working"
	elif on and info["parts"].has("cooldown"):
		note = "in " + GameSettings.tower_time_text(rules.weapons.wait_left(id))
	elif not on and not rules.weapons.state["off"].has(id):
		note = "Gremlin!"
	_fill_button(button, info["name"], value, note, "", on, info["tip"])


func _refresh_part(button: Button, id: String, part: String) -> void:
	var info := GameSettings.tower_ultimate_part(id, part)
	var level := progress.part_level(id, part)
	var top := GameSettings.tower_ultimate_max(id, part)
	var maxed := level >= top
	button.visible = not (maxed and progress.hide_maxed) and (part != "plus" or progress.plus_open())
	var price := 0 if maxed else GameSettings.tower_ultimate_cost(id, part, level)
	var tip := "%s\nLevel %d/%d" % [info["tip"], level, top]
	if not maxed:
		tip += "\nNext level: %s" % GameSettings.tower_format(GameSettings.tower_ultimate_value(id, part, level + 1), info["format"])
	_fill_button(button, info["name"], GameSettings.tower_format(GameSettings.tower_ultimate_value(id, part, level), info["format"]),
		"Max" if maxed else GameSettings.tower_number(price), "" if maxed else "stone", not maxed and progress.stones >= price, tip)


## Unlocks are bought between runs, so a run doesn't show the button.
func _refresh_unlock(in_workshop: bool) -> void:
	var text := ""
	var can := false
	var price := ""
	if tab == "ultimate":
		if progress.weapon_cost() >= 0:
			text = "New Ultimate Weapon"
			price = GameSettings.tower_number(progress.weapon_cost())
			can = progress.stones >= progress.weapon_cost()
			unlock_button.tooltip_text = "Pick one of three. The choices stay the same until you buy one."
	elif progress.next_unlock(tab) != "":
		var group := progress.next_unlock(tab)
		var info: Dictionary = GameSettings.TOWER_UNLOCKS[group]
		text = "Unlock %s" % info["name"]
		price = GameSettings.tower_number(info["coins"])
		can = progress.coins >= info["coins"]
		unlock_button.tooltip_text = "\n".join(progress.group_ids(group).map(func(id: String) -> String: return "%s: %s" % [GameSettings.TOWER_UPGRADES[id]["name"], GameSettings.TOWER_UPGRADES[id]["tip"]]))
	unlock_button.visible = text != "" and in_workshop
	unlock_button.get_node("%Name").text = text
	unlock_button.get_node("%Price").text = price
	unlock_button.get_node("%Icon").show_kind("stone" if tab == "ultimate" else "coin")
	unlock_button.get_node("%Icon").colour = STONE if tab == "ultimate" else GOLD
	unlock_button.modulate.a = 1.0 if can else 0.8
	TowerUI.tile_if_new(unlock_button, TowerUI.TILE if can else TowerUI.DARK_TILE, TowerUI.EDGE if can else TowerUI.DARK_EDGE)


## Sets an upgrade's words. The cell on it is bright when you can press it.
func _fill_button(button: Button, title: String, value: String, price: String, icon: String, can: bool, tip: String) -> void:
	button.get_node("%Name").text = title
	button.get_node("%Value").text = value
	button.get_node("%Price").text = price
	button.get_node("%Icon").visible = icon != ""
	button.get_node("%Icon").show_kind(icon if icon != "" else "coin")
	button.get_node("%Icon").colour = STONE if icon == "stone" else MEDAL if icon == "medal" else GOLD
	button.tooltip_text = tip
	# Not "disabled", so tooltips and the controller frame still work on it.
	if not button.has_meta("can") or button.get_meta("can") != can:
		button.set_meta("can", can)
		button.get_node("%Price").modulate.a = 1.0 if can else 0.5
		var edge := TowerUI.CELL_EDGE if can else TowerUI.CELL_EDGE.darkened(0.55)
		var top := TowerUI.box(TowerUI.TILE, edge, 2, Color(edge, 0.25))
		top.border_width_bottom = 1
		button.get_node("%Top").add_theme_stylebox_override("panel", top)
		var bottom := TowerUI.box(TowerUI.CELL_FILL if can else TowerUI.CELL_FILL.darkened(0.5), edge, 2, Color(edge, 0.25))
		bottom.border_width_top = 1
		button.get_node("%Bottom").add_theme_stylebox_override("panel", bottom)


func _value_text(id: String) -> String:
	return GameSettings.tower_format(rules.value(id), GameSettings.TOWER_UPGRADES[id]["format"])


## One decimal place while numbers are small.
func _short(value: float) -> String:
	return "%.1f" % value if value < 100.0 else GameSettings.tower_number(value)


# --- What things do ---

## Opens the box about the upgrade or weapon on button `index`.
func _about_item(index: int) -> void:
	var items := tab_items()
	if state not in [State.PLAYING, State.WORKSHOP] or index >= items.size():
		return
	if tab == "ultimate":
		_about_weapon(items[index], upgrade_buttons[index])
		return
	var id: String = items[index]
	if id.begins_with("enhance/"):
		_about_enhance(id.get_slice("/", 1), upgrade_buttons[index])
		return
	var info: Dictionary = GameSettings.TOWER_UPGRADES[id]
	var level := rules.level(id)
	var what := {"title": info["name"], "text": info["tip"],
		"change": _value_text(id) if rules.is_maxed(id) else "%s » %s" % [_value_text(id), GameSettings.tower_format(rules.value_at(id, level + 1), info["format"])],
		"facts": [["Level", "%d/%d" % [level, info["max"]]]]}
	if state == State.PLAYING and not rules.is_maxed(id):
		what["just_read"] = true
		what["button"] = "Auto buy: %s" % ("on" if progress.auto_buy.has(id) else "off")
		what["action"] = func() -> void:
			_toggle_auto_buy(index)
			_about_item(index)
	if state == State.WORKSHOP and progress.room_kept_out() > 0: # Hands off
		what["facts"].append(["Kept out of free upgrades", "%s (%d of %d used)" % ["Yes" if progress.kept_out.has(id) else "No", progress.kept_out.size(), progress.room_kept_out()]])
		what["button"] = "Let it be free" if progress.kept_out.has(id) else "Keep it out"
		what["action"] = func() -> void:
			progress.keep_out(id)
			_about_item(index)
	tip_box.open(what, upgrade_buttons[index])


func _about_enhance(id: String, back_to: Control) -> void:
	var info: Dictionary = GameSettings.TOWER_ENHANCE[id]
	var level: int = progress.enhance.get(id, 0)
	var wait := progress.enhance_wait(id)
	tip_box.open({"small": "ENHANCEMENT", "title": info["name"], "text": info["tip"] + ("" if wait <= 0.0 else "\n\nIt opens once you've spent %s more coins on this tab's Enhancements." % GameSettings.tower_number(wait)),
		"change": _times(id, level) if level >= info["max"] else "%s » %s" % [_times(id, level), _times(id, level + 1)],
		"facts": [["Level", "%d/%d" % [level, info["max"]]]]}, back_to)


func _times(id: String, level: int) -> String:
	return "×%.2f" % GameSettings.tower_enhance_times(id, level)


## An ultimate weapon: what it does, and each of its parts now.
func _about_weapon(id: String, back_to: Control) -> void:
	var info: Dictionary = GameSettings.TOWER_ULTIMATES[id]
	var levels: Array = rules.armoury()[id].values() if rules.armoury()[id] is Dictionary else rules.armoury()[id]
	var facts := []
	for i in info["parts"].size():
		var part: String = info["parts"].keys()[i]
		facts.append(["%s (%d/%d)" % [info["parts"][part]["name"], levels[i], GameSettings.tower_ultimate_max(id, part)], GameSettings.tower_format(GameSettings.tower_ultimate_value(id, part, levels[i]), info["parts"][part]["format"])])
	if info.has("plus") and progress.ultimates.has(id):
		facts.append([info["plus"]["name"], GameSettings.tower_format(GameSettings.tower_ultimate_value(id, "plus", progress.part_level(id, "plus")), info["plus"]["format"]) if progress.plus_open() else "Own every weapon first"])
	tip_box.open({"small": "ULTIMATE WEAPON", "title": info["name"], "text": info["tip"], "facts": facts}, back_to)


func _about_part(id: String, part: String) -> void:
	var info := GameSettings.tower_ultimate_part(id, part)
	var level := progress.part_level(id, part)
	var top := GameSettings.tower_ultimate_max(id, part)
	var change := GameSettings.tower_format(GameSettings.tower_ultimate_value(id, part, level), info["format"])
	if level < top:
		change += " » " + GameSettings.tower_format(GameSettings.tower_ultimate_value(id, part, level + 1), info["format"])
	tip_box.open({"small": GameSettings.TOWER_ULTIMATES[id]["name"].to_upper(), "title": info["name"], "text": info["tip"], "change": change,
		"facts": [["Level", "%d/%d" % [level, top]]]}, weapon_rows[id]["cells"][part])


## An unseen button over a name, which opens the box about it. Y or T does the
## same for `owner_button`, so the controller's frame skips this one.
func _name_button(over: Control, action: Callable, owner_button: Button = null) -> Button:
	var button := _bare_button(action, "About")
	button.focus_mode = Control.FOCUS_NONE
	TowerUI.dress(button, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.1)), TowerUI.flat(Color(1, 1, 1, 0.2)))
	TowerUI.fill(button)
	over.add_child(button)
	if owner_button != null:
		owner_button.set_meta("about", action)
	return button


# --- Building the screen ---

func _build_screen() -> void:
	theme = TowerUI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = TowerUI.NIGHT.darkened(0.35)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	sides_hint = _label("", 15, Color(SOFT, 0.45))
	sides_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	sides_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sides_hint.offset_left = 24
	sides_hint.offset_bottom = -22
	add_child(sides_hint)

	phone = Control.new()
	phone.name = "Phone"
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.anchor_left = 0.5
	phone.anchor_right = 0.5
	phone.anchor_bottom = 1.0
	phone.offset_left = -TowerUI.WIDTH / 2.0
	phone.offset_right = TowerUI.WIDTH / 2.0
	add_child(phone)
	var edge := Panel.new() # a thin line down each side
	TowerUI.fill(edge, -2, -2, -2, -2)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.NIGHT, TowerUI.HEADER, 0, Color(TowerUI.HEADER, 0.5)))
	phone.add_child(edge)
	phone_back = ColorRect.new()
	phone_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	phone.add_child(phone_back)

	_build_run()
	_build_panel()
	phone.resized.connect(_layout)
	_build_workshop()
	_build_nav()
	menu = _add_screen(MENU_SCRIPT)
	cards_screen = _add_screen(CARDS_SCRIPT)
	lab_screen = _add_screen(LAB_SCRIPT)
	missions_screen = _add_screen(MISSIONS_SCRIPT)
	event_screen = _add_screen(EVENT_SCRIPT)
	bots_screen = _add_screen(BOTS_SCRIPT)
	relics_screen = _add_screen(RELICS_SCRIPT)
	store_screen = _add_screen(STORE_SCRIPT)
	perks_screen = _add_screen(PERKS_SCRIPT)
	modules_screen = _add_screen(MODULES_SCRIPT)
	vault_screen = _add_screen(VAULT_SCRIPT)

	menu.add_boxes()
	banner = _label("", 18, GOLD) # over every screen, and under the boxes below
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_stylebox_override("normal", TowerUI.box(Color(TowerUI.NIGHT, 0.92), GOLD, 8, Color(GOLD, 0.3)))
	banner.position = Vector2(60, TowerUI.HEADER_HEIGHT + 8)
	banner.size = Vector2(TowerUI.WIDTH - 120, 0)
	banner.hide()
	phone.add_child(banner)
	info_box = _add_screen(INFO_SCRIPT)
	info_box.hide()
	tip_box = _add_screen(TIP_SCRIPT)
	tip_box.hide()
	pause_box = _make_popup("Paused", "Your run is saved if you leave.\nGiving up ends it, but you keep its coins.", [["Resume", _resume], ["Cards", _save_and_show_cards], ["Workshop", _save_and_leave], ["Give up", _give_up], ["Main menu", _save_and_show_menu]])
	over_box = _make_popup("The tower has fallen", "", [["Workshop", _show_workshop], ["Play again", _start_run], ["Main menu", _show_menu]])
	over_text = over_box.get_node("%Text")
	over_note = _label("", 24, GOLD)
	over_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_text.add_sibling(over_note)
	phone.add_child(pause_box)
	phone.add_child(over_box)
	new_run_box = _make_popup("Start a new run?", "", [["Keep it", _close_new_run_box], ["Start new run", _start_run]])
	new_run_text = new_run_box.get_node("%Text")
	phone.add_child(new_run_box)
	_build_weapon_box()
	_build_perk_box()
	ask_box = _make_popup("", "", [["Yes", _ask_yes], ["Cancel", _close_ask]])
	phone.add_child(ask_box)


func _add_screen(script: GDScript) -> Control:
	var screen: Control = script.new()
	screen.game = self
	phone.add_child(screen)
	return screen


## Puts the run's parts and the upgrades where they go for this height.
func _layout() -> void:
	var height := phone.size.y
	var in_run := state in [State.PLAYING, State.PAUSED, State.OVER]
	var top := roundf(height * 0.51) if in_run else TowerUI.HEADER_HEIGHT + 14.0
	field.size = Vector2(TowerUI.WIDTH, top)
	_place_board()
	for part: Control in run_parts:
		if part.has_meta("above"): # counted up from the upgrades
			part.position.y = top - part.get_meta("above")
	banner.position.y = 124.0 if in_run else TowerUI.HEADER_HEIGHT + 8.0 # clear of the money
	var bottom := height if in_run else height - TowerUI.NAV_HEIGHT
	panel.position = Vector2(0, top)
	panel.size = Vector2(TowerUI.WIDTH, bottom - top)


## Fits the field to the top half. A long range moves the view further out.
func _place_board() -> void:
	var grown := clampf(field.size.y / GameSettings.TOWER_FIELD.y, TowerUI.WIDTH / GameSettings.TOWER_FIELD.x, 0.9) / rules.arena()
	board.scale = Vector2.ONE * grown
	board.position = (field.size - GameSettings.TOWER_FIELD * grown) / 2.0


## What the keys do here, shown beside the phone when there's room.
func _keys_text() -> String:
	if state in [State.PLAYING, State.PAUSED, State.OVER]:
		return "1 to 9 and 0   buy\nT or Y   what it does\nQ / E or LB / RB   change tab\n- / + or X   speed\nI   wave info\nP   perks\nF / G   Demon mode / Nuke\nJ   Seeker barrage\nK   collect gems\n[ / ]   move Extra orbs\nH   hide maxed\nB   auto buy the marked one\nL   Lab\nEsc or Start   pause"
	if state == State.WORKSHOP:
		return "1 to 9 and 0   buy\nT or Y   what it does\nQ / E or LB / RB   change tab\nH   hide maxed\nEsc or B   back"
	return "Q / E or LB / RB   change tier\nEsc or B   all games" if state == State.MENU else "Esc or B   back"


## The top half of a run: the field, with money, speed and the tower's and the
## wave's numbers over it.
func _build_run() -> void:
	field = Control.new()
	field.clip_contents = true
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.add_child(field)
	board = BOARD_SCRIPT.new()
	board.name = "Board"
	board.rules = rules
	board.size = GameSettings.TOWER_FIELD
	field.add_child(board)

	var money := VBoxContainer.new()
	money.position = Vector2(14, 12)
	money.add_theme_constant_override("separation", 0)
	money.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.add_child(money)
	var made := {}
	for entry in [["cash_sign", CASH_SIGN], ["coin", GOLD], ["gem", GEM], ["stone", STONE], ["cell", CELL]]:
		var row := _icon_label(entry[0], entry[1], 24, 23)
		money.add_child(row)
		made[entry[0]] = row.get_child(1)
	cash_label = made["cash_sign"]
	cash_sign = cash_label.get_parent().get_child(0)
	coins_label = made["coin"]
	gems_label = made["gem"]
	stones_label = made["stone"]
	cells_label = made["cell"]

	perk_button = _small_button("", "Choose perks, and see the ones you have (P)", _open_perks, "Perks")
	perk_button.position = Vector2(172, 12)
	perk_button.size = Vector2(196, 38)
	perk_button.add_theme_font_size_override("font_size", 18)
	phone.add_child(perk_button)
	boss_bar = _bar(TowerUI.PINK, 24)
	boss_bar.position = Vector2(172, 56)
	boss_bar.size = Vector2(196, 24)
	boss_label = _bar_label(boss_bar, 14)
	phone.add_child(boss_bar)
	var pause := _small_button("", "Pause (Esc)", func() -> void: _set_state(State.PAUSED), "Pause")
	pause.position = Vector2(TowerUI.WIDTH - 58, 12)
	pause.size = Vector2(44, 44)
	TowerUI.neon(pause, Color(0.8, 0.8, 0.9), 0.8)
	TowerUI.put_on(pause, TowerIcon.new("menu", Color.WHITE, 28))
	phone.add_child(pause)

	lab_button = _small_button("", "Lab (L)\nThe run waits while you're there.", _open_lab_in_run, "LabInRun")
	lab_button.position = Vector2(TowerUI.WIDTH - 112, 12)
	lab_button.size = Vector2(44, 44)
	TowerUI.neon(lab_button, LAB_COLOUR, 0.8)
	TowerUI.put_on(lab_button, TowerIcon.new("lab", LAB_COLOUR, 28))
	phone.add_child(lab_button)

	var uses := HBoxContainer.new()
	uses.position.x = TowerUI.MARGIN
	uses.set_meta("above", STATUS_HEIGHT + 58.0)
	uses.add_theme_constant_override("separation", 10)
	phone.add_child(uses)
	for entry in [["demon_mode", "F"], ["nuke", "G"]]:
		var info: Dictionary = GameSettings.TOWER_CARDS[entry[0]]
		var button := _small_button("", "%s (%s)\n%s" % [info["name"], entry[1], info["tip"]], _use_card.bind(entry[0]), info["name"].to_pascal_case())
		button.custom_minimum_size = Vector2(48, 44)
		TowerUI.neon(button, TowerUI.LIME)
		TowerUI.put_on(button, TowerIcon.new(info["icon"], Color.WHITE, 30))
		card_buttons[entry[0]] = button
		uses.add_child(button)
	barrage_button = _small_button("", "Seeker barrage (J)\nLaunches a lot of Seekers at once.", _barrage, "Barrage")
	barrage_button.custom_minimum_size = Vector2(48, 44)
	TowerUI.neon(barrage_button, TowerUI.LIME)
	TowerUI.put_on(barrage_button, TowerIcon.new("seeker", Color.WHITE, 30))
	uses.add_child(barrage_button)
	gift_button = _small_button("", "Gem gift (K)\n%d gems, about every %d minutes you play." % [GameSettings.TOWER_GIFT_GEMS, roundi(GameSettings.TOWER_GIFT_TIME / 60.0)], func() -> void:
		if state == State.PLAYING and progress.claim_gift():
			_say_gems(GameSettings.TOWER_GIFT_GEMS), "GemGift")
	gift_button.custom_minimum_size = Vector2(48, 44)
	TowerUI.neon(gift_button, GEM)
	TowerUI.put_on(gift_button, TowerIcon.new("gift", GEM, 30))
	var waiting := _label("", 13, Color.WHITE)
	waiting.position = Vector2(26, 24)
	gift_button.add_child(waiting)
	gift_button.set_meta("count", waiting)
	uses.add_child(gift_button)
	block_button = _small_button("", "Floating gem (K)\nPress it for %d gems." % GameSettings.TOWER_BLOCK_GEMS, func() -> void:
		if state == State.PLAYING:
			_say_gems(_press_block()), "FloatingGem")
	block_button.size = Vector2(44, 44)
	TowerUI.neon(block_button, GEM)
	TowerUI.put_on(block_button, TowerIcon.new("gem", GEM, 30))
	phone.add_child(block_button)

	orb_row = HBoxContainer.new()
	orb_row.add_theme_constant_override("separation", 4)
	uses.add_child(orb_row)
	for entry in [["minus", "Extra orbs nearer ([)", -1, "OrbsNearer"], [], ["add", "Extra orbs further out (])", 1, "OrbsFurther"]]:
		if entry.is_empty():
			orb_label = _label("", 13, Color.WHITE)
			orb_label.custom_minimum_size = Vector2(56, 0)
			orb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			orb_row.add_child(orb_label)
			continue
		var button := _small_button("", entry[1], _shift_orbs.bind(entry[2]), entry[3])
		button.custom_minimum_size = Vector2(38, 44)
		TowerUI.neon(button, TowerUI.LIME, 0.8)
		TowerUI.put_on(button, TowerIcon.new(entry[0], Color.WHITE, 22))
		orb_row.add_child(button)

	var speeds_row := HBoxContainer.new()
	speeds_row.position.x = TowerUI.WIDTH - 210
	speeds_row.size = Vector2(196, 36)
	speeds_row.set_meta("above", STATUS_HEIGHT + 52.0)
	speeds_row.alignment = BoxContainer.ALIGNMENT_END
	phone.add_child(speeds_row)
	speed_label = _label("", 18, Color.WHITE)
	speed_label.custom_minimum_size = Vector2(72, 0)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for entry in [["minus", "Slower (-)", -1, "Slower"], [], ["add", "Faster (+)", 1, "Faster"]]:
		if entry.is_empty():
			speeds_row.add_child(speed_label)
			continue
		var button := _small_button("", entry[1], _change_speed.bind(entry[2]), entry[3])
		button.custom_minimum_size = Vector2(38, 36)
		TowerUI.neon(button, TowerUI.LIME, 0.8)
		TowerUI.put_on(button, TowerIcon.new(entry[0], Color.WHITE, 22))
		speeds_row.add_child(button)

	# The tower's numbers.
	var tower := PanelContainer.new()
	tower.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.TILE, TowerUI.EDGE, 6))
	tower.position.x = TowerUI.MARGIN
	tower.size = Vector2(TILE_WIDTH, STATUS_HEIGHT)
	tower.set_meta("above", STATUS_HEIGHT + 8.0)
	phone.add_child(tower)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	tower.add_child(column)
	var numbers := HBoxContainer.new()
	numbers.add_theme_constant_override("separation", 6)
	column.add_child(numbers)
	var damage := _icon_label("sword", Color.WHITE, 18, 14)
	var regen := _icon_label("heart", Color.WHITE, 18, 14)
	var coins := _icon_label("coin", GOLD, 18, 14)
	stats_label = damage.get_child(1)
	regen_label = regen.get_child(1)
	coin_label = coins.get_child(1)
	for part: Control in [damage, regen, coins]:
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		numbers.add_child(part)
	health_bar = _bar(TowerUI.TEAL, 34)
	health_label = _bar_label(health_bar, 18)
	column.add_child(health_bar)

	# The wave's. Pressing it opens the wave information.
	var wave := _small_button("", "Wave information (I)", _open_info, "WaveInfo")
	TowerUI.tile(wave, TowerUI.TILE, TowerUI.EDGE)
	wave.position.x = TowerUI.MARGIN + TILE_WIDTH + TowerUI.GAP
	wave.size = Vector2(TILE_WIDTH, STATUS_HEIGHT)
	wave.set_meta("above", STATUS_HEIGHT + 8.0)
	phone.add_child(wave)
	tier_note = _label("", 14, SOFT)
	tier_note.position = Vector2(12, 5)
	wave.add_child(tier_note)
	wave_label = _label("", 21, Color.WHITE)
	wave_label.position = Vector2(12, 22)
	wave.add_child(wave_label)
	var hits := _icon_label("sword", Color.WHITE, 17, 14, true)
	var toughness := _icon_label("heart", Color.WHITE, 17, 14, true)
	enemy_label = hits.get_child(0)
	enemy_health_label = toughness.get_child(0)
	for i in 2:
		var row: HBoxContainer = [hits, toughness][i]
		row.alignment = BoxContainer.ALIGNMENT_END
		row.position = Vector2(TILE_WIDTH - 130, 6 + i * 22)
		row.size = Vector2(120, 20)
		wave.add_child(row)
	wave_bar = _bar(TowerUI.TEAL, 10)
	wave_bar.max_value = 1.0
	wave_bar.position = Vector2(10, STATUS_HEIGHT - 20)
	wave_bar.size = Vector2(TILE_WIDTH - 20, 10)
	wave_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave.add_child(wave_bar)
	run_parts.append_array([field, money, perk_button, boss_bar, pause, lab_button, uses, block_button, speeds_row, tower, wave])


func _build_weapon_box() -> void:
	weapon_box = _make_popup("Choose a weapon", "", [["Not now", _close_weapon_box]])
	phone.add_child(weapon_box)
	weapon_box.get_child(0).gui_input.connect(func(event: InputEvent) -> void: # a click outside the card
		if event is InputEventMouseButton and event.pressed:
			_close_weapon_box())
	weapon_box.get_child(1).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var after: Control = weapon_box.get_node("%Text")
	for i in GameSettings.TOWER_WEAPON_CHOICES:
		var button := _small_button("", "", _pick_weapon.bind(i), "Weapon%d" % (i + 1))
		button.custom_minimum_size = Vector2(440, 112)
		button.add_theme_font_size_override("font_size", 1) # its words are drawn by the labels on it
		button.add_theme_color_override("font_color", Color.TRANSPARENT)
		button.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
		button.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
		button.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
		TowerUI.tile(button, TowerUI.TILE, STONE)
		var icon := TowerIcon.new("shield", STONE, 64)
		icon.name = "Icon"
		icon.position = Vector2(14, 24)
		icon.size = Vector2(64, 64)
		button.add_child(icon)
		var title := _label("", 20, Color.WHITE)
		title.position = Vector2(92, 8)
		button.add_child(title)
		var tip := _label("", 15, SOFT)
		tip.name = "Tip"
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		tip.position = Vector2(92, 36)
		tip.size = Vector2(336, 70)
		button.add_child(tip)
		button.draw.connect(func() -> void: title.text = button.text)
		weapon_buttons.append(button)
		after.add_sibling(button)
		after = button


func _build_perk_box() -> void:
	perk_box = _make_popup("Perks", "", [["Auto pick", _toggle_auto_perks], ["Close", _close_perks]])
	phone.add_child(perk_box)
	perk_auto = perk_box.get_node("%AutoPick")
	var text: Label = perk_box.get_node("%Text")
	text.add_theme_font_size_override("font_size", 16)
	var after: Control = text
	for i in GameSettings.TOWER_PERK_CHOICES + GameSettings.TOWER_LABS["perk_options"]["max"]:
		var button := _small_button("", "", _take_perk.bind(i), "Perk%d" % (i + 1))
		button.custom_minimum_size = Vector2(460, 76)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 16)
		after.add_sibling(button)
		after = button
		perk_choices.append(button)
	var list := ScrollContainer.new()
	list.custom_minimum_size = Vector2(460, 150)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	after.add_sibling(list)
	perk_taken = _label("", 15, SOFT)
	perk_taken.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	perk_taken.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	perk_taken.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(perk_taken)


## The upgrades, their heading and the four tabs: the lower half of a run, and
## most of the Workshop.
func _build_panel() -> void:
	panel = Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.add_child(panel)
	shop_parts.append(panel)
	var column := VBoxContainer.new()
	TowerUI.fill(column)
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)

	strip = Panel.new()
	strip.custom_minimum_size = Vector2(0, STRIP_HEIGHT)
	column.add_child(strip)
	var row := HBoxContainer.new()
	TowerUI.fill(row, TowerUI.MARGIN, 4, TowerUI.MARGIN, 4)
	strip.add_child(row)
	tab_heading = _label("", 22, Color.WHITE)
	tab_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tab_heading)
	hide_button = _tick_button("Hide maxed", "Leaves out upgrades and research at their top level (H)", _toggle_hide_maxed, "HideMaxed")
	row.add_child(hide_button)

	slot_label = _label("", 15, SOFT)
	slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot_label.custom_minimum_size = Vector2(0, 46)
	column.add_child(slot_label)

	var rows := make_list(column)
	shop_list = rows.get_parent().get_parent()
	shop_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := _tile_grid()
	rows.add_child(grid)
	for i in BUTTON_COUNT:
		var button := _upgrade_button(i)
		upgrade_buttons.append(button)
		grid.add_child(button)
	for id: String in GameSettings.TOWER_ULTIMATES:
		weapon_rows[id] = _weapon_card(id)
		rows.add_child(weapon_rows[id]["card"])

	unlock_button = _small_button("", "", _buy_unlock, "Unlock")
	unlock_button.custom_minimum_size = Vector2(0, 82)
	rows.add_child(unlock_button)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 2)
	var name_label := _label("", 18, Color.WHITE)
	name_label.name = "Name"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(name_label)
	var price := _icon_label("coin", GOLD, 24, 18, true)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.get_child(0).name = "Price"
	price.get_child(1).name = "Icon"
	words.add_child(price)
	TowerUI.put_on(unlock_button, words)
	_own(unlock_button, [name_label, price.get_child(0), price.get_child(1)])

	var tabs := HBoxContainer.new()
	tabs.custom_minimum_size = Vector2(0, TABS_HEIGHT)
	tabs.add_theme_constant_override("separation", 5)
	column.add_child(tabs)
	for id: String in TAB_NAMES:
		var button := _small_button("", "%s (Q / E, or LB / RB)" % TAB_NAMES[id], _choose_tab.bind(id), TAB_NAMES[id])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var icon := TowerIcon.new(TAB_ICONS[id], Color.WHITE, 32)
		button.set_meta("icon", icon)
		TowerUI.put_on(button, icon)
		tab_buttons[id] = button
		tabs.add_child(button)


func _tile_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", int(TowerUI.GAP))
	grid.add_theme_constant_override("v_separation", int(TowerUI.GAP))
	return grid


## An upgrade: its name on the left, and a cell with its value and price on the right.
func _upgrade_button(index: int) -> Button:
	var button := _bare_button(_buy.bind(index), "Upgrade%d" % (index + 1))
	button.custom_minimum_size = Vector2(TILE_WIDTH, 84)
	TowerUI.tile(button, TowerUI.TILE, TowerUI.EDGE)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TowerUI.fill(row, 12, 5, 6, 5)
	button.add_child(row)
	var name_label := _label("", 17, Color.WHITE)
	name_label.name = "Name"
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_FILL
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	name_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(name_label)
	var room := Control.new()
	room.custom_minimum_size = Vector2(0, 34)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(room)
	row.add_child(left)
	row.add_child(_cell(button, 106, 18, 15))
	TowerUI.fill(_name_button(button, _about_item.bind(index), button), 2, 2, 114, 2)
	# Auto buy, in a run. A controller has it in the box about the upgrade.
	var auto := _tick_button("Auto", "Buys this whenever there's cash for it (B)", _toggle_auto_buy.bind(index), "Auto")
	auto.focus_mode = Control.FOCUS_NONE
	auto.custom_minimum_size = Vector2.ZERO
	auto.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	auto.offset_left = 8
	auto.offset_right = 92
	auto.offset_top = -39
	auto.offset_bottom = -7
	button.add_child(auto)
	button.set_meta("auto", auto)
	button.set_meta("auto_room", room)
	_own(button, [name_label] + button.get_meta("parts"))
	return button


## The blue cell with a value on top and what the next level costs below.
func _cell(button: Button, width: float, value_size: int, price_size: int) -> VBoxContainer:
	var cell := VBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.custom_minimum_size = Vector2(width, 0)
	cell.add_theme_constant_override("separation", 0)
	var top := PanelContainer.new()
	top.name = "Top"
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bottom := PanelContainer.new()
	bottom.name = "Bottom"
	bottom.custom_minimum_size = Vector2(0, 27)
	var value_label := _label("", value_size, Color.WHITE)
	value_label.name = "Value"
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(value_label)
	var price := _icon_label("coin", GOLD, price_size + 4, price_size, true)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.get_child(0).name = "Price"
	price.get_child(1).name = "Icon"
	bottom.add_child(price)
	for part: Control in [top, bottom]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(part)
	button.set_meta("parts", [top, bottom, value_label, price.get_child(0), price.get_child(1)])
	return cell


## A weapon you own, in the Workshop: its name, picture and three things to raise.
func _weapon_card(id: String) -> Dictionary:
	var info: Dictionary = GameSettings.TOWER_ULTIMATES[id]
	var card := PanelContainer.new()
	card.tooltip_text = info["tip"]
	card.add_theme_stylebox_override("panel", TowerUI.box(TowerUI.TILE, TowerUI.EDGE, 2))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	var heading := _label(info["name"], 19, Color("7df0ff"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.custom_minimum_size = Vector2(0, 32)
	heading.add_theme_stylebox_override("normal", TowerUI.flat(TowerUI.STRIP.darkened(0.25)))
	column.add_child(heading)
	var about := func() -> void: _about_weapon(id, weapon_rows[id]["cells"].values()[0])
	heading.mouse_filter = Control.MOUSE_FILTER_PASS
	_name_button(heading, about)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(0, 92)
	column.add_child(row)
	var picture := CenterContainer.new()
	picture.custom_minimum_size = Vector2(98, 0)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(TowerIcon.new(info["icon"], Color("7df0ff"), 62))
	var over := Control.new() # a container would squeeze the button
	over.custom_minimum_size = Vector2(90, 84)
	picture.add_child(over)
	_name_button(over, about)
	row.add_child(picture)
	var cells := {}
	for part: String in info["parts"].keys() + (["plus"] if info.has("plus") else []):
		var button := part_button(_buy_part.bind(id, part), _about_part.bind(id, part), part)
		if part == "plus": # on a line of its own
			button.custom_minimum_size = Vector2(0, 84)
			column.add_child(button)
		else:
			row.add_child(button)
		cells[part] = button
	var space := Control.new()
	space.custom_minimum_size = Vector2(0, 0)
	row.add_child(space)
	return {"card": card, "cells": cells}


## One part of a weapon or a bot: its name, which opens the box about it, over
## its value and price. _fill_button() fills it in.
func part_button(action: Callable, about: Callable, node_name: String) -> Button:
	var button := _bare_button(action, node_name)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TowerUI.dress(button, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.1)), TowerUI.flat(Color(1, 1, 1, 0.2)))
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 0)
	TowerUI.fill(stack, 0, 0, 0, 6)
	button.add_child(stack)
	var name_label := _label("", 13, Color.WHITE)
	name_label.name = "Name"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.custom_minimum_size = Vector2(0, 26)
	_name_button(name_label, about, button)
	stack.add_child(name_label)
	var cell := _cell(button, 0, 17, 14)
	cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(cell)
	_own(button, [name_label] + button.get_meta("parts"))
	return button


## Lets `owner_node` find these by name with get_node("%Name").
func _own(owner_node: Node, parts: Array) -> void:
	for part: Node in parts:
		part.owner = owner_node
		part.unique_name_in_owner = true


## The Workshop's top bar, with the buttons that start a run.
func _build_workshop() -> void:
	workshop_header = make_header(phone, "WORKSHOP")
	workshop_card = workshop_header["row"]
	continue_button = _head_button("Continue run", "", _continue_run, "ContinueRun")
	start_button = _head_button("Start run", "", _ask_new_run, "StartRun")
	workshop_card.add_child(start_button)
	workshop_card.add_child(continue_button)


func _build_nav() -> void:
	nav = HBoxContainer.new()
	nav.name = "Nav"
	nav.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav.offset_top = -TowerUI.NAV_HEIGHT
	nav.add_theme_constant_override("separation", 0)
	phone.add_child(nav)
	var opens := {"Battle": _show_menu, "Workshop": _show_workshop, "Cards": _show_cards, "Modules": _show_modules, "Lab": _show_lab, "Store": _show_store}
	for entry in NAV:
		var button := _bare_button(func() -> void:
			Sound.play("tower_select")
			opens[entry[0]].call(), entry[0])
		button.tooltip_text = "%s%s" % [entry[0], ": free gems!" if entry[0] == "Store" else ""]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, TowerUI.NAV_HEIGHT)
		var icon := TowerIcon.new(entry[1], TowerUI.NAV_ICON, 42)
		button.set_meta("icon", icon)
		TowerUI.put_on(button, icon)
		var dot := TowerIcon.new("dot", Color("ff3548"), 14)
		dot.position = Vector2(60, 12)
		dot.size = Vector2(14, 14)
		dot.hide()
		button.add_child(dot)
		nav_dots[entry[0]] = dot
		nav_buttons[entry[0]] = button
		nav.add_child(button)


# --- Parts that every screen uses ---

## The purple bar on top: money, then the screen's name. "row" is on the right
## of the name, for a button or two.
func make_header(parent: Control, title: String) -> Dictionary:
	var bar := Panel.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = TowerUI.HEADER_HEIGHT
	bar.add_theme_stylebox_override("panel", TowerUI.flat(TowerUI.HEADER))
	parent.add_child(bar)
	var made := {"bar": bar}
	var at := 14.0
	for entry in [["coin", GOLD, 175.0], ["gem", GEM, 145.0], ["stone", STONE, 130.0]]:
		var part := _icon_label(entry[0], entry[1], 26, 23)
		part.position = Vector2(at, 10)
		part.size = Vector2(entry[2], 32)
		at += entry[2]
		bar.add_child(part)
		made[entry[0]] = part.get_child(1)
	var name_label := _label(title, 23, Color.WHITE)
	name_label.position = Vector2(14, 48)
	name_label.size = Vector2(300, 36)
	bar.add_child(name_label)
	made["title"] = name_label
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	TowerUI.fill(row, 150, 50, 12, 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(row)
	made["row"] = row
	return made


func fill_header(made: Dictionary) -> void:
	made["coin"].text = GameSettings.tower_number(progress.coins)
	made["gem"].text = GameSettings.tower_number(progress.gems)
	made["stone"].text = GameSettings.tower_number(progress.stones)


## The black bar at the bottom of a screen that has no tabs.
func make_footer(parent: Control, action: Callable) -> Button:
	var button := _bare_button(action, "Back")
	button.text = "Return to menu"
	button.add_theme_font_size_override("font_size", 22)
	TowerUI.dress(button, TowerUI.flat(TowerUI.NAV), TowerUI.flat(TowerUI.NAV.lightened(0.12)), TowerUI.flat(TowerUI.HEADER))
	button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	button.offset_top = -TowerUI.NAV_HEIGHT
	parent.add_child(button)
	return button


## A list that scrolls. Returns the column to put things in; its grandparent is
## the ScrollContainer. Outside a container it goes between `top` and `bottom`.
func make_list(parent: Control, top := TowerUI.HEADER_HEIGHT, bottom := TowerUI.NAV_HEIGHT) -> VBoxContainer:
	var list := ScrollContainer.new()
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	list.follow_focus = true
	if not parent is Container:
		TowerUI.fill(list, 0, top, 0, bottom)
	parent.add_child(list)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.custom_minimum_size = Vector2(TowerUI.WIDTH, 0)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, int(TowerUI.MARGIN))
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	list.add_child(margin)
	# The bar lies over the margin, so the content stays in the middle.
	var bar := list.get_v_scroll_bar()
	bar.custom_minimum_size.x = 5
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(TowerUI.GAP))
	margin.add_child(column)
	return column


## A picture with words beside it, or words then the picture.
func _icon_label(icon: String, colour: Color, icon_size: float, font_size: int, words_first := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 5)
	var parts: Array[Control] = [TowerIcon.new(icon, colour, icon_size), _label("", font_size, Color.WHITE)]
	if words_first:
		parts.reverse()
	for part in parts:
		row.add_child(part)
	return row


func _bare_button(action: Callable, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.pressed.connect(action)
	return button


## A small button in the purple bar on top.
func _head_button(text: String, tip: String, action: Callable, node_name: String, colour := TowerUI.PURPLE) -> Button:
	var button := _small_button(text, tip, action, node_name)
	button.custom_minimum_size = Vector2(0, 34)
	button.add_theme_font_size_override("font_size", 15)
	TowerUI.neon(button, colour, 1.0, 14.0)
	return button


## A tick box with words, whose picture is in its "icon" meta.
func _tick_button(text: String, tip: String, action: Callable, node_name: String) -> Button:
	var button := _small_button(text, tip, action, node_name)
	button.custom_minimum_size = Vector2(142, 32)
	button.add_theme_font_size_override("font_size", 15)
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var icon := TowerIcon.new("box_off", Color("9fe4ff"), 20)
	icon.position = Vector2(9, 6)
	icon.size = Vector2(20, 20)
	button.set_meta("icon", icon)
	button.add_child(icon)
	return button


## The Extra orb adjuster. It waits while an Overlord is alive.
func _shift_orbs(by: int) -> void:
	rules.shift_orbs(by)
	_place_board()


func _small_button(text: String, tip: String, action: Callable, node_name: String) -> Button:
	var button := Button.new()
	button.text = text
	button.name = node_name
	button.tooltip_text = tip
	button.custom_minimum_size = Vector2(44, 44)
	button.add_theme_font_size_override("font_size", 20)
	TowerUI.neon(button, TowerUI.BLUE)
	button.pressed.connect(func() -> void:
		Sound.play("tower_select")
		action.call())
	return button


func _bar(colour: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.0
	bar.custom_minimum_size = Vector2(0, height)
	bar.add_theme_stylebox_override("background", TowerUI.box(Color("05040c"), colour.lerp(Color.WHITE, 0.75), 2, Color(colour, 0.4)))
	var fill := TowerUI.flat(colour)
	fill.border_color = Color.TRANSPARENT
	fill.set_border_width_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


## Words in the middle of a bar.
func _bar_label(bar: ProgressBar, font_size: int) -> Label:
	var label := _label("", font_size, Color.WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_color_override("font_outline_color", Color("0b2a33"))
	label.add_theme_constant_override("outline_size", 6)
	bar.add_child(label)
	return label


## A dimmed screen with a card in the middle: a heading, some text and buttons.
## Each button is [text, what it does]; its node name is the text in PascalCase.
## With `closer` there's a cross in the corner too.
func _make_popup(heading: String, text: String, buttons: Array, closer := Callable()) -> Control:
	var popup := Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_to_group("pad_screen")
	popup.hide()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(centre)
	var card := PanelContainer.new()
	var style := TowerUI.box(TowerUI.POPUP, TowerUI.EDGE, 18, Color(TowerUI.GLOW, 0.6))
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.shadow_size = 5
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(440, 0)
	centre.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)

	var title := _label(heading, 26, Color.WHITE)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var body := _label(text, 17, Color.WHITE)
	body.name = "Text"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(400, 0)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(body)
	var named: Array[Node] = [title, body]
	for entry in buttons:
		var button := _small_button(entry[0], "", entry[1], String(entry[0]).to_pascal_case())
		button.custom_minimum_size = Vector2(0, 50)
		column.add_child(button)
		named.append(button)
	if closer.is_valid():
		var corner := Control.new() # keeps the cross out of the column
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(corner)
		var cross := _bare_button(closer, "Cross")
		TowerUI.dress(cross, StyleBoxEmpty.new(), TowerUI.flat(Color(1, 1, 1, 0.12)), TowerUI.flat(Color(1, 1, 1, 0.25)))
		cross.tooltip_text = "Close"
		cross.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		cross.offset_left = -36
		cross.offset_right = 4
		cross.offset_top = -4
		cross.offset_bottom = 36
		TowerUI.put_on(cross, TowerIcon.new("cross", Color.WHITE, 26))
		corner.add_child(cross)
		named.append(cross)
	_own(popup, named)
	return popup


func _label(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


# --- Wave information ---

func _open_info() -> void:
	if state == State.PLAYING and not perk_box.visible:
		info_box.open()


func _close_info() -> void:
	info_box.hide()
	_focus_upgrades.call_deferred()

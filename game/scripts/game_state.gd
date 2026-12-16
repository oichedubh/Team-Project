extends Node
## The player's progress: coins, waves, class and upgrade levels, plus saving
## and loading it.
## This is an "autoload": Godot creates it once at start-up and any script can
## reach it as `Game`.

signal coins_changed
signal wave_changed
signal upgrades_changed
## The hero's class changed (or was chosen for the first time).
signal class_changed
## A class switch was asked for; it happens when the current wave ends.
signal pending_class_changed

var coins := 0
var wave := 1
var best_wave := 1
var hero_class := GameSettings.STARTING_CLASS
## False until the player picks a class on first launch.
var has_chosen_class := false
## A class picked mid-wave, waiting for the wave to end. "" means none.
var pending_class := ""
var upgrade_levels := {"power": 0, "toughness": 0, "speed": 0}
## True after losing to a boss: the hero repeats the wave below it.
var farming := false
## The boss wave to go back to when "Try boss again" is clicked.
var boss_wave_to_retry := 0
var sound_on := true

## Where progress is saved. Tests point this somewhere else.
var save_path := GameSettings.SAVE_PATH

var _autosave_timer := Timer.new()


func _ready() -> void:
	load_game()
	_autosave_timer.wait_time = GameSettings.AUTOSAVE_EVERY
	_autosave_timer.timeout.connect(save_game)
	add_child(_autosave_timer)
	_autosave_timer.start()


# Godot sends this when the window's close button is pressed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func set_wave(new_wave: int) -> void:
	wave = maxi(1, new_wave)
	best_wave = maxi(best_wave, wave)
	wave_changed.emit()


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit()


## 1.0 plus every coin bonus. Bonuses add together (design Clarification 9).
func coin_multiplier() -> float:
	return 1.0 + hero_class_data().coin_bonus


# --- Classes ---

## The data file for the current class (or any class, by id).
func hero_class_data(id := "") -> HeroClass:
	if id == "":
		id = hero_class
	return load(GameSettings.HERO_CLASS_FILES[id])


## Picks a class. On first launch it applies at once. Later it waits for the
## current wave to end (the Battle calls apply_pending_class then).
func choose_class(id: String) -> void:
	if not has_chosen_class:
		has_chosen_class = true
		hero_class = id
		pending_class = ""
		class_changed.emit()
		save_game()
		return
	pending_class = "" if id == hero_class else id
	pending_class_changed.emit()


## Called at the start of each wave. Returns true if the class changed.
func apply_pending_class() -> bool:
	if pending_class == "":
		return false
	hero_class = pending_class
	pending_class = ""
	pending_class_changed.emit()
	class_changed.emit()
	return true


# --- Upgrades ---

func upgrade_cost(kind: String) -> int:
	return GameSettings.upgrade_cost(kind, upgrade_levels[kind])


## True when another level would do nothing (Speed at the attack time floor).
func is_upgrade_maxed(kind: String) -> bool:
	if kind == "speed":
		return _speed_time() <= GameSettings.MIN_ATTACK_TIME
	return false


## Buys one level of an upgrade. Returns false if it can't be bought.
func try_buy_upgrade(kind: String) -> bool:
	var cost := upgrade_cost(kind)
	if coins < cost or is_upgrade_maxed(kind) or get_tree().paused: # no shopping while paused
		return false
	coins -= cost
	upgrade_levels[kind] += 1
	coins_changed.emit()
	upgrades_changed.emit()
	return true


# --- Hero stats = class starting stats + upgrades ---
# Flat amount per level, then ×1.02 per level, rounded once at the end.

func _grown_stat(base: int, kind: String) -> int:
	var level: int = upgrade_levels[kind]
	var amount: float = GameSettings.UPGRADES[kind]["amount"]
	return roundi((base + amount * level) * pow(GameSettings.UPGRADE_COMPOUND, level))


func hero_max_health() -> int:
	return _grown_stat(hero_class_data().max_health, "toughness")


func hero_power() -> int:
	return _grown_stat(hero_class_data().power, "power")


func _speed_time() -> float:
	return hero_class_data().attack_time * pow(GameSettings.UPGRADES["speed"]["amount"], upgrade_levels["speed"])


func hero_attack_time() -> float:
	return maxf(GameSettings.MIN_ATTACK_TIME, _speed_time())


# --- Saving and loading ---
# The save is a small JSON text file. On Windows it's in
# %APPDATA%\Godot\app_userdata\Gatewarden\save.json.

func save_game() -> void:
	# A fight in progress isn't saved: on reopening, the wave starts again
	# from its first enemy (design Clarification 11). A class picked mid-wave
	# is saved as the class, since the wave will restart anyway.
	var data := {
		"version": GameSettings.SAVE_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"coins": coins,
		"wave": wave,
		"best_wave": best_wave,
		"hero_class": pending_class if pending_class != "" else hero_class,
		"has_chosen_class": has_chosen_class,
		"upgrade_levels": upgrade_levels,
		"farming": farming,
		"boss_wave_to_retry": boss_wave_to_retry,
		"sound_on": sound_on,
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the game to %s" % save_path)
		return
	file.store_string(JSON.stringify(data, "\t"))


## Loads the save if there is one. A missing or broken save just means a
## fresh start. Returns true if a save was loaded.
func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(save_path))
	var data = json.data
	if error != OK or typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file was unreadable, starting fresh.")
		return false
	# JSON stores every number as a decimal, so turn them back into whole numbers.
	coins = maxi(0, int(data.get("coins", 0)))
	best_wave = maxi(1, int(data.get("best_wave", 1)))
	wave = clampi(int(data.get("wave", 1)), 1, best_wave)
	var saved_class: String = str(data.get("hero_class", GameSettings.STARTING_CLASS))
	hero_class = saved_class if GameSettings.HERO_CLASS_FILES.has(saved_class) else GameSettings.STARTING_CLASS
	has_chosen_class = bool(data.get("has_chosen_class", false))
	pending_class = ""
	var levels = data.get("upgrade_levels", {})
	if typeof(levels) == TYPE_DICTIONARY:
		for kind in upgrade_levels:
			upgrade_levels[kind] = maxi(0, int(levels.get(kind, 0)))
	farming = bool(data.get("farming", false))
	boss_wave_to_retry = int(data.get("boss_wave_to_retry", 0))
	# A save made just after losing to a boss still holds the boss wave with
	# practising on. Tidy it up so the hero practises the wave below (B-004).
	if farming and boss_wave_to_retry <= 0:
		farming = false
	if farming and wave >= boss_wave_to_retry:
		wave = maxi(1, boss_wave_to_retry - 1)
	sound_on = bool(data.get("sound_on", true))
	return true


## Back to a brand-new game (used by tests; could become a "New game" button).
func reset_progress() -> void:
	coins = 0
	wave = 1
	best_wave = 1
	hero_class = GameSettings.STARTING_CLASS
	has_chosen_class = false
	pending_class = ""
	for kind in upgrade_levels:
		upgrade_levels[kind] = 0
	farming = false
	boss_wave_to_retry = 0
	sound_on = true

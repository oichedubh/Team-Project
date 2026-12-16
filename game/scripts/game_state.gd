extends Node
## The player's progress: coins, waves and upgrade levels.
## This is an "autoload": Godot creates it once at start-up and any script can
## reach it as `Game`. Keeping progress in one place makes saving easy later.

signal coins_changed
signal wave_changed
signal upgrades_changed

var coins := 0
var wave := 1
var best_wave := 1
var hero_class := GameSettings.STARTING_CLASS
var upgrade_levels := {"power": 0, "toughness": 0, "speed": 0}
## True after losing to a boss: the hero repeats the wave below it.
var farming := false
## The boss wave to go back to when "Try boss again" is clicked.
var boss_wave_to_retry := 0
var sound_on := true


func set_wave(new_wave: int) -> void:
	wave = maxi(1, new_wave)
	best_wave = maxi(best_wave, wave)
	wave_changed.emit()


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit()


func upgrade_cost(kind: String) -> int:
	return GameSettings.upgrade_cost(kind, upgrade_levels[kind])


## True when another level would do nothing (Speed at the attack time floor).
func is_upgrade_maxed(kind: String) -> bool:
	if kind == "speed":
		var time: float = _class_stats()["attack_time"] * pow(GameSettings.UPGRADES["speed"]["amount"], upgrade_levels["speed"])
		return time <= GameSettings.MIN_ATTACK_TIME
	return false


## Buys one level of an upgrade. Returns false if there aren't enough coins.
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

func _class_stats() -> Dictionary:
	return GameSettings.HERO_CLASSES[hero_class]


func hero_max_health() -> int:
	return _class_stats()["health"] + upgrade_levels["toughness"] * GameSettings.UPGRADES["toughness"]["amount"]


func hero_power() -> int:
	return _class_stats()["power"] + upgrade_levels["power"] * GameSettings.UPGRADES["power"]["amount"]


func hero_attack_time() -> float:
	var time: float = _class_stats()["attack_time"] * pow(GameSettings.UPGRADES["speed"]["amount"], upgrade_levels["speed"])
	return maxf(GameSettings.MIN_ATTACK_TIME, time)

extends Control
## The arena: runs hero-versus-enemy fights, wave after wave (design section 4).

@onready var hero: Fighter = $Hero
@onready var enemy: Fighter = $Enemy
@onready var wave_progress_label: Label = $WaveProgressLabel
@onready var boss_timer: Timer = $BossTimer
@onready var boss_timer_label: Label = $BossTimerLabel
@onready var try_boss_button: Button = $TryBossButton
@onready var damage_numbers: Control = $DamageNumbers

const HERO_BAR := preload("res://assets/images/ui/healthbar_fill_hero.png")
const ENEMY_BAR := preload("res://assets/images/ui/healthbar_fill_monster.png")
const BOSS_BAR := preload("res://assets/images/ui/healthbar_fill_boss.png")

var enemies_beaten_this_wave := 0
## Seconds counted towards each special power's next use (power id -> seconds).
var power_charge := {}
var _rush_time_left := 0.0 # Hunter's Focus
var _ward_time_left := 0.0 # Stone Ward
var _last_cheer_time := -1.0
# Damage over time on the enemy: [[damage per tick, ticks left], ...].
var _dots: Array = []
var _dot_clock := 0.0
# Health regen not yet healed (it heals in whole points).
var _regen_carry := 0.0
# Goes up every time a new fight starts. A delayed step checks it, so a step
# left over from an older fight (e.g. after "Try boss again") does nothing.
var _fight_id := 0


func _ready() -> void:
	Game.in_game = true
	Sound.play_music("village")
	hero.attacked.connect(_on_hero_attacked)
	enemy.attacked.connect(_on_enemy_attacked)
	hero.damaged.connect(_show_damage_number.bind(hero))
	enemy.damaged.connect(_show_damage_number.bind(enemy))
	hero.died.connect(_on_hero_lost)
	enemy.died.connect(_on_enemy_beaten)
	enemy.clicked.connect(_on_enemy_clicked)
	boss_timer.timeout.connect(_on_hero_lost)
	try_boss_button.pressed.connect(_on_try_boss_pressed)
	Game.upgrades_changed.connect(_apply_hero_stats)
	Game.gear_changed.connect(_apply_hero_stats)
	Game.class_changed.connect(_setup_hero)

	_setup_hero()
	enemy.hide() # no enemy until the first fight starts
	if Game.has_chosen_class:
		start_wave(Game.wave)
	else:
		# First launch: wait for the class picker, then start.
		await Game.class_changed
		start_wave(Game.wave)


func _setup_hero() -> void:
	var hero_class := Game.hero_class_data()
	hero.setup(hero_class.display_name, hero_class.colour, Game.hero_max_health(), Game.hero_hit_damage(), Game.hero_attack_time())
	if hero_class.sprite_sheet:
		hero.set_sprite_sheet(hero_class.sprite_sheet, GameSettings.HERO_FRAMES)
	hero.set_health_bar_fill(HERO_BAR)
	hero.set_max_shield(Game.hero_energy_shield(), true)


func _process(delta: float) -> void:
	if not boss_timer.is_stopped():
		boss_timer_label.text = "Boss time left: %d s" % ceili(boss_timer.time_left)
	# Power timers only count while a monster is on screen and fighting
	# (design Clarification 16). This whole node stops while paused.
	if _is_fighting():
		_tick_powers(delta)
	if _is_fighting():
		_tick_regen(delta)
		_tick_dots(delta)


func _is_fighting() -> bool:
	return enemy.visible and enemy.is_alive() and not enemy.attack_timer.is_stopped()


# --- Special powers ---

## How full a power's cooldown ring is, from 0 to 1 (for the panel).
func power_progress(id: String) -> float:
	var cooldown: float = GameSettings.POWERS[id]["cooldown"]
	if Game.power_level(id) <= 0 or cooldown <= 0.0:
		return 0.0
	return clampf(power_charge.get(id, 0.0) / cooldown, 0.0, 1.0)


func is_ward_up() -> bool:
	return _ward_time_left > 0.0


func is_rush_on() -> bool:
	return _rush_time_left > 0.0


# The powers that fire on a timer right now: the class's signature power and
# Stone Ward, if unlocked. (Lucky Charm is always on, so it has no timer.)
func _timed_powers() -> Array:
	var ids := []
	for slot in GameSettings.POWER_SLOTS:
		var id := Game.power_in_slot(slot)
		if Game.power_level(id) > 0 and GameSettings.POWERS[id]["cooldown"] > 0.0:
			ids.append(id)
	return ids


func _tick_powers(delta: float) -> void:
	if _rush_time_left > 0.0:
		_rush_time_left -= delta
		if _rush_time_left <= 0.0:
			_set_rush(false)
	if _ward_time_left > 0.0:
		_ward_time_left -= delta
		if _ward_time_left <= 0.0:
			_set_ward_look(false)
	for id in _timed_powers():
		power_charge[id] = power_charge.get(id, 0.0) + delta
		if power_charge[id] >= GameSettings.POWERS[id]["cooldown"]:
			power_charge[id] = 0.0
			_fire_power(id)
			if not _is_fighting():
				return # that hit beat the monster


func _fire_power(id: String) -> void:
	var power: Dictionary = GameSettings.POWERS[id]
	var amount := GameSettings.power_amount(id, Game.power_effective_level(id))
	if power["sound"] != "":
		Sound.play(power["sound"])
	_show_floating_text(power["name"] + "!", hero.position + Vector2(-40, -120), Color(0.75, 0.9, 1))
	match power["kind"]:
		"strike":
			enemy.take_damage(roundi(Game.hero_power() * amount * Game.damage_multiplier()))
		"rush":
			_rush_time_left = amount
			_set_rush(true)
		"ward":
			_ward_time_left = amount
			_set_ward_look(true)


# Hunter's Focus halves the attack time. It may go below the normal 0.3 s
# floor, down to 0.15 s (design Clarification 3).
func _set_rush(on: bool) -> void:
	var time := Game.hero_attack_time()
	if on:
		time = maxf(GameSettings.MIN_ATTACK_TIME_WITH_HUNTERS_FOCUS, time / 2.0)
	hero.set_attack_time(time)


func _set_ward_look(on: bool) -> void:
	hero.sprite.self_modulate = Color(0.6, 0.8, 1.3) if on else Color.WHITE


## Powers restart from empty at the start of each wave and after a loss.
func _reset_powers() -> void:
	power_charge.clear()
	if _rush_time_left > 0.0:
		_rush_time_left = 0.0
		_set_rush(false)
	_ward_time_left = 0.0
	_set_ward_look(false)


func start_wave(wave: int) -> void:
	Game.set_wave(wave)
	Game.apply_pending_class() # a class picked mid-wave switches now
	enemies_beaten_this_wave = 0
	_reset_powers()
	hero.heal_full() # heal between waves, not between enemies
	try_boss_button.visible = Game.farming
	_start_next_fight()


func _start_next_fight() -> void:
	_fight_id += 1
	var wave := Game.wave
	var is_boss := GameSettings.is_boss_wave(wave)
	var type := GameSettings.enemy_type(wave)
	var enemy_name: String = type["boss_name"] if is_boss else type["name"]
	var tint := GameSettings.enemy_tint(wave)
	enemy.setup(enemy_name, Color(0.55, 0.6, 0.45) * tint, GameSettings.enemy_health(wave),
		GameSettings.enemy_damage(wave), GameSettings.ENEMY_ATTACK_TIME)
	enemy.set_sprite_sheet(load(type["boss_sheet"] if is_boss else type["sheet"]), GameSettings.ENEMY_FRAMES, tint)
	enemy.set_health_bar_fill(BOSS_BAR if is_boss else ENEMY_BAR)
	enemy.show()

	if is_boss:
		wave_progress_label.text = "Wave %d: BOSS! %s" % [wave, enemy_name]
		boss_timer.start(GameSettings.BOSS_TIME_LIMIT)
		Sound.play("boss_war_horn")
	else:
		wave_progress_label.text = "Wave %d: %s %d of %d" % [wave, enemy_name.to_lower(), enemies_beaten_this_wave + 1, GameSettings.ENEMIES_PER_WAVE]
	if Game.farming:
		wave_progress_label.text += "  (practising)"
	boss_timer_label.visible = is_boss

	hero.refill_shield() # the energy shield is full at the start of every fight
	_dots.clear()
	_dot_clock = 0.0
	hero.start_fighting()
	enemy.start_fighting()


func _on_hero_attacked(damage: int) -> void:
	Sound.play(Game.hero_class_data().hit_sound, true)
	# Monsters dodge a few hits (fewer with Accuracy).
	if Game.rng.randf() < Game.miss_chance():
		_show_floating_text("Missed", enemy.position + Vector2(10, -20), Color(0.8, 0.8, 0.8))
		return
	# Gear can give a chance of a critical hit (double damage + Critical damage).
	if Game.crit_chance() > 0.0 and Game.rng.randf() < Game.crit_chance():
		damage = roundi(damage * Game.crit_multiplier())
		_show_floating_text("Critical!", enemy.position + Vector2(10, -20), Color(1, 0.55, 0.3))
	# Life steal heals by a share of the hit.
	hero.heal(roundi(damage * Game.life_steal()))
	# Damage over time: a share of the hit again, spread over a few seconds.
	var dot_total := damage * Game.damage_over_time_share()
	if dot_total > 0.0:
		var ticks := roundi(GameSettings.DOT_DURATION / GameSettings.DOT_TICK)
		_dots.append([maxi(1, roundi(dot_total / ticks)), ticks])
	enemy.take_damage(damage)


# Damage over time ticks every DOT_TICK seconds.
func _tick_dots(delta: float) -> void:
	if _dots.is_empty():
		_dot_clock = 0.0
		return
	_dot_clock += delta
	if _dot_clock < GameSettings.DOT_TICK:
		return
	_dot_clock -= GameSettings.DOT_TICK
	var total := 0
	for dot in _dots:
		total += dot[0]
		dot[1] -= 1
	_dots = _dots.filter(func(dot: Array) -> bool: return dot[1] > 0)
	enemy.take_damage(total)


# Health regen heals a little every second during fights.
func _tick_regen(delta: float) -> void:
	var regen := Game.hp_regen()
	if regen <= 0.0 or hero.health >= hero.max_health:
		_regen_carry = 0.0
		return
	_regen_carry += regen * delta
	if _regen_carry >= 1.0:
		var whole := floori(_regen_carry)
		_regen_carry -= whole
		hero.heal(whole)


func _on_enemy_attacked(damage: int) -> void:
	Sound.play("monster_grunt", true)
	if is_ward_up():
		_show_floating_text("Blocked", hero.position + Vector2(20, 20), Color(0.75, 0.9, 1))
		return
	# Evasion (medium armour) can dodge the hit completely.
	var evade := Game.evade_chance(damage)
	if evade > 0.0 and Game.rng.randf() < evade:
		_show_floating_text("Dodged", hero.position + Vector2(20, 20), Color(0.6, 1, 0.6))
		return
	# Armour cuts the hit (at least 1 gets through).
	damage = maxi(1, roundi(damage * (1.0 - Game.armour_reduction(damage))))
	# A tie: this hit would knock the hero out, but the hero's own hit is also
	# due this very frame and would beat the enemy. The design says the hero
	# wins and is left on 1 health.
	var hero_hits_this_frame := hero.attack_timer.time_left <= get_process_delta_time()
	if damage >= hero.health_and_shield() and hero_hits_this_frame and hero.power >= enemy.health:
		hero.set_health(GameSettings.TIE_HERO_HEALTH)
		enemy.take_damage(hero.power)
		return
	hero.take_damage(damage)
	# Thorns hit back whenever a monster hit lands.
	if hero.is_alive() and Game.thorns() > 0:
		enemy.take_damage(Game.thorns())


func _end_fight() -> void:
	hero.stop_fighting()
	enemy.stop_fighting()
	boss_timer.stop()


func _on_enemy_beaten() -> void:
	_end_fight()
	var coins := GameSettings.enemy_coins(Game.wave, Game.coin_multiplier())
	Game.add_coins(coins)
	Sound.play("smoke_poof")
	Sound.play("coin_clink")
	_show_floating_text("+%s coins" % GameSettings.format_number(coins), enemy.position + Vector2(-20, 60), Color(1, 0.84, 0.3))
	var was_boss := GameSettings.is_boss_wave(Game.wave)
	if Game.add_xp(GameSettings.enemy_xp(Game.wave)) > 0:
		Sound.play("upgrade_ding")
		_show_floating_text("Level up! Level %d" % Game.hero_level(), hero.position + Vector2(-40, -150), Color(0.55, 1, 0.45))
	_show_gear_drop(Game.roll_gear_drop(Game.wave, was_boss))
	enemies_beaten_this_wave += 1
	if not await _short_pause():
		return

	if was_boss:
		Game.farming = false # beating a boss always ends practising (bug B-004)
		start_wave(Game.wave + 1)
	elif enemies_beaten_this_wave < GameSettings.ENEMIES_PER_WAVE:
		_start_next_fight()
	elif Game.farming:
		start_wave(Game.wave) # keep repeating this wave until "Try boss again"
	else:
		start_wave(Game.wave + 1)


# Called when the hero is knocked out, or the boss timer runs out.
func _on_hero_lost() -> void:
	_end_fight()
	if GameSettings.is_boss_wave(Game.wave):
		Game.farming = true
		Game.boss_wave_to_retry = Game.wave
	if not await _short_pause():
		return
	start_wave(Game.wave - 1) # no game over: just drop back a wave


func _on_try_boss_pressed() -> void:
	_end_fight()
	Game.farming = false
	start_wave(Game.boss_wave_to_retry)


func _on_enemy_clicked() -> void:
	if not enemy.is_alive() or enemy.attack_timer.is_stopped():
		return
	# Ignore clicks that come too fast (at most 5 count per second).
	var now := Time.get_ticks_msec() / 1000.0
	if _last_cheer_time >= 0.0 and now - _last_cheer_time < GameSettings.CHEER_MIN_GAP:
		return
	_last_cheer_time = now
	Sound.play("hit_thwack", true)
	var cheer := roundi(Game.hero_power() * GameSettings.CHEER_POWER_FRACTION)
	enemy.take_damage(maxi(GameSettings.CHEER_MIN_DAMAGE, cheer))


# X on a controller (C on the keyboard) does a cheer hit, like clicking the
# monster. Only when no other screen is in front of the fight.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cheer") and Pad.active_screen() == null:
		_on_enemy_clicked()
		get_viewport().set_input_as_handled()


func _apply_hero_stats() -> void:
	hero.set_stats(Game.hero_max_health(), Game.hero_hit_damage(), Game.hero_attack_time())
	hero.set_max_shield(Game.hero_energy_shield())
	hero.set_health(hero.health) # taking gear off can lower max health below current health
	if is_rush_on():
		_set_rush(true) # keep Hunter's Focus going after a Speed upgrade


## Waits a moment between fights. Returns false if another fight started
## in the meantime (so the caller should stop).
func _short_pause() -> bool:
	var id := _fight_id
	# false = this timer stops while the game is paused.
	await get_tree().create_timer(GameSettings.PAUSE_BETWEEN_FIGHTS, false).timeout
	return id == _fight_id


## Floating text for a gear drop (see Game.roll_gear_drop).
func _show_gear_drop(drop: Dictionary) -> void:
	if drop.is_empty():
		return
	var item: Dictionary = drop["item"]
	var rarity: Dictionary = GameSettings.GEAR_RARITIES[item["rarity"]]
	var text := "%s %s!" % [rarity["name"], item["name"]]
	if drop["result"] == "sold":
		text += " Bag full: sold for %s" % GameSettings.format_number(drop["coins"])
	_show_floating_text(text, enemy.position + Vector2(-80, 0), rarity["colour"])


func _show_damage_number(amount: int, target: Fighter) -> void:
	_show_floating_text(GameSettings.format_number(amount), target.position + Vector2(randf_range(30, 90), 20), Color(1, 0.95, 0.4))


## Text that floats up and fades out, then removes itself.
func _show_floating_text(text: String, at: Vector2, colour: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0.17, 0.14, 0.25))
	label.add_theme_constant_override("outline_size", 6)
	label.position = at
	damage_numbers.add_child(label)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 70, 0.8)
	tween.tween_property(label, "modulate:a", 0.0, 0.8)
	tween.chain().tween_callback(label.queue_free)

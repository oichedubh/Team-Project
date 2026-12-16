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
var _last_cheer_time := -1.0
# Goes up every time a new fight starts. A delayed step checks it, so a step
# left over from an older fight (e.g. after "Try boss again") does nothing.
var _fight_id := 0


func _ready() -> void:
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
	hero.setup(hero_class.display_name, hero_class.colour, Game.hero_max_health(), Game.hero_power(), Game.hero_attack_time())
	if hero_class.sprite_sheet:
		hero.set_sprite_sheet(hero_class.sprite_sheet, GameSettings.HERO_FRAMES)
	hero.set_health_bar_fill(HERO_BAR)


func _process(_delta: float) -> void:
	if not boss_timer.is_stopped():
		boss_timer_label.text = "Boss time left: %d s" % ceili(boss_timer.time_left)


func start_wave(wave: int) -> void:
	Game.set_wave(wave)
	Game.apply_pending_class() # a class picked mid-wave switches now
	enemies_beaten_this_wave = 0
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

	hero.start_fighting()
	enemy.start_fighting()


func _on_hero_attacked(damage: int) -> void:
	Sound.play(Game.hero_class_data().hit_sound, true)
	enemy.take_damage(damage)


func _on_enemy_attacked(damage: int) -> void:
	Sound.play("monster_grunt", true)
	# A tie: this hit would knock the hero out, but the hero's own hit is also
	# due this very frame and would beat the enemy. The design says the hero
	# wins and is left on 1 health.
	var hero_hits_this_frame := hero.attack_timer.time_left <= get_process_delta_time()
	if damage >= hero.health and hero_hits_this_frame and hero.power >= enemy.health:
		hero.set_health(GameSettings.TIE_HERO_HEALTH)
		enemy.take_damage(hero.power)
		return
	hero.take_damage(damage)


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


func _apply_hero_stats() -> void:
	hero.set_stats(Game.hero_max_health(), Game.hero_power(), Game.hero_attack_time())


## Waits a moment between fights. Returns false if another fight started
## in the meantime (so the caller should stop).
func _short_pause() -> bool:
	var id := _fight_id
	# false = this timer stops while the game is paused.
	await get_tree().create_timer(GameSettings.PAUSE_BETWEEN_FIGHTS, false).timeout
	return id == _fight_id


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

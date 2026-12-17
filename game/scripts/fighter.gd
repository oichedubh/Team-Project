class_name Fighter
extends Control
## One side of a fight. Used for both the hero and the enemies.
## A fighter doesn't know who it's fighting: it just says "I attacked" on its
## timer, and the Battle script decides who gets hurt.

signal attacked(damage: int)
signal damaged(amount: int)
signal died
signal clicked

var max_health := 1
var health := 1
var power := 1
var attack_time := 1.0
## Energy shield (from light armour): soaks up damage before health.
var max_shield := 0
var shield := 0.0
# Seconds since this fighter was last hit, for the shield's recharge delay.
var _since_hit := 0.0
var _shield_bar := ProgressBar.new()
var _shield_label := Label.new()

# Pose names ("idle", "attack", ...) -> frame numbers in the sprite sheet.
var _frames := {}
# Poses waiting to be shown: [[frame, seconds], ...]. Empty = idle.
var _pose_queue: Array = []
var _pose_time := 0.0
var _idle_time := 0.0
# Frame to hold once knocked out (-1 = none).
var _hold_frame := -1

@onready var body: ColorRect = $Body
@onready var sprite: Sprite2D = $Sprite
@onready var name_label: Label = $NameLabel
@onready var health_bar: TextureProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel
@onready var attack_timer: Timer = $AttackTimer


func _ready() -> void:
	attack_timer.timeout.connect(_on_attack_timer)
	_build_shield_bar()


# A thin blue bar under the health bar, shown only with an energy shield.
func _build_shield_bar() -> void:
	_shield_bar.name = "ShieldBar"
	_shield_bar.position = Vector2(8, 24)
	_shield_bar.size = Vector2(184, 14)
	_shield_bar.show_percentage = false
	_shield_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.1, 0.18, 0.85)
	back.border_color = Color(0.05, 0.05, 0.1)
	back.set_border_width_all(1)
	back.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.35, 0.7, 1.0)
	fill.set_corner_radius_all(3)
	_shield_bar.add_theme_stylebox_override("background", back)
	_shield_bar.add_theme_stylebox_override("fill", fill)
	_shield_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shield_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shield_label.add_theme_font_size_override("font_size", 11)
	_shield_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_shield_label.add_theme_constant_override("outline_size", 3)
	_shield_bar.add_child(_shield_label)
	_shield_bar.visible = false
	health_bar.add_child(_shield_bar)


## Sets the energy shield's size. refill = true fills it up (new fight).
func set_max_shield(value: int, refill := false) -> void:
	max_shield = maxi(0, value)
	shield = float(max_shield) if refill else minf(shield, max_shield)
	_update_health_bar()


func refill_shield() -> void:
	shield = float(max_shield)
	_since_hit = 0.0
	_update_health_bar()


func setup(display_name: String, colour: Color, new_max_health: int, new_power: int, new_attack_time: float) -> void:
	name_label.text = display_name
	body.color = colour
	_stand_up()
	max_health = new_max_health
	health = new_max_health
	power = new_power
	set_attack_time(new_attack_time)
	_update_health_bar()


## Changes stats mid-fight (after an upgrade) without a full heal.
## Extra max health is added to current health too, so Toughness helps at once,
## but never to a knocked-out fighter (bug B-002).
func set_stats(new_max_health: int, new_power: int, new_attack_time: float) -> void:
	if is_alive():
		health += maxi(0, new_max_health - max_health)
	max_health = new_max_health
	power = new_power
	set_attack_time(new_attack_time)
	_update_health_bar()


## Shows a sprite sheet instead of the plain box. Frames are square, so the
## frame size is the sheet's height. Feet sit on the bottom edge of this
## fighter (the art has feet at 178 of 192 px).
func set_sprite_sheet(sheet: Texture2D, frames: Dictionary, tint := Color.WHITE) -> void:
	_frames = frames
	sprite.texture = sheet
	var frame_size := sheet.get_height()
	sprite.hframes = sheet.get_width() / frame_size
	sprite.modulate = tint
	var top := size.y - frame_size * 178.0 / 192.0
	sprite.position = Vector2(size.x / 2.0, top + frame_size / 2.0)
	# Keep the health bar and name just above the picture (bosses are taller).
	health_bar.position.y = top - 38.0
	name_label.position.y = top - 68.0
	sprite.visible = true
	body.visible = false
	_show_frame(_frames["idle"][0])


func set_health_bar_fill(texture: Texture2D) -> void:
	health_bar.texture_progress = texture


func set_attack_time(new_attack_time: float) -> void:
	attack_time = new_attack_time
	attack_timer.wait_time = attack_time # takes effect from the next hit


func heal_full() -> void:
	health = max_health
	_stand_up() # a knocked-out hero gets back up for the next wave
	_update_health_bar()


## Sets health directly (used when the hero wins a tie on 1 health).
func set_health(value: int) -> void:
	health = clampi(value, 0, max_health)
	if is_alive():
		_stand_up()
	_update_health_bar()


## Heals up to max health (regen, life steal). Does nothing once knocked out.
func heal(amount: int) -> void:
	if not is_alive() or amount <= 0:
		return
	health = mini(max_health, health + amount)
	_update_health_bar()


func is_knocked_out_look() -> bool:
	return _hold_frame >= 0


# Clears the knocked-out pose and faded look, back to idle.
func _stand_up() -> void:
	_hold_frame = -1
	_pose_queue.clear()
	_idle_time = 0.0
	modulate = Color.WHITE
	if not _frames.is_empty():
		_show_frame(_frames["idle"][0])


func is_alive() -> bool:
	return health > 0


func start_fighting() -> void:
	attack_timer.start(attack_time)


func stop_fighting() -> void:
	attack_timer.stop()


func take_damage(amount: int) -> void:
	if not is_alive():
		return
	_since_hit = 0.0
	# The energy shield soaks up what it can first.
	var soaked := mini(amount, floori(shield))
	shield -= soaked
	health = maxi(0, health - (amount - soaked))
	_update_health_bar()
	damaged.emit(amount)
	_flash()
	if not is_alive():
		stop_fighting()
		_knocked_out()
		died.emit()
	else:
		_play_pose("hurt", 0.15)


func _update_health_bar() -> void:
	health_bar.max_value = max_health
	health_bar.value = health
	health_label.text = "%s / %s" % [GameSettings.format_number(health), GameSettings.format_number(max_health)]
	_shield_bar.visible = max_shield > 0
	if max_shield > 0:
		_shield_bar.max_value = max_shield
		_shield_bar.value = shield
		_shield_label.text = "Shield %s / %s" % [GameSettings.format_number(floorf(shield)), GameSettings.format_number(max_shield)]


## Health plus whatever is left of the shield: the damage it takes to knock this fighter out.
func health_and_shield() -> int:
	return health + floori(shield)


# A quick white flash so you can see who got hit (the box only: the
# sprite sheets have their own white "hurt" frame).
func _flash() -> void:
	body.modulate = Color(2, 2, 2)
	create_tween().tween_property(body, "modulate", Color.WHITE, 0.15)


func _on_attack_timer() -> void:
	_play_pose("attack", 0.1)
	attacked.emit(power)


func _knocked_out() -> void:
	_pose_queue.clear()
	if _frames.has("beaten"):
		_hold_frame = _frames["beaten"][0] # enemies vanish in a puff of smoke
	elif _frames.has("hurt"):
		_hold_frame = _frames["hurt"].back()
		modulate = Color(1, 1, 1, 0.6) # the hero looks dazed
	if _hold_frame >= 0:
		_show_frame(_hold_frame)


# Queues each frame of a pose for a short time, then goes back to idle.
func _play_pose(pose: String, seconds_per_frame: float) -> void:
	if not _frames.has(pose) or _hold_frame >= 0:
		return
	_pose_queue.clear()
	for frame in _frames[pose]:
		_pose_queue.append([frame, seconds_per_frame])
	_pose_time = 0.0
	_show_frame(_pose_queue[0][0])


func _process(delta: float) -> void:
	_recharge_shield(delta)
	if _frames.is_empty() or _hold_frame >= 0:
		return
	if not _pose_queue.is_empty():
		_pose_time += delta
		if _pose_time >= _pose_queue[0][1]:
			_pose_queue.pop_front()
			_pose_time = 0.0
			if not _pose_queue.is_empty():
				_show_frame(_pose_queue[0][0])
		return
	# Idle: flip between the idle frames.
	_idle_time += delta
	var idle: Array = _frames["idle"]
	_show_frame(idle[int(_idle_time / GameSettings.IDLE_FRAME_TIME) % idle.size()])


# After a moment without being hit, the shield refills a little each second.
func _recharge_shield(delta: float) -> void:
	if max_shield <= 0 or shield >= max_shield or not is_alive():
		return
	_since_hit += delta
	if _since_hit >= GameSettings.SHIELD_RECHARGE_DELAY:
		shield = minf(max_shield, shield + max_shield * GameSettings.SHIELD_RECHARGE_RATE * delta)
		_update_health_bar()


func _show_frame(frame: int) -> void:
	sprite.frame = mini(frame, sprite.hframes - 1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()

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

@onready var body: ColorRect = $Body
@onready var name_label: Label = $NameLabel
@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel
@onready var attack_timer: Timer = $AttackTimer


func _ready() -> void:
	attack_timer.timeout.connect(func() -> void: attacked.emit(power))


func setup(display_name: String, colour: Color, new_max_health: int, new_power: int, new_attack_time: float) -> void:
	name_label.text = display_name
	body.color = colour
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


func set_attack_time(new_attack_time: float) -> void:
	attack_time = new_attack_time
	attack_timer.wait_time = attack_time # takes effect from the next hit


func heal_full() -> void:
	health = max_health
	_update_health_bar()


## Sets health directly (used when the hero wins a tie on 1 health).
func set_health(value: int) -> void:
	health = clampi(value, 0, max_health)
	_update_health_bar()


func is_alive() -> bool:
	return health > 0


func start_fighting() -> void:
	attack_timer.start(attack_time)


func stop_fighting() -> void:
	attack_timer.stop()


func take_damage(amount: int) -> void:
	if not is_alive():
		return
	health = maxi(0, health - amount)
	_update_health_bar()
	damaged.emit(amount)
	_flash()
	if not is_alive():
		stop_fighting()
		died.emit()


func _update_health_bar() -> void:
	health_bar.max_value = max_health
	health_bar.value = health
	health_label.text = "%s / %s" % [GameSettings.format_number(health), GameSettings.format_number(max_health)]


# A quick white flash so you can see who got hit.
func _flash() -> void:
	body.modulate = Color(2, 2, 2)
	create_tween().tween_property(body, "modulate", Color.WHITE, 0.15)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()

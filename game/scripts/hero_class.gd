class_name HeroClass
extends Resource
## One hero class's starting stats. Each class is a small data file in
## data/classes/ (open one in Godot to edit it in the Inspector).

@export var id := ""
@export var display_name := ""
@export var tagline := "" ## Short description, e.g. "tough, slow".
@export var max_health := 100
@export var power := 10 ## Damage per hit.
@export var attack_time := 1.0 ## Seconds between hits.
@export var coin_bonus := 0.0 ## 0.2 means +20% coins.
@export var colour := Color.WHITE
@export var signature_power := ""
@export_multiline var signature_description := ""

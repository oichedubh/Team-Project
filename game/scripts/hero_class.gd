class_name HeroClass
extends Resource
## One hero class's starting stats. Each class is a small data file in
## data/classes/ (open one in Godot to edit it in the Inspector).

@export var id := ""
@export var display_name := ""
@export var tagline := "" ## Short description, e.g. "tough, slow".
@export var max_health := 100
@export var power := 30 ## Base damage. A hit does this × its skill's damage share.
@export var attack_time := 3.0 ## Base seconds between hits, before the skill's speed share.
@export var coin_bonus := 0.0 ## 0.2 means +20% coins.
@export var colour := Color.WHITE
@export var signature_power := "" ## Name shown on screen.
@export var signature_power_id := "" ## Key in GameSettings.POWERS.
@export_multiline var signature_description := ""
@export var sprite_sheet: Texture2D ## 6 frames, see docs/ASSETS.md.
@export var signature_icon: Texture2D
@export var hit_sound: AudioStream ## Plays on each normal hit.

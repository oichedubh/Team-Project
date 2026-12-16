extends Node2D
## The main scene. Handles game-wide things like pausing.
## The real gameplay will follow Paul's design in docs/GAME_DESIGN.md.

@onready var pause_label: Label = $UI/PauseLabel


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Pausing the tree freezes every node except ones set to keep running
		# (this script's node is set to "Always" so it can unpause).
		get_tree().paused = not get_tree().paused
		pause_label.visible = get_tree().paused

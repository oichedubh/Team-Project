extends CharacterBody2D
## The player. For now a yellow square that moves with arrow keys or WASD.
## Steve's sprite will replace the square later.

# @export puts these numbers in the Inspector panel, so you can tweak them
# in the editor without touching code.
@export var speed := 220.0 ## Pixels per second.


func _physics_process(_delta: float) -> void:
	# get_vector turns the four move actions into one direction, e.g. (1, 0)
	# for right. It's already the right length for diagonals too.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	# move_and_slide uses velocity and the frame time for us, so speed is the
	# same on fast and slow computers, and it stops at walls.
	move_and_slide()

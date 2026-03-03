extends CharacterBody2D

# stores speed of player
const PLAYER_SPEED = 600

func _physics_process(delta):
	# get direction vector so we can move in desired direction
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * PLAYER_SPEED
	# move sprite at the given velocity (which is based on direction vector)
	move_and_slide()

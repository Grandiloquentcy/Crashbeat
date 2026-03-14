extends CharacterBody2D

# stores speed of player
const PLAYER_SPEED = 600

@onready var sword_slash = preload("res://objects/sword_slash.tscn")
@onready var sprite = $Sprite/%CrashbeatCharacter1

func _ready():
	Signals.Attack_Success.connect(attack_success)
	Signals.Attack_Failure.connect(attack_failure)

func _physics_process(delta):
	# get direction vector so we can move in desired direction
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * PLAYER_SPEED
	# horizontally flip sprite as needed based on which direction player is moving
	if velocity.x < 0:
		sprite.flip_h = true
	elif velocity.x > 0:
		sprite.flip_h = false
	# move sprite at the given velocity (which is based on direction vector)
	move_and_slide()

func attack_success(attack_key: String):
	if attack_key == "left_click": # if this was slashing attack
		spawn_slash(10.0)
	# will add other attacks w/ other functionality later
	
func attack_failure(attack_key: String):
	if attack_key == "left_click": # if this was slashing attack 
		spawn_slash(5.0)

func spawn_slash(damage: float):
	var slash = sword_slash.instantiate()
	slash.damage = damage # set amount of damage to be dealt by slash, if interacting w/ enemy
	add_child(slash) # add slash as child of player scene (easiest for position)
	slash.position = Vector2(0, 0) # set slash to start at player's position. note it is offset already from center of node in sword_slash scene
	# so it does not overlap with player

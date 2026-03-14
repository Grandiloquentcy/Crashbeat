extends CharacterBody2D

# recieved general help from claude sonnet throughout this process for debugging mostly
# variables here for easy editing
var max_health: float = 35.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

var melee_damage: float = 10.0
var speed: float = 90.0
var chase_speed: float = 180.0
var detection_radius: float = 450.0
var wander_radius: float = 180.0
var wait_min: float = 1.0
var wait_max: float = 3.0

# list of states
enum State {WANDER, PAUSE, CHASE}
var state = State.PAUSE

var player: Node2D = null        # holds ref to player when detected
var pause_timer: float = 0.0     # counts down between movements
var wander_target: Vector2 = Vector2.ZERO  # where its currently moving

# config references when scene loads
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea

func _ready() -> void:
	# config detection radius circle
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = detection_radius
	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)
	# set random wait
	pause_timer = randf_range(wait_min, wait_max)

func _physics_process(delta: float) -> void:
	match state: # basically a switch, if this do this
		State.PAUSE: _do_pause(delta)
		State.WANDER: _do_wander()
		State.CHASE: _do_chase()
	move_and_slide()
	_flip_sprite()

func _do_pause(delta: float) -> void: # delta is built-in time (s since last frame)
	velocity = Vector2.ZERO
	pause_timer -= delta # counts down
	if pause_timer <= 0.0: # new target
		_pick_new_wander_target()

func _do_wander() -> void:
	if nav_agent.is_navigation_finished(): # if done moving to nav point
		pause_timer = randf_range(wait_min, wait_max)
		state = State.PAUSE # random time, start pause
		return
	var next = nav_agent.get_next_path_position() # next step along navpath
	velocity = (next - global_position).normalized() * speed

func _do_chase() -> void:
	if player == null: # if player no longer detected, pause, then wander
		state = State.PAUSE
		pause_timer = 1.0
		return
	nav_agent.target_position = player.global_position
	var next = nav_agent.get_next_path_position() # same as wander
	velocity = (next - global_position).normalized() * chase_speed

func _pick_new_wander_target() -> void:
	var angle = randf() * TAU                              # random angle
	var dist = randf_range(20.0, wander_radius)            # random distance within defined wander radius
	var offset = Vector2(cos(angle), sin(angle)) * dist    # make a vector
	nav_agent.target_position = global_position + offset   # find the point
	state = State.WANDER                                   # go

func _flip_sprite() -> void: # funny sprite flip
	if abs(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0.0

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"): # double check if player is in range
		player = body
		state = State.CHASE # go time
		_set_alerted(true)

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"): # double check if player not in range
		player = null
		pause_timer = 1.0
		state = State.PAUSE # wompwomp
		_set_alerted(false)

func take_damage(amount: float) -> void:
	if _is_dying:
		return
	current_health -= amount
	_flash_hit()
	if current_health <= 0:
		_die()

func _flash_hit() -> void:
	if _hit_tween != null:
		_hit_tween.kill()
	_hit_tween = create_tween()
	sprite.self_modulate = Color(1, 0.3, 0.3, 1)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1, 1, 1, 1), 0.2)

func _die() -> void:
	if _is_dying:
		return
	_is_dying = true
	collision_layer = 0
	collision_mask = 0
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

func _set_alerted(alerted: bool) -> void:
	var shape = detection.get_node("CollisionShape2D").shape
	if alerted:
		shape.radius = 750.0              # larger radius makes chase harder to break
		sprite.modulate = Color(1.0, 0.3, 0.3)  # red tint
	else:
		shape.radius = detection_radius   # back to default
		sprite.modulate = Color(1.0, 1.0, 1.0)  # back to normal

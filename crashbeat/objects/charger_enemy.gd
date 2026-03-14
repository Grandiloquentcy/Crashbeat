extends CharacterBody2D

# variables
var max_health: float = 65.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

var melee_damage: float = 20.0
var speed: float = 60.0
var charge_speed: float = 750.0   # very fast charge
var charge_duration: float = 1.0  # how long a charge lasts before ending automatically
var detection_radius: float = 600.0
var wander_radius: float = 150.0
var wait_min: float = 1.0
var wait_max: float = 3.0
var windup_duration: float = 1.2  # how long the charge windup lasts
var recover_duration: float = 1.0 # how long it waits after a charge before charging again

# states
enum State {WANDER, PAUSE, WINDUP, CHARGING, RECOVERING}
var state = State.PAUSE

var player: Node2D = null
var pause_timer: float = 0.0
var charge_timer: float = 0.0     # tracks how long current charge has lasted
var charge_dir: Vector2 = Vector2.ZERO

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea

func _ready() -> void:
	# config detection circle
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = detection_radius
	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)
	pause_timer = randf_range(wait_min, wait_max)

func _physics_process(delta: float) -> void:
	if _is_dying:
		return
	match state:
		State.PAUSE:      _do_pause(delta)
		State.WANDER:     _do_wander()
		State.WINDUP:     _do_windup(delta)
		State.CHARGING:   _do_charge(delta)
		State.RECOVERING: _do_recover(delta)
	move_and_slide()
	_flip_sprite()

func _do_pause(delta: float) -> void:
	velocity = Vector2.ZERO
	pause_timer -= delta
	if pause_timer <= 0.0:
		_pick_new_wander_target()

func _do_wander() -> void:
	if nav_agent.is_navigation_finished(): # if done moving to nav point
		pause_timer = randf_range(wait_min, wait_max)
		state = State.PAUSE
		return
	var next = nav_agent.get_next_path_position() # next step along navpath
	velocity = (next - global_position).normalized() * speed

func _do_windup(delta: float) -> void:
	velocity = Vector2.ZERO
	pause_timer -= delta

	# calculate how far through the windup we are (0.0 = just started, 1.0 = done)
	var progress = clamp(1.0 - (pause_timer / windup_duration), 0.0, 1.0)

	# go from white to red as progress increases
	sprite.modulate = Color(1.0, 1.0 - (0.7 * progress), 1.0 - (0.7 * progress))

	# update direction toward player every frame during windup
	if player != null:
		charge_dir = (player.global_position - global_position).normalized()

	if pause_timer <= 0.0:
		charge_timer = 0.0  # reset charge timer before new charge
		sprite.modulate = Color(1.0, 1.0, 1.0)  # flash white on charge
		state = State.CHARGING

func _do_charge(delta: float) -> void:
	velocity = charge_dir * charge_speed
	charge_timer += delta
	if charge_timer >= charge_duration:  # end charge after max duration
		velocity = Vector2.ZERO
		charge_timer = 0.0
		pause_timer = recover_duration
		state = State.RECOVERING

func _do_recover(delta: float) -> void:
	velocity = Vector2.ZERO  # kill all movement instantly
	pause_timer -= delta
	if pause_timer <= 0.0:
		if player != null:
			_start_windup()  # player still in range, charge again
		else:
			_pick_new_wander_target()  # player left, go back to wandering

func _start_windup() -> void:
	# centralised windup reset
	pause_timer = windup_duration
	state = State.WINDUP
	sprite.modulate = Color(1.0, 1.0, 1.0)  # reset to white so windup starts fresh

func _pick_new_wander_target() -> void:
	var angle = randf() * TAU                            # random angle
	var dist = randf_range(20.0, wander_radius)          # random distance within wander radius
	var offset = Vector2(cos(angle), sin(angle)) * dist  # make a vector
	nav_agent.target_position = global_position + offset # find the point
	state = State.WANDER                                 # go

func _flip_sprite() -> void: # funny sprite flip
	if abs(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0.0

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

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"): # double check if player is in range
		player = body
		velocity = Vector2.ZERO
		_start_windup()

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"): # double check if player not in range
		player = null
		# cancel charge
		if state == State.WINDUP:
			pause_timer = randf_range(wait_min, wait_max)
			state = State.PAUSE
			sprite.modulate = Color(1.0, 1.0, 1.0)

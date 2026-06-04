extends CharacterBody2D

# Statue enemy
# Walks toward the player. When close, tilts 90 degrees as a wind-up,
# slams down releasing a shockwave the moment the tilt finishes,
# holds the slammed pose, then rises back up and repeats.

# health
var max_health: float = 150.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

@export var currency_dropped: int = 6

# movement
var walk_speed: float = 45.0
var detection_range: float = 450.0
var attack_range: float = 70.0       # distance at which it commits to a slam

# slam attack
var windup_duration: float = 0.15    # fast tilt-over
var slam_hold_duration: float = 1.2  # time held in the slammed-down pose
var rise_duration: float = 0.35      # time to return upright
var recovery_duration: float = 0.4   # brief pause after standing back up
var tilt_angle: float = PI / 2.0     # 90 degrees
var tilt_direction: int = 1          # 1 = tilt right, -1 = tilt left

# shockwave settings
var shockwave_radius: float = 300.0
var shockwave_speed: float = 150.0
var shockwave_damage: float = 30.0

# contact damage (small, since the real threat is the slam)
var contact_damage: float = 6.0
var contact_damage_cooldown: float = 0.0
var contact_damage_rate: float = 0.8

# state
enum State {IDLE, WALKING, WINDUP, SLAMMING, RISING, RECOVERING}
var state = State.IDLE

var player: Node2D = null
var state_timer: float = 0.0

const SHOCKWAVE_RING = preload("res://objects/shockwave_ring.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

func _ready() -> void:
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = detection_range

	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)

	state = State.IDLE

func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	contact_damage_cooldown = maxf(contact_damage_cooldown - delta, 0.0)

	match state:
		State.IDLE:
			velocity = Vector2.ZERO
		State.WALKING:
			_do_walk()
		State.WINDUP:
			_do_windup(delta)
		State.SLAMMING:
			_do_slamming(delta)
		State.RISING:
			_do_rising(delta)
		State.RECOVERING:
			_do_recovery(delta)

	move_and_slide()
	_check_contact_damage()
	_flip_sprite()

func _do_walk() -> void:
	if player == null:
		velocity = Vector2.ZERO
		state = State.IDLE
		return

	var dist = global_position.distance_to(player.global_position)
	if dist <= attack_range:
		_start_windup()
		return

	nav_agent.target_position = player.global_position

	if not nav_agent.is_navigation_finished():
		var next = nav_agent.get_next_path_position()
		velocity = (next - global_position).normalized() * walk_speed
	else:
		velocity = Vector2.ZERO

func _start_windup() -> void:
	state = State.WINDUP
	state_timer = windup_duration
	velocity = Vector2.ZERO

	# pick which way to tilt based on which side the player is on
	if player != null:
		tilt_direction = 1 if player.global_position.x >= global_position.x else -1
	else:
		tilt_direction = 1

func _do_windup(delta: float) -> void:
	velocity = Vector2.ZERO
	state_timer -= delta

	# tilt smoothly from upright to 90 degrees, fading toward red as it tilts
	var progress = clamp(1.0 - (state_timer / windup_duration), 0.0, 1.0)
	sprite.rotation = tilt_angle * tilt_direction * progress
	sprite.modulate = Color(1.0, 1.0 - 0.7 * progress, 1.0 - 0.7 * progress)

	if state_timer <= 0.0:
		# snap to fully tilted and fire shockwave the instant modulate completes
		sprite.rotation = tilt_angle * tilt_direction
		sprite.modulate = Color(1.0, 0.3, 0.3, 1.0)
		_spawn_shockwave()
		_enter_slamming()

func _enter_slamming() -> void:
	state = State.SLAMMING
	state_timer = slam_hold_duration

func _do_slamming(delta: float) -> void:
	velocity = Vector2.ZERO
	state_timer -= delta

	if state_timer <= 0.0:
		_enter_rising()

func _enter_rising() -> void:
	state = State.RISING
	state_timer = rise_duration

func _do_rising(delta: float) -> void:
	velocity = Vector2.ZERO
	state_timer -= delta

	# smoothly rotate back upright and fade red back to white
	var progress = clamp(1.0 - (state_timer / rise_duration), 0.0, 1.0)
	sprite.rotation = tilt_angle * tilt_direction * (1.0 - progress)
	var gb = lerp(0.3, 1.0, progress)
	sprite.modulate = Color(1.0, gb, gb, 1.0)

	if state_timer <= 0.0:
		sprite.rotation = 0.0
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_start_recovery()

func _start_recovery() -> void:
	state = State.RECOVERING
	state_timer = recovery_duration

func _do_recovery(delta: float) -> void:
	velocity = Vector2.ZERO
	state_timer -= delta

	if state_timer <= 0.0:
		if player != null:
			state = State.WALKING
		else:
			state = State.IDLE

func _spawn_shockwave() -> void:
	var ring = SHOCKWAVE_RING.instantiate()
	ring.global_position = global_position
	ring.max_radius = shockwave_radius
	ring.expand_speed = shockwave_speed
	ring.damage = shockwave_damage
	ring.collision_layer = 2
	ring.collision_mask = 1
	get_tree().current_scene.add_child(ring)

func _check_contact_damage() -> void:
	if contact_damage_cooldown > 0.0:
		return

	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var body := collision.get_collider()

		if body != null and body.is_in_group("player"):
			contact_damage_cooldown = contact_damage_rate

			if body.has_method("take_damage"):
				body.take_damage(contact_damage)

			return

func _flip_sprite() -> void:
	# only flip during walking, not during the slam sequence (which uses rotation)
	if state != State.WALKING:
		return

	if abs(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0.0

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		if state == State.IDLE:
			state = State.WALKING

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = null

		if state == State.WALKING:
			state = State.IDLE

func take_damage(amount: float) -> void:
	if _is_dying:
		return

	current_health -= amount
	_flash_hit()

	if current_health <= 0:
		var damage_overkill: float = absf(current_health)
		var kill_source: String = "unknown"
		var attacker_position: Vector2 = global_position

		if has_meta("last_kill_source"):
			kill_source = get_meta("last_kill_source")

		if has_meta("last_attacker_position"):
			attacker_position = get_meta("last_attacker_position")

		Signals.Enemy_Killed.emit(self, damage_overkill, attacker_position, kill_source)
		_die()

func _flash_hit() -> void:
	if _hit_tween != null:
		_hit_tween.kill()

	_hit_tween = create_tween()
	sprite.self_modulate = Color(1.0, 0.3, 0.3, 1.0)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 0.2)

func _die() -> void:
	if _is_dying:
		return

	_is_dying = true
	collision_layer = 0
	collision_mask = 0

	call_deferred("_spawn_currency")

	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

func _spawn_currency() -> void:
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))

func apply_knockback(force: Vector2) -> void:
	velocity += force * 0.3

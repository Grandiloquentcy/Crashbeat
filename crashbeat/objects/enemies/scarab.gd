extends CharacterBody2D

# Scarab swarm enemy
# Small animated enemy that turns red, winds up, then charges the player.
# Contact damage is only dealt during the dash (CHARGING state).

# health
var max_health: float = 15.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

@export var currency_dropped: int = 1

# movement
var wander_speed: float = 45.0
var charge_speed: float = 240.0
var detection_range: float = 250.0

# charge behavior
var windup_duration: float = 1.0
var charge_duration: float = 1.5
var charge_timer: float = 0.0
var windup_timer: float = 0.0
var charge_dir: Vector2 = Vector2.ZERO
var post_charge_pause: float = 1.0

# contact damage — only applied during CHARGING state
var contact_damage: float = 15.0
var contact_damage_cooldown: float = 0.0
var contact_damage_rate: float = 1.0

# sprite orientation: angle added so the sprite's "forward" points along +X
# your sprite's art faces up, so forward is -Y, which is +PI/2 in atan2 terms
const SPRITE_FORWARD_OFFSET: float = PI / 2.0

# states
enum State {IDLE, WANDERING, WINDUP, CHARGING, RECOVERING}
var state = State.IDLE

var player: Node2D = null
var recovery_timer: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D  # was Sprite2D
@onready var detection: Area2D = $DetectionArea
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

func _ready() -> void:
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = detection_range

	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)

	state = State.WANDERING
	sprite.play("default")

func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	contact_damage_cooldown = maxf(contact_damage_cooldown - delta, 0.0)

	# always rotate toward the player when they exist, except mid-windup/charge where the angle is locked
	if player != null and state != State.WINDUP and state != State.CHARGING:
		_face_player()

	match state:
		State.IDLE:
			velocity = Vector2.ZERO
		State.WANDERING:
			_do_wander()
		State.WINDUP:
			_do_windup(delta)
		State.CHARGING:
			_do_charge(delta)
		State.RECOVERING:
			_do_recovery(delta)

	move_and_slide()
	_check_contact_damage()

func _face_player() -> void:
	if player == null:
		return
	var dir = player.global_position - global_position
	rotation = atan2(dir.y, dir.x) + SPRITE_FORWARD_OFFSET

func _do_wander() -> void:
	if player == null:
		velocity = Vector2.ZERO
		return

	nav_agent.target_position = player.global_position

	if not nav_agent.is_navigation_finished():
		var next = nav_agent.get_next_path_position()
		velocity = (next - global_position).normalized() * wander_speed
	else:
		velocity = Vector2.ZERO

	var dist = global_position.distance_to(player.global_position)
	if dist <= detection_range:
		_start_windup()

func _start_windup() -> void:
	if state == State.WINDUP or state == State.CHARGING or _is_dying:
		return

	state = State.WINDUP
	velocity = Vector2.ZERO
	windup_timer = windup_duration

	# lock facing now so the scarab visibly commits to a direction during windup
	if player != null:
		var dir = player.global_position - global_position
		rotation = atan2(dir.y, dir.x) + SPRITE_FORWARD_OFFSET

	sprite.play("charge")

func _do_windup(delta: float) -> void:
	velocity = Vector2.ZERO
	windup_timer -= delta

	# tint from white toward red as windup builds
	var progress = clamp(1.0 - (windup_timer / windup_duration), 0.0, 1.0)
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	sprite.self_modulate = Color(1.0, 1.0 - 0.8 * progress, 1.0 - 0.8 * progress)

	if windup_timer <= 0.0:
		sprite.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
		_start_charge()

func _start_charge() -> void:
	if player == null:
		_start_recovery()
		return

	charge_timer = 0.0
	charge_dir = (player.global_position - global_position).normalized()
	# lock rotation to charge direction using the same offset as everywhere else
	rotation = atan2(charge_dir.y, charge_dir.x) + SPRITE_FORWARD_OFFSET
	state = State.CHARGING
	sprite.play("dash")

func _do_charge(delta: float) -> void:
	charge_timer += delta
	velocity = charge_dir * charge_speed

	if charge_timer >= charge_duration:
		_start_recovery()

func _start_recovery() -> void:
	state = State.RECOVERING
	velocity = Vector2.ZERO
	recovery_timer = post_charge_pause
	# return to default the moment the dash ends
	sprite.play("default")
	sprite.self_modulate = Color(1.0, 1.0, 1.0, 1.0)

func _do_recovery(delta: float) -> void:
	velocity = Vector2.ZERO
	recovery_timer -= delta

	if recovery_timer <= 0.0:
		state = State.WANDERING

func _check_contact_damage() -> void:
	# contact damage is only dealt during the dash
	if state != State.CHARGING:
		return

	if contact_damage_cooldown > 0.0:
		return

	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var body := collision.get_collider()

		if body != null and body.is_in_group("player"):
			contact_damage_cooldown = contact_damage_rate

			if body.has_method("take_damage"):
				body.take_damage(contact_damage)

			_start_recovery()
			return

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = null

		if state != State.CHARGING and state != State.WINDUP:
			state = State.WANDERING
			velocity = Vector2.ZERO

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
	# don't override the windup tint — the buildup is the more important visual signal
	if state == State.WINDUP:
		return

	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()

	_hit_tween = create_tween()
	sprite.self_modulate = Color(1.0, 0.3, 0.3, 1.0)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 0.15)

func _die() -> void:
	if _is_dying:
		return

	_is_dying = true
	collision_layer = 0
	collision_mask = 0

	call_deferred("_spawn_currency")

	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)

func _spawn_currency() -> void:
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))

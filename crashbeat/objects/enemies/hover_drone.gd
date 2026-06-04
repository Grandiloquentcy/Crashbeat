extends CharacterBody2D

# ---- stats ----
@export_group("Stats")
@export var max_health: float = 100.0
@export var speed: float = 130.0
@export var bullet_damage: float = 10.0
@export var hover_distance: float = 150.0   # preferred distance from player
@export var hover_threshold: float = 25.0   # "close enough" dead zone for hover target
@export var attack_range: float = 200.0     # must be within this to begin windup
@export var windup_duration: float = 0.5
@export var fire_duration: float = 0.15     # brief hold on the "firing" frame
@export var cooldown_duration: float = 1.8

@export_group("Scenes")
@export var currency_dropped: int = 5

const BULLET = preload("res://objects/basic_bullet.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

# ---- state ----
enum State { HOVER, WINDUP, SHOOT, COOLDOWN }
var state = State.HOVER
var state_timer: float = 0.0

var player: Node2D = null
var current_health: float = max_health

var _is_dying: bool = false
var _hit_tween: Tween


func _ready() -> void:
	add_to_group("enemies")

	current_health = max_health
	sprite.play("idle")

	# Navigation tuning.
	# These values can be adjusted in the inspector instead if preferred.
	nav_agent.path_desired_distance = 8.0
	nav_agent.target_desired_distance = hover_threshold
	nav_agent.max_speed = speed

	# Wait one physics frame so the navigation map is ready.
	await get_tree().physics_frame


func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	# Lazy player fetch.
	if player == null:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]

	if player == null:
		return

	match state:
		State.HOVER:
			_do_hover()
		State.WINDUP:
			_do_windup(delta)
		State.SHOOT:
			_do_shoot(delta)
		State.COOLDOWN:
			_do_cooldown(delta)

	move_and_slide()
	_flip_sprite()


# ---- state handlers ----

func _do_hover() -> void:
	var dist = global_position.distance_to(player.global_position)

	# Compute the ideal hover point: stay at hover_distance, on whichever
	# side of the player the drone is currently on.
	var away_dir: Vector2
	if dist < 1.0:
		away_dir = Vector2.UP
	else:
		away_dir = (global_position - player.global_position).normalized()

	var hover_target: Vector2 = player.global_position + away_dir * hover_distance
	var dist_to_target: float = global_position.distance_to(hover_target)

	if dist_to_target > hover_threshold:
		_move_toward_navigation_target(hover_target)
		sprite.play("walk")
	else:
		velocity = Vector2.ZERO
		sprite.play("idle")

	# Begin attack cycle once roughly settled at hover distance.
	if dist <= attack_range and dist_to_target <= hover_threshold * 2.0:
		_enter_windup()


func _do_windup(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")

	# Fade modulate toward red as charge builds.
	var progress = clamp(1.0 - (state_timer / windup_duration), 0.0, 1.0)
	sprite.modulate = Color(1.0, 1.0 - 0.7 * progress, 1.0 - 0.7 * progress)

	if state_timer <= 0.0:
		_enter_shoot()


func _do_shoot(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")

	if state_timer <= 0.0:
		_enter_cooldown()


func _do_cooldown(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO

	if state_timer <= 0.0:
		state = State.HOVER


# ---- transitions ----

func _enter_windup() -> void:
	state = State.WINDUP
	state_timer = windup_duration
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE


func _enter_shoot() -> void:
	state = State.SHOOT
	state_timer = fire_duration
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	_fire_bullet()


func _enter_cooldown() -> void:
	state = State.COOLDOWN
	state_timer = cooldown_duration
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE


# ---- navigation ----

func _move_toward_navigation_target(target_position: Vector2) -> void:
	nav_agent.target_position = target_position

	if nav_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		return

	var next_path_position: Vector2 = nav_agent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_path_position)

	if direction.length() <= 0.01:
		velocity = Vector2.ZERO
	else:
		velocity = direction * speed


# ---- helpers ----

func _fire_bullet() -> void:
	if player == null:
		return

	var bullet = BULLET.instantiate()
	bullet.global_position = global_position
	bullet.direction = (player.global_position - global_position).normalized()

	# Set damage if the bullet exposes the property.
	if "damage" in bullet:
		bullet.damage = bullet_damage

	get_tree().root.add_child(bullet)


func _flip_sprite() -> void:
	if player == null:
		return

	var x_diff = player.global_position.x - global_position.x

	if abs(x_diff) > 5.0:
		sprite.flip_h = x_diff < 0


# ---- damage / death ----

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
	if _hit_tween:
		_hit_tween.kill()

	_hit_tween = create_tween()
	sprite.self_modulate = Color(9.999, 0.0, 0.0, 1.0)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1, 1, 1, 1), 0.1)


func _die() -> void:
	if _is_dying:
		return

	_is_dying = true
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0

	call_deferred("_spawn_currency")

	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)


func _spawn_currency() -> void:
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8, 8), randf_range(-8, 8))


func apply_knockback(force: Vector2) -> void:
	velocity += force

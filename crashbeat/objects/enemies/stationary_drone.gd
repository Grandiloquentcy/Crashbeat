extends CharacterBody2D

# ---- stats ----
@export_group("Stats")
@export var max_health: float = 80.0
@export var speed: float = 130.0
@export var bullet_damage: float = 15.0

@export var windup_duration: float = 0.75
@export var fire_duration: float = 0.15
@export var cooldown_duration: float = 0.4

@export var bullet_count: int = 12
@export var move_radius_min: float = 80.0
@export var move_radius_max: float = 180.0
@export var move_arrive_distance: float = 12.0

@export_group("Scenes")
@export var currency_dropped: int = 4

const BULLET = preload("res://objects/basic_bullet.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

# ---- state ----
enum State { WINDUP, SHOOT, COOLDOWN, MOVE }

var state: State = State.WINDUP
var state_timer: float = 0.0

var current_health: float = max_health
var player: Node2D = null

var _is_dying: bool = false
var _hit_tween: Tween


func _ready() -> void:
	add_to_group("enemies")

	current_health = max_health
	sprite.play("idle")

	nav_agent.path_desired_distance = 8.0
	nav_agent.target_desired_distance = move_arrive_distance
	nav_agent.max_speed = speed

	await get_tree().physics_frame

	_enter_windup()


func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	# Optional player fetch, mainly for sprite flipping.
	if player == null:
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0] as Node2D

	match state:
		State.WINDUP:
			_do_windup(delta)
		State.SHOOT:
			_do_shoot(delta)
		State.COOLDOWN:
			_do_cooldown(delta)
		State.MOVE:
			_do_move()

	move_and_slide()
	_flip_sprite()


# ---- state handlers ----

func _do_windup(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")

	# Modulate from white toward red during windup.
	var progress: float = clampf(1.0 - state_timer / windup_duration, 0.0, 1.0)
	sprite.modulate = Color(1.0, 1.0 - 0.85 * progress, 1.0 - 0.85 * progress)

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
	sprite.play("idle")

	if state_timer <= 0.0:
		_enter_move()


func _do_move() -> void:
	sprite.modulate = Color.WHITE
	sprite.play("walk")

	if nav_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		_enter_windup()
		return

	var next_path_position: Vector2 = nav_agent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_path_position)

	if direction.length() <= 0.01:
		velocity = Vector2.ZERO
	else:
		velocity = direction * speed


# ---- transitions ----

func _enter_windup() -> void:
	state = State.WINDUP
	state_timer = windup_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE


func _enter_shoot() -> void:
	state = State.SHOOT
	state_timer = fire_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE
	_fire_bullet_circle()


func _enter_cooldown() -> void:
	state = State.COOLDOWN
	state_timer = cooldown_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE


func _enter_move() -> void:
	state = State.MOVE
	sprite.modulate = Color.WHITE
	sprite.play("walk")

	var target_position: Vector2 = _get_nearby_navigation_position()
	nav_agent.target_position = target_position


# ---- attack ----

func _fire_bullet_circle() -> void:
	if bullet_count <= 0:
		return

	var angle_step: float = TAU / float(bullet_count)

	for i: int in bullet_count:
		var angle: float = angle_step * float(i)
		var direction: Vector2 = Vector2.RIGHT.rotated(angle)

		var bullet: Node = BULLET.instantiate()
		bullet.global_position = global_position
		bullet.direction = direction

		if "damage" in bullet:
			bullet.damage = bullet_damage

		get_tree().root.add_child(bullet)


# ---- navigation ----

func _get_nearby_navigation_position() -> Vector2:
	var nav_map: RID = nav_agent.get_navigation_map()

	for attempt: int in 12:
		var angle: float = randf_range(0.0, TAU)
		var distance: float = randf_range(move_radius_min, move_radius_max)
		var raw_position: Vector2 = global_position + Vector2.RIGHT.rotated(angle) * distance

		var closest_position: Vector2 = NavigationServer2D.map_get_closest_point(nav_map, raw_position)

		if closest_position.distance_to(global_position) >= move_radius_min * 0.5:
			return closest_position

	# Fallback if no good nearby point is found.
	return global_position


# ---- helpers ----

func _flip_sprite() -> void:
	if player == null:
		return

	var x_diff: float = player.global_position.x - global_position.x

	if absf(x_diff) > 5.0:
		sprite.flip_h = x_diff < 0.0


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
			kill_source = get_meta("last_kill_source") as String

		if has_meta("last_attacker_position"):
			attacker_position = get_meta("last_attacker_position") as Vector2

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

	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)


func _spawn_currency() -> void:
	for i: int in currency_dropped:
		var currency: Node2D = CURRENCY_SCENE.instantiate() as Node2D
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))


func apply_knockback(force: Vector2) -> void:
	velocity += force

extends CharacterBody2D

# ---- stats ----
@export_group("Stats")
@export var max_health: float = 250.0
@export var speed: float = 80.0

@export_group("Ranged attack")
@export var attack_range: float = 360.0
@export var preferred_distance: float = 260.0
@export var attack_windup_duration: float = 0.65
@export var attack_duration: float = 0.25
@export var attack_cooldown_duration: float = 1.2
@export var sniper_bullet_damage: float = 16.0
@export var bullet_spawn_distance: float = 16.0

@export_group("Movement while attacking")
@export var attack_move_radius_min: float = 70.0
@export var attack_move_radius_max: float = 150.0
@export var attack_move_arrive_distance: float = 12.0

@export_group("Drone spawn")
@export var stationary_drone_scene: PackedScene = preload("res://objects/enemies/stationary_drone.tscn")
@export var drone_spawn_distance: float = 38.0
@export var drone_spawn_random_offset: float = 18.0

@export_group("Scenes")
@export var currency_dropped: int = 20

const SNIPER_BULLET: PackedScene = preload("res://objects/sniper_bullet.tscn")
const CURRENCY_SCENE: PackedScene = preload("res://objects/currency.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D

# ---- state ----
enum State { CHASE, ATTACK_WINDUP, ATTACK, COOLDOWN }

var state: int = State.CHASE
var state_timer: float = 0.0

var player: Node2D = null
var current_health: float = max_health

var locked_shot_position: Vector2 = Vector2.ZERO
var locked_shot_direction: Vector2 = Vector2.RIGHT

var has_fired_this_attack: bool = false
var has_spawned_drone_this_attack: bool = false

# Tracks total shots fired across attacks to trigger a drone every 3 shots
var shots_fired_count: int = 0

var _is_dying: bool = false
var _hit_tween: Tween = null


func _ready() -> void:
	add_to_group("enemies")

	current_health = max_health
	sprite.play("idle")

	nav_agent.path_desired_distance = 8.0
	nav_agent.target_desired_distance = attack_move_arrive_distance
	nav_agent.max_speed = speed

	await get_tree().physics_frame


func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	_fetch_player()

	if player == null:
		velocity = Vector2.ZERO
		sprite.play("idle")
		move_and_slide()
		return

	match state:
		State.CHASE:
			_do_chase()
		State.ATTACK_WINDUP:
			_do_attack_windup(delta)
		State.ATTACK:
			_do_attack(delta)
		State.COOLDOWN:
			_do_cooldown(delta)

	move_and_slide()
	_flip_sprite()


# ---- player ----

func _fetch_player() -> void:
	if player != null:
		return

	var players: Array[Node] = get_tree().get_nodes_in_group("player")

	if players.size() > 0:
		player = players[0] as Node2D


# ---- state handlers ----

func _do_chase() -> void:
	sprite.modulate = Color.WHITE

	var distance_to_player: float = global_position.distance_to(player.global_position)

	if distance_to_player <= attack_range:
		_enter_attack_windup()
		return

	sprite.play("walk")
	nav_agent.target_position = player.global_position
	_follow_navigation_path()


func _do_attack_windup(delta: float) -> void:
	state_timer -= delta

	sprite.play("walk")
	_move_randomly_around_current_area()

	var progress: float = clampf(1.0 - state_timer / attack_windup_duration, 0.0, 1.0)

	sprite.modulate = Color(1.0, 1.0 - 0.85 * progress, 1.0 - 0.85 * progress)

	if state_timer <= 0.0:
		_enter_attack()


func _do_attack(delta: float) -> void:
	state_timer -= delta

	sprite.modulate = Color.WHITE
	sprite.play("walk")

	_move_randomly_around_current_area()

	if not has_fired_this_attack:
		_fire_sniper_bullet()
		shots_fired_count += 1 # Track total shots fired
		has_fired_this_attack = true

	if not has_spawned_drone_this_attack:
		# Check if this third-shot threshold has been hit
		if shots_fired_count > 0 and shots_fired_count % 3 == 0:
			_spawn_stationary_drone()
		has_spawned_drone_this_attack = true

	if state_timer <= 0.0:
		_enter_cooldown()


func _do_cooldown(delta: float) -> void:
	state_timer -= delta

	sprite.modulate = Color.WHITE
	sprite.play("walk")

	_move_randomly_around_current_area()

	if state_timer <= 0.0:
		_enter_chase()


# ---- transitions ----

func _enter_chase() -> void:
	state = State.CHASE
	state_timer = 0.0
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE


func _enter_attack_windup() -> void:
	state = State.ATTACK_WINDUP
	state_timer = attack_windup_duration

	has_fired_this_attack = false
	has_spawned_drone_this_attack = false

	if player != null:
		locked_shot_position = player.global_position
		locked_shot_direction = global_position.direction_to(locked_shot_position)

		if locked_shot_direction.length() <= 0.01:
			locked_shot_direction = Vector2.RIGHT

	sprite.play("walk")
	sprite.modulate = Color.WHITE

	_set_random_attack_move_target()


func _enter_attack() -> void:
	state = State.ATTACK
	state_timer = attack_duration

	sprite.play("walk")
	sprite.modulate = Color.WHITE


func _enter_cooldown() -> void:
	state = State.COOLDOWN
	state_timer = attack_cooldown_duration

	sprite.play("walk")
	sprite.modulate = Color.WHITE

	_set_random_attack_move_target()


# ---- movement ----

func _follow_navigation_path() -> void:
	if nav_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		sprite.play("idle")
		return

	var next_path_position: Vector2 = nav_agent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_path_position)

	if direction.length() <= 0.01:
		velocity = Vector2.ZERO
		sprite.play("idle")
	else:
		velocity = direction * speed
		sprite.play("walk")


func _move_randomly_around_current_area() -> void:
	if nav_agent.is_navigation_finished():
		_set_random_attack_move_target()

	var next_path_position: Vector2 = nav_agent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_path_position)

	if direction.length() <= 0.01:
		velocity = Vector2.ZERO
		sprite.play("idle")
	else:
		velocity = direction * speed
		sprite.play("walk")


func _set_random_attack_move_target() -> void:
	var nav_map: RID = nav_agent.get_navigation_map()

	for attempt: int in range(12):
		var angle: float = randf_range(0.0, TAU)
		var distance: float = randf_range(attack_move_radius_min, attack_move_radius_max)
		var raw_position: Vector2 = global_position + Vector2.RIGHT.rotated(angle) * distance

		var closest_position: Vector2 = NavigationServer2D.map_get_closest_point(nav_map, raw_position)

		if closest_position.distance_to(global_position) >= attack_move_radius_min * 0.4:
			nav_agent.target_position = closest_position
			return

	nav_agent.target_position = global_position


# ---- ranged attack ----

func _fire_sniper_bullet() -> void:
	var bullet: Node2D = SNIPER_BULLET.instantiate() as Node2D

	if bullet == null:
		push_warning("sniper_bullet.tscn must inherit from Node2D.")
		return

	var direction: Vector2 = locked_shot_direction.normalized()

	if direction.length() <= 0.01:
		direction = Vector2.RIGHT

	var spawn_position: Vector2 = global_position + direction * bullet_spawn_distance

	get_tree().root.add_child(bullet)

	bullet.global_position = spawn_position
	bullet.rotation = direction.angle()

	if _object_has_property(bullet, &"direction"):
		bullet.set("direction", direction)

	if _object_has_property(bullet, &"damage"):
		bullet.set("damage", sniper_bullet_damage)


func _spawn_stationary_drone() -> void:
	if stationary_drone_scene == null:
		push_warning("stationary_drone_scene is not assigned.")
		return

	var drone: Node2D = stationary_drone_scene.instantiate() as Node2D

	if drone == null:
		push_warning("stationary_drone_scene must inherit from Node2D.")
		return

	var spawn_direction: Vector2 = -locked_shot_direction.normalized()

	if spawn_direction.length() <= 0.01:
		spawn_direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))

	var random_offset: Vector2 = Vector2(
		randf_range(-drone_spawn_random_offset, drone_spawn_random_offset),
		randf_range(-drone_spawn_random_offset, drone_spawn_random_offset)
	)

	var spawn_position: Vector2 = global_position + spawn_direction * drone_spawn_distance + random_offset

	get_parent().add_child(drone)
	drone.global_position = spawn_position


# ---- helpers ----

func _flip_sprite() -> void:
	if player == null:
		return

	var x_diff: float = player.global_position.x - global_position.x

	if absf(x_diff) > 5.0:
		sprite.flip_h = x_diff < 0.0


func _object_has_property(object: Object, property_name: StringName) -> bool:
	for property: Dictionary in object.get_property_list():
		var property_name_value: Variant = property.get("name", "")
		var found_name: StringName = StringName(str(property_name_value))

		if found_name == property_name:
			return true

	return false


# ---- damage / death ----

func take_damage(amount: float) -> void:
	if _is_dying:
		return

	current_health -= amount
	_flash_hit()

	if current_health <= 0.0:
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
	if _hit_tween != null:
		_hit_tween.kill()

	_hit_tween = create_tween()
	sprite.self_modulate = Color(9.999, 0.0, 0.0, 1.0)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 0.1)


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
	for i: int in range(currency_dropped):
		var currency: Node2D = CURRENCY_SCENE.instantiate() as Node2D

		if currency == null:
			continue

		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))


func apply_knockback(force: Vector2) -> void:
	velocity += force

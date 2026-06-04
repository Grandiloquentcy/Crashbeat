extends CharacterBody2D

# ---- stats ----
@export_group("Stats")
@export var max_health: float = 250.0
@export var speed: float = 115.0
@export var slash_damage: float = 20.0

@export_group("Attack")
@export var attack_range: float = 42.0
@export var attack_windup_duration: float = 0.55
@export var attack_duration: float = 0.18

@export var teleport_windup_duration: float = 0.18
@export var teleport_distance_min: float = 15.0
@export var teleport_distance_max: float = 20.0

@export var slash_spawn_distance: float = -20.0 # Aligned with template offset

@export_group("Scenes")
@export var currency_dropped: int = 12

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var CURRENCY_SCENE: PackedScene = preload("res://objects/currency.tscn")
@onready var enemy_slash_scene: PackedScene = preload("res://objects/enemy_slash.tscn")

# ---- state ----
enum State { CHASE, ATTACK_WINDUP, ATTACK, TELEPORT_WINDUP }

var state: int = State.CHASE
var state_timer: float = 0.0

var player: Node2D = null
var current_health: float = max_health

var attack_direction: Vector2 = Vector2.RIGHT

var _is_dying: bool = false
var _hit_tween: Tween = null


func _ready() -> void:
	add_to_group("enemies")

	current_health = max_health
	sprite.play("idle")

	nav_agent.path_desired_distance = 8.0
	nav_agent.target_desired_distance = attack_range * 0.75
	nav_agent.max_speed = speed

	await get_tree().physics_frame


func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	if player == null:
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0] as Node2D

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
		State.TELEPORT_WINDUP:
			_do_teleport_windup(delta)

	move_and_slide()
	_flip_sprite()


# ---- state handlers ----

func _do_chase() -> void:
	sprite.modulate = Color.WHITE

	var distance_to_player: float = global_position.distance_to(player.global_position)

	if distance_to_player <= attack_range:
		_enter_attack_windup()
		return

	sprite.play("walk")
	nav_agent.target_position = player.global_position

	if nav_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		return

	var next_path_position: Vector2 = nav_agent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_path_position)

	if direction.length() <= 0.01:
		velocity = Vector2.ZERO
	else:
		velocity = direction * speed


func _do_attack_windup(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")

	if player != null:
		attack_direction = global_position.direction_to(player.global_position)
		if attack_direction.length() <= 0.01:
			attack_direction = Vector2.RIGHT

	var progress: float = clampf(1.0 - state_timer / attack_windup_duration, 0.0, 1.0)
	sprite.modulate = Color(1.0, 1.0 - 0.85 * progress, 1.0 - 0.85 * progress)

	if state_timer <= 0.0:
		_enter_attack()


func _do_attack(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE

	if state_timer <= 0.0:
		_enter_teleport_windup()


func _do_teleport_windup(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")

	var progress: float = clampf(1.0 - state_timer / teleport_windup_duration, 0.0, 1.0)
	sprite.modulate = Color(1.0 - 0.75 * progress, 1.0, 1.0)

	if state_timer <= 0.0:
		_teleport_away()
		_enter_chase()


# ---- transitions ----

func _enter_chase() -> void:
	state = State.CHASE
	state_timer = 0.0
	sprite.modulate = Color.WHITE
	sprite.play("walk")


func _enter_attack_windup() -> void:
	state = State.ATTACK_WINDUP
	state_timer = attack_windup_duration
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	sprite.play("idle")


func _enter_attack() -> void:
	state = State.ATTACK
	state_timer = attack_duration
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	sprite.play("idle")
	_spawn_enemy_slash()


func _enter_teleport_windup() -> void:
	state = State.TELEPORT_WINDUP
	state_timer = teleport_windup_duration
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	sprite.play("idle")


# ---- attack ----

func _spawn_enemy_slash() -> void:
	if enemy_slash_scene == null or player == null or _is_dying:
		return

	var dir: Vector2 = attack_direction.normalized()
	var slash: Node2D = enemy_slash_scene.instantiate() as Node2D

	if slash == null:
		push_warning("enemy_slash_scene must inherit from Node2D.")
		return

	slash.damage = slash_damage
	slash.override_direction = dir

	# Matches pattern: instantiated to parent scene tree node
	get_parent().add_child(slash)

	slash.position = Vector2.ZERO
	slash.global_position = global_position + dir * slash_spawn_distance
	slash.rotation = dir.angle()

	if _object_has_property(slash, &"direction"):
		slash.set("direction", dir)

	if _object_has_property(slash, &"owner_enemy"):
		slash.set("owner_enemy", self)

	# Absolute scale down technique from template
	slash.scale = Vector2(0.5, 0.5) / scale


# ---- teleport ----

func _teleport_away() -> void:
	if player == null:
		return

	var teleport_position: Vector2 = _get_teleport_position()
	global_position = teleport_position
	velocity = Vector2.ZERO

	nav_agent.target_position = global_position


func _get_teleport_position() -> Vector2:
	var nav_map: RID = nav_agent.get_navigation_map()

	var away_direction: Vector2 = global_position - player.global_position

	if away_direction.length() <= 0.01:
		away_direction = Vector2.RIGHT
	else:
		away_direction = away_direction.normalized()

	for attempt: int in range(16):
		var angle_offset: float = randf_range(-0.9, 0.9)
		var distance: float = randf_range(teleport_distance_min, teleport_distance_max)

		var test_direction: Vector2 = away_direction.rotated(angle_offset).normalized()
		var raw_position: Vector2 = global_position + test_direction * distance
		var closest_position: Vector2 = NavigationServer2D.map_get_closest_point(nav_map, raw_position)

		var moved_distance: float = closest_position.distance_to(global_position)
		var player_distance: float = closest_position.distance_to(player.global_position)

		if moved_distance >= teleport_distance_min * 0.5 and player_distance > attack_range * 1.5:
			return closest_position

	return global_position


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

extends CharacterBody2D

# ---- stats ----
@export_group("Stats")
@export var max_health: float = 350.0
@export var speed: float = 95.0

@export_group("Missile attack")
@export var attack_range: float = 360.0
@export var attack_windup_duration: float = 0.75
@export var attack_duration: float = 0.65
@export var attack_cooldown_duration: float = 1.4

@export var volley_count: int = 6
@export var volley_interval: float = 0.16
@export var missile_damage: float = 22.0
@export var missile_spawn_distance: float = 26.0
@export var missile_target_random_offset: float = 18.0

@export_group("Scenes")
@export var currency_dropped: int = 25

const MISSILE_SCENE: PackedScene = preload("res://objects/missile.tscn")
const CURRENCY_SCENE: PackedScene = preload("res://objects/currency.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D

# ---- state ----
enum State { CHASE, WINDUP, ATTACK, COOLDOWN }

var state: int = State.CHASE
var state_timer: float = 0.0

var player: Node2D = null
var current_health: float = max_health

var attack_direction: Vector2 = Vector2.RIGHT
var volley_shots_fired: int = 0
var volley_timer: float = 0.0

var _is_dying: bool = false
var _hit_tween: Tween = null


func _ready() -> void:
	add_to_group("enemies")

	current_health = max_health
	sprite.play("idle")

	nav_agent.path_desired_distance = 8.0
	nav_agent.target_desired_distance = 16.0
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
		State.WINDUP:
			_do_windup(delta)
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
		_enter_windup()
		return

	sprite.play("walk")
	nav_agent.target_position = player.global_position
	_follow_navigation_path()


func _do_windup(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")

	if player != null:
		attack_direction = global_position.direction_to(player.global_position)

		if attack_direction.length() <= 0.01:
			attack_direction = Vector2.RIGHT

	var progress: float = clampf(1.0 - state_timer / attack_windup_duration, 0.0, 1.0)

	# White to red.
	sprite.modulate = Color(1.0, 1.0 - 0.85 * progress, 1.0 - 0.85 * progress)

	if state_timer <= 0.0:
		_enter_attack()


func _do_attack(delta: float) -> void:
	state_timer -= delta
	volley_timer -= delta

	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	sprite.play("attack")

	if volley_shots_fired < volley_count and volley_timer <= 0.0:
		_fire_missile()
		volley_shots_fired += 1
		volley_timer = volley_interval

	if state_timer <= 0.0 and volley_shots_fired >= volley_count:
		_enter_cooldown()


func _do_cooldown(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	sprite.play("idle")

	if state_timer <= 0.0:
		_enter_chase()


# ---- transitions ----

func _enter_chase() -> void:
	state = State.CHASE
	state_timer = 0.0
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE


func _enter_windup() -> void:
	state = State.WINDUP
	state_timer = attack_windup_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE


func _enter_attack() -> void:
	state = State.ATTACK
	state_timer = attack_duration
	volley_shots_fired = 0
	volley_timer = 0.0
	velocity = Vector2.ZERO
	sprite.play("attack")
	sprite.modulate = Color.WHITE


func _enter_cooldown() -> void:
	state = State.COOLDOWN
	state_timer = attack_cooldown_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE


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


# ---- missile attack ----

func _fire_missile() -> void:
	if player == null or not is_instance_valid(player):
		return

	# Recalculate target position and incorporate random inaccuracies
	var random_offset: Vector2 = Vector2(
		randf_range(-missile_target_random_offset, missile_target_random_offset),
		randf_range(-missile_target_random_offset, missile_target_random_offset)
	)
	var target_position: Vector2 = player.global_position + random_offset

	# Determine clean direction straight towards the calculated target point
	var direction_to_target: Vector2 = global_position.direction_to(target_position)
	if direction_to_target.length() <= 0.01:
		direction_to_target = Vector2.RIGHT

	attack_direction = direction_to_target

	var missile: Node2D = MISSILE_SCENE.instantiate() as Node2D
	if missile == null:
		push_warning("missile.tscn must inherit from Node2D or Area2D.")
		return

	# Offset the spawn position outward along the aiming line
	var spawn_position: Vector2 = global_position + direction_to_target * missile_spawn_distance

	get_tree().root.add_child(missile)

	missile.global_position = spawn_position
	missile.rotation = direction_to_target.angle()

	if _object_has_property(missile, &"target_position"):
		missile.set("target_position", target_position)

	if _object_has_property(missile, &"direction"):
		missile.set("direction", direction_to_target)

	if _object_has_property(missile, &"damage"):
		missile.set("damage", missile_damage)

	if _object_has_property(missile, &"owner_enemy"):
		missile.set("owner_enemy", self)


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

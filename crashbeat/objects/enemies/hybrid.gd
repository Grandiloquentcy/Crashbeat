extends CharacterBody2D

# ---- stats ----
@export_group("Stats")
@export var max_health: float = 150.0
@export var speed: float = 120.0

@export_group("Ranged attack")
@export var sniper_bullet_damage: float = 20.0
@export var ranged_attack_range: float = 320.0
@export var preferred_ranged_distance: float = 220.0
@export var ranged_windup_duration: float = 0.65
@export var ranged_shoot_duration: float = 0.12
@export var ranged_cooldown_duration: float = 1.25

@export_group("Melee attack")
@export var melee_damage: float = 25.0
@export var melee_range: float = 48.0
@export var melee_windup_duration: float = 0.35
@export var melee_attack_duration: float = 0.16
@export var melee_cooldown_duration: float = 0.55
@export var melee_slash_spawn_distance: float = -20.0 # Aligned with template offset

@export_group("Scenes")
@export var currency_dropped: int = 10

const SNIPER_BULLET: PackedScene = preload("res://objects/sniper_bullet.tscn")
const CURRENCY_SCENE: PackedScene = preload("res://objects/currency.tscn")
@onready var enemy_slash_scene: PackedScene = preload("res://objects/enemy_slash.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D

# ---- state ----
enum State {
	MOVE,
	RANGED_WINDUP,
	RANGED_SHOOT,
	RANGED_COOLDOWN,
	MELEE_WINDUP,
	MELEE_ATTACK,
	MELEE_COOLDOWN
}

var state: int = State.MOVE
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
	nav_agent.target_desired_distance = 12.0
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

	# If the player gets close, melee takes priority over ranged behavior.
	if _should_interrupt_for_melee():
		_enter_melee_windup()

	match state:
		State.MOVE:
			_do_move()
		State.RANGED_WINDUP:
			_do_ranged_windup(delta)
		State.RANGED_SHOOT:
			_do_ranged_shoot(delta)
		State.RANGED_COOLDOWN:
			_do_ranged_cooldown(delta)
		State.MELEE_WINDUP:
			_do_melee_windup(delta)
		State.MELEE_ATTACK:
			_do_melee_attack(delta)
		State.MELEE_COOLDOWN:
			_do_melee_cooldown(delta)

	move_and_slide()
	_flip_sprite()


# ---- player ----

func _fetch_player() -> void:
	if player != null:
		return

	var players: Array[Node] = get_tree().get_nodes_in_group("player")

	if players.size() > 0:
		player = players[0] as Node2D


func _should_interrupt_for_melee() -> bool:
	if player == null:
		return false

	if state == State.MELEE_WINDUP or state == State.MELEE_ATTACK or state == State.MELEE_COOLDOWN:
		return false

	var distance_to_player: float = global_position.distance_to(player.global_position)
	return distance_to_player <= melee_range


# ---- state handlers ----

func _do_move() -> void:
	sprite.modulate = Color.WHITE

	var distance_to_player: float = global_position.distance_to(player.global_position)

	if distance_to_player <= melee_range:
		_enter_melee_windup()
		return

	if distance_to_player <= ranged_attack_range:
		_enter_ranged_windup()
		return

	sprite.play("walk")
	nav_agent.target_position = player.global_position
	_follow_navigation_path()


func _do_ranged_windup(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")

	if player != null:
		attack_direction = global_position.direction_to(player.global_position)

		if attack_direction.length() <= 0.01:
			attack_direction = Vector2.RIGHT

	var progress: float = clampf(1.0 - state_timer / ranged_windup_duration, 0.0, 1.0)

	# White to blue.
	sprite.modulate = Color(1.0 - 0.75 * progress, 1.0 - 0.75 * progress, 1.0)

	if state_timer <= 0.0:
		_enter_ranged_shoot()


func _do_ranged_shoot(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE

	if state_timer <= 0.0:
		_enter_ranged_cooldown()


func _do_ranged_cooldown(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE

	if state_timer <= 0.0:
		_enter_move()


func _do_melee_windup(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")

	if player != null:
		attack_direction = global_position.direction_to(player.global_position)

		if attack_direction.length() <= 0.01:
			attack_direction = Vector2.RIGHT

	var progress: float = clampf(1.0 - state_timer / melee_windup_duration, 0.0, 1.0)

	# White to red.
	sprite.modulate = Color(1.0, 1.0 - 0.85 * progress, 1.0 - 0.85 * progress)

	if state_timer <= 0.0:
		_enter_melee_attack()


func _do_melee_attack(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE

	if state_timer <= 0.0:
		_enter_melee_cooldown()


func _do_melee_cooldown(delta: float) -> void:
	state_timer -= delta
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE

	if state_timer <= 0.0:
		_enter_move()


# ---- transitions ----

func _enter_move() -> void:
	state = State.MOVE
	state_timer = 0.0
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE


func _enter_ranged_windup() -> void:
	state = State.RANGED_WINDUP
	state_timer = ranged_windup_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE


func _enter_ranged_shoot() -> void:
	state = State.RANGED_SHOOT
	state_timer = ranged_shoot_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE
	_fire_sniper_bullet()


func _enter_ranged_cooldown() -> void:
	state = State.RANGED_COOLDOWN
	state_timer = ranged_cooldown_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE


func _enter_melee_windup() -> void:
	state = State.MELEE_WINDUP
	state_timer = melee_windup_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE


func _enter_melee_attack() -> void:
	state = State.MELEE_ATTACK
	state_timer = melee_attack_duration
	velocity = Vector2.ZERO
	sprite.play("idle")
	sprite.modulate = Color.WHITE
	_spawn_enemy_slash()


func _enter_melee_cooldown() -> void:
	state = State.MELEE_COOLDOWN
	state_timer = melee_cooldown_duration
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


# ---- ranged attack ----

func _fire_sniper_bullet() -> void:
	if player == null:
		return

	var direction: Vector2 = global_position.direction_to(player.global_position)

	if direction.length() <= 0.01:
		direction = Vector2.RIGHT

	var bullet: Node2D = SNIPER_BULLET.instantiate() as Node2D

	if bullet == null:
		push_warning("sniper_bullet.tscn must inherit from Node2D.")
		return

	get_tree().root.add_child(bullet)

	bullet.global_position = global_position
	bullet.rotation = direction.angle()

	if _object_has_property(bullet, &"direction"):
		bullet.set("direction", direction)

	if _object_has_property(bullet, &"damage"):
		bullet.set("damage", sniper_bullet_damage)


# ---- melee attack ----

func _spawn_enemy_slash() -> void:
	if enemy_slash_scene == null or player == null or _is_dying:
		return

	var dir: Vector2 = attack_direction.normalized()
	var slash: Node2D = enemy_slash_scene.instantiate() as Node2D

	if slash == null:
		push_warning("enemy_slash_scene must inherit from Node2D.")
		return

	slash.damage = melee_damage
	slash.override_direction = dir

	get_parent().add_child(slash)

	slash.position = Vector2.ZERO
	slash.global_position = global_position + dir * melee_slash_spawn_distance
	slash.rotation = dir.angle()

	if _object_has_property(slash, &"direction"):
		slash.set("direction", dir)

	if _object_has_property(slash, &"owner_enemy"):
		slash.set("owner_enemy", self)

	# Absolute scale down technique from template
	slash.scale = Vector2(0.5, 0.5) / scale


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

extends CharacterBody2D

# Jackal enemy
# Chases the player when detected. Performs a two-hit combo:
# a quick small slash followed by a heavier large slash.
# Both slashes lock to the same direction at the moment the windup completes.

@export_group("Stats")
@export var max_health: float = 120.0
@export var speed: float = 110.0
@export var detection_radius: float = 350.0
@export var attack_range: float = 70.0
@export var windup_duration: float = 0.45
@export var attack_cooldown: float = 1.6

@export_group("Combo")
@export var first_slash_damage: float = 15.0
@export var first_slash_scale: float = 0.4
@export var first_slash_offset: float = -25.0
@export var second_slash_damage: float = 25.0
@export var second_slash_scale: float = 0.9
@export var second_slash_offset: float = -25.0
@export var combo_delay: float = 0.5

@export_group("Scenes")
@export var ENEMY_SLASH = preload("res://objects/enemy_slash.tscn")
@export var CURRENCY_SCENE = preload("res://objects/currency.tscn")
@export var currency_dropped: int = 7

var current_health: float = max_health
var attack_timer: float = 0.0
var _is_dying: bool = false
var _hit_tween: Tween
var player: Node2D = null

# locked direction for the duration of a combo
var _combo_dir: Vector2 = Vector2.RIGHT

enum State {IDLE, CHASE, WINDUP, COMBO, COOLDOWN}
var state = State.IDLE

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea

func _ready() -> void:
	add_to_group("enemies")
	current_health = max_health

	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = detection_radius
	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)

func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	attack_timer = maxf(attack_timer - delta, 0.0)

	match state:
		State.IDLE:     _do_idle()
		State.CHASE:    _do_chase()
		State.COOLDOWN: _do_cooldown_state()
		# WINDUP and COMBO are driven by awaits

	move_and_slide()
	_flip_sprite()

func _do_idle() -> void:
	velocity = Vector2.ZERO

func _do_chase() -> void:
	if player == null:
		state = State.IDLE
		return

	var dist = global_position.distance_to(player.global_position)

	if dist <= attack_range and attack_timer <= 0.0:
		velocity = Vector2.ZERO
		_start_windup()
	else:
		nav_agent.target_position = player.global_position
		if not nav_agent.is_navigation_finished():
			var next = nav_agent.get_next_path_position()
			velocity = (next - global_position).normalized() * speed
		else:
			velocity = Vector2.ZERO

func _do_cooldown_state() -> void:
	velocity = Vector2.ZERO
	if attack_timer <= 0.0:
		if player != null:
			state = State.CHASE
		else:
			state = State.IDLE

func _start_windup() -> void:
	state = State.WINDUP

	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.5, 0.5, 0.5), windup_duration)
	await tween.finished

	if _is_dying:
		return

	sprite.modulate = Color.WHITE

	# lock combo direction at the moment the windup finishes
	if player != null:
		_combo_dir = (player.global_position - global_position).normalized()
	else:
		_combo_dir = Vector2.RIGHT

	_do_combo()

func _do_combo() -> void:
	state = State.COMBO

	# first hit: small fast slash
	_spawn_slash(first_slash_damage, first_slash_scale, first_slash_offset)

	await get_tree().create_timer(combo_delay).timeout

	if _is_dying:
		return

	# second hit: bigger committed slash, same locked direction
	_spawn_slash(second_slash_damage, second_slash_scale, second_slash_offset)

	attack_timer = attack_cooldown
	state = State.COOLDOWN

func _spawn_slash(damage: float, slash_scale: float, offset: float) -> void:
	var slash = ENEMY_SLASH.instantiate()
	slash.damage = damage
	slash.override_direction = _combo_dir

	add_child(slash)
	slash.position = Vector2.ZERO
	slash.global_position = global_position + _combo_dir * offset
	slash.scale = Vector2(slash_scale, slash_scale) / scale

func _flip_sprite() -> void:
	# during windup or combo, keep facing the locked direction
	if state == State.COMBO or state == State.WINDUP:
		if abs(_combo_dir.x) > 0.05:
			sprite.flip_h = _combo_dir.x < 0
		return

	if player != null:
		var x_diff = player.global_position.x - global_position.x
		if abs(x_diff) > 5.0:
			sprite.flip_h = x_diff < 0

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		if state == State.IDLE:
			state = State.CHASE

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = null
		if state == State.CHASE:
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
	if _hit_tween:
		_hit_tween.kill()
	_hit_tween = create_tween()
	sprite.self_modulate = Color(9.999, 0.0, 0.0, 1.0)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1, 1, 1, 1), 0.1)

func _die() -> void:
	if _is_dying:
		return
	_is_dying = true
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

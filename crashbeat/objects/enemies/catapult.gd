extends CharacterBody2D

# --- stats ---
var max_health: float = 250.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

var detection_radius: float = 2750.0 # idk why this needs to be so big but its bad when its not 
var windup_duration: float = 1.5
var circle_duration: float = 1.5
var cooldown_duration: float = 3.5
var circle_radius: float = 40.0

# --- state ---
enum State { IDLE, WINDUP, CIRCLE, COOLDOWN }
var state = State.IDLE

var player: Node2D = null
var _player_in_range: bool = false
var state_timer: float = 0.0
var _circle_pos: Vector2 = Vector2.ZERO
var _circle_progress: float = 0.0
var _warning_circle: Node2D = null

@export var currency_dropped: int = 2

const EXPLOSION = preload("res://objects/explosion.tscn")
const WARNING_CIRCLE = preload("res://objects/enemies/warning_circle.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

func _ready() -> void:
	var collision = detection.get_node("CollisionShape2D")
	collision.shape = collision.shape.duplicate()
	collision.shape.radius = detection_radius
	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)

func _physics_process(delta: float) -> void:
	if _is_dying:
		return
	if player:
		_face_player()
	match state:
		State.WINDUP:   _do_windup(delta)
		State.CIRCLE:   _do_circle(delta)
		State.COOLDOWN: _do_cooldown(delta)

# ---- state handlers ----

func _do_windup(delta: float) -> void:
	state_timer -= delta
	var progress = clamp(1.0 - (state_timer / windup_duration), 0.0, 1.0)
	sprite.modulate = Color(1.0, 1.0 - 0.7 * progress, 1.0 - 0.7 * progress)
	if state_timer <= 0.0:
		_enter_circle()

func _do_circle(delta: float) -> void:
	state_timer -= delta
	_circle_progress = clamp(1.0 - (state_timer / circle_duration), 0.0, 1.0)
	if _warning_circle and is_instance_valid(_warning_circle):
		_warning_circle.radius = circle_radius * _circle_progress
		_warning_circle.queue_redraw()
	if state_timer <= 0.0:
		_fire()

func _do_cooldown(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:
		if _player_in_range:
			_enter_windup()
		else:
			state = State.IDLE

# ---- state transitions ----

func _enter_windup() -> void:
	state = State.WINDUP
	state_timer = windup_duration
	_circle_progress = 0.0
	sprite.modulate = Color.WHITE

func _enter_circle() -> void:
	# if player left during windup, abort
	if not _player_in_range or player == null:
		state = State.IDLE
		sprite.modulate = Color.WHITE
		return
	state = State.CIRCLE
	state_timer = circle_duration
	_circle_progress = 0.0
	_circle_pos = player.global_position
	if _warning_circle and is_instance_valid(_warning_circle):
		_warning_circle.queue_free()
	_warning_circle = WARNING_CIRCLE.instantiate()
	_warning_circle.global_position = _circle_pos
	_warning_circle.radius = 0.0
	get_tree().root.add_child(_warning_circle)
	sprite.modulate = Color.WHITE

func _enter_cooldown() -> void:
	state = State.COOLDOWN
	state_timer = cooldown_duration
	_circle_progress = 0.0
	sprite.modulate = Color.WHITE

# ---- fire ----

func _fire() -> void:
	if _warning_circle and is_instance_valid(_warning_circle):
		_warning_circle.queue_free()
		_warning_circle = null
	var explosion = EXPLOSION.instantiate()
	explosion.global_position = _circle_pos
	get_tree().root.add_child(explosion)
	_circle_progress = 0.0
	_enter_cooldown()

# ---- helpers ----

func _face_player() -> void:
	if player == null:
		return
	sprite.flip_h = player.global_position.x > global_position.x

# ---- detection ----

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		_player_in_range = true
		if state == State.IDLE:
			_enter_windup()

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		# only cancel if we haven't committed to firing yet
		# CIRCLE and COOLDOWN always run to completion
		if state == State.WINDUP:
			_circle_progress = 0.0
			sprite.modulate = Color.WHITE
			state = State.IDLE

# ---- damage / death ----

func take_damage(amount: float) -> void:
	if _is_dying: return  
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
	sprite.self_modulate = Color(1, 0.3, 0.3, 1)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1, 1, 1, 1), 0.2)

func _die() -> void:
	if _is_dying:
		return
	_is_dying = true
	_circle_progress = 0.0
	if _warning_circle and is_instance_valid(_warning_circle):
		_warning_circle.queue_free()
		_warning_circle = null
	collision_layer = 0
	collision_mask = 0
	
	call_deferred("_spawn_currency")
	
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

func _spawn_currency():
	# spawn currency at enemy position
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8, 8), randf_range(-8, 8)) # scatter coins randomly so they dont just overlap 

func apply_knockback(force: Vector2):
	velocity += force * 0

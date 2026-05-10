extends CharacterBody2D

# Tomb
# Stationary structure that slowly spawns scarabs over time when the player is in range.
# Has health and can be destroyed to stop the spawning.

# --- stats ---
var max_health: float = 150.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

@export var currency_dropped: int = 10

# --- spawning ---
var detection_radius: float = 10000.0
var spawn_interval: float = 4.5      # seconds between spawns
var spawn_offset_radius: float = 28.0 # how far from the tomb the scarabs appear
var max_active_scarabs: int = 6      # cap so the tomb can't flood the level
var spawn_warning_duration: float = 0.4  # brief red flash before each spawn

var spawn_timer: float = 0.0
var _player_in_range: bool = false
var _spawned_scarabs: Array[Node] = []

const SCARAB = preload("res://objects/enemies/scarab.tscn")  # adjust path if needed

@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

func _ready() -> void:
	add_to_group("enemies")
	var collision = detection.get_node("CollisionShape2D")
	collision.shape = collision.shape.duplicate()
	collision.shape.radius = detection_radius
	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)
	spawn_timer = spawn_interval

func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	if not _player_in_range:
		return

	# clean dead/freed scarabs out of the active list
	_spawned_scarabs = _spawned_scarabs.filter(func(s): return is_instance_valid(s))

	if _spawned_scarabs.size() >= max_active_scarabs:
		return

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_with_warning()
		spawn_timer = spawn_interval

func _spawn_with_warning() -> void:
	# brief red flash as a tell that a scarab is incoming
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.5, 0.4, 0.4), spawn_warning_duration)
	await tween.finished

	if _is_dying:
		return

	sprite.modulate = Color.WHITE
	_spawn_scarab()

func _spawn_scarab() -> void:
	var scarab = SCARAB.instantiate()
	var angle = randf() * TAU
	var offset = Vector2(cos(angle), sin(angle)) * spawn_offset_radius
	get_tree().current_scene.add_child(scarab)
	scarab.global_position = global_position + offset
	_spawned_scarabs.append(scarab)

# ---- detection ----

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = true

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false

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
		currency.global_position += Vector2(randf_range(-8, 8), randf_range(-8, 8))

func apply_knockback(force: Vector2):
	velocity += force * 0

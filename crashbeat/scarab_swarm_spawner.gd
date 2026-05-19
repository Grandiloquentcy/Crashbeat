extends Node2D

# It spawns 5-7 scarabs around its position.

@export var scarab_scene: PackedScene
@export var min_count: int = 5
@export var max_count: int = 7
@export var spawn_radius: float = 40.0
@export var spawn_on_ready: bool = false
@export var spawn_on_player_enter: bool = true
@export var trigger_radius: float = 300.0
@export var spawn_stagger: float = 0.05

var _has_spawned: bool = false

func _ready() -> void:
	if spawn_on_ready:
		_spawn_swarm()
		return

	if spawn_on_player_enter:
		var area := Area2D.new()
		var collision := CollisionShape2D.new()
		var circle := CircleShape2D.new()

		circle.radius = trigger_radius
		collision.shape = circle

		area.collision_layer = 0
		area.collision_mask = 1 # change this if your player is not on layer 1

		area.add_child(collision)
		add_child(area)

		area.body_entered.connect(_on_trigger_entered)

func _on_trigger_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not _has_spawned:
		_spawn_swarm()

func _spawn_swarm() -> void:
	if _has_spawned:
		return

	if scarab_scene == null:
		push_warning("ScarabSwarmSpawner has no scarab_scene assigned.")
		return

	_has_spawned = true

	# Wait until physics is done flushing before touching the tree.
	await get_tree().physics_frame

	var count := randi_range(min_count, max_count)
	var parent := get_tree().current_scene

	for i in count:
		var scarab = scarab_scene.instantiate()

		var offset := Vector2(
			randf_range(-spawn_radius, spawn_radius),
			randf_range(-spawn_radius, spawn_radius)
		)

		parent.add_child(scarab)
		scarab.global_position = global_position + offset

		if spawn_stagger > 0.0:
			await get_tree().create_timer(spawn_stagger).timeout

extends Area2D

@export_group("Missile")
@export var speed: float = 240.0
@export var damage: float = 22.0

@export var target_position: Vector2 = Vector2.ZERO
@export var target_arrive_explode_distance: float = 14.0

@export var proximity_explode_range: float = 45.0
@export var explosion_radius: float = 58.0

@export var min_lifetime_before_auto_explode: float = 1.5
@export var max_lifetime_before_auto_explode: float = 2.0

@export var bullet_visual_scale: Vector2 = Vector2(0.3, 0.3)
@export var explosion_visual_scale: Vector2 = Vector2(2.5, 2.5)

@export var bullet_animation: StringName = &"default"
@export var explosion_animation: StringName = &"explosion"
@export var explosion_delete_delay: float = 0.45

var owner_enemy: Node = null

var direction: Vector2 = Vector2.RIGHT
var lifetime_timer: float = 0.0
var has_exploded: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	sprite.animation_finished.connect(_on_animation_finished)

	lifetime_timer = randf_range(min_lifetime_before_auto_explode, max_lifetime_before_auto_explode)

	if target_position != Vector2.ZERO:
		direction = global_position.direction_to(target_position)

		if direction.length() <= 0.01:
			direction = Vector2.RIGHT.rotated(rotation)
	else:
		direction = Vector2.RIGHT.rotated(rotation)

	rotation = direction.angle()

	sprite.scale = bullet_visual_scale
	sprite.play(bullet_animation)


func _physics_process(delta: float) -> void:
	if has_exploded:
		return

	lifetime_timer -= delta

	global_position += direction * speed * delta
	rotation = direction.angle()

	if lifetime_timer <= 0.0:
		_explode()
		return

	if target_position != Vector2.ZERO:
		var distance_to_target: float = global_position.distance_to(target_position)

		if distance_to_target <= target_arrive_explode_distance:
			_explode()
			return

	_check_player_proximity()


func _check_player_proximity() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")

	for player_node: Node in players:
		var player_body: Node2D = player_node as Node2D

		if player_body == null:
			continue

		var distance_to_player: float = global_position.distance_to(player_body.global_position)

		if distance_to_player <= proximity_explode_range:
			_explode()
			return


func _on_body_entered(body: Node2D) -> void:
	if has_exploded:
		return

	if body == owner_enemy:
		return

	if body.is_in_group("player"):
		_explode()
		return

	if not body.is_in_group("enemies"):
		_explode()


func _explode() -> void:
	if has_exploded:
		return

	has_exploded = true

	collision_shape.set_deferred("disabled", true)

	speed = 0.0

	sprite.scale = explosion_visual_scale
	sprite.rotation = -rotation
	sprite.play(explosion_animation)

	_damage_explosion_radius()

	var tween: Tween = create_tween()
	tween.tween_interval(explosion_delete_delay)
	tween.tween_callback(queue_free)


func _damage_explosion_radius() -> void:
	var circle_shape: CircleShape2D = CircleShape2D.new()
	circle_shape.radius = explosion_radius

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle_shape
	query.transform = Transform2D(0.0, global_position)
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var results: Array[Dictionary] = space_state.intersect_shape(query, 32)

	var damaged_bodies: Array[Node] = []

	for result: Dictionary in results:
		var collider_value: Variant = result.get("collider", null)
		var collider: Node = collider_value as Node

		if collider == null:
			continue

		if damaged_bodies.has(collider):
			continue

		if not collider.is_in_group("player"):
			continue

		damaged_bodies.append(collider)

		if collider.has_method("take_damage"):
			collider.call("take_damage", damage)


func _on_animation_finished() -> void:
	if has_exploded and sprite.animation == explosion_animation:
		queue_free()

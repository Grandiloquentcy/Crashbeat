extends Control

const WORLD_MIN = Vector2(-35, -23)
const WORLD_MAX = Vector2(3506, 1746)
const WORLD_SIZE = WORLD_MAX - WORLD_MIN

func _process(_delta: float) -> void:
	queue_redraw()

func world_to_map(pos: Vector2) -> Vector2:
	return (pos - WORLD_MIN) / WORLD_SIZE * size

func _draw() -> void:
	# Dark semi-transparent background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))

	# White/gray border (unfilled, 1.5px)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.4), false, 1.5)

	# Green dot for player
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var player = players[0]
		if is_instance_valid(player):
			draw_circle(world_to_map(player.global_position), 3.5, Color(0.2, 1.0, 0.4))

	# Red dots for each enemy
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if is_instance_valid(enemy):
			draw_circle(world_to_map(enemy.global_position), 2.5, Color(1.0, 0.2, 0.2))

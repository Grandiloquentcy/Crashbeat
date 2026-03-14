extends Control

var world_min: Vector2
var world_max: Vector2
var world_size: Vector2

func _ready() -> void:
	var borders = get_tree().get_nodes_in_group("world_border")
	if borders.size() > 0:
		var rect: Rect2 = borders[0].world_rect
		world_min = rect.position
		world_max = rect.end
		world_size = rect.size
	else:
		push_warning("Minimap: no node in group 'world_border' found, using fallback bounds")
		world_min = Vector2(-35, -23)
		world_max = Vector2(3506, 1746)
		world_size = world_max - world_min

func _process(_delta: float) -> void:
	queue_redraw()

func world_to_map(pos: Vector2) -> Vector2:
	return (pos - world_min) / world_size * size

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

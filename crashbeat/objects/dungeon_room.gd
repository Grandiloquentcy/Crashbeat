extends Node2D

@export var room_size_cells: Vector2i = Vector2i(1, 1)
@export var outline_color: Color = Color(1.0, 0.8, 0.2)

func _draw() -> void:
	if room_size_cells == Vector2i(1, 1):
		return
	var half_w = room_size_cells.x * 160.0
	var half_h = room_size_cells.y * 160.0
	draw_rect(Rect2(-half_w, -half_h, half_w * 2.0, half_h * 2.0), outline_color, false, 6.0)

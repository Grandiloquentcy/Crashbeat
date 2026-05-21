extends Node2D

@export var room_size_cells: Vector2i = Vector2i(1, 1)
# Kept so existing room scenes that set this property still load cleanly; no longer drawn.
@export var outline_color: Color = Color(1.0, 0.8, 0.2)

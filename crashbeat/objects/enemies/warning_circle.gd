extends Node2D

var radius: float = 0.0

func _draw() -> void:
	if radius <= 0.0:
		return
	draw_circle(Vector2.ZERO, radius, Color(0.0, 0.0, 0.0, 0.55))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.0, 0.0, 0.0, 0.85), 2.0)

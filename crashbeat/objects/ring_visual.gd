extends Node2D

func _draw() -> void:
	var parent = get_parent()
	if parent == null:
		return
	# draw a circle outline using arc
	draw_arc(
		Vector2.ZERO,           # center
		parent.current_radius,  # radius
		0,                      # start angle
		TAU,                    # end angle (full circle)
		64,                     # number of segments
		parent.ring_color,      # color with alpha
		4.0,                    # line width
		true                    # antialiased
	)

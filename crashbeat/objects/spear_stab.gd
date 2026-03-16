extends Node2D

var damage: float # variable to store amount of damage this attack causes. will be set when creating new instances of this scene

func _ready():
	var mouse_pos = get_global_mouse_position()
	var is_left = mouse_pos.x < global_position.x # bool to keep track of whether we are slashing on left or right
	look_at(mouse_pos)
	
	# rotate animation as needed
	if is_left: 
		rotation = PI
	else:
		rotation = 0
	%SpearAnimation.play("spear", -1, 2.0)

func _on_spear_animation_animation_finished(anim_name: StringName) -> void:
	if anim_name == "spear":
		queue_free()

func _on_spear_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)

extends Node2D

var damage: float # variable to store amount of damage this attack causes. will be set when creating new instances of this scene

func _ready():
	var mouse_pos = get_global_mouse_position() # track user cursor to detect left or right side slash, and facillitate angular slash
	var is_left = mouse_pos.x < global_position.x # bool to keep track of whether we are slashing on left or right
	
	look_at(mouse_pos)
	
	if is_left: 
		# rotation clamp prevents slash angle from becoming vertical. 
		# TODO: later, we can add upslash by checking mouse_pos.y and making new animation
		if rotation > 0:
			rotation = clamp(rotation, 3*PI/4, PI) 
		else:
			rotation = clamp(rotation, -PI, -3*PI/4)
	else:
		rotation = clamp(rotation, -PI/4, PI/4) # prevents slash angle from becoming vertical
	%AnimationPlayer.play("slash", -1, 2.0)

func _on_animation_player_animation_finished(anim_name: StringName) -> void: # we want to delete slash animation from scene once slash completes
	if anim_name == "slash":
		queue_free()

func _on_enemy_detection_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"): # categorized all enemies into group (category) to distinguish them from other objects
		if body.has_method("take_damage"):
			body.take_damage(damage)

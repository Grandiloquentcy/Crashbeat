extends Node2D

var damage: float # variable to store amount of damage this attack causes. will be set when creating new instances of this scene
var slash_type: String #variable to keep track of slash type (short or long)

func _ready():
	%SwordHitbox.monitoring = false
	%SpearHitbox.monitoring = false
	%BigUpslashHitbox.monitoring = false
	%SwordHitboxShape.visible = false
	%SpearHitboxShape.visible = false
	%BigUpslashHitboxShape.visible = false
	%EComboHitbox.monitoring = false
	%EComboHitboxShape.visible = false
	var mouse_pos = get_global_mouse_position() # track user cursor to detect left or right side slash, and facillitate angular slash
	var is_left = mouse_pos.x < global_position.x # bool to keep track of whether we are slashing on left or right
	var is_up = mouse_pos.y < global_position.y and abs(mouse_pos.x - global_position.x) <= 100 # check upslash input
	var is_down = mouse_pos.y > global_position.y and abs(mouse_pos.x - global_position.x) <= 100 # check downslash input
	look_at(mouse_pos)
	
	# rotation clamps prevent slash angle from becoming horizontal/vertical when meant to be other way
	if is_up:
		rotation = clamp(rotation, -2*PI/3, -PI/3)
	elif is_down:
		rotation = clamp(rotation, PI/3, 2*PI/3)
	elif is_left: 
		if rotation > 0:
			rotation = clamp(rotation, 3*PI/4, PI) 
		else:
			rotation = clamp(rotation, -PI, -3*PI/4)
	else:
		rotation = clamp(rotation, -PI/4, PI/4)
	if slash_type == "short":
		%SwordHitbox.monitoring = true
		%SwordHitboxShape.visible = true
		%SwordAnimation.play("slash", -1, 2.0)
	elif slash_type == "long":
		%SpearHitbox.monitoring = true
		%SpearHitboxShape.visible = true
		%Spear.visible = true
		%SpearAnimation.play("spear", -1, 2.0)
	elif slash_type == "e_combo":
		%EComboHitbox.monitoring = true
		%EComboHitboxShape.visible = true
		%ECombo.visible = true
		%EComboAnimation.play("e_combo", -1, 2.0)
	elif slash_type == "big_upslash":
		%BigUpslashHitbox.monitoring = true
		%BigUpslashHitboxShape.visible = true
		%BigUpslash.visible = true
		%BigUpslashAnimation.play("big_upslash", -1, 1)

func _on_sword_animation_animation_finished(anim_name: StringName) -> void: # we want to delete slash animation from scene once slash completes
	if anim_name == "slash":
		Signals.Attack_Finished.emit()
		queue_free()

func _on_spear_animation_animation_finished(anim_name: StringName) -> void:
		if anim_name == "spear":
			Signals.Attack_Finished.emit()
			queue_free()
			
func _on_e_combo_animation_animation_finished(anim_name: StringName) -> void:
	if anim_name == "e_combo":
		queue_free()
		
func _on_big_upslash_animation_animation_finished(anim_name: StringName) -> void:
	if anim_name == "big_upslash":
		queue_free()

func _on_sword_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"): # categorized all enemies into group (category) to distinguish them from other objects
		if body.has_method("take_damage"):
			body.take_damage(damage)

func _on_spear_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)

func _on_e_combo_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)

func _on_big_upslash_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)

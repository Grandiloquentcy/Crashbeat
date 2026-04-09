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
	var mouse_pos = get_local_mouse_position() # track user cursor to detect left or right side slash, and facillitate angular slash
	var is_left = mouse_pos.x < 0 # bool to keep track of whether we are slashing on left or right
	var is_up = mouse_pos.y < 0 and abs(mouse_pos.x) <= 100 # check upslash input
	var is_down = mouse_pos.y > 0 and abs(mouse_pos.x) <= 100 # check downslash input
	look_at(get_global_mouse_position())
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

func apply_hit_effects(enemy: Node2D):
	# Queen's Gambit Heal
	if PlayerStats.has_queens_gambit:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			players[0].heal(PlayerStats.queens_gambit_heal_amount)
			
	# Burning Blade DoT
	if PlayerStats.has_burning_blade:
		var burn_effect = preload("res://objects/burn_effect.gd").new()
		burn_effect.name = "BurnEffect"
		enemy.add_child(burn_effect)
		burn_effect.setup(PlayerStats.burning_blade_dot_damage, PlayerStats.burning_blade_stackable)

func _on_sword_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
			apply_hit_effects(body)

func _on_spear_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
			apply_hit_effects(body)

func _on_e_combo_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
			apply_hit_effects(body)

func _on_big_upslash_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
			apply_hit_effects(body)

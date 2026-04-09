extends Node2D

var damage: float
var override_direction: Vector2 = Vector2.ZERO

func _ready():
	%SwordHitbox.monitoring = false
	%SwordHitboxShape.visible = false

	if override_direction != Vector2.ZERO:
		# enemy use — point directly at target direction
		rotation = override_direction.angle()

	%SwordHitbox.monitoring = true
	%SwordHitboxShape.visible = true
	%SwordAnimation.play("slash", -1, 2.0)

func _on_sword_animation_animation_finished(anim_name: StringName) -> void:
	if anim_name == "slash":
		queue_free()

func _on_sword_hitbox_area_entered(area: Area2D) -> void:
	# hits player, not enemies
	if area.get_parent().is_in_group("player"):
		if area.get_parent().has_method("take_damage"):
			area.get_parent().take_damage(damage)

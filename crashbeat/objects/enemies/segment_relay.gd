extends StaticBody2D

var boss: Node2D

func take_damage(amount: float) -> void:
	if is_instance_valid(boss):
		boss.take_damage(amount)

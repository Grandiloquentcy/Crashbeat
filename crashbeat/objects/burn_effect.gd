extends Node
class_name BurnEffect

var damage_per_tick: float
var ticks_left: int = 3
var tick_timer: float = 1.0

func setup(dmg: float, stackable: bool):
	damage_per_tick = dmg
	
	if not stackable:
		# If not stackable, reset the timer of the existing burn and delete this new one
		for child in get_parent().get_children():
			if child != self and child.name.begins_with("BurnEffect"):
				child.ticks_left = 3 
				queue_free()
				return

func _process(delta: float):
	tick_timer -= delta
	if tick_timer <= 0:
		tick_timer = 1.0
		ticks_left -= 1
		
		var enemy = get_parent()
		if enemy.has_method("take_damage"):
			# Optional: you could make this visually flash red or spawn smoke particles
			enemy.take_damage(damage_per_tick)
			
		if ticks_left <= 0:
			queue_free()

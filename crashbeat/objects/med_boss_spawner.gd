extends Node2D

# which bosses to pick from — add or remove paths here as needed
var boss_scenes: Array = [
	preload("res://objects/knight_boss.tscn"),
	preload("res://objects/king_boss.tscn")
]

func _ready() -> void:
	# pick a random boss and spawn it at this node's position
	var chosen_scene = boss_scenes[randi() % boss_scenes.size()]
	var boss = chosen_scene.instantiate()
	boss.global_position = global_position
	get_parent().add_child.call_deferred(boss)
	# remove this node since its job is done
	queue_free()

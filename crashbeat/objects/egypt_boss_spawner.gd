extends Node2D

# which bosses to pick from — add or remove paths here as needed
var boss_scenes: Array = [
	preload("res://objects/enemies/snake.tscn"),
	preload("res://objects/enemies/ra.tscn")
]

func _ready() -> void:
	# pick a random boss and spawn it at this node's position 
	# unless player quit out from boss room during fight, in which case spawn previously chosen boss
	var data = SaveManager.load_save()
	var boss_index: int # stores which boss was chosen
	if data.has("boss_index") and data["boss_index"] >= 0: # if a boss was chosen, save it. no boss stored as -1
		boss_index = data["boss_index"]
	else:
		boss_index = randi() % boss_scenes.size() # if no boss chosen yet, choose one
	# save chosen boss index in playerstats so we can refer to it in savemanager if player quits out
	PlayerStats.boss_index = boss_index
	var boss = boss_scenes[boss_index].instantiate()
	boss.global_position = global_position
	get_parent().add_child.call_deferred(boss)
	# remove this node since its job is done
	queue_free()

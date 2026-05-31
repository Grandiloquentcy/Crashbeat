extends Node

const SAVE_PATH = "user://save.cfg"

func save(dungeon_generator: Node) -> void:
	# create config file in godot path to store data
	var config = ConfigFile.new()
	
	# save player stats (currency, health)
	config.set_value("player", "currency", PlayerStats.currency)
	config.set_value("player", "current_health", PlayerStats.current_health)
	
	# save dungeon seed to let us restore same room layout
	config.set_value("dungeon", "seed", dungeon_generator.current_seed)
	config.set_value("dungeon", "level", dungeon_generator.level)
	
	# save player position in level
	var player = Engine.get_main_loop().get_nodes_in_group("player")
	if player.size() > 0:
		var pos = player[0].global_position
		config.set_value("player", "pos_x", pos.x)
		config.set_value("player", "pos_y", pos.y)
		
	# save chosen boss for final room
	config.set_value("dungeon", "boss_index", PlayerStats.boss_index)
		
	config.save(SAVE_PATH)
	
func load_save() -> Dictionary:
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return {}
	# load in player stats
	PlayerStats.currency = config.get_value("player", "currency", 0)
	PlayerStats.current_health = config.get_value("player", "current_health", PlayerStats.max_health)
	# load in player position
	var player = Engine.get_main_loop().get_nodes_in_group("player")
	return {
		"seed": config.get_value("dungeon", "seed", -1),
		"level": config.get_value("dungeon", "level", 1),
		"pos_x": config.get_value("player", "pos_x", 0.0),
		"pos_y": config.get_value("player", "pos_y", 0.0),
		"boss_index": config.get_value("dungeon", "boss_index", -1), # -1 will mean no boss was saved
	}
		
func delete_save() -> void:
	DirAccess.remove_absolute(SAVE_PATH)

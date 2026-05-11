extends Node

const SAVE_PATH = "user://save.cfg"

func save() -> void:
	var config = ConfigFile.new()
	config.set_value("player", "currency", PlayerStats.currency)
	config.set_value("player", "current_health", PlayerStats.current_health)
	config.save(SAVE_PATH)
	
func load_save() -> void:
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	PlayerStats.currency = config.get_value("player", "currency", 0)
	PlayerStats.current_health = config.get_value("player", "current_health", PlayerStats.max_health)

func delete_save() -> void:
	DirAccess.remove_absolute(SAVE_PATH)

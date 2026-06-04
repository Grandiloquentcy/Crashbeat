extends Node

# determine save path for each save slot number
func _save_path() -> String:
	return "user://save_%d.cfg" % CurrentSlot.slot # slot number will replace placeholder d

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
	_save_upgrades(config)
	config.save(_save_path())
	
func load_save() -> Dictionary:
	var config = ConfigFile.new()
	if config.load(_save_path()) != OK:
		return {}
	# load in player stats
	PlayerStats.currency = config.get_value("player", "currency", 0)
	PlayerStats.current_health = config.get_value("player", "current_health", PlayerStats.max_health)
	_load_upgrades(config) # load upgrades before returning to save
	Signals.Currency_Changed.emit(PlayerStats.currency)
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
	DirAccess.remove_absolute(_save_path())
	
func get_slot_info(slot_index: int) -> Dictionary: # function to return slot info for another slot w/o affecting current one. used to display slot info in menu
	var config = ConfigFile.new()
	var path = "user://save_%d.cfg" % slot_index
	if config.load(path) != OK:
		return {} # nothing in save file for this slot so return empty dict
	return {
		"level": config.get_value("dungeon", "level", 1),
		"current_health": config.get_value("player", "current_health", 0),
		"currency": config.get_value("player", "currency", 0),
	}
	
func delete_slot(slot_index: int) -> void: # function to delete a save slot so the player can start a new one
	DirAccess.remove_absolute("user://save_%d.cfg" % slot_index)
	if slot_index == CurrentSlot.slot:
		PlayerStats.reset() # clear upgrades when slot is deleted
	
func _save_upgrades(config: ConfigFile) -> void:
	# store upgrade data for each save file
	var upgrade_data = {
		"collected_upgrades": PlayerStats.collected_upgrades,
		"max_health": PlayerStats.max_health,
		"move_speed": PlayerStats.move_speed,
		"dash_speed": PlayerStats.dash_speed,
		"dash_duration": PlayerStats.dash_duration,
		"dash_cooldown": PlayerStats.dash_cooldown,
		"currency": PlayerStats.currency,
		"sword_damage_success": PlayerStats.sword_damage_success,
		"sword_damage_failure": PlayerStats.sword_damage_failure,
		"spear_damage_success": PlayerStats.spear_damage_success,
		"spear_damage_failure": PlayerStats.spear_damage_failure,
		"combo_e_damage": PlayerStats.combo_e_damage,
		"combo_r_damage": PlayerStats.combo_r_damage,
		"combo_q_damage": PlayerStats.combo_q_damage,
		"sword_cooldown_max": PlayerStats.sword_cooldown_max,
		"spear_cooldown_max": PlayerStats.spear_cooldown_max,
		"sword_size_scale": PlayerStats.sword_size_scale,
		"flat_damage_reduction": PlayerStats.flat_damage_reduction,
		# pool 1 rares
		"has_kings_chariot": PlayerStats.has_kings_chariot,
		"has_burning_blade": PlayerStats.has_burning_blade,
		"has_queens_gambit": PlayerStats.has_queens_gambit,
		# pool 2
		"eye_of_ra_active": PlayerStats.eye_of_ra_active,
		"scarab_shell_active": PlayerStats.scarab_shell_active,
		"the_hunger_active": PlayerStats.the_hunger_active,
		"hunger_offbeat_multiplier": PlayerStats.hunger_offbeat_multiplier,
		"rite_of_passage_active": PlayerStats.rite_of_passage_active,
		"combo_damage_multiplier": PlayerStats.combo_damage_multiplier,
		"jackals_edge_active": PlayerStats.jackals_edge_active,
		"jackals_edge_multiplier": PlayerStats.jackals_edge_multiplier,
		# pool 2 rares
		"has_osiris_reborn": PlayerStats.has_osiris_reborn,
		"osiris_revive_available": PlayerStats.osiris_revive_available,
		"has_musical_prowess": PlayerStats.has_musical_prowess,
		"style_bonus_multiplier": PlayerStats.style_bonus_multiplier,
		"has_curse_of_apophis": PlayerStats.has_curse_of_apophis,
		# pool 3
		"ghost_protocol_active": PlayerStats.ghost_protocol_active,
		"black_ice_blade_active": PlayerStats.black_ice_blade_active,
		"eye_augmentation_active": PlayerStats.eye_augmentation_active,
		"data_siphon_active": PlayerStats.data_siphon_active,
		"data_siphon_heal_amount": PlayerStats.data_siphon_heal_amount,
		"mental_fortification_active": PlayerStats.mental_fortification_active,
		"rank_damage_mult_bonus": PlayerStats.rank_damage_mult_bonus,
		# pool 3 rares
		"has_flatline": PlayerStats.has_flatline,
		"flatline_global_damage_multiplier": PlayerStats.flatline_global_damage_multiplier,
		"flatline_combo_extra_multiplier": PlayerStats.flatline_combo_extra_multiplier,
		"has_virtual_reality": PlayerStats.has_virtual_reality,
		"has_locked_in": PlayerStats.has_locked_in,
		"locked_in_gain_multiplier": PlayerStats.locked_in_gain_multiplier,
		"locked_in_threshold_scale": PlayerStats.locked_in_threshold_scale,
	}
	config.set_value("upgrades", "data", JSON.stringify(upgrade_data))
	
func _load_upgrades(config: ConfigFile) -> void:
	var raw_upgrade_data = config.get_value("upgrades", "data", "")
	if raw_upgrade_data == "":
		return
	var upgrade_data = JSON.parse_string(raw_upgrade_data)
	if upgrade_data == null:
		return
	PlayerStats.collected_upgrades = upgrade_data.get("collected_upgrades", [])
	PlayerStats.max_health = upgrade_data.get("max_health", 100.0)
	PlayerStats.move_speed = upgrade_data.get("move_speed", 200.0)
	PlayerStats.dash_speed = upgrade_data.get("dash_speed", 650.0)
	PlayerStats.dash_duration = upgrade_data.get("dash_duration", 0.15)
	PlayerStats.dash_cooldown = upgrade_data.get("dash_cooldown", 0.5)
	PlayerStats.currency = upgrade_data.get("currency", 0)
	PlayerStats.sword_damage_success = upgrade_data.get("sword_damage_success", 10.0)
	PlayerStats.sword_damage_failure = upgrade_data.get("sword_damage_failure", 5.0)
	PlayerStats.spear_damage_success = upgrade_data.get("spear_damage_success", 20.0)
	PlayerStats.spear_damage_failure = upgrade_data.get("spear_damage_failure", 10.0)
	PlayerStats.combo_e_damage = upgrade_data.get("combo_e_damage", 50.0)
	PlayerStats.combo_r_damage = upgrade_data.get("combo_r_damage", 30.0)
	PlayerStats.combo_q_damage = upgrade_data.get("combo_q_damage", 200.0)
	PlayerStats.sword_cooldown_max = upgrade_data.get("sword_cooldown_max", 7.0)
	PlayerStats.spear_cooldown_max = upgrade_data.get("spear_cooldown_max", 8.0)
	PlayerStats.sword_size_scale = upgrade_data.get("sword_size_scale", 1.0)
	PlayerStats.flat_damage_reduction = upgrade_data.get("flat_damage_reduction", 0.0)
	# pool 1 rares
	PlayerStats.has_kings_chariot = upgrade_data.get("has_kings_chariot", false)
	PlayerStats.has_burning_blade = upgrade_data.get("has_burning_blade", false)
	PlayerStats.has_queens_gambit = upgrade_data.get("has_queens_gambit", false)
	# pool 2
	PlayerStats.eye_of_ra_active = upgrade_data.get("eye_of_ra_active", false)
	PlayerStats.scarab_shell_active = upgrade_data.get("scarab_shell_active", false)
	PlayerStats.the_hunger_active = upgrade_data.get("the_hunger_active", false)
	PlayerStats.hunger_offbeat_multiplier = upgrade_data.get("hunger_offbeat_multiplier", 1.0)
	PlayerStats.rite_of_passage_active = upgrade_data.get("rite_of_passage_active", false)
	PlayerStats.combo_damage_multiplier = upgrade_data.get("combo_damage_multiplier", 1.0)
	PlayerStats.jackals_edge_active = upgrade_data.get("jackals_edge_active", false)
	PlayerStats.jackals_edge_multiplier = upgrade_data.get("jackals_edge_multiplier", 1.0)
	# pool 2 rares
	PlayerStats.has_osiris_reborn = upgrade_data.get("has_osiris_reborn", false)
	PlayerStats.osiris_revive_available = upgrade_data.get("osiris_revive_available", false)
	PlayerStats.has_musical_prowess = upgrade_data.get("has_musical_prowess", false)
	PlayerStats.style_bonus_multiplier = upgrade_data.get("style_bonus_multiplier", 1.0)
	PlayerStats.has_curse_of_apophis = upgrade_data.get("has_curse_of_apophis", false)
	# pool 3
	PlayerStats.ghost_protocol_active = upgrade_data.get("ghost_protocol_active", false)
	PlayerStats.black_ice_blade_active = upgrade_data.get("black_ice_blade_active", false)
	PlayerStats.eye_augmentation_active = upgrade_data.get("eye_augmentation_active", false)
	PlayerStats.data_siphon_active = upgrade_data.get("data_siphon_active", false)
	PlayerStats.data_siphon_heal_amount = upgrade_data.get("data_siphon_heal_amount", 5.0)
	PlayerStats.mental_fortification_active = upgrade_data.get("mental_fortification_active", false)
	PlayerStats.rank_damage_mult_bonus = upgrade_data.get("rank_damage_mult_bonus", 1.0)
	# pool 3 rares
	PlayerStats.has_flatline = upgrade_data.get("has_flatline", false)
	PlayerStats.flatline_global_damage_multiplier = upgrade_data.get("flatline_global_damage_multiplier", 1.0)
	PlayerStats.flatline_combo_extra_multiplier = upgrade_data.get("flatline_combo_extra_multiplier", 1.0)
	PlayerStats.has_virtual_reality = upgrade_data.get("has_virtual_reality", false)
	PlayerStats.has_locked_in = upgrade_data.get("has_locked_in", false)
	PlayerStats.locked_in_gain_multiplier = upgrade_data.get("locked_in_gain_multiplier", 1.0)
	PlayerStats.locked_in_threshold_scale = upgrade_data.get("locked_in_threshold_scale", 1.0)

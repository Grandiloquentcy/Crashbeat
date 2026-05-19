extends Node

var ui_preload = preload("res://ui/upgrade_ui.tscn")

var _upgrade_lookup: Dictionary = {
	"upgrade_med_speed": {
		"name": "Light Armor",
		"desc": "Move speed increased by 25%, Health decreased by 10."
	},
	"upgrade_med_sword": {
		"name": "Sharper Edge",
		"desc": "Sword damage increased by 50%."
	},
	"upgrade_med_health": {
		"name": "Iron Will",
		"desc": "Max health increased by 25."
	},
	"upgrade_med_beat": {
		"name": "War Drum",
		"desc": "Beat hit window increased by 50%."
	},
	"upgrade_med_cd": {
		"name": "Nimble Hands",
		"desc": "Failed attack cooldowns decreased by 50%."
	},
	"upgrade_med_onbeat": {
		"name": "Battle Hymn",
		"desc": "On beat attack damage increased by 70%."
	},
	"upgrade_med_offbeat": {
		"name": "Blood Tithe",
		"desc": "Off beat damage increased by 100%."
	},
	"upgrade_med_spear": {
		"name": "Executioner's Weight",
		"desc": "Spear damage doubled, off beat cooldown also doubled."
	},
	"upgrade_med_charge": {
		"name": "Shadow Step",
		"desc": "Invincible dash window increased by 50%."
	},
	"upgrade_med_heavyarmor": {
		"name": "Bastion",
		"desc": "Max health increased by 75, movespeed decreased by 15%."
	}, 
	"upgrade_rare_chariot": {
		"name": "The King's Chariot",
		"desc": "Perfect dash into enemies to bash them, dealing huge damage and extending invincibility.",
		"rarity": "rare"
	},
	"upgrade_rare_burning": {
		"name": "Burning Blade",
		"desc": "Hitting an enemy with any attack deals additional damage over time.",
		"rarity": "rare"
	},
	"upgrade_rare_queens": {
		"name": "The Queen's Gambit",
		"desc": "Hits heal 1 HP. Missing a beat removes 6 HP.",
		"rarity": "rare"
	}
}

func show_upgrade_ui() -> void:
	var player = get_tree().get_nodes_in_group("player")[0]
	player.set_process_input(false)
	player.set_physics_process(false)

	# freeze all enemies manually instead of pausing the tree
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
		enemy.set_process(false)

	var ui = ui_preload.instantiate()
	get_tree().root.add_child(ui)
	ui.play()

	# apply the chosen upgrade when a card is clicked
	ui.upgrade_selected.connect(func(id: String):
		_apply_upgrade(id)
	)

func _apply_upgrade(id: String) -> void:
	match id:
		"upgrade_med_speed":
			PlayerStats.move_speed *= 1.25
			PlayerStats.max_health -= 10.0
			PlayerStats.current_health -= 10
		"upgrade_med_sword":
			PlayerStats.sword_damage_success *= 1.5
			PlayerStats.sword_damage_failure *= 1.5
		"upgrade_med_health":
			PlayerStats.max_health += 25.0          # increase max health
			PlayerStats.current_health = minf(      # heal by 25 but don't exceed new max
				PlayerStats.current_health + 25.0,
				PlayerStats.max_health
			)
		"upgrade_med_beat":
			GameSettings.HIT_WINDOW *= 1.5
		"upgrade_med_cd":
			PlayerStats.spear_cooldown *= 0.5
			PlayerStats.sword_cooldown *= 0.5
		"upgrade_med_onbeat":
			PlayerStats.sword_damage_success *= 1.7
			PlayerStats.spear_damage_success *= 1.7
		"upgrade_med_offbeat":
			PlayerStats.sword_damage_failure *= 2
			PlayerStats.spear_damage_failure *= 2
		"upgrade_med_spear":
			PlayerStats.spear_damage_success *= 2
			PlayerStats.spear_cooldown *= 2
		"upgrade_med_charge":
			PlayerStats.dash_duration *= 1.5
		"upgrade_med_heavyarmor":
			PlayerStats.max_health += 75.0          # increase max health
			PlayerStats.current_health = minf(      # heal by 75 but don't exceed new max
				PlayerStats.current_health + 75.0,
				PlayerStats.max_health
			)
			PlayerStats.move_speed *= 0.85
		"upgrade_rare_chariot":
			PlayerStats.has_kings_chariot = true
		"upgrade_rare_burning":
			PlayerStats.has_burning_blade = true
		"upgrade_rare_queens":
			PlayerStats.has_queens_gambit = true
	if _upgrade_lookup.has(id):
		PlayerStats.collected_upgrades.append(_upgrade_lookup[id])
	PlayerStats.stats_changed.emit()
	print("Applied upgrade: ", id)

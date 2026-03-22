extends Node

var ui_preload = preload("res://ui/upgrade_ui.tscn")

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
		"upgrade_speed":
			PlayerStats.move_speed *= 1.2
		"upgrade_sword":
			PlayerStats.sword_damage_success *= 1.5
			PlayerStats.sword_damage_failure *= 1.5
		"upgrade_health":
			PlayerStats.max_health += 25.0          # increase max health
			PlayerStats.current_health = minf(      # heal by 25 but don't exceed new max
				PlayerStats.current_health + 25.0,
				PlayerStats.max_health
			)
	PlayerStats.stats_changed.emit()
	print("Applied upgrade: ", id)

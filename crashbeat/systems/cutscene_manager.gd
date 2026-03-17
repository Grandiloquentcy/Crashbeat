extends Node
# written by claude sonnet

var has_played : bool = false
var ui_preload = preload("res://ui/boss_intro_ui.tscn")
var ui_instance = null

func trigger_boss_cutscene(boss: Node) -> void:
	if has_played:
		return
	has_played = true

	var player = get_tree().get_nodes_in_group("player")[0]
	var camera : Camera2D = player.get_node("Camera2D")

	# disable player input and physics during cutscene
	player.set_process_input(false)
	player.set_physics_process(false)

	# detach camera from player so we can move it freely
	var original_position = camera.global_position
	camera.reparent(get_tree().root)
	camera.global_position = original_position
	camera.offset = Vector2.ZERO

	# pan to boss
	var tween = create_tween()
	tween.tween_property(camera, "global_position", boss.global_position, 1.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUART)
	await tween.finished

	# play the cutscene card
	ui_instance = ui_preload.instantiate()
	get_tree().root.add_child(ui_instance)

	# hand ui reference to boss before play so damage during cutscene updates the bar
	boss.ui = ui_instance

	await ui_instance.play()

	# show healthbar now that cutscene card is gone, then sync bar to actual current hp
	ui_instance.show_healthbar("THE SCRUNGLY BUNGLY")
	ui_instance.update_health(boss.current_health, boss.max_health)

	# pan back to player
	var tween2 = create_tween()
	tween2.tween_property(camera, "global_position", player.global_position, 1.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUART)
	await tween2.finished

	# reattach camera to player
	camera.reparent(player)
	camera.position = Vector2.ZERO

	# re-enable player
	player.set_process_input(true)
	player.set_physics_process(true)

	# start the boss fight after cutscene finishes
	boss.start_fighting()

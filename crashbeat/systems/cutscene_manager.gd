extends Node
# written by claude sonnet

# tracks which bosses have already played their cutscene this run
var played_bosses: Array = []

var ui_preload = preload("res://ui/boss_intro_ui.tscn")
var ui_instance = null

func trigger_boss_cutscene(boss: Node) -> void:
	# each boss is identified by its name in the scene tree
	var boss_id = boss.name
	if boss_id in played_bosses:
		return
	played_bosses.append(boss_id)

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

	# play the cutscene card — pass boss name and portrait from boss variables
	ui_instance = ui_preload.instantiate()
	get_tree().root.add_child(ui_instance)
	var boss_name = boss.get("boss_name") if boss.get("boss_name") != null else "???"
	var boss_portrait = boss.get("boss_portrait")  # can be null, portrait is optional
	await ui_instance.play(boss_name, boss_portrait)

	# hand ui reference to boss so it can update the healthbar
	boss.ui = ui_instance

	# show healthbar with boss name
	ui_instance.show_healthbar(boss_name)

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
	
func reset() -> void:
	played_bosses.clear()
	ui_instance = null

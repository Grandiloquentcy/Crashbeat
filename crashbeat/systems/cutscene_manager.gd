extends Node
# written by claude sonnet

# tracks which bosses have already played their cutscene this run
var played_bosses: Array = []

var ui_preload = preload("res://ui/boss_intro_ui.tscn")
var ui_instance = null
var _camera: Camera2D = null
var _player: Node = null
var _cutscene_active: bool = false

func trigger_boss_cutscene(boss: Node) -> void:
	# each boss is identified by its name in the scene tree
	var boss_id = boss.name
	if boss_id in played_bosses:
		return
	played_bosses.append(boss_id)

	_player = get_tree().get_nodes_in_group("player")[0]
	_camera = _player.get_node("Camera2D")
	_cutscene_active = true

	# disable player input and physics during cutscene
	_player.set_process_input(false)
	_player.set_physics_process(false)
	# disable boss during cutscene
	boss.set_physics_process(false)
	boss.set_process(false)

	# detach camera from player so we can move it freely
	var original_position = _camera.global_position
	_camera.reparent(get_tree().root)
	_camera.global_position = original_position
	_camera.offset = Vector2.ZERO

	# pan to boss
	var tween = create_tween()
	tween.tween_property(_camera, "global_position", boss.global_position, 1.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUART)
	await tween.finished
	
	if not _is_scene_valid() or not is_instance_valid(boss):
		_cleanup()
		return

	# play the cutscene card — pass boss name and portrait from boss variables
	ui_instance = ui_preload.instantiate()
	get_tree().root.add_child(ui_instance)
	var boss_name = boss.get("boss_name") if boss.get("boss_name") != null else "???"
	var boss_portrait = boss.get("boss_portrait")  # can be null, portrait is optional
	await ui_instance.play(boss_name, boss_portrait)
	if not _is_scene_valid() or not is_instance_valid(boss):
		_cleanup()
		return
		
	# hand ui reference to boss so it can update the healthbar
	boss.ui = ui_instance
	# show healthbar with boss name
	ui_instance.show_healthbar(boss_name)

	# pan back to player
	var tween2 = create_tween()
	tween2.tween_property(_camera, "global_position", _player.global_position, 1.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUART)
	await tween2.finished
	if not _is_scene_valid() or not is_instance_valid(boss):
		_cleanup()
		return

	# reattach camera to player
	_camera.reparent(_player)
	_camera.position = Vector2.ZERO

	# re-enable player
	_player.set_process_input(true)
	_player.set_physics_process(true)
	
	_cutscene_active = false
	
	# re-enable boss
	boss.set_physics_process(true)
	boss.set_process(true)
	
	# start the boss fight after cutscene finishes
	boss.start_fighting()
	
func _is_scene_valid() -> bool:
	return is_instance_valid(_player) and is_instance_valid(_camera) 
	
func _cleanup() -> void: # cleans up ui elements in case player saves and quits out during it
	# unfreeze boss for next time if was frozen
	var bosses = get_tree().get_nodes_in_group("enemies")
	for b in bosses:
		if b.has_method("start_fighting"):
			b.set_physics_process(true)
			b.set_process(true)
	# remove ui elements if they were spawned
	if is_instance_valid(ui_instance):
		ui_instance.get_parent().remove_child(ui_instance)
		ui_instance.cancel() # free the healthbar
	ui_instance = null
	if is_instance_valid(_camera):
		if is_instance_valid(_player):
			_camera.reparent(_player)
			_camera.position = Vector2.ZERO
		else:
			_camera.queue_free()
	if is_instance_valid(_player):
		_player.set_process_input(true)
		_player.set_physics_process(true)
	_cutscene_active = false
	
func reset() -> void:
	if _cutscene_active:
		_cleanup()
	elif is_instance_valid(ui_instance): # ensures cutscene is done right away, instead of waiting for tween to finish when resetting
		ui_instance.get_parent().remove_child(ui_instance)
		ui_instance.cancel()
		ui_instance = null
	played_bosses.clear()
	_camera = null
	_player = null

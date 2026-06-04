extends Node2D

const GameOverScene = preload("res://ui/game_over.tscn")
const PORTAL_SCENE = preload("res://objects/portal.tscn")
const LOADING_SCREEN_SCENE = preload("res://ui/loading_screen.tscn")
const DEV_CONSOLE_SCENE = preload("res://ui/dev_console.gd")

@onready var feedback_text = preload("res://objects/feedback_text.tscn")
@onready var canvas_layer = %CanvasLayer
# note: to figure out how to position the hit/miss feedback text in the canvaslayer UI easily, I asked Claude and it gave me the idea to 
# use a control node as a child of the CanvasLayer and set the position of the text to that anchor node's position
@onready var feedback_text_anchor = %FeedbackTextAnchor
@onready var pause_menu = $PauseMenu
@onready var _dungeon_gen = $DungeonGenerator

func _ready():
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		players[0].current_health = PlayerStats.current_health
	AudioConductor.stop_music() # stops main menu bg music
	Signals.Attack_Success.connect(attack_success)
	Signals.Attack_Failure.connect(attack_failure)
	Signals.Clear_Feedback.connect(clear_feedback) # clear feedback text every beat
	Signals.Player_Died.connect(_on_player_died)
	Signals.Boss_Defeated.connect(_on_boss_defeated)
	add_to_group("main_scene")
	AudioConductor.play_music(preload("res://music/Ancient Tomb - Block Tales OST.mp3"), 110.0) # load main game music
	AudioConductor.set_boss_music(preload("res://music/Boss Music 2.ogg"), 130.0) # preload first boss music for later
	#await get_tree().create_timer(60.0/230.0-60.0/900.0).timeout
	AudioConductor.metronome_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	
	# load in save data as needed
	PlayerStats.reset()
	var data = SaveManager.load_save()
	if data.is_empty():
		await _dungeon_gen.generate()
	else:
		_dungeon_gen.set_level(data["level"])
		await _dungeon_gen.generate_from_seed(data["seed"])
		if players.size() > 0:
			players[0].global_position = Vector2(data["pos_x"], data["pos_y"])
			players[0].velocity = Vector2.ZERO
		# reset cutscene manager so boss cutscene plays again on reload
		CutsceneManager.reset()
	var dev_console = DEV_CONSOLE_SCENE.new() # will disable itself if DEV_MODE_ENABLED is set to false in ui/dev_console.gd script
	add_child(dev_console)

func attack_success(attack_key: String): # if user does attack on beat
	var feedback_txt_inst = feedback_text.instantiate() # create instance of feedback text for user screen
	# as defined in feedback_text script, this node will be deleted on next beat pass
	feedback_txt_inst.SetTextInfo("hit", "green")
	canvas_layer.add_child(feedback_txt_inst) # add the feedback text node to user screen
	feedback_txt_inst.position = feedback_text_anchor.position # set the position to feedback text anchor position on canvasLayer

func attack_failure(attack_key: String): # if user fails to sync attack w/ beat
	# same text display process as described in attack_success()
	var feedback_txt_inst = feedback_text.instantiate()
	feedback_txt_inst.SetTextInfo("miss", "red")
	canvas_layer.add_child(feedback_txt_inst)
	feedback_txt_inst.position = feedback_text_anchor.position
	
func clear_feedback(): # function to clear previous feedback text
	for child in canvas_layer.get_children():
		if child.scene_file_path == "res://objects/feedback_text.tscn":
			child.queue_free()

func _on_player_died():
	var game_over = GameOverScene.instantiate()
	add_child(game_over)
	get_tree().paused = true
	
func _input(event):
	if event.is_action_pressed("pause"): # reads esc ("pause") key, and opens pause menu
		pause_menu.open_menu()

func _on_boss_defeated(_boss: Node, boss_position: Vector2) -> void:
	if _dungeon_gen.level >= 3:
		return
	# Boss death fires from inside a physics contact callback (a hitbox body_entered),
	# so the physics server is mid-flush. Adding the portal's Area2D now throws
	# "Can't change this state while flushing queries" — defer it to after the flush.
	_spawn_boss_portal.call_deferred(boss_position)


func _spawn_boss_portal(boss_position: Vector2) -> void:
	# Guard against multiple portals (also covers two defeat signals queued same frame).
	for c in get_children():
		if c.scene_file_path == PORTAL_SCENE.resource_path:
			return
	var portal = PORTAL_SCENE.instantiate()
	add_child(portal)
	portal.setup(_dungeon_gen.level + 1)
	# Position portal at the middle of the boss room.
	var portal_pos = boss_position
	for cell in _dungeon_gen.grid:
		var data = _dungeon_gen.grid[cell]
		if data["room_id"] == "boss":
			var inst = data["instance"]
			var sz: Vector2i = inst.room_size_cells
			portal_pos = inst.global_position + Vector2((sz.x - 1) * 160.0, (sz.y - 1) * 160.0)
			break
	portal.global_position = portal_pos

func transition_to_lvl_2() -> void:
	# Hide the lvl 1 village/mountain backdrop so lvl 2 doesn't show it
	var village = get_node_or_null("VillageTileMap")
	if village:
		village.visible = false
	# Re-instantiate loading screen (the lvl 1 one queue_freed itself)
	var ls = LOADING_SCREEN_SCENE.instantiate()
	add_child(ls)
	_dungeon_gen.set_level(2)
	# Clear any lingering lvl 1 enemies
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await get_tree().process_frame
	await _dungeon_gen.generate()
	SaveManager.save(_dungeon_gen)

func transition_to_lvl_3() -> void:
	var ls = LOADING_SCREEN_SCENE.instantiate()
	add_child(ls)
	_dungeon_gen.set_level(3)
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await get_tree().process_frame
	await _dungeon_gen.generate()
	SaveManager.save(_dungeon_gen)

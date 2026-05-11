extends Node2D

const GameOverScene = preload("res://ui/game_over.tscn")

@onready var feedback_text = preload("res://objects/feedback_text.tscn")
@onready var canvas_layer = %CanvasLayer
# note: to figure out how to position the hit/miss feedback text in the canvaslayer UI easily, I asked Claude and it gave me the idea to 
# use a control node as a child of the CanvasLayer and set the position of the text to that anchor node's position
@onready var feedback_text_anchor = %FeedbackTextAnchor
@onready var pause_menu = $PauseMenu
@onready var _dungeon_gen = $DungeonGenerator

func _ready():
	#SaveManager.load_save()
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		players[0].current_health = PlayerStats.current_health
	AudioConductor.stop_music()
	AudioConductor.stop_music() # stops main menu bg music
	Signals.Attack_Success.connect(attack_success)
	Signals.Attack_Failure.connect(attack_failure)
	Signals.Clear_Feedback.connect(clear_feedback) # clear feedback text every beat
	Signals.Player_Died.connect(_on_player_died)
	AudioConductor.play_music(preload("res://music/Ancient Tomb - Block Tales OST.mp3"), 110.0) # load main game music
	AudioConductor.set_boss_music(preload("res://music/Boss Music 1.mp3"), 140.0) # preload first boss music for later
	#await get_tree().create_timer(60.0/230.0-60.0/900.0).timeout
	AudioConductor.metronome_enabled = true
	#_dungeon_gen.generate() # disabled — dungeon generation temporarily off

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

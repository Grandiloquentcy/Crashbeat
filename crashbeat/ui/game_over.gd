extends Node

var _ready_to_continue: bool = false # ensures that lingering keypress from end of game doesn't skip game over screen on accident
@onready var cont_text = $CanvasLayer/ContinueText

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS # avoid this getting paused
	get_tree().paused = false
	await get_tree().create_timer(1.5).timeout
	_ready_to_continue = true
	cont_text.visible = true # show player they can press any key to continue
	
func _process(_delta) -> void:
	if _ready_to_continue and Input.is_anything_pressed():
		_ready_to_continue = false # prevent calling do_reset multiple times
		_do_reset()
	
func _do_reset() -> void:
	get_tree().paused = false # unpause scene
	SaveManager.delete_save()
	PlayerStats.reset() # reset all player stats on death
	CutsceneManager.reset()
	get_tree().change_scene_to_file("res://screens/main_menu.tscn")

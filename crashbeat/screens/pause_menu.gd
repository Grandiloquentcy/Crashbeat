extends CanvasLayer

@onready var settings_popup = $SettingsMenu
@onready var settings_backdrop = $SettingsBackdrop

func _ready():
	Signals.Menu_Closed.connect(_on_settings_closed)

func open_menu():
	visible = true
	get_tree().paused = true # freezes the game; this is built in function in godot
	
func close_menu():
	visible = false
	get_tree().paused = false

func _on_resume_button_pressed() -> void:
	close_menu()

func _on_settings_button_pressed() -> void:
	settings_backdrop.visible = true
	settings_popup.visible = true

func _on_quit_button_pressed() -> void:
	var player = get_tree().get_nodes_in_group("player")[0]
	if player:
		PlayerStats.current_health = player.current_health # ensure player health is proprely synced for save 
	SaveManager.save()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://screens/main_menu.tscn")

func _on_settings_closed():
	settings_backdrop.visible = false

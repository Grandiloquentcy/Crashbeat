extends Control

@onready var settings_popup = $CanvasLayer/SettingsMenu
@onready var settings_backdrop = $CanvasLayer/SettingsBackdrop

func _ready():
	Signals.Menu_Closed.connect(_on_settings_closed)
	AudioConductor.play_music(preload("res://music/Creo - Dimension.mp3"), 120)

func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file("res://screens/loading_scene.tscn")

func _on_quit_button_pressed() -> void:
	get_tree().quit()

func _on_settings_button_pressed() -> void:
	settings_popup.visible = true
	settings_backdrop.visible = true
	
func _on_settings_closed():
	settings_backdrop.visible = false

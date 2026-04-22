extends Control

@onready var settings_popup = $CanvasLayer/SettingsPopup
@onready var settings_backdrop = $CanvasLayer/SettingsBackdrop

func _ready():
	AudioConductor.play_music(preload("res://music/Creo - Dimension.mp3"), 120)

func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file("res://screens/main_scene.tscn")

func _on_quit_button_pressed() -> void:
	get_tree().quit()

func _on_settings_button_pressed() -> void:
	settings_popup.visible = true
	settings_backdrop.visible = true

func _on_close_button_pressed() -> void:
	settings_popup.visible = false
	settings_backdrop.visible = false

func _on_music_volume_slider_value_changed(value: float) -> void:
	AudioConductor.set_volume("Music", value)

func _on_sfx_volume_slider_value_changed(value: float) -> void:
	AudioConductor.set_volume("SFX", value)

func _on_crash_button_pressed() -> void:
	AudioConductor.set_volume("Music", 50)
	AudioConductor.set_volume("SFX", 50)

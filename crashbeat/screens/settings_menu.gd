extends Control

func _on_sfx_volume_slider_value_changed(value: float) -> void:
	AudioConductor.set_volume("SFX", value)

func _on_music_volume_slider_value_changed(value: float) -> void:
	AudioConductor.set_volume("Music", value)

func _on_crash_button_pressed() -> void:
	AudioConductor.set_volume("Music", 50)
	AudioConductor.set_volume("SFX", 50)

func _on_close_button_pressed() -> void:
	visible = false
	Signals.Menu_Closed.emit()

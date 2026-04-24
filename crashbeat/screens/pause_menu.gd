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
	get_tree().quit()

func _on_settings_closed():
	settings_backdrop.visible = false

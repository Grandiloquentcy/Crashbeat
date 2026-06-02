extends Control

@onready var settings_popup = $CanvasLayer/SettingsMenu
@onready var settings_backdrop = $CanvasLayer/SettingsBackdrop
@onready var slot_menu = $CanvasLayer/SlotMenu
@onready var slot_backdrop = $CanvasLayer/SlotBackdrop

func _ready():
	Signals.Menu_Closed.connect(_on_settings_closed)
	AudioConductor.play_music(preload("res://music/Creo - Dimension.mp3"), 120)
	_style_slot_menu() # generate slot menu ui
	# connect slot buttons with correct slot indices passed in
	for i in 3:
		slot_menu.get_node("Slot%d/PlayButton" % i).pressed.connect(_on_slot_pressed.bind(i))
		slot_menu.get_node("Slot%d/DeleteButton" % i).pressed.connect(_on_delete_pressed.bind(i))
	slot_menu.visible = false
	slot_backdrop.visible = false

func _style_slot_menu() -> void:
	# style slotmenu panel
	# used Claude Sonnet 4.6 to generate this styling code
	slot_menu.add_theme_constant_override("separation", 8)

	for i in 3:
		var slot = slot_menu.get_node("Slot%d" % i)
		slot.add_theme_constant_override("separation", 12)

		var play_btn = slot.get_node("PlayButton")
		play_btn.text = "Play"
		_style_button(play_btn, Color(0.29, 0.29, 0.376), Color(0.627, 0.627, 0.753))

		var del_btn = slot.get_node("DeleteButton")
		del_btn.text = "Delete"
		_style_button(del_btn, Color(0.23, 0.125, 0.125), Color(0.478, 0.208, 0.208))

		var label = slot.get_node("Label")
		label.add_theme_color_override("font_color", Color(0.816, 0.816, 0.847))
		label.add_theme_font_size_override("font_size", 14)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _style_button(btn: Button, border: Color, text: Color) -> void:
	# this styling code was written by Claude Sonnet 4.6
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	normal.border_width_left = 1
	normal.border_width_right = 1
	normal.border_width_top = 1
	normal.border_width_bottom = 1
	normal.border_color = border
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover = normal.duplicate()
	hover.bg_color = Color(border.r, border.g, border.b, 0.15)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", normal)
	btn.add_theme_color_override("font_color", text)
	btn.add_theme_font_size_override("font_size", 13)

func _on_play_button_pressed() -> void:
	# open save/slot menu
	_open_slot_menu()

func _open_slot_menu() -> void:
	slot_backdrop.visible = true
	slot_menu.visible = true
	_refresh_slots()
	
func _refresh_slots() -> void:
	for i in 3: # for each of the three save slots available to player
		var data = SaveManager.get_slot_info(i)
		var label = slot_menu.get_node("Slot%d/Label" % i)
		var delete_btn = slot_menu.get_node("Slot%d/DeleteButton" % i)
		if data.is_empty():
			label.text = "Slot %d - Empty" % (i + 1)
			label.add_theme_color_override("font_color", Color(0.267, 0.267, 0.267))
			delete_btn.visible = false # can't delete save info from slot if it is already empty, so hide the delete button
		else:
			label.text = "Slot %d - Level %d | HP: %d | Currency: %d" % [i + 1, data["level"], data["current_health"], data["currency"]] # populate slot labels w/ info about each save
			label.add_theme_color_override("font_color", Color(0.816, 0.816, 0.847))
			delete_btn.visible = true

func _on_slot_pressed(slot_index: int) -> void:
	CurrentSlot.slot = slot_index
	get_tree().change_scene_to_file("res://screens/loading_scene.tscn") # begin game with chosen slot
	
func _on_delete_pressed(slot_index: int) -> void:
	SaveManager.delete_slot(slot_index)
	_refresh_slots() # load slots w/ info again to reflect updated (deleted) slot
	
func _on_slot_backdrop_pressed(event: InputEvent) -> void: # close slot menu if background pressed
	if event is InputEventMouseButton and event.pressed:
		slot_menu.visible = false
		slot_backdrop.visible = false

func _on_quit_button_pressed() -> void:
	get_tree().quit()

func _on_settings_button_pressed() -> void:
	settings_popup.visible = true
	settings_backdrop.visible = true
	
func _on_settings_closed():
	settings_backdrop.visible = false

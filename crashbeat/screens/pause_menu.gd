extends CanvasLayer

@onready var settings_popup = $SettingsMenu
@onready var settings_backdrop = $SettingsBackdrop

func _ready():
	Signals.Menu_Closed.connect(_on_settings_closed)

func _populate_upgrade_list() -> void:
	var list = $PanelContainer/ScrollContainer/UpgradeList
	# clear existing upgrades so we can repopulate it again now that menu reopened
	for child in list.get_children():
		child.queue_free()
	
	# display text telling user they don't have upgrades if they haven't collected any yet
	if PlayerStats.collected_upgrades.is_empty():
		var none_label = Label.new()
		none_label.text = "No upgrades yet..."
		none_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
		none_label.add_theme_font_size_override("font_size", 14)
		none_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list.add_child(none_label)
		return
		
	for upgrade in PlayerStats.collected_upgrades:
		var entry = _make_upgrade_entry(upgrade)
		list.add_child(entry)
	
func _make_card_stylebox(is_rare: bool) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.14, 0.18, 1.0)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	if is_rare:
		sb.border_color = Color(1.0, 0.84, 0.0)
	else:
		sb.border_color = Color(0.28, 0.28, 0.34)
	return sb
	
func _make_upgrade_entry(upgrade: Dictionary) -> Control:
	var is_rare = upgrade.get("rarity", "") == "rare"
	
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_card_stylebox(is_rare))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)
	
	var name_label = Label.new()
	name_label.text = upgrade["name"]
	name_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0) if is_rare else Color (1.0, 1.0, 1.0))
	name_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(name_label)
	
	var desc_label = Label.new()
	desc_label.text = upgrade["desc"]
	desc_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	desc_label.add_theme_font_size_override("font_size", 11)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_label.custom_minimum_size.x = 0
	vbox.add_child(desc_label)
	
	return panel

func open_menu():
	visible = true
	get_tree().paused = true # freezes the game; this is built in function in godot
	_populate_upgrade_list()
	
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
	var dungeon_gen = get_tree().get_first_node_in_group("dungeon_generator")
	SaveManager.save(dungeon_gen)
	get_tree().paused = false
	CutsceneManager.reset() # ensures if a cutscene is active, it is reset/freed from scene before displaying main menu
	get_tree().change_scene_to_file("res://screens/main_menu.tscn")

func _on_settings_closed():
	settings_backdrop.visible = false

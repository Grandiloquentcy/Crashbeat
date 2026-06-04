extends CanvasLayer
# Note: I generated multiple functions in this code using Claude Sonnet 4.6. I edited these functions and added my own comments as appropriate.

const DEV_MODE_ENABLED: bool = true # this bool can be used to toggle whether dev mode is available or not

var _visible: bool = false

@onready var panel = $Panel
@onready var level_label = $Panel/VBox/LevelRow/LevelLabel
@onready var invincibility_btn  = $Panel/VBox/InvincibilityBtn
@onready var upgrade_list = $Panel/VBox/ScrollContainer/UpgradeList

# setup functions for console
func _ready() -> void:
	if not DEV_MODE_ENABLED: # don't build console if no dev mode enabled
		queue_free()
		return
	layer = 128  # render on top of everything
	_build_ui()
	_refresh()
	panel.visible = false
	
func _unhandled_input(event: InputEvent) -> void:
	if not DEV_MODE_ENABLED: 
		return
	if event.is_action_pressed("dev_console"):
		_visible = not _visible
		panel.visible = _visible
		get_viewport().set_input_as_handled()

func _refresh() -> void:
	var main = get_tree().get_first_node_in_group("main_scene")
	var level = main._dungeon_gen.level if main else "?"
	level_label.text = "Level: %s" % str(level)
	invincibility_btn.text = "Invincibility: %s" % ("ON" if _is_invincible() else "OFF")
	
func _is_invincible() -> bool:
	var p = _get_player()
	return p.is_invincible if p else false

func _get_player() -> Node:
	var players = get_tree().get_nodes_in_group("player")
	return players[0] if players.size() > 0 else null
	
# building actual console ui
func _build_ui() -> void:
	# main panel for console
	panel = Panel.new()
	panel.name = "Panel"
	panel.size = Vector2(340, 520)
	panel.position = Vector2(20, 20)
	add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 8)
	var margins := {left=10, top=10, right=-10, bottom=-10}
	vbox.offset_left   = margins.left
	vbox.offset_top    = margins.top
	vbox.offset_right  = margins.right
	vbox.offset_bottom = margins.bottom
	panel.add_child(vbox)

	# title for console
	var title = Label.new()
	title.text = "DEV CONSOLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var sep1 = HSeparator.new(); vbox.add_child(sep1)

	# ui to select desired level
	var level_row = HBoxContainer.new()
	level_row.name = "LevelRow"
	vbox.add_child(level_row)

	level_label = Label.new()
	level_label.name = "LevelLabel"
	level_label.text = "Level: ?"
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_row.add_child(level_label)

	var btn_lvl1 = Button.new()
	btn_lvl1.text = "Go to Lvl 1"
	var btn_lvl2 = Button.new()
	btn_lvl2.text = "Go to Lvl 2"
	var btn_lvl3 = Button.new()
	btn_lvl3.text = "Go to Lvl 3"
	btn_lvl1.pressed.connect(_goto_level.bind(1))
	btn_lvl2.pressed.connect(_goto_level.bind(2))
	btn_lvl3.pressed.connect(_goto_level.bind(3))
	level_row.add_child(btn_lvl1)
	level_row.add_child(btn_lvl2)
	level_row.add_child(btn_lvl3)

	var sep2 = HSeparator.new(); vbox.add_child(sep2)

	# button to toggle invincibility
	invincibility_btn = Button.new()
	invincibility_btn.name = "InvinceBtn"
	invincibility_btn.text = "Invincibility: OFF"
	invincibility_btn.pressed.connect(_toggle_invincibility)
	vbox.add_child(invincibility_btn)

	# reset health
	var heal_btn = Button.new()
	heal_btn.text = "Heal to Full"
	heal_btn.pressed.connect(_heal_full)
	vbox.add_child(heal_btn)
	
	# add 100 currency
	var currency_btn = Button.new()
	currency_btn.text = "Add 100 Currency"
	currency_btn.pressed.connect(_add_currency)
	vbox.add_child(currency_btn)
	
	var sep3 = HSeparator.new(); vbox.add_child(sep3)

	# ui to select desired upgrades
	var upg_label = Label.new()
	upg_label.text = "Grant Upgrade:"
	vbox.add_child(upg_label)

	var scroll = ScrollContainer.new()
	scroll.name = "ScrollContainer"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	upgrade_list = VBoxContainer.new()
	upgrade_list.name = "UpgradeList"
	upgrade_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(upgrade_list)

	_populate_upgrade_buttons() # actually finds all upgrades to put in scrollcontainer/give access to dev to grant

func _populate_upgrade_buttons() -> void: # function to get all upgrades from latest upgrademanager
	var upgrade_manager = get_node_or_null("/root/UpgradeManager")
	if upgrade_manager == null:
		push_warning("DevConsole: UpgradeManager autoload not found")
		return
	for id in upgrade_manager._upgrade_lookup:
		var data: Dictionary = upgrade_manager._upgrade_lookup[id]
		var btn = Button.new()
		btn.text = "%s" % data.get("name", id)
		btn.tooltip_text = data.get("desc", "")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_grant_upgrade.bind(id))
		upgrade_list.add_child(btn)
		
func _goto_level(lvl: int) -> void: # function to transport player to any level
	var main = get_tree().get_first_node_in_group("main_scene")
	if main == null:
		push_warning("DevConsole: main_scene group not found") 
		return
	match lvl: # go to each level. we can use functions we already had for transitioning to 2 and 3, but for 1 we write a new one.
		1:
			main._dungeon_gen.set_level(1)
			for n in get_tree().get_nodes_in_group("enemies"):
				n.queue_free()
			await get_tree().process_frame
			await main._dungeon_gen.generate()
		2: main.transition_to_lvl_2()
		3: main.transition_to_lvl_3()
	_refresh()
	
func _toggle_invincibility() -> void: # function to toggle player invincibility
	var p = _get_player()
	if p == null: 
		return
	if p.is_invincible:
		p._stop_invincibility()
		p.extra_invincibility_timer = 0.0 # makes sure extra invincibility timer doesn't re-enable it
	else:
		p._start_invincibility()
		p.extra_invincibility_timer = 999999.0 # keep on the invincibility by starting large timer. we reuse the invincibility system we already had for dashing to make our life easier here
	_refresh()
	
func _heal_full() -> void: # function to heal player to max health
	var p = _get_player()
	if p == null: return
	p.heal(PlayerStats.max_health)
	_refresh()
	
func _add_currency() -> void:
	PlayerStats.currency += 100
	Signals.Currency_Changed.emit(PlayerStats.currency) # emit currency changed signal to update ui immediately

func _grant_upgrade(id: String) -> void: # function to apply selected upgrades from ui to player
	var upgrade_manager = get_node_or_null("/root/UpgradeManager")
	if upgrade_manager:
		upgrade_manager._apply_upgrade(id)
	_refresh()

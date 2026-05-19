extends Control

@onready var combo_label = $ComboContainer/ComboLabel
@onready var combo_bar = $ComboContainer/ComboTimerBar

var player: CharacterBody2D = null

func _ready():
	visible = false # hide indicator by default
	
	Signals.Combo_Initiated.connect(on_combo_init)
	Signals.Combo_Ended.connect(on_combo_end)
	
	player = get_tree().get_first_node_in_group("player") # access player to read combo_time_remaining
	
func _process(delta):
	# update ui if indicator was toggled visible and player reference is not null
	if visible and player:
		update_ui()
		
func on_combo_init(combo_type: String):
	visible = true
	
	var display_name = combo_type.to_upper() + " COMBO" # text to display as indicator label, eg "E COMBO"
	combo_label.text = display_name
	
	# set progress bar max value to player's total combo timer
	combo_bar.max_value = player.combo_timer
	combo_bar.value = player.combo_timer
	
func on_combo_end():
	visible = false
	
func update_ui():
	combo_bar.value = player.combo_time_remaining # sync progress bar w/ countdown

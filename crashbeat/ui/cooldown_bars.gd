extends Control

@onready var sword_bar = $CooldownContainer/SwordContainer/SwordBar
@onready var spear_bar = $CooldownContainer/SpearContainer/SpearBar
@onready var player = get_tree().get_first_node_in_group("player")

const SWORD_BASE: float = 1.0 # base cooldown time of sword
const SPEAR_BASE: float = 1.5 # base cooldown time of spear
const BASE_BAR_WIDTH: float = 100.0 # width of progress bar at base cooldown

func _process(_delta):
	if player == null:
		return
	update_bar(sword_bar, player.sword_cooldown_remaining, player.sword_cooldown, SWORD_BASE)
	update_bar(spear_bar, player.spear_cooldown_remaining, player.spear_cooldown, SPEAR_BASE)
		
		
func update_bar(bar: ProgressBar, remaining: float, current_cooldown: float, base_cooldown: float):
	# stretch bar width based on ratio that current cooldown is compared to base cooldown
	bar.custom_minimum_size.x = BASE_BAR_WIDTH * (current_cooldown / base_cooldown)
	# fill ticks down from full to empty as cooldown expires
	bar.max_value = current_cooldown
	bar.value = remaining

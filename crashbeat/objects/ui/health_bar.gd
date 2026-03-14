extends Control

@onready var bar = $Bar
var base_width: float = 200.0

func _ready():
	Signals.Player_Damaged.connect(_on_hp_changed)

func _on_hp_changed(current_hp: float, max_hp: float):
	var ratio = current_hp / max_hp
	bar.size.x = base_width * ratio

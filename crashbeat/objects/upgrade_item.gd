extends Area2D

@export var pool_id: int = 1  # set this per shop node in the editor (1, 2, or 3)

var player_nearby: bool = false
@onready var label: Label = $InteractLabel

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	label.visible = false
	label.text = "Press F to interact"

func _input(event) -> void:
	if player_nearby and event.is_action_pressed("interact"):
		UpgradeManager.show_upgrade_ui(pool_id)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_nearby = true
		label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_nearby = false
		label.visible = false

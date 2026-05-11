extends Area2D

@onready var label: Label = $InteractLabel
var player_nearby: bool = false
var _used: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	label.visible = false
	label.text = "Press F to enter Level 2"

func _input(event: InputEvent) -> void:
	if _used:
		return
	if not player_nearby:
		return
	if event.is_action_pressed("interact"):
		_used = true
		label.visible = false
		var main_scene = get_tree().get_first_node_in_group("main_scene")
		if main_scene and main_scene.has_method("transition_to_lvl_2"):
			main_scene.transition_to_lvl_2()
		queue_free()

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_nearby = true
		if not _used:
			label.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		player_nearby = false
		label.visible = false

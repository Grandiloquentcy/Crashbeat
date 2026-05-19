extends Area2D

const COOLDOWN_MSEC: int = 500

@export var linked_portal: NodePath
@export var label_text: String = "Press F to teleport"

@onready var interact_label: Label = $InteractLabel

var player_nearby: bool = false
var cooldown_until_msec: int = 0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	interact_label.visible = false
	interact_label.text = label_text

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_nearby = true
		if Time.get_ticks_msec() >= cooldown_until_msec:
			interact_label.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		player_nearby = false
		interact_label.visible = false

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if not player_nearby:
		return
	if Time.get_ticks_msec() < cooldown_until_msec:
		return
	var linked := get_node_or_null(linked_portal)
	if linked == null or not linked.has_method("receive_teleport"):
		push_warning("TeleportPortal: linked_portal is not set or does not have receive_teleport()")
		return
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if "is_dead" in player and player.is_dead:
		return
	cooldown_until_msec = Time.get_ticks_msec() + COOLDOWN_MSEC
	interact_label.visible = false
	linked.receive_teleport(player)

func receive_teleport(player) -> void:
	cooldown_until_msec = Time.get_ticks_msec() + COOLDOWN_MSEC
	player.global_position = global_position
	if "velocity" in player:
		player.velocity = Vector2.ZERO
	interact_label.visible = false

extends Area2D

const COST: int = 20
const HEAL_AMT: float = 30.0
const MIN_VIALS_PER_LEVEL: int = 1 # minimum number of vials that can spawn per level
const MAX_VIALS_PER_LEVEL: int = 3 # maximum number of vials that can spawn per level

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = $InteractLabel
@onready var collision: CollisionShape2D = $CollisionShape2D

var _consumed: bool = false # tracks whether vial has been used already or not
var _player_nearby: bool = false # keeps track of whether player is interacting w/ vial

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	label.text = "[F] Buy +30 HP (up to max) - Cost: 20"
	
func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_nearby = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_nearby = false
		label.text = "[F] Buy +30 HP (up to max) - Cost: 20"

func _unhandled_input(event: InputEvent) -> void:
	if not _player_nearby or _consumed: 
		return
	if not event.is_action_pressed("interact"): 
		return

	if PlayerStats.current_health >= PlayerStats.max_health: # player can't get more health
		label.text = "Already full!"
		await get_tree().create_timer(1.0).timeout
		label.text = "[F] Buy +30 HP (up to max) - Cost: 20"
		return

	if PlayerStats.currency < COST: # player doesn't have enough money yet to purchase
		label.text = "Not enough money!"
		await get_tree().create_timer(1.0).timeout
		label.text = "[F] Buy +30 HP (up to max) - Cost: 20"
		return

	# if none of above conditions occurred, means player must have interacted and purchased
	_consumed = true
	PlayerStats.currency -= COST
	Signals.Currency_Changed.emit(PlayerStats.currency) # emit signal to update ui for currency
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0].has_method("heal"):
		players[0].heal(HEAL_AMT)

	# modulate vial after player drank it
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.4, 1.4), 0.08)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.15)
	tween.tween_callback(queue_free)

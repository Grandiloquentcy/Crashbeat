extends Area2D

@export var pool_id: int = 1  # set this per shop node in the editor (1, 2, or 3)
@export var cost: int = 50 # can set in editor; will vary from shop to shop
var player_nearby: bool = false # tracks proximity of player to upgrade station
var used: bool = false 
@onready var label: Label = $InteractLabel

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	label.visible = false
	_update_label() # display label text depending on whether purchased yet or not
	
func _update_label() -> void: 
	if used: # player should only be able to access upgrade station once
		label.text = "Already purchased"
	elif PlayerStats.currency >= cost: # player can buy upgrade station
		label.text = "Press F to upgrade (%d gold)" % cost
	else: # player can't buy it yet
		label.text = "Need %d gold" % cost

func _input(event) -> void:
	if player_nearby and event.is_action_pressed("interact"):
		if used: #shouldn't do anything if player already upgraded
			return
		if PlayerStats.currency < cost: 
			return
		PlayerStats.currency -= cost
		Signals.Currency_Changed.emit(PlayerStats.currency)
		used = true
		_update_label()
		UpgradeManager.show_upgrade_ui(pool_id)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_nearby = true
		_update_label()
		label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_nearby = false
		label.visible = false

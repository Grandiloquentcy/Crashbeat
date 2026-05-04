extends Area2D

@onready var _room_lock: TileMapLayer = get_parent().get_node("DungeonTileMap#DungeonRoomLock")

var _has_triggered: bool = false
var _enemies_alive: int = 0

func _ready() -> void:
	if _room_lock == null:
		return
	_room_lock.visible = false
	_room_lock.collision_enabled = false
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not _has_triggered:
		_has_triggered = true
		_lock_room()

func _lock_room() -> void:
	_room_lock.visible = true
	_room_lock.collision_enabled = true
	var enemies_container := get_tree().root.get_node_or_null("MainScene/DungeonEnemies")
	if enemies_container == null:
		return
	var enemies := enemies_container.get_children()
	_enemies_alive = enemies.size()
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.tree_exiting.connect(_on_enemy_died)
		else:
			_enemies_alive -= 1
	if _enemies_alive <= 0:
		_unlock_room()

func _on_enemy_died() -> void:
	_enemies_alive -= 1
	if _enemies_alive <= 0:
		_unlock_room()

func _unlock_room() -> void:
	if is_instance_valid(_room_lock):
		_room_lock.visible = false
		_room_lock.collision_enabled = false

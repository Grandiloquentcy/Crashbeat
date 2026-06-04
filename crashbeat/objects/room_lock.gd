extends Node
class_name RoomLock

# Per-room door-wall lock. Door-walls are baked into each room scene under a
# "DoorWalls" node. They start inert (collision off) + hidden, seal when the
# player enters a room with live enemies, and free when the room is cleared.

var _enemies: Array = []
var _door_walls: Array = []
var _alive: int = 0
var _locked: bool = false
var _cleared: bool = false
var _boss_mode: bool = false


func setup(enemies: Array, door_walls: Array) -> void:
	_enemies = enemies
	_door_walls = door_walls
	for w in _door_walls:
		_set_wall_active(w, false, false)


# Boss room: no regular enemies to track -- seal on entry, open on Boss_Fight_Ended.
func setup_boss(door_walls: Array) -> void:
	_door_walls = door_walls
	_boss_mode = true
	for w in _door_walls:
		_set_wall_active(w, false, false)


func lock() -> void:
	if _locked or _cleared:
		return
	_locked = true
	if _boss_mode:
		if not Signals.Boss_Fight_Ended.is_connected(_unlock):
			Signals.Boss_Fight_Ended.connect(_unlock)
		for w in _door_walls:
			_set_wall_active(w, true, true)
		return
	_alive = 0
	for e in _enemies:
		if is_instance_valid(e):
			_alive += 1
			e.tree_exited.connect(_on_enemy_gone)
	if _alive <= 0:
		_unlock()
		return
	for w in _door_walls:
		_set_wall_active(w, true, true)


func _on_enemy_gone() -> void:
	_alive -= 1
	if _alive <= 0:
		_unlock()


func _unlock() -> void:
	if _cleared:
		return
	_cleared = true
	for w in _door_walls:
		if is_instance_valid(w):
			w.queue_free()
	_door_walls.clear()


func _set_wall_active(w, active: bool, use_deferred: bool) -> void:
	if not is_instance_valid(w):
		return
	w.visible = active
	# Collision is controlled by the StaticBody2D's collision_layer: 1 = blocks the
	# player/enemies (which mask layer 1), 0 = inert/passable. owned=false reaches
	# an instanced scene's internal body regardless of node names.
	var layer := 1 if active else 0
	for body in w.find_children("*", "StaticBody2D", true, false):
		if use_deferred:
			body.set_deferred("collision_layer", layer)
		else:
			body.collision_layer = layer

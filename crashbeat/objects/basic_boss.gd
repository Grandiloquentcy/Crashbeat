extends CharacterBody2D

# health
var max_health: float = 300.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween
var ui: Node = null  # set by CutsceneManager after cutscene, used to update healthbar

# attack settings
var attack_cooldown: float = 3.0      # pause between attacks
var slow_bullet_count: int = 24       # bullets in the 360 ring
var shotgun_count: int = 5            # bullets in shotgun blast
var shotgun_spread: float = 120.0     # total spread angle of shotgun in degrees
var ring_delay: float = 1.5           # delay between the two rings
var ring_fire_interval: float = 0.04  # delay between each bullet in the ring
var windup_duration: float = 0.5      # how long notice before attack
var barrage_count: int = 15           # how many bullets in the barrage
var barrage_interval: float = 0.15    # time between each bullet in the barrage
var scatter_count: int = 60           # how many bullets in the scatter attack
var scatter_interval: float = 0.03    # time between each scatter bullet

# states
enum State {IDLE, ATTACKING, COOLDOWN}
var state = State.IDLE

var player: Node2D = null
var cooldown_timer: float = 0.0
var has_triggered: bool = false       # so boss only activates once

# attack roster — no repeat logic
var attack_list: Array = ["ring", "shotgun", "barrage", "scatter"]
var last_attack: String = ""

# preload both bullet types
const SLOW_BULLET = preload("res://objects/basic_bullet.tscn")
const FAST_BULLET = preload("res://objects/sniper_bullet.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea

func _ready() -> void:
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = 600.0
	detection.body_entered.connect(_on_player_entered)

func _physics_process(delta: float) -> void:
	if _is_dying or player == null:
		return
	match state:
		State.IDLE:     pass  # waiting for cutscene to finish before starting
		State.COOLDOWN: _do_cooldown(delta)

func _do_cooldown(delta: float) -> void:
	cooldown_timer -= delta
	if cooldown_timer <= 0.0:
		_pick_attack()

func _pick_attack() -> void:
	# build a list excluding the last attack used so nothing repeats back to back
	var options = attack_list.filter(func(a): return a != last_attack)
	var chosen = options[randi() % options.size()]
	last_attack = chosen
	state = State.ATTACKING

	await _windup()  # fade to red before every attack

	match chosen:
		"ring":    _do_ring_attack()
		"shotgun": _do_shotgun_attack()
		"barrage": _do_barrage_attack()
		"scatter": _do_scatter_attack()

func _do_ring_attack() -> void:
	await _fire_ring()
	await get_tree().create_timer(ring_delay).timeout
	await _fire_ring()
	_start_cooldown()

func _fire_ring() -> void:
	# fire bullets one by one clockwise around the circle
	for i in slow_bullet_count:
		var angle = (TAU / slow_bullet_count) * i
		var bullet = SLOW_BULLET.instantiate()
		bullet.global_position = global_position
		bullet.direction = Vector2.from_angle(angle)
		get_tree().root.add_child(bullet)
		await get_tree().create_timer(ring_fire_interval).timeout

func _do_shotgun_attack() -> void:
	if player == null:
		return
	var base_angle = (player.global_position - global_position).angle()
	var half_spread = deg_to_rad(shotgun_spread / 2.0)
	for i in shotgun_count:
		# evenly distribute bullets across the spread angle
		var t = float(i) / float(shotgun_count - 1)
		var angle = base_angle - half_spread + (t * deg_to_rad(shotgun_spread))
		var bullet = FAST_BULLET.instantiate()
		bullet.global_position = global_position
		bullet.direction = Vector2.from_angle(angle)
		get_tree().root.add_child(bullet)
	_start_cooldown()

func _do_barrage_attack() -> void:
	# fire rapidly at where the player is at each moment of firing
	for i in barrage_count:
		if player == null:
			break
		var bullet = FAST_BULLET.instantiate()
		bullet.global_position = global_position
		# aim at player's current position at this exact moment
		bullet.direction = (player.global_position - global_position).normalized()
		get_tree().root.add_child(bullet)
		await get_tree().create_timer(barrage_interval).timeout
	_start_cooldown()

func _do_scatter_attack() -> void:
	# fire a ton of slow bullets in random directions
	for i in scatter_count:
		var bullet = SLOW_BULLET.instantiate()
		bullet.global_position = global_position
		bullet.direction = Vector2.from_angle(randf() * TAU)  # fully random angle
		get_tree().root.add_child(bullet)
		await get_tree().create_timer(scatter_interval).timeout
	_start_cooldown()

func _windup() -> void:
	# fade to red as warning before each attack
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.0, 0.3, 0.3), windup_duration)
	await tween.finished
	sprite.modulate = Color(1.0, 1.0, 1.0)  # flash back to white when attack releases

func _start_cooldown() -> void:
	cooldown_timer = attack_cooldown
	state = State.COOLDOWN

func take_damage(amount: float) -> void:
	if _is_dying:
		return
	current_health -= amount
	_flash_hit()
	# update healthbar if ui exists
	if ui != null:
		ui.update_health(current_health, max_health)
	if current_health <= 0:
		_die()

func _flash_hit() -> void:
	if _hit_tween != null:
		_hit_tween.kill()
	_hit_tween = create_tween()
	sprite.self_modulate = Color(1, 0.3, 0.3, 1)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1, 1, 1, 1), 0.2)

func _die() -> void:
	if _is_dying:
		return
	_is_dying = true
	collision_layer = 0
	collision_mask = 0
	# slide out healthbar if it exists
	if ui != null:
		ui.hide_healthbar()
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

func start_fighting() -> void:
	# called by CutsceneManager after cutscene finishes
	state = State.COOLDOWN
	cooldown_timer = 1.0  # short delay before first attack

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not has_triggered:
		has_triggered = true
		player = body
		CutsceneManager.trigger_boss_cutscene(self)

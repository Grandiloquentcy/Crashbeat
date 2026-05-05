extends CharacterBody2D

# health
var max_health: float = 30.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

# movement
var speed: float = 60.0
var detection_radius: float = 2000.0
var wander_radius: float = 200.0
var wait_min: float = 1.0
var wait_max: float = 3.0

# shooting
var shoot_pause: float = 0.5          # windup before each burst
var burst_count: int = 3              # bullets per burst
var burst_spread: float = 15.0        # degrees between each bullet
var burst_interval: float = 0.10      # delay between bullets in burst
var shoot_delay: float = 2.0          # delay between bursts while player in range

# states
enum State {WANDER, PAUSE, WINDUP, SHOOTING, SHOOT_COOLDOWN}
var state = State.PAUSE

var player: Node2D = null
var pause_timer: float = 0.0
var shoot_cooldown_timer: float = 0.0

const SLOW_BULLET = preload("res://objects/basic_bullet.tscn")

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection: Area2D = $DetectionArea

func _ready() -> void:
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = detection_radius
	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)
	pause_timer = randf_range(wait_min, wait_max)
	add_to_group("enemies")
	add_to_group("summon_knights")
	sprite.play("idle")

func _physics_process(delta: float) -> void:
	if _is_dying:
		return
	match state:
		State.WANDER:         _do_wander()
		State.PAUSE:          _do_pause(delta)
		State.SHOOT_COOLDOWN: _do_shoot_cooldown(delta)
	move_and_slide()
	_flip_sprite()

func _do_pause(delta: float) -> void:
	velocity = Vector2.ZERO
	sprite.play("idle")
	pause_timer -= delta
	if pause_timer <= 0.0:
		_pick_wander_target()

func _do_wander() -> void:
	if nav_agent.is_navigation_finished():
		pause_timer = randf_range(wait_min, wait_max)
		state = State.PAUSE
		return
	var next = nav_agent.get_next_path_position()
	velocity = (next - global_position).normalized() * speed
	sprite.play("walk")

func _do_shoot_cooldown(delta: float) -> void:
	velocity = Vector2.ZERO
	sprite.play("idle")
	shoot_cooldown_timer -= delta
	if shoot_cooldown_timer <= 0.0:
		if player != null:
			_start_windup()  # player still in range, shoot again
		else:
			_pick_wander_target()  # player left, resume wandering

func _start_windup() -> void:
	state = State.WINDUP
	velocity = Vector2.ZERO
	sprite.play("idle")
	# fade to red during windup
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.0, 0.3, 0.3), shoot_pause)
	await tween.finished
	sprite.modulate = Color(1.0, 1.0, 1.0)
	await _do_burst()

func _do_burst() -> void:
	state = State.SHOOTING
	if player == null:
		_pick_wander_target()
		return

	_flip_sprite()
	# fire spread of bullets toward player
	var base_angle = (player.global_position - global_position).angle()
	var half_spread = deg_to_rad(burst_spread)
	var offsets = [-half_spread, 0.0, half_spread]  # left, center, right

	for i in burst_count:
		var bullet = SLOW_BULLET.instantiate()
		bullet.global_position = global_position
		bullet.direction = Vector2.from_angle(base_angle + offsets[i])
		get_tree().current_scene.add_child(bullet)
		await get_tree().create_timer(burst_interval).timeout

	# wait before shooting again
	shoot_cooldown_timer = shoot_delay
	state = State.SHOOT_COOLDOWN

func _pick_wander_target() -> void:
	var angle = randf() * TAU
	var dist = randf_range(20.0, wander_radius)
	var offset = Vector2(cos(angle), sin(angle)) * dist
	nav_agent.target_position = global_position + offset
	state = State.WANDER

func _flip_sprite() -> void:
	if sprite == null:
		return
	if abs(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0.0

func take_damage(amount: float) -> void:
	if _is_dying: return  
	current_health -= amount
	_flash_hit() 
	if current_health <= 0:
		var damage_overkill: float = absf(current_health)
		var kill_source: String = "unknown"
		var attacker_position: Vector2 = global_position
		if has_meta("last_kill_source"):
			kill_source = get_meta("last_kill_source")
		if has_meta("last_attacker_position"):
			attacker_position = get_meta("last_attacker_position")
		Signals.Enemy_Killed.emit(self, damage_overkill, attacker_position, kill_source)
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
	remove_from_group("enemies")
	remove_from_group("summon_knights")
	collision_layer = 0
	collision_mask = 0
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and player == null:
		player = body
		# interrupt wander immediately and start shooting
		if state == State.WANDER or state == State.PAUSE:
			_start_windup()

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = null
		# if waiting to shoot again just go back to wandering
		if state == State.SHOOT_COOLDOWN:
			_pick_wander_target()
			
func apply_knockback(force: Vector2):
	velocity += force 

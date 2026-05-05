extends CharacterBody2D

var max_health: float = 50.0
var current_health: float = max_health
var speed: float = 80.0
var melee_damage: float = 15.0
var attack_range: float = 65.0       # how close before stopping to attack
var windup_duration: float = 0.4     # brief pause before swinging
var attack_cooldown: float = 1.2     # time between swings
var attack_timer: float = 0.0
var _is_dying: bool = false
var _hit_tween: Tween
var king: Node = null

enum State {CHASE, WINDUP, COOLDOWN}
var state = State.CHASE

var player: Node2D = null

const ENEMY_SLASH = preload("res://objects/enemy_slash.tscn")

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("summon_knights")
	sprite.play("idle")

	# always find player regardless of distance
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]

func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	attack_timer = maxf(attack_timer - delta, 0.0)

	# make sure we always have a player reference
	if player == null:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
	if player == null:
		return

	match state:
		State.CHASE:    _do_chase()
		State.COOLDOWN: _do_cooldown_state()

	move_and_slide()
	_flip_sprite()

func _do_chase() -> void:
	var dist = global_position.distance_to(player.global_position)
	if dist <= attack_range and attack_timer <= 0.0:
		# in range and ready — stop and start windup
		velocity = Vector2.ZERO
		_start_windup()
	else:
		# always pathfind toward player regardless of distance
		nav_agent.target_position = player.global_position
		if not nav_agent.is_navigation_finished():
			var next = nav_agent.get_next_path_position()
			velocity = (next - global_position).normalized() * speed
			sprite.play("walk")
		else:
			velocity = Vector2.ZERO
			sprite.play("idle")

func _do_cooldown_state() -> void:
	velocity = Vector2.ZERO
	sprite.play("idle")
	if attack_timer <= 0.0:
		state = State.CHASE

func _start_windup() -> void:
	state = State.WINDUP
	sprite.play("idle")  
	# fade to red during windup
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.0, 0.3, 0.3), windup_duration)
	await tween.finished
	sprite.modulate = Color(1.0, 1.0, 1.0)
	_do_swing()

func _do_swing() -> void:
	if player == null or _is_dying:
		state = State.CHASE
		return
	var dir = (player.global_position - global_position).normalized()
	var slash = ENEMY_SLASH.instantiate()
	slash.damage = melee_damage
	slash.override_direction = dir
	add_child(slash)
	slash.position = Vector2.ZERO
	slash.global_position = global_position + dir * -25.0
	slash.scale = Vector2(0.5, 0.5) / scale  # counteract parent scale at smaller size
	attack_timer = attack_cooldown
	state = State.COOLDOWN

func _flip_sprite() -> void:
	if player != null:
		sprite.flip_h = global_position.x > player.global_position.x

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
	remove_from_group("summon_knights")
	collision_layer = 0
	collision_mask = 0
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

func apply_knockback(force: Vector2):
	velocity += force 

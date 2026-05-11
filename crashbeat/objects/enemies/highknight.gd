extends CharacterBody2D

@export_group("Stats")
@export var max_health: float = 100.0
@export var speed: float = 100.0
@export var melee_damage: float = 20.0
@export var attack_range: float = 60.0 # Adjusted so he doesn't stop too far away
@export var windup_duration: float = 0.2
@export var attack_cooldown: float = 0.8

@export_group("Scenes")
@export var ENEMY_SLASH = preload("res://objects/enemy_slash.tscn")
@export var CURRENCY_SCENE = preload("res://objects/currency.tscn")
@export var currency_dropped: int = 3

var current_health: float = max_health
var attack_timer: float = 0.0
var _is_dying: bool = false
var _hit_tween: Tween
var player: Node2D = null

enum State {CHASE, WINDUP, COOLDOWN}
var state = State.CHASE

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("enemies")
	sprite.play("idle")
	current_health = max_health

func _physics_process(delta: float) -> void:
	if _is_dying: return

	attack_timer = maxf(attack_timer - delta, 0.0)

	# Safety check for player reference
	if player == null:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
	
	if player == null: return

	match state:
		State.CHASE:    _do_chase()
		State.COOLDOWN: _do_cooldown_state()

	move_and_slide()
	_flip_sprite()

func _do_chase() -> void:
	var dist = global_position.distance_to(player.global_position)
	
	if dist <= attack_range and attack_timer <= 0.0:
		velocity = Vector2.ZERO
		_start_windup()
	else:
		nav_agent.target_position = player.global_position
		if not nav_agent.is_navigation_finished():
			var next = nav_agent.get_next_path_position()
			# Normalizing prevents the "jitter" when close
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
	
	# Visual cue for attack
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.5, 0.5, 0.5), windup_duration)
	await tween.finished
	
	if not _is_dying:
		sprite.modulate = Color.WHITE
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
	slash.global_position = global_position + dir * -30.0
	
	# --- SCALE DOWN HERE ---
	# Option A: Absolute scale (Ignore Knight's size entirely)
	# This forces the slash to be a specific size regardless of how big the knight is
	slash.scale = Vector2(0.65, 0.65) / scale 
	
	# Option B: Relative scale (If you want it to be slightly smaller than the knight)
	# slash.scale = Vector2(0.8, 0.8) 
	
	attack_timer = attack_cooldown
	state = State.COOLDOWN

func _flip_sprite() -> void:
	if player != null:
		# Adds a small deadzone to prevent rapid flipping when standing on top
		var x_diff = player.global_position.x - global_position.x
		if abs(x_diff) > 5.0:
			sprite.flip_h = x_diff < 0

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
	if _hit_tween: _hit_tween.kill()
	_hit_tween = create_tween()
	sprite.self_modulate = Color(9.999, 9.999, 9.999, 1.0) # Bright white flash
	_hit_tween.tween_property(sprite, "self_modulate", Color(1, 1, 1, 1), 0.1)

func _die() -> void:
	if _is_dying: return
	_is_dying = true
	collision_layer = 0
	collision_mask = 0
	
	call_deferred("_spawn_currency")
	
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

func _spawn_currency():
	# spawn currency at enemy position
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8, 8), randf_range(-8, 8)) # scatter coins randomly so they dont just overlap 

func apply_knockback(force: Vector2):
	velocity += force

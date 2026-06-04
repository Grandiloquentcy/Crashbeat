extends CharacterBody2D

# base code made by claude sonnet 4.6 extended, heavy heavy editing done by me

# boss identity — read by CutsceneManager automatically
var boss_name: String = "THE GRAND KNIGHT"
var boss_portrait: Texture2D = preload("res://art/knight_portrait.png")

# health
var max_health: float = 800.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween
var ui: Node = null  # set by CutsceneManager after cutscene
@export var currency_dropped: int = 10

# movement
var wander_speed: float = 50.0       # speed when wandering toward player
var charge_speed: float = 300.0      # speed during charge attack
var charge_duration: float = 1.5     # max charge duration before stomp triggers
var charge_timer: float = 0.0
var charge_dir: Vector2 = Vector2.ZERO
var stomp_range: float = 50.0       # distance to trigger stomp during charge

# attack settings
var attack_cooldown: float = 1.5     # pause between attacks
var windup_duration: float = 0.5     # warning before each attack
var wander_duration: float = 1.0     # how long it wanders between attacks
var wander_timer: float = 0.0

# cone attack settings
var cone_count: int = 10              # number of explosion circles in line
var cone_interval: float = 0.1      # delay between each explosion circle
var cone_warning_duration: float = 0.3  # shortened warning before firing
var cone_start_scale: float = 0.6    # starting scale of first explosion
var cone_end_scale: float = 2.6      # ending scale of last explosion

# contact stomp tracking
var contact_stomp_cooldown: float = 0.0  # prevents contact stomp from spamming
var contact_stomp_rate: float = 1.0      # minimum seconds between contact stomps

# states
enum State {IDLE, WANDERING, WINDUP, CHARGING, STOMPING, COOLDOWN}
var state = State.IDLE

var player: Node2D = null
var cooldown_timer: float = 0.0
var has_triggered: bool = false      # so boss only activates once

# attack roster — no repeat logic
var attack_list: Array = ["charge", "ring", "cone"]
var last_attack: String = ""

const SHOCKWAVE_RING = preload("res://objects/shockwave_ring.tscn")
const CONE_EXPLOSION = preload("res://objects/cone_explosion.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection: Area2D = $DetectionArea
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var body_detector: Area2D = $BodyDetector  # new area for contact detection
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

func _ready() -> void:
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = 300.0
	detection.body_entered.connect(_on_player_entered)
	body_detector.body_entered.connect(_on_body_contact)
	sprite.flip_h = true
	sprite.play("idle")  # play idle animation on loop permanently
	Signals.Player_Died.connect(_on_player_died)

func _physics_process(delta: float) -> void:
	if _is_dying or player == null:
		return
	contact_stomp_cooldown = maxf(contact_stomp_cooldown - delta, 0.0)
	match state:
		State.IDLE:      pass  # waiting for cutscene
		State.WANDERING: _do_wander(delta)
		State.CHARGING:  _do_charge(delta)
		State.COOLDOWN:  _do_cooldown(delta)
	move_and_slide()
	_flip_sprite()

func _on_body_contact(body: Node2D) -> void:
	# trigger a contact stomp whenever the boss touches the player mid-action
	if body.is_in_group("player") and contact_stomp_cooldown <= 0.0 and not _is_dying:
		contact_stomp_cooldown = contact_stomp_rate
		velocity = Vector2.ZERO
		_do_stomp()

func _do_wander(delta: float) -> void:
	# slowly move toward player between attacks
	wander_timer -= delta
	nav_agent.target_position = player.global_position
	if not nav_agent.is_navigation_finished():
		var next = nav_agent.get_next_path_position()
		velocity = (next - global_position).normalized() * wander_speed
	if wander_timer <= 0.0:
		velocity = Vector2.ZERO
		_pick_attack()

func _do_charge(delta: float) -> void:
	charge_timer += delta
	velocity = charge_dir * charge_speed
	var dist = global_position.distance_to(player.global_position)
	# trigger stomp if close enough or charge ran out
	if dist <= stomp_range or charge_timer >= charge_duration:
		velocity = Vector2.ZERO
		_do_stomp()

func _do_cooldown(delta: float) -> void:
	cooldown_timer -= delta
	velocity = Vector2.ZERO
	if cooldown_timer <= 0.0:
		# wander toward player before next attack
		wander_timer = wander_duration
		state = State.WANDERING

func _pick_attack() -> void:
	# pick random attack excluding last one used
	var options = attack_list.filter(func(a): return a != last_attack)
	var chosen = options[randi() % options.size()]
	last_attack = chosen
	state = State.WINDUP
	await _windup()
	match chosen:
		"charge": _start_charge()
		"ring":   await _do_ring_attack()
		"cone":   await _do_cone_attack()

func _start_charge() -> void:
	if player == null:
		_start_cooldown()
		return
	charge_timer = 0.0
	charge_dir = (player.global_position - global_position).normalized()
	state = State.CHARGING

func _do_stomp() -> void:
	# interrupt whatever is happening and fire a contact shockwave
	state = State.STOMPING
	sprite.modulate = Color(1.0, 0.5, 0.1)
	var ring = SHOCKWAVE_RING.instantiate()
	ring.global_position = global_position
	ring.max_radius = 125.0
	ring.expand_speed = 125.0
	ring.damage = 30.0
	ring.collision_layer = 2
	ring.collision_mask = 1
	get_tree().current_scene.add_child(ring)
	await get_tree().create_timer(0.1).timeout
	sprite.modulate = Color(1.0, 1.0, 1.0)
	_start_cooldown()

func _do_ring_attack() -> void:
	# large stomp — big slow ring
	var ring = SHOCKWAVE_RING.instantiate()
	ring.global_position = global_position
	ring.max_radius = 350.0
	ring.expand_speed = 100.0
	ring.damage = 30.0
	ring.collision_layer = 2
	ring.collision_mask = 1
	get_tree().current_scene.add_child(ring)
	await get_tree().create_timer(0.3).timeout  # shortened from 0.5
	_start_cooldown()

func _do_cone_attack() -> void:
	if player == null:
		_start_cooldown()
		return

	# lock direction at moment of firing
	var base_angle = (player.global_position - global_position).angle()

	# short warning flash
	sprite.modulate = Color(1.0, 0.6, 0.0)
	await get_tree().create_timer(cone_warning_duration).timeout
	sprite.modulate = Color(1.0, 1.0, 1.0)

	# fire explosions in a straight line, getting bigger as they go
	var step_dist: float = 30.0
	for i in cone_count:
		var dist = 60.0 + (i * step_dist)
		var pos = global_position + Vector2.from_angle(base_angle) * dist

		# scale grows from cone_start_scale to cone_end_scale along the line
		var t = float(i) / float(cone_count - 1) if cone_count > 1 else 0.0
		var explosion_scale = lerp(cone_start_scale, cone_end_scale, t)

		var explosion = CONE_EXPLOSION.instantiate()
		explosion.global_position = pos
		explosion.scale = Vector2(explosion_scale, explosion_scale)
		get_tree().current_scene.add_child(explosion)
		await get_tree().create_timer(cone_interval).timeout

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

func _flip_sprite() -> void:
	if sprite == null:
		return
	if player != null and abs(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0.0

func take_damage(amount: float) -> void:
	if _is_dying: return  
	current_health -= amount
	_flash_hit() 
	if ui != null:
		ui.update_health(current_health, max_health)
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
	Signals.Boss_Defeated.emit(self, global_position)
	Signals.Boss_Fight_Ended.emit()
	collision_layer = 0
	collision_mask = 0
	
	call_deferred("_spawn_currency")
	
	if ui != null:
		ui.hide_healthbar()
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

func start_fighting() -> void:
	# called by CutsceneManager after cutscene finishes
	wander_timer = wander_duration
	state = State.WANDERING

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not has_triggered: # start boss fight
		Signals.Boss_Fight_Started.emit()
		has_triggered = true
		player = body
		CutsceneManager.trigger_boss_cutscene(self)

func _spawn_currency():
	# spawn currency at enemy position
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8, 8), randf_range(-8, 8)) # scatter coins randomly so they dont just overlap 

func apply_knockback(force: Vector2):
	velocity += force 

func _on_player_died() -> void:
	# get rid of ui elements from boss fight after player dies
	if ui != null:
		ui.queue_free()
		ui = null

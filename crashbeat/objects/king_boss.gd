extends CharacterBody2D

# boss identity — read by CutsceneManager
var boss_name: String = "THE KING"
var boss_portrait: Texture2D = preload("res://art/crowncatportrait.jpg")

# health
var max_health: float = 1000.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween
var ui: Node = null
@export var currency_dropped: int = 10

# phase tracking
var phase: int = 1
var phase_threshold: float = 0.5
var phase_changed: bool = false

# invulnerability — active whenever summon knights are alive
var is_invulnerable: bool = false
var _summoning_in_progress: bool = false

# attack settings
var attack_cooldown: float = 3.0
var windup_duration: float = 0.5
var cooldown_timer: float = 0.0

# summon gating — must do 3 non-summon attacks before summoning again
var attacks_since_summon: int = 0
var attacks_required_before_summon: int = 3

# tracking barrage settings
var barrage_count: int = 15           # number of tracking bullets
var barrage_interval: float = 0.2    # delay between each bullet

# triple shotgun settings
var shotgun_pellets: int = 5          # bullets per shotgun blast
var shotgun_spread: float = 120.0      # total spread angle in degrees
var shotgun_shots: int = 3            # number of shotgun blasts
var shotgun_shot_delay: float = 0.7   # delay between each blast

# random bullet settings
var bullet_count: int = 16
var bullet_damage: float = 20.0

# summon settings — scales with phase
var summon_count_phase1: int = 2
var summon_count_phase2: int = 3
var summon_delay: float = 0.2

# attack roster — summon excluded until counter allows it
var attack_list: Array = ["barrage", "triple_shotgun", "summon"]
var last_attack: String = ""

var has_triggered: bool = false
var player: Node2D = null

const SLOW_BULLET     = preload("res://objects/basic_bullet.tscn")
const SUMMON_KNIGHT   = preload("res://objects/summon_knight.tscn")
const CROSSBOW_KNIGHT = preload("res://objects/summon_crossbow.tscn")

enum State {IDLE, ATTACKING, COOLDOWN}
var state = State.IDLE

@onready var sprite      : Sprite2D = $Sprite2D
@onready var detection   : Area2D   = $DetectionArea
@onready var spawn_points: Node2D   = $SpawnPoints
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

func _ready() -> void:
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = 900.0
	detection.body_entered.connect(_on_player_entered)
	Signals.Player_Died.connect(_on_player_died)

func _physics_process(delta: float) -> void:
	if _is_dying or player == null:
		return
	_check_invulnerability()
	match state:
		State.IDLE:     pass
		State.COOLDOWN: _do_cooldown(delta)

func _check_invulnerability() -> void:
	if _summoning_in_progress:
		return
	var knights = get_tree().get_nodes_in_group("summon_knights")
	var alive_count = 0
	for knight in knights:
		if is_instance_valid(knight) and not knight._is_dying:
			alive_count += 1
	var should_be_invuln = alive_count > 0
	if should_be_invuln != is_invulnerable:
		is_invulnerable = should_be_invuln
		if ui != null:
			ui.set_invulnerable(is_invulnerable)

func _check_phase() -> void:
	if phase_changed:
		return
	var health_percent = current_health / max_health
	if health_percent <= phase_threshold:
		phase_changed = true
		_trigger_phase_2()

func _trigger_phase_2() -> void:
	phase = 2
	attack_cooldown = 1.8
	barrage_count = 22
	shotgun_shots = 4
	var tween = create_tween()
	for i in 3:
		tween.tween_property(sprite, "modulate", Color(1.0, 0.8, 0.0), 0.2)
		tween.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0), 0.2)
	await tween.finished
	await _do_summon()

func _do_cooldown(delta: float) -> void:
	cooldown_timer -= delta
	if cooldown_timer <= 0.0:
		_pick_attack()

func _pick_attack() -> void:
	# build options — only include summon if enough non-summon attacks have happened
	var options = attack_list.filter(func(a):
		if a == "summon" and attacks_since_summon < attacks_required_before_summon:
			return false
		return a != last_attack
	)
	# fallback if all filtered out
	if options.is_empty():
		options = ["barrage", "triple_shotgun"]

	var chosen = options[randi() % options.size()]
	last_attack = chosen

	# track non-summon attacks
	if chosen == "summon":
		attacks_since_summon = 0
	else:
		attacks_since_summon += 1

	state = State.ATTACKING
	await _windup()
	match chosen:
		"barrage":        await _do_barrage()
		"triple_shotgun": await _do_triple_shotgun()
		"summon":         await _do_summon()

func _do_barrage() -> void:
	# fire slow bullets one at a time aimed at player's current position each frame
	for i in barrage_count:
		if player == null:
			break
		var bullet = SLOW_BULLET.instantiate()
		bullet.global_position = global_position
		# aim at where the player IS at this exact moment — creates a tracking trail effect
		bullet.direction = (player.global_position - global_position).normalized()
		get_tree().current_scene.add_child(bullet)
		await get_tree().create_timer(barrage_interval).timeout
	_start_cooldown()

func _do_triple_shotgun() -> void:
	# fire 3 shotgun blasts in a row at the player's position at time of each shot
	for shot in shotgun_shots:
		if player == null:
			break
		# lock aim at player's current position for this blast
		var base_angle = (player.global_position - global_position).angle()
		var half_spread = deg_to_rad(shotgun_spread / 2.0)
		for i in shotgun_pellets:
			var t = float(i) / float(shotgun_pellets - 1)
			var angle = base_angle - half_spread + (t * deg_to_rad(shotgun_spread))
			var bullet = SLOW_BULLET.instantiate()
			bullet.global_position = global_position
			bullet.direction = Vector2.from_angle(angle)
			get_tree().current_scene.add_child(bullet)
		# wait before next blast
		await get_tree().create_timer(shotgun_shot_delay).timeout
	_start_cooldown()

func _do_summon() -> void:
	_summoning_in_progress = true
	is_invulnerable = true
	if ui != null:
		ui.set_invulnerable(true)

	var count = summon_count_phase1 if phase == 1 else summon_count_phase2
	var points = spawn_points.get_children()
	if points.is_empty():
		_summoning_in_progress = false
		_start_cooldown()
		return

	# purple flash to signal summoning
	sprite.modulate = Color(0.7, 0.3, 1.0)
	await get_tree().create_timer(0.4).timeout
	sprite.modulate = Color(1.0, 1.0, 1.0)

	# shuffle spawn points for randomness
	var shuffled = points.duplicate()
	shuffled.shuffle()

	for i in count:
		var point = shuffled[i % shuffled.size()]
		# randomly pick between melee knight and crossbow knight
		var knight_scene = SUMMON_KNIGHT if randf() > 0.5 else CROSSBOW_KNIGHT
		var knight = knight_scene.instantiate()
		knight.global_position = point.global_position
		if knight.get("king") != null:
			knight.king = self
		knight.add_to_group("summon_knights")
		get_tree().current_scene.add_child(knight)
		await get_tree().create_timer(summon_delay).timeout

	# wait one frame so all knights are fully in the tree
	await get_tree().process_frame
	_summoning_in_progress = false
	_start_cooldown()

func _windup() -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.0, 0.3, 0.3), windup_duration)
	await tween.finished
	sprite.modulate = Color(1.0, 1.0, 1.0)

func _start_cooldown() -> void:
	cooldown_timer = attack_cooldown
	state = State.COOLDOWN

func take_damage(amount: float) -> void:
	if _is_dying:
		return
	_check_invulnerability()
	if is_invulnerable:
		return
	current_health -= amount
	_flash_hit()
	if ui != null:
		ui.update_health(current_health, max_health)
	_check_phase()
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
	# kill all remaining knights when king dies
	for knight in get_tree().get_nodes_in_group("summon_knights"):
		if knight.has_method("_die"):
			knight._die()
	collision_layer = 0
	collision_mask = 0
	
	call_deferred("_spawn_currency")
	
	if ui != null:
		ui.hide_healthbar()
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)

func start_fighting() -> void:
	state = State.ATTACKING
	await _do_summon()

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not has_triggered:
		has_triggered = true
		player = body
		Signals.Boss_Fight_Started.emit()
		CutsceneManager.trigger_boss_cutscene(self)

func _spawn_currency():
	# spawn currency at enemy position
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8, 8), randf_range(-8, 8)) # scatter coins randomly so they dont just overlap 

func apply_knockback(force: Vector2):
	velocity += force * 0
	
func _on_player_died() -> void:
	# get rid of ui elements from boss fight after player dies
	if ui != null:
		ui.queue_free()
		ui = null

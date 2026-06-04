extends CharacterBody2D

# Boss identity.
var boss_name: String = "David Martin from 2077"
var boss_portrait: Texture2D = preload("res://art/uncanny.png")

# --------------------
# health
# --------------------
@export var max_health: float = 3000.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween = null
var ui: Node = null
@export var currency_dropped: int = 45

# --------------------
# stationary boss setup
# --------------------
@export var attack_cooldown: float = 1.8
var cooldown_timer: float = 0.0
var player: Node2D = null
var has_triggered: bool = false

# Boss sits fixed near the top of the room.
@export var fixed_position: Vector2 = Vector2.ZERO

# --------------------
# phase
# --------------------
var phase_two: bool = false

# --------------------
# beam attack
# --------------------
@export var beam_charge_duration: float = 1.9
@export var beam_active_duration: float = 4.2
@export var beam_track_speed_deg: float = 0.0
@export var beam_contact_damage: float = 28.0
@export var beam_damage_rate: float = 0.12
@export var beam_length: float = 10000.0
@export var beam_width: float = 44.0
@export var beam_count: int = 3
@export var beam_count_phase_two_bonus: int = 2

var _beam_active: bool = false
var _beam_charging: bool = false
var _beam_angle: float = 0.0
var _beam_phase_timer: float = 0.0
var _beam_damage_timer: float = 0.0
var _beam_visual_width: float = 0.0
var _beam_visual_color: Color = Color.TRANSPARENT

# --------------------
# missile volley
# --------------------
@export var missile_volley_count: int = 14
@export var missile_volley_count_phase_two_bonus: int = 8
@export var missile_volley_delay: float = 0.05
@export var missile_spawn_speed_random: float = 0.0
@export var missile_speed: float = 240.0

# --------------------
# enemy spawn
# --------------------
@export var summon_count: int = 3
@export var summon_count_phase_two_bonus: int = 2
@export var summon_spawn_radius: float = 120.0

# --------------------
# bullet spray
# --------------------
@export var spray_bullet_count: int = 36
@export var spray_bullet_count_phase_two_bonus: int = 24
@export var spray_duration: float = 0.8
@export var spray_bullet_speed: float = 80.0

# --------------------
# sniper minigun
# --------------------
@export var sniper_burst_count: int = 10
@export var sniper_burst_count_phase_two_bonus: int = 8
@export var sniper_burst_interval: float = 0.09
@export var sniper_bullet_speed: float = 240.0
@export var sniper_bullet_damage: float = 25.0

# --------------------
# attack state
# --------------------
enum State { IDLE, ATTACKING }
var state: int = State.IDLE
var last_attack: String = ""

# --------------------
# preloads
# --------------------
const MISSILE_SCENE: PackedScene = preload("res://objects/missile.tscn")
const BASIC_BULLET_SCENE: PackedScene = preload("res://objects/basic_bullet.tscn")
const SNIPER_BULLET_SCENE: PackedScene = preload("res://objects/sniper_bullet.tscn")
const TRUCK_SCENE: PackedScene = preload("res://objects/enemies/truck.tscn")
const MISSILE_TRUCK_SCENE: PackedScene = preload("res://objects/enemies/missile_truck.tscn")
const HYBRID_SCENE: PackedScene = preload("res://objects/enemies/hybrid.tscn")
const CURRENCY_SCENE: PackedScene = preload("res://objects/currency.tscn")
const YOU_WIN_SCENE: PackedScene = preload("res://ui/game_win.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = get_node_or_null("DetectionArea")


func _ready() -> void:
	add_to_group("enemies")

	# Safely configure detection area and connect trigger signal
	if detection:
		var collision_shape = detection.get_node_or_null("CollisionShape2D")
		if collision_shape and collision_shape.shape is CircleShape2D:
			collision_shape.shape.radius = 1200.0
		else:
			push_warning("FinalBoss: DetectionArea is missing a CollisionShape2D with a CircleShape2D!")

		detection.body_entered.connect(_on_player_entered)
	else:
		push_error("FinalBoss: 'DetectionArea' node not found in scene tree!")

	Signals.Player_Died.connect(_on_player_died)

	# The dungeon generator adds our room to the tree (firing this _ready) and only
	# then positions it, so global_position isn't final here. Defer pinning until the
	# room is placed; otherwise the default fixed_position (zero) snaps the boss onto
	# world origin — right by the start room — and the fight triggers the moment the
	# level loads.
	_pin_to_room.call_deferred()


func _pin_to_room() -> void:
	fixed_position = global_position

func _physics_process(delta: float) -> void:
	if _is_dying or player == null:
		return

	if global_position != fixed_position:
		global_position = fixed_position

	_update_phase()
	_beam_phase_process(delta)

	if state == State.IDLE:
		velocity = Vector2.ZERO
		cooldown_timer = maxf(cooldown_timer - delta, 0.0)
		if cooldown_timer <= 0.0:
			_pick_attack()

	elif state == State.ATTACKING:
		velocity = Vector2.ZERO

	move_and_slide()
	_face_player()


func _update_phase() -> void:
	if not phase_two and current_health <= max_health * 0.5:
		phase_two = true


func _pick_attack() -> void:
	var attacks: Array[String] = [
		"beam",
		"missiles",
		"summon",
		"bullets",
		"sniper"
	]

	if last_attack != "":
		attacks.erase(last_attack)
		if attacks.is_empty():
			attacks = ["beam", "missiles", "summon", "bullets", "sniper"]

	var chosen: String = attacks[randi() % attacks.size()]
	last_attack = chosen
	state = State.ATTACKING

	match chosen:
		"beam":
			await _attack_beam()
		"missiles":
			await _attack_missiles()
		"summon":
			await _attack_summon()
		"bullets":
			await _attack_bullets()
		"sniper":
			await _attack_sniper()

	if _is_dying: 
		return

	_start_cooldown()


func _start_cooldown() -> void:
	cooldown_timer = attack_cooldown
	state = State.IDLE


# --------------------
# beam attack
# --------------------
func _attack_beam() -> void:
	if player == null or not is_instance_valid(player):
		return

	var count: int = beam_count
	if phase_two:
		count += beam_count_phase_two_bonus

	for i: int in range(count):
		if _is_dying or not is_inside_tree():
			return

		var lock_pos: Vector2 = player.global_position
		_beam_angle = (lock_pos - global_position).angle()
		_beam_charging = true
		_beam_active = false
		_beam_phase_timer = beam_charge_duration
		_beam_damage_timer = 0.0

		if sprite: sprite.modulate = Color(1.5, 0.6, 1.2)
		queue_redraw()

		while _beam_charging or _beam_active:
			if _is_dying or not is_inside_tree():
				return
			await get_tree().process_frame

		await get_tree().create_timer(0.15).timeout

	if sprite and not _is_dying: 
		sprite.modulate = Color.WHITE


func _beam_phase_process(delta: float) -> void:
	if not (_beam_charging or _beam_active):
		return

	_beam_phase_timer -= delta
	_beam_damage_timer = maxf(_beam_damage_timer - delta, 0.0)

	if _beam_charging:
		var t: float = clampf(1.0 - (_beam_phase_timer / beam_charge_duration), 0.0, 1.0)
		_beam_visual_width = lerp(beam_width * 0.15, beam_width * 0.5, t)
		_beam_visual_color = Color(1.0, 0.35 + 0.35 * t, 0.9, 0.4 + 0.4 * t)

		if _beam_phase_timer <= 0.0:
			_beam_charging = false
			_beam_active = true
			_beam_phase_timer = beam_active_duration

	elif _beam_active:
		_beam_visual_width = beam_width
		_beam_visual_color = Color(0.35, 1.0, 1.0, 1.0)
		_check_beam_damage()

		if _beam_phase_timer <= 0.0:
			_beam_active = false

	queue_redraw()


func _check_beam_damage() -> void:
	if _beam_damage_timer > 0.0:
		return
	if player == null or not is_instance_valid(player):
		return

	var to_player: Vector2 = player.global_position - global_position
	var local: Vector2 = to_player.rotated(-_beam_angle)

	if local.x >= 0.0 and local.x <= beam_length and absf(local.y) <= beam_width * 0.5:
		if player.has_method("take_damage"):
			player.take_damage(beam_contact_damage)
			_beam_damage_timer = beam_damage_rate


func _draw() -> void:
	if not (_beam_charging or _beam_active):
		return

	var dir: Vector2 = Vector2(cos(_beam_angle), sin(_beam_angle))
	var perp: Vector2 = Vector2(-dir.y, dir.x) * (_beam_visual_width * 0.5)

	var p1: Vector2 = -perp
	var p2: Vector2 = perp
	var p3: Vector2 = dir * beam_length + perp
	var p4: Vector2 = dir * beam_length - perp

	draw_colored_polygon([p1, p2, p3, p4], _beam_visual_color)

	if _beam_active:
		var core_perp: Vector2 = Vector2(-dir.y, dir.x) * (_beam_visual_width * 0.25)
		var c1: Vector2 = -core_perp
		var c2: Vector2 = core_perp
		var c3: Vector2 = dir * beam_length + core_perp
		var c4: Vector2 = dir * beam_length - core_perp
		draw_colored_polygon([c1, c2, c3, c4], Color(1.0, 0.8, 1.0, 0.95))


# --------------------
# missiles
# --------------------
func _attack_missiles() -> void:
	if player == null or not is_instance_valid(player):
		return

	var count: int = missile_volley_count
	if phase_two:
		count += missile_volley_count_phase_two_bonus

	for i: int in range(count):
		if _is_dying or not is_inside_tree():
			return

		var missile: Node2D = MISSILE_SCENE.instantiate() as Node2D
		if missile == null:
			continue

		var dir: Vector2 = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
		var spawn_pos: Vector2 = global_position + dir * 40.0
		var target_pos: Vector2 = global_position + Vector2.RIGHT.rotated(randf_range(0.0, TAU)) * randf_range(140.0, 420.0)

		get_tree().current_scene.add_child(missile)
		missile.global_position = spawn_pos

		if "direction" in missile:
			missile.direction = dir
		if "target_position" in missile:
			missile.target_position = target_pos
		if "speed" in missile:
			missile.speed = missile_speed + randf_range(-missile_spawn_speed_random, missile_spawn_speed_random)
		if "damage" in missile:
			missile.damage = 24.0

		await get_tree().create_timer(missile_volley_delay).timeout


# --------------------
# enemy summons
# --------------------
func _attack_summon() -> void:
	var count: int = summon_count
	if phase_two:
		count += summon_count_phase_two_bonus

	var spawn_pool: Array[PackedScene] = [
		TRUCK_SCENE,
		MISSILE_TRUCK_SCENE,
		HYBRID_SCENE
	]

	for i: int in range(count):
		if _is_dying or not is_inside_tree():
			return

		var scene: PackedScene = spawn_pool[randi() % spawn_pool.size()]
		var enemy: Node2D = scene.instantiate() as Node2D
		if enemy == null:
			continue

		var angle: float = randf_range(0.0, TAU)
		var dist: float = randf_range(summon_spawn_radius * 0.4, summon_spawn_radius)
		var offset: Vector2 = Vector2(cos(angle), sin(angle)) * dist

		get_tree().current_scene.add_child(enemy)
		enemy.global_position = global_position + offset

		await get_tree().create_timer(0.18).timeout


# --------------------
# bullet spray
# --------------------
func _attack_bullets() -> void:
	var count: int = spray_bullet_count
	if phase_two:
		count += spray_bullet_count_phase_two_bonus

	var ticks: int = 6
	var per_tick: int = max(1, count / ticks)
	var tick_interval: float = spray_duration / float(ticks)

	for t: int in range(ticks):
		if _is_dying or not is_inside_tree():
			return

		for i: int in range(per_tick):
			var angle: float = randf_range(0.0, TAU)
			var dir: Vector2 = Vector2(cos(angle), sin(angle))

			var bullet: Node2D = BASIC_BULLET_SCENE.instantiate() as Node2D
			if bullet == null:
				continue

			get_tree().current_scene.add_child(bullet)
			bullet.global_position = global_position
			
			if "direction" in bullet:
				bullet.direction = dir
			if "speed" in bullet:
				bullet.speed = spray_bullet_speed

		await get_tree().create_timer(tick_interval).timeout


# --------------------
# sniper minigun
# --------------------
func _attack_sniper() -> void:
	if player == null or not is_instance_valid(player):
		return

	var count: int = sniper_burst_count
	if phase_two:
		count += sniper_burst_count_phase_two_bonus

	for i: int in range(count):
		if _is_dying or not is_inside_tree() or not is_instance_valid(player):
			return

		var dir: Vector2 = global_position.direction_to(player.global_position)
		if dir.length() <= 0.01:
			dir = Vector2.RIGHT

		var bullet: Node2D = SNIPER_BULLET_SCENE.instantiate() as Node2D
		if bullet == null:
			continue

		get_tree().current_scene.add_child(bullet)
		bullet.global_position = global_position

		if "direction" in bullet:
			bullet.direction = dir
		if "speed" in bullet:
			bullet.speed = sniper_bullet_speed
		if "damage" in bullet:
			bullet.damage = sniper_bullet_damage

		await get_tree().create_timer(sniper_burst_interval).timeout


# --------------------
# entry / cutscene
# --------------------
func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not has_triggered:
		Signals.Boss_Fight_Started.emit()
		has_triggered = true
		player = body
		CutsceneManager.trigger_boss_cutscene(self)


func start_fighting() -> void:
	cooldown_timer = 1.0
	state = State.IDLE


# --------------------
# helpers
# --------------------
func _face_player() -> void:
	if player == null or not is_instance_valid(player):
		return
	if sprite:
		sprite.flip_h = player.global_position.x < global_position.x


# --------------------
# damage / death
# --------------------
func take_damage(amount: float) -> void:
	if _is_dying:
		return

	current_health -= amount
	_flash_hit()

	if current_health <= 0.0:
		var damage_overkill: float = absf(current_health)
		var kill_source: String = "unknown"
		var attacker_position: Vector2 = global_position

		if has_meta("last_kill_source"):
			kill_source = get_meta("last_kill_source") as String
		if has_meta("last_attacker_position"):
			attacker_position = get_meta("last_attacker_position") as Vector2

		Signals.Enemy_Killed.emit(self, damage_overkill, attacker_position, kill_source)
		_die()


func _flash_hit() -> void:
	if not is_instance_valid(sprite): return
	
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()

	_hit_tween = create_tween()
	sprite.self_modulate = Color(1.0, 0.3, 0.3, 1.0)
	_hit_tween.tween_property(sprite, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 0.2)


func _die() -> void:
	if _is_dying:
		return
		
	_is_dying = true
	
	_beam_active = false
	_beam_charging = false
	if _hit_tween and _hit_tween.is_valid():
		_hit_tween.kill()
	
	Signals.Boss_Defeated.emit(self, global_position)
	Signals.Boss_Fight_Ended.emit()
	collision_layer = 0
	collision_mask = 0

	call_deferred("_spawn_currency")

	if ui != null and is_instance_valid(ui):
		ui.hide_healthbar()
		
	if is_instance_valid(sprite):
		var tween = create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
		tween.tween_callback(_show_you_win)
	else:
		_show_you_win()

func _show_you_win() -> void: # display you win screen
	var you_win = YOU_WIN_SCENE.instantiate()
	get_tree().root.add_child(you_win)
	queue_free()

func _spawn_currency() -> void:
	var parent = get_parent()
	if not is_instance_valid(parent): return
	
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		parent.add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-12, 12), randf_range(-12, 12))


func apply_knockback(force: Vector2) -> void:
	velocity += force * 0


func _on_player_died() -> void:
	if ui != null and is_instance_valid(ui):
		ui.queue_free()
		ui = null

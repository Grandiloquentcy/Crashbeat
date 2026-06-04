extends CharacterBody2D

# thank you claude 4.7
# boss identity — read by CutsceneManager automatically
var boss_name: String = "RA, THE SUN ETERNAL"
var boss_portrait: Texture2D = preload("res://art/ra_portrait.jpg")

# --- health ---
var max_health: float = 3000.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween
var ui: Node = null
@export var currency_dropped: int = 45

# --- movement (kiting) ---
var move_speed: float = 75.0
var preferred_distance: float = 560.0
var distance_tolerance: float = 30.0

# --- attack pacing ---
var attack_cooldown: float = 2
var cooldown_timer: float = 0.0

# --- solar beam ---
var beam_charge_duration: float = 2.2
var beam_active_duration: float = 3.5
var beam_track_speed_deg: float = 70.0
var beam_contact_damage: float = 20.0
var beam_damage_rate: float = 0.2
var beam_length: float = 10000.0
var beam_width: float = 38.0

# beam runtime state
var _beam_active: bool = false
var _beam_charging: bool = false
var _beam_angle: float = 0.0
var _beam_phase_timer: float = 0.0
var _beam_damage_timer: float = 0.0
var _beam_visual_width: float = 0.0
var _beam_visual_color: Color = Color.TRANSPARENT

# --- explosion field ---
var explosion_count: int = 5
var explosion_spread: float = 140.0
var explosion_stagger: float = 0.12
var explosion_glyph_duration: float = 2.5
var field_radius: float = 55.0
var field_lifetime: float = 4.0
var field_tick_damage: float = 8.0
var field_tick_interval: float = 0.6
var field_warn_duration: float = 1

# --- scarab swarm ---
var scarab_summon_count: int = 4
var scarab_spawn_radius: float = 70.0

# --- bullet burst ---
var bullet_count: int = 30
var bullet_burst_duration: float = 0.9
var bullet_speed: float = 240.0

# --- solar pulse (defensive) ---
var pulse_trigger_range: float = 140.0
var pulse_radius: float = 180.0
var pulse_damage: float = 22.0
var pulse_speed: float = 260.0
var pulse_cooldown: float = 3.0
var _pulse_cooldown_timer: float = 0.0

# --- state ---
enum State { IDLE, POSITIONING, ATTACKING }
var state = State.IDLE
var has_triggered: bool = false
var player: Node2D = null

# attack weights — beam is rare
var attack_weights = {
	"beam":       1,
	"explosions": 4,
	"scarabs":    4,
	"bullets":    4,
}
var last_attack: String = ""

# --- preloads ---
const SHOCKWAVE_RING = preload("res://objects/shockwave_ring.tscn")
const EXPLOSION      = preload("res://objects/explosion.tscn")
const SCARAB         = preload("res://objects/enemies/scarab.tscn")
const RA_BULLET      = preload("res://objects/basic_bullet.tscn")
const CURRENCY_SCENE = preload("res://objects/currency.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea

func _ready() -> void:
	add_to_group("enemies")
	var shape = detection.get_node("CollisionShape2D").shape
	# Ra is scaled 0.6, so this radius is multiplied by 0.6 in world space.
	# 250 * 0.6 = 150 effective units, matching the snake boss so the fight only
	# triggers once the player is inside the boss room (not on level load).
	shape.radius = 250.0
	detection.body_entered.connect(_on_player_entered)
	Signals.Player_Died.connect(_on_player_died)

func _physics_process(delta: float) -> void:
	if _is_dying or player == null:
		return

	_pulse_cooldown_timer = maxf(_pulse_cooldown_timer - delta, 0.0)

	# run the beam every frame while it's alive
	if _beam_charging or _beam_active:
		_process_beam(delta)

	_check_defensive_pulse()

	match state:
		State.IDLE:
			velocity = Vector2.ZERO
		State.POSITIONING:
			_do_positioning(delta)
		State.ATTACKING:
			velocity = Vector2.ZERO

	move_and_slide()
	_face_player()

# ---------- positioning ----------

func _do_positioning(delta: float) -> void:
	cooldown_timer -= delta

	var to_player = player.global_position - global_position
	var dist = to_player.length()

	if dist < preferred_distance - distance_tolerance:
		velocity = -to_player.normalized() * move_speed
	elif dist > preferred_distance + distance_tolerance:
		velocity = to_player.normalized() * move_speed * 0.6
	else:
		velocity = Vector2.ZERO

	if cooldown_timer <= 0.0:
		_pick_attack()

# ---------- attack selection ----------

func _pick_attack() -> void:
	var pool: Array = []
	for name in attack_weights.keys():
		if name == last_attack:
			continue
		for i in attack_weights[name]:
			pool.append(name)

	var chosen = pool[randi() % pool.size()]
	last_attack = chosen
	state = State.ATTACKING
	velocity = Vector2.ZERO

	match chosen:
		"beam":       await _attack_beam()
		"explosions": await _attack_explosions()
		"scarabs":    await _attack_scarabs()
		"bullets":    await _attack_bullets()

	_start_cooldown()

func _start_cooldown() -> void:
	cooldown_timer = attack_cooldown
	state = State.POSITIONING

# ---------- solar beam (built-in) ----------

func _attack_beam() -> void:
	if player == null:
		return

	# lock onto the player's CURRENT position to determine the initial angle
	var lock_pos = player.global_position
	_beam_angle = (lock_pos - global_position).angle()

	# enter charging phase
	_beam_charging = true
	_beam_active = false
	_beam_phase_timer = beam_charge_duration
	_beam_damage_timer = 0.0

	sprite.modulate = Color(1.5, 1.2, 0.4)
	queue_redraw()

	# wait for the entire beam sequence to play out
	while _beam_charging or _beam_active:
		await get_tree().process_frame

	sprite.modulate = Color.WHITE

func _process_beam(delta: float) -> void:
	_beam_phase_timer -= delta
	_beam_damage_timer = maxf(_beam_damage_timer - delta, 0.0)

	if _beam_charging:
		# thin warning beam that intensifies as the charge approaches release
		var t = clamp(1.0 - (_beam_phase_timer / beam_charge_duration), 0.0, 1.0)
		_beam_visual_width = lerp(beam_width * 0.15, beam_width * 0.5, t)
		_beam_visual_color = Color(1.0, 0.55 + 0.3 * t, 0.2, 0.35 + 0.4 * t)

		if _beam_phase_timer <= 0.0:
			# transition to active beam
			_beam_charging = false
			_beam_active = true
			_beam_phase_timer = beam_active_duration

	elif _beam_active:
		# slowly track the player
		if player != null and is_instance_valid(player):
			var target_angle = (player.global_position - global_position).angle()
			var max_step = deg_to_rad(beam_track_speed_deg) * delta
			_beam_angle = _angle_step_toward(_beam_angle, target_angle, max_step)

		_beam_visual_width = beam_width
		_beam_visual_color = Color(1.0, 0.9, 0.3, 1.0)

		_check_beam_damage()

		if _beam_phase_timer <= 0.0:
			_beam_active = false

	queue_redraw()

func _check_beam_damage() -> void:
	if _beam_damage_timer > 0.0:
		return
	if player == null or not is_instance_valid(player):
		return

	# transform the player's position into the beam's local space.
	# beam runs from origin along +x in that space, with given length and width.
	var to_player = player.global_position - global_position
	var local = to_player.rotated(-_beam_angle)

	if local.x >= 0.0 and local.x <= beam_length and abs(local.y) <= beam_width * 0.5:
		if player.has_method("take_damage"):
			player.take_damage(beam_contact_damage)
			_beam_damage_timer = beam_damage_rate

func _draw() -> void:
	# beam visual, drawn in local space from origin along +x rotated by _beam_angle
	if not (_beam_charging or _beam_active):
		return

	# build a thin rotated rectangle and fill it
	var dir = Vector2(cos(_beam_angle), sin(_beam_angle))
	var perp = Vector2(-dir.y, dir.x) * (_beam_visual_width * 0.5)

	var p1 = -perp
	var p2 = perp
	var p3 = dir * beam_length + perp
	var p4 = dir * beam_length - perp

	draw_colored_polygon([p1, p2, p3, p4], _beam_visual_color)

	# extra hot core during the active phase for readability
	if _beam_active:
		var core_perp = Vector2(-dir.y, dir.x) * (_beam_visual_width * 0.25)
		var c1 = -core_perp
		var c2 = core_perp
		var c3 = dir * beam_length + core_perp
		var c4 = dir * beam_length - core_perp
		draw_colored_polygon([c1, c2, c3, c4], Color(1.0, 1.0, 0.85, 0.9))

func _angle_step_toward(from: float, to: float, max_step: float) -> float:
	var diff = wrapf(to - from, -PI, PI)
	if abs(diff) <= max_step:
		return to
	return from + sign(diff) * max_step

# ---------- explosions + lingering field ----------

func _attack_explosions() -> void:
	if player == null:
		return

	var center = player.global_position
	for i in explosion_count:
		if _is_dying:
			return

		var offset = Vector2(
			randf_range(-explosion_spread, explosion_spread),
			randf_range(-explosion_spread, explosion_spread)
		)
		var pos = center + offset

		_spawn_explosion_with_field(pos)
		await get_tree().create_timer(explosion_stagger).timeout

	# wait long enough for the last explosion to finish its initial blast
	await get_tree().create_timer(0.3).timeout

func _spawn_explosion_with_field(pos: Vector2) -> void:
	# drop the lingering field first so its warning preview appears before the explosion
	_spawn_damage_field(pos)

	# spawn the explosion itself after the warning has had time to telegraph
	_spawn_delayed_explosion(pos, field_warn_duration)

func _spawn_delayed_explosion(pos: Vector2, delay: float) -> void:
	# small detached coroutine so we don't block the explosion-loop's stagger timing
	get_tree().create_timer(delay).timeout.connect(func():
		if _is_dying:
			return
		var explosion = EXPLOSION.instantiate()
		explosion.global_position = pos
		get_tree().current_scene.add_child(explosion)
	)

func _spawn_damage_field(pos: Vector2) -> void:
	var field = _DamageField.new()
	field.global_position = pos
	field.radius = field_radius
	field.lifetime = field_lifetime
	field.tick_damage = field_tick_damage
	field.tick_interval = field_tick_interval
	field.warn_duration = field_warn_duration
	get_tree().current_scene.add_child(field)

# ---------- scarab swarm ----------

func _attack_scarabs() -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(0.4, 0.7, 1.3), 0.5)
	await tween.finished
	sprite.modulate = Color.WHITE

	for i in scarab_summon_count:
		if _is_dying:
			return
		var scarab = SCARAB.instantiate()
		var angle = randf() * TAU
		var dist = randf_range(scarab_spawn_radius * 0.4, scarab_spawn_radius)
		var offset = Vector2(cos(angle), sin(angle)) * dist
		get_tree().current_scene.add_child(scarab)
		scarab.global_position = global_position + offset

# ---------- bullet burst ----------

func _attack_bullets() -> void:
	var ticks: float = 6
	var per_tick: int = max(1, bullet_count / ticks)
	var tick_interval: float = bullet_burst_duration / float(ticks)

	for t in ticks:
		if _is_dying:
			return
		for i in per_tick:
			var angle = randf() * TAU
			var dir = Vector2(cos(angle), sin(angle))
			var bullet = RA_BULLET.instantiate()
			bullet.global_position = global_position
			bullet.direction = dir
			bullet.speed = bullet_speed
			get_tree().current_scene.add_child(bullet)
		await get_tree().create_timer(tick_interval).timeout

# ---------- defensive pulse ----------

func _check_defensive_pulse() -> void:
	if _pulse_cooldown_timer > 0.0:
		return
	# don't trigger pulse mid-beam
	if _beam_charging or _beam_active:
		return
	if player == null:
		return

	var dist = global_position.distance_to(player.global_position)
	if dist <= pulse_trigger_range:
		_fire_pulse()

func _fire_pulse() -> void:
	_pulse_cooldown_timer = pulse_cooldown

	var ring = SHOCKWAVE_RING.instantiate()
	ring.global_position = global_position
	ring.max_radius = pulse_radius
	ring.expand_speed = pulse_speed
	ring.damage = pulse_damage
	ring.collision_layer = 2
	ring.collision_mask = 1
	get_tree().current_scene.add_child(ring)

	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(0.5, 0.7, 1.5), 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)

# ---------- helpers ----------

func _face_player() -> void:
	if player == null:
		return
	sprite.flip_h = player.global_position.x < global_position.x

# ---------- cutscene ----------

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not has_triggered:
		Signals.Boss_Fight_Started.emit()
		has_triggered = true
		player = body
		CutsceneManager.trigger_boss_cutscene(self)

func start_fighting() -> void:
	cooldown_timer = 1.0
	state = State.POSITIONING

# ---------- damage / death ----------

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
	tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)

func _spawn_currency() -> void:
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-12, 12), randf_range(-12, 12))

func apply_knockback(force: Vector2) -> void:
	velocity += force * 0

func _on_player_died() -> void:
	if ui != null:
		ui.queue_free()
		ui = null


# -----------------------------------------------------------------------------
# Lingering damage circle. Shows a warning preview first, then begins ticking
# damage, fades out as it ages, and frees itself.
# -----------------------------------------------------------------------------
class _DamageField extends Node2D:
	var radius: float = 55.0
	var lifetime: float = 4.0
	var tick_damage: float = 8.0
	var tick_interval: float = 0.6
	var warn_duration: float = 0.6

	var _warn_timer: float = 0.0
	var _life_timer: float = 0.0
	var _tick_timer: float = 0.0
	var _is_active: bool = false

	const COLOR_WARN: Color = Color(1.0, 0.5, 0.2, 0.35)
	const COLOR_FIELD: Color = Color(0.9, 0.3, 0.1, 0.55)

	func _ready() -> void:
		_warn_timer = warn_duration
		_life_timer = lifetime
		_tick_timer = tick_interval
		queue_redraw()

	func _process(delta: float) -> void:
		if not _is_active:
			# warning phase — visible but not damaging
			_warn_timer -= delta
			if _warn_timer <= 0.0:
				_is_active = true
			queue_redraw()
			return

		# active phase
		_life_timer -= delta
		_tick_timer -= delta

		if _tick_timer <= 0.0:
			_tick_timer = tick_interval
			_apply_tick()

		queue_redraw()

		if _life_timer <= 0.0:
			queue_free()

	func _apply_tick() -> void:
		var players = get_tree().get_nodes_in_group("player")
		if players.is_empty():
			return
		var p = players[0]
		if p.global_position.distance_to(global_position) <= radius:
			if p.has_method("take_damage"):
				p.take_damage(tick_damage)

	func _draw() -> void:
		if not _is_active:
			# warning preview: pulsing translucent circle
			var t = clamp(1.0 - (_warn_timer / warn_duration), 0.0, 1.0)
			var pulse = 0.5 + 0.5 * sin(t * TAU * 3.0)
			var c = COLOR_WARN
			c.a = lerp(0.2, 0.6, pulse)
			draw_circle(Vector2.ZERO, radius, c)
		else:
			# active damage field, fades as it ages
			var alpha_t = clamp(_life_timer / lifetime, 0.0, 1.0)
			var c = Color(COLOR_FIELD.r, COLOR_FIELD.g, COLOR_FIELD.b, COLOR_FIELD.a * alpha_t)
			draw_circle(Vector2.ZERO, radius, c)

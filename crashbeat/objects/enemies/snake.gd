extends CharacterBody2D

# boss identity — read by CutsceneManager automatically
var boss_name: String = "APEP, THE SHADOW OF CHAOS"
var boss_portrait: Texture2D = preload("res://art/ekans.png")

# --- health ---
var max_health: float = 3500.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween
var ui: Node = null
@export var currency_dropped: int = 50

# --- movement & combat properties ---
@export var segment_count: int = 15
@export var segment_spacing: float = 35.0
@export var segment_radius: float = 24.0

var move_speed: float = 30.0
var charge_speed: float = 50.0
var steer_speed: float = 3.0

# --- arena confinement ---
# Captured from the spawn point in _ready (which is the boss room center).
# The boss head is clamped to stay this many units inside the room center on
# each axis. A 2x2 room reaches ~320 from center, so this keeps it just inside
# the walls.
var _arena_center: Vector2 = Vector2.ZERO
@export var arena_half_extent: float = 260.0

var head_contact_damage: float = 5.0
var body_contact_damage: float = 2.0

# --- state ---
enum State { IDLE, CIRCLING, CHARGING, ULTIMATE }
var state: State = State.IDLE
var state_timer: float = 0.0
var has_triggered: bool = false
var player: Node2D = null

# --- attack runtime state ---
var _circle_angle: float = 0.0
var _charge_direction: Vector2 = Vector2.ZERO
var _charges_since_ult: int = 0
var _ult_tick_timer: float = 0.0
var _ult_duration: float = 1.5
var _slither_time: float = 0.0

# --- segment arrays ---
var _path_history: Array[Vector2] = []
var _segment_nodes: Array[Node2D] = []   # StaticBody2D instances via SEGMENT_RELAY
var _segment_colors: Array[Color] = []
var _segment_cooldowns: Array[float] = []
var _head_hitbox: Area2D

# --- preloads ---
const BASIC_BULLET    = preload("res://objects/basic_bullet.tscn")
const SNIPER_BULLET   = preload("res://objects/sniper_bullet.tscn")
const CURRENCY_SCENE  = preload("res://objects/currency.tscn")
# Each segment is a StaticBody2D so the attack hitboxes' body_entered signal sees it.
# Adjust the path if you save segment_relay.gd somewhere other than res://objects/.
const SEGMENT_RELAY   = preload("res://objects/enemies/segment_relay.gd")

@onready var detection: Area2D = $DetectionArea

func _ready() -> void:
	add_to_group("enemies")

	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = 150.0
	detection.body_entered.connect(_on_player_entered)
	Signals.Player_Died.connect(_on_player_died)

	# Lock the arena to the spawn point (room center) so the snake can't roam
	# out of the boss room while chasing the player.
	_arena_center = global_position

	_path_history.append(global_position)

	# Head hitbox — Area2D that deals contact damage to the player (unchanged)
	_head_hitbox = Area2D.new()
	_head_hitbox.collision_layer = 4
	_head_hitbox.collision_mask = 1
	var head_col = CollisionShape2D.new()
	var head_shape = CircleShape2D.new()
	head_shape.radius = segment_radius * 1.3
	head_col.shape = head_shape
	_head_hitbox.add_child(head_col)
	_head_hitbox.body_entered.connect(_on_hitbox_entered.bind(true))
	add_child(_head_hitbox)

	for i in segment_count:
		# --- StaticBody2D (SEGMENT_RELAY) ----------------------------------------
		# StaticBody2D is a real physics body, so the attack hitboxes' body_entered
		# signal fires when a hitbox sweeps over it — exactly like the boss head.
		# SEGMENT_RELAY.new() gives it a take_damage() that forwards to this boss.
		var seg: StaticBody2D = SEGMENT_RELAY.new()
		seg.boss = self
		seg.top_level = true
		seg.add_to_group("enemies")
		# Match the boss CharacterBody2D's own collision layer so the exact same
		# hitbox masks that already detect the head will also detect the segments.
		seg.collision_layer = collision_layer
		seg.collision_mask  = 0   # segment doesn't need to scan for anything itself

		var seg_col := CollisionShape2D.new()
		var seg_shape := CircleShape2D.new()
		seg_shape.radius = segment_radius
		seg_col.shape = seg_shape
		seg.add_child(seg_col)

		# --- Child Area2D ---------------------------------------------------------
		# StaticBody2D has no body_entered signal of its own, so we keep a child
		# Area2D to deal contact damage to the player when they touch a segment.
		var contact := Area2D.new()
		contact.collision_layer = 4
		contact.collision_mask  = 1
		var contact_col := CollisionShape2D.new()
		var contact_shape := CircleShape2D.new()
		contact_shape.radius = segment_radius
		contact_col.shape = contact_shape
		contact.add_child(contact_col)
		contact.body_entered.connect(_on_hitbox_entered.bind(false))
		seg.add_child(contact)   # non-top-level, so it follows seg's position

		add_child(seg)

		_segment_nodes.append(seg)
		_segment_colors.append(_get_default_segment_color(i))
		_segment_cooldowns.append(randf_range(2.0, 6.0))

func _physics_process(delta: float) -> void:
	if _is_dying or player == null:
		return

	match state:
		State.IDLE:
			velocity = Vector2.ZERO
		State.CIRCLING:
			_slither_time += delta
			_process_circling(delta)
			_process_segment_shooting(delta)
			move_and_slide()
		State.CHARGING:
			_slither_time += delta
			_process_charging(delta)
			_process_segment_shooting(delta)
			move_and_slide()
		State.ULTIMATE:
			_process_ultimate(delta)
			move_and_slide()

	if state != State.IDLE:
		_clamp_to_arena()
		_record_path()
		_update_segments()

	queue_redraw()

# Keep the snake head just inside the boss room bounds.
func _clamp_to_arena() -> void:
	global_position = Vector2(
		clampf(global_position.x, _arena_center.x - arena_half_extent, _arena_center.x + arena_half_extent),
		clampf(global_position.y, _arena_center.y - arena_half_extent, _arena_center.y + arena_half_extent)
	)

# ---------- cutscene ----------

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not has_triggered:
		Signals.Boss_Fight_Started.emit()
		has_triggered = true
		player = body
		CutsceneManager.trigger_boss_cutscene(self)

func start_fighting() -> void:
	state = State.CIRCLING
	state_timer = 4.0

# ---------- state: circling ----------

func _process_circling(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:
		_start_charge()
		return

	_circle_angle += delta * 0.8
	var circle_radius = 400.0
	var target_pos = player.global_position + Vector2(cos(_circle_angle), sin(_circle_angle)) * circle_radius
	# Keep the steering target inside the arena so the snake circles within the
	# room instead of grinding against the walls trying to reach an outside point.
	target_pos.x = clampf(target_pos.x, _arena_center.x - arena_half_extent, _arena_center.x + arena_half_extent)
	target_pos.y = clampf(target_pos.y, _arena_center.y - arena_half_extent, _arena_center.y + arena_half_extent)

	var direction_to_target = global_position.direction_to(target_pos)
	var desired_rotation = direction_to_target.angle() + sin(_slither_time * 6.0) * 0.4

	rotation = lerp_angle(rotation, desired_rotation, steer_speed * delta)
	velocity = Vector2(cos(rotation), sin(rotation)) * move_speed

# ---------- state: charging ----------

func _start_charge() -> void:
	state = State.CHARGING
	state_timer = 0.5

	_charge_direction = global_position.direction_to(player.global_position)
	rotation = _charge_direction.angle()

func _process_charging(delta: float) -> void:
	state_timer -= delta
	velocity = _charge_direction * charge_speed

	if state_timer <= 0.0:
		_charges_since_ult += 1
		if _charges_since_ult >= 3:
			_start_ultimate()
		else:
			state = State.CIRCLING
			state_timer = 3.0

# ---------- state: ultimate (bullet hell) ----------

func _start_ultimate() -> void:
	state = State.ULTIMATE
	state_timer = _ult_duration
	_charges_since_ult = 0
	velocity = Vector2.ZERO

	for i in segment_count:
		_segment_colors[i] = Color(1.0, 0.4, 0.0)

func _process_ultimate(delta: float) -> void:
	state_timer -= delta
	_ult_tick_timer -= delta

	rotation = lerp_angle(rotation, global_position.direction_to(player.global_position).angle(), steer_speed * delta)

	if _ult_tick_timer <= 0.0:
		_ult_tick_timer = 0.15

		var s_bullet = SNIPER_BULLET.instantiate()
		s_bullet.global_position = global_position
		s_bullet.direction = global_position.direction_to(player.global_position)
		s_bullet.speed = 300.0
		get_tree().current_scene.add_child(s_bullet)

		for i in segment_count:
			if randf() < 0.3:
				var bullet = BASIC_BULLET.instantiate()
				bullet.global_position = _segment_nodes[i].global_position
				var random_angle = randf() * TAU
				bullet.direction = Vector2(cos(random_angle), sin(random_angle))
				bullet.speed = 120.0
				get_tree().current_scene.add_child(bullet)

	if state_timer <= 0.0:
		state = State.CIRCLING
		state_timer = 3.0
		for i in segment_count:
			_segment_colors[i] = _get_default_segment_color(i)

# ---------- passive segment shooting ----------

func _process_segment_shooting(delta: float) -> void:
	var windup_duration = 0.8

	for i in segment_count:
		_segment_cooldowns[i] -= delta

		if _segment_cooldowns[i] <= 0.0:
			_fire_segment_bullet(i)
			_segment_cooldowns[i] = randf_range(3.0, 7.0)
			_segment_colors[i] = _get_default_segment_color(i)

		elif _segment_cooldowns[i] <= windup_duration:
			var t = 1.0 - (_segment_cooldowns[i] / windup_duration)
			_segment_colors[i] = _get_default_segment_color(i).lerp(Color.RED, t)

func _fire_segment_bullet(index: int) -> void:
	var segment_pos = _segment_nodes[index].global_position
	var dir = segment_pos.direction_to(player.global_position)

	var bullet = BASIC_BULLET.instantiate()
	bullet.global_position = segment_pos
	bullet.direction = dir
	bullet.speed = 200.0
	get_tree().current_scene.add_child(bullet)

# ---------- path & positioning ----------

func _record_path() -> void:
	if global_position.distance_to(_path_history[0]) > 2.0:
		_path_history.push_front(global_position)
		if _path_history.size() > 500:
			_path_history.pop_back()

func _update_segments() -> void:
	var history_idx: int = 0
	var distance_accumulated: float = 0.0

	for i in segment_count:
		var target_distance = (i + 1) * segment_spacing
		var placed = false

		while history_idx < _path_history.size() - 1:
			var point_a = _path_history[history_idx]
			var point_b = _path_history[history_idx + 1]
			var dist_between = point_a.distance_to(point_b)

			if distance_accumulated + dist_between >= target_distance:
				var remainder = target_distance - distance_accumulated
				var t = remainder / dist_between
				_segment_nodes[i].global_position = point_a.lerp(point_b, t)
				placed = true
				break

			distance_accumulated += dist_between
			history_idx += 1

		if not placed and _path_history.size() > 0:
			_segment_nodes[i].global_position = _path_history.back()

# ---------- hit detection (boss damages player on contact) ----------

func _on_hitbox_entered(body: Node2D, is_head: bool) -> void:
	if _is_dying: return
	if body.is_in_group("player") and body.has_method("take_damage"):
		var damage = head_contact_damage if is_head else body_contact_damage
		body.take_damage(damage)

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
	self_modulate = Color(1, 0.3, 0.3, 1)
	_hit_tween.tween_property(self, "self_modulate", Color(1, 1, 1, 1), 0.2)

func _die() -> void:
	if _is_dying:
		return
	_is_dying = true
	Signals.Boss_Defeated.emit(self, global_position)
	Signals.Boss_Fight_Ended.emit()

	collision_layer = 0
	collision_mask = 0
	_head_hitbox.collision_layer = 0
	_head_hitbox.collision_mask = 0
	for seg in _segment_nodes:
		seg.collision_layer = 0
		seg.collision_mask = 0
		for child in seg.get_children():
			if child is Area2D:
				child.collision_layer = 0
				child.collision_mask = 0

	call_deferred("_spawn_currency")

	if ui != null:
		ui.hide_healthbar()

	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.6)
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

# ---------- visuals & helpers ----------

func _get_default_segment_color(index: int) -> Color:
	var shade = lerp(0.4, 0.1, float(index) / segment_count)
	return Color(shade, shade, shade)

func _draw() -> void:
	for i in range(_segment_nodes.size() - 1, -1, -1):
		var segment = _segment_nodes[i]
		var local_pos = to_local(segment.global_position)
		draw_circle(local_pos, segment_radius, _segment_colors[i])

		if _segment_colors[i] == Color.RED or state == State.ULTIMATE:
			draw_circle(local_pos, segment_radius * 0.4, Color(1.0, 0.8, 0.2))

	var head_color = Color(0.8, 0.2, 0.2) if state == State.CHARGING else Color(0.6, 0.1, 0.4)
	draw_circle(Vector2.ZERO, segment_radius * 1.3, head_color)

	draw_circle(Vector2(segment_radius * 0.6, -segment_radius * 0.5), 6.0, Color.YELLOW)
	draw_circle(Vector2(segment_radius * 0.6, segment_radius * 0.5), 6.0, Color.YELLOW)

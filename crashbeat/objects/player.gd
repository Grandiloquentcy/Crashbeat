extends CharacterBody2D

var max_health: float = 100.0
var current_health: float = max_health
var is_dead: bool = false
var melee_cooldown: float = 0.0

var sword_cooldown: float = 1.0
var spear_cooldown: float = 1.5
var can_attack: bool = true

var sword_cooldown_remaining: float = 0.0
var spear_cooldown_remaining: float = 0.0

var combo_timer: float = 10.0
var combo_timer_ref: SceneTreeTimer = null
var combo_on_beat: bool = false
const E_COMBO_SEQ = ["left_click", "right_click", "left_click"]
const R_COMBO_SEQ = ["right_click", "left_click", "right_click"]
const Q_COMBO_SEQ = ["left_click", "right_click", "left_click", "right_click", "left_click", "right_click", "left_click"]
var combo_seq_input: Array = []

var combo_time_remaining: float = 0.0

var dash_speed = PlayerStats.dash_speed
var dash_duration = PlayerStats.dash_duration
var dash_cooldown = PlayerStats.dash_cooldown

var bashed_enemies: Array = []
var extra_invincibility_timer: float = 0.0
var _debug_chariot_notified: bool = false

var is_dashing: bool = false
var is_invincible: bool = false
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_direction: Vector2 = Vector2.ZERO

# ── Apophis venom tracking ────────────────────────────────────────────────────
# Maps enemy Node -> stack count. Cleared on off-beat miss.
var _apophis_stacks: Dictionary = {}

@onready var weapon_slash  = preload("res://objects/weapon_slash.tscn")
@onready var boomerang_scene = preload("res://objects/boomerang.tscn")
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var ghost_sprite: Sprite2D   = %GhostSprite

var _overhead_layer: TileMapLayer = null

func _ready():
	Signals.Attack_Success.connect(attack_success)
	Signals.Attack_Failure.connect(attack_failure)
	Signals.Combo_Initiated.connect(on_combo_init)
	$HitBox.area_entered.connect(_on_hitbox_area_entered)

	max_health = PlayerStats.max_health
	current_health = PlayerStats.current_health
	PlayerStats.stats_changed.connect(_on_stats_changed)
	Signals.Player_Damaged.emit(current_health, max_health)

	var overhead_nodes = get_tree().get_nodes_in_group("overhead_tiles")
	if overhead_nodes.size() > 0:
		_overhead_layer = overhead_nodes[0] as TileMapLayer

	sprite.play("idle")

func _on_stats_changed() -> void:
	max_health = PlayerStats.max_health
	current_health = PlayerStats.current_health
	dash_speed = PlayerStats.dash_speed
	dash_duration = PlayerStats.dash_duration
	dash_cooldown = PlayerStats.dash_cooldown
	sword_cooldown = PlayerStats.sword_cooldown
	spear_cooldown = PlayerStats.spear_cooldown

	if PlayerStats.has_kings_chariot and not _debug_chariot_notified:
		_debug_chariot_notified = true

	Signals.Player_Damaged.emit(current_health, max_health)

func _physics_process(delta):
	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	melee_cooldown = maxf(melee_cooldown - delta, 0.0)
	sword_cooldown_remaining = maxf(sword_cooldown_remaining - delta, 0.0)
	spear_cooldown_remaining = maxf(spear_cooldown_remaining - delta, 0.0)
	combo_time_remaining = maxf(combo_time_remaining - delta, 0.0)

	if extra_invincibility_timer > 0.0:
		extra_invincibility_timer -= delta
		if extra_invincibility_timer <= 0.0 and not is_dashing:
			_stop_invincibility()

	if is_dashing:
		dash_timer -= delta
		velocity = dash_direction * dash_speed
		move_and_slide()

		if PlayerStats.has_kings_chariot:
			_check_chariot_collisions()

		if dash_timer <= 0.0:
			_end_dash()
	else:
		var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		velocity = direction * PlayerStats.move_speed
		move_and_slide()

	if velocity.x < 0:
		sprite.flip_h = true
	elif velocity.x > 0:
		sprite.flip_h = false
	ghost_sprite.flip_h = sprite.flip_h

	_update_animation()
	_update_ghost_visibility()
	_update_overhead_shader_uniform()

func _update_animation() -> void:
	if is_dashing:
		return
	if velocity.length() > 0.1:
		if sprite.animation != "walk":
			sprite.play("walk")
	else:
		if sprite.animation != "idle":
			sprite.play("idle")

# ── Chariot ───────────────────────────────────────────────────────────────────

func _check_chariot_collisions() -> void:
	var space = get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var shape  = $CollisionShape2D.shape
	query.shape          = shape
	query.transform      = $CollisionShape2D.global_transform
	query.collision_mask = 2
	query.exclude        = [self]
	var results = space.intersect_shape(query, 10)
	for result in results:
		var body = result["collider"]
		if body != null and body.is_in_group("enemies"):
			_attempt_bash(body)

func _attempt_bash(enemy: Node2D):
	if not bashed_enemies.has(enemy):
		if is_invincible:
			_do_chariot_bash(enemy)

func _do_chariot_bash(enemy: Node2D) -> void:
	bashed_enemies.append(enemy)
	enemy.set_meta("last_kill_source", "chariot_bash")
	enemy.set_meta("last_attacker_position", global_position)
	if enemy.has_method("take_damage"):
		enemy.take_damage(PlayerStats.chariot_bash_damage * StyleMeter.get_damage_multiplier())
	if enemy.has_method("apply_knockback"):
		enemy.apply_knockback(dash_direction * PlayerStats.chariot_knockback_force)
	extra_invincibility_timer = PlayerStats.chariot_invincibility_bonus
	_start_invincibility()

# ── Dash ──────────────────────────────────────────────────────────────────────

func _try_dash(on_beat: bool) -> void:
	if is_dashing or dash_cooldown_timer > 0.0:
		return
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction == Vector2.ZERO:
		direction = Vector2(-1, 0) if sprite.flip_h else Vector2(1, 0)

	is_dashing = true
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	dash_direction = direction.normalized()
	bashed_enemies.clear()

	if on_beat:
		_start_invincibility()

func _end_dash() -> void:
	is_dashing = false
	if extra_invincibility_timer <= 0.0:
		_stop_invincibility()

func _start_invincibility() -> void:
	is_invincible = true
	sprite.modulate = Color(1.5, 1.5, 0.3)
	ghost_sprite.visible = false

func _stop_invincibility() -> void:
	is_invincible = false
	sprite.modulate = Color(1.0, 1.0, 1.0)

# ── Burn helper (shared by Burning Blade and Eye of Ra) ───────────────────────

func _try_apply_burn(enemy: Node2D) -> void:
	if enemy.has_method("apply_burn"):
		enemy.apply_burn(PlayerStats.burning_blade_dot_damage, PlayerStats.burning_blade_stackable)

# ── Apophis venom ─────────────────────────────────────────────────────────────

func _apophis_add_stack(enemy: Node2D) -> void:
	if not is_instance_valid(enemy):
		return
	if not _apophis_stacks.has(enemy):
		_apophis_stacks[enemy] = 0
	_apophis_stacks[enemy] += 1
	if _apophis_stacks[enemy] >= PlayerStats.apophis_stacks_required:
		_apophis_burst(enemy)

func _apophis_burst(enemy: Node2D) -> void:
	_apophis_stacks.erase(enemy)
	if is_instance_valid(enemy) and enemy.has_method("take_damage"):
		enemy.take_damage(PlayerStats.apophis_venom_burst_damage * StyleMeter.get_damage_multiplier())

func _apophis_reset_all_stacks() -> void:
	_apophis_stacks.clear()

# ── Attack success ────────────────────────────────────────────────────────────

func attack_success(attack_key: String):
	if attack_key == "e" or attack_key == "r" or attack_key == "q":
		combo_on_beat = true
	elif attack_key == "left_click":
		if PlayerStats.combo_mode:
			combo_input("left_click", true)
		else:
			if not can_attack: return
			if sword_cooldown > PlayerStats.sword_cooldown:
				sword_cooldown -= 0.5
			# Eye of Ra: boost on-beat sword damage and maybe burn
			var sword_dmg = PlayerStats.sword_damage_success
			if PlayerStats.eye_of_ra_active:
				sword_dmg *= (1.0 + PlayerStats.eye_of_ra_damage_bonus)
			# Jackal's Edge: further multiply on-beat damage
			if PlayerStats.jackals_edge_active:
				sword_dmg *= PlayerStats.jackals_edge_multiplier
			spawn_slash(sword_dmg, true)
	elif attack_key == "right_click":
		if PlayerStats.combo_mode:
			combo_input("right_click", true)
		else:
			if not can_attack: return
			if spear_cooldown > PlayerStats.spear_cooldown:
				spear_cooldown -= 0.5
			# Jackal's Edge applies to spear too (on-beat)
			var spear_dmg = PlayerStats.spear_damage_success
			if PlayerStats.jackals_edge_active:
				spear_dmg *= PlayerStats.jackals_edge_multiplier
			spawn_spear(spear_dmg, true)
	elif attack_key == "dash":
		_try_dash(true)

# ── Attack failure ────────────────────────────────────────────────────────────

func attack_failure(attack_key: String):
	if PlayerStats.has_queens_gambit:
		_apply_queens_penalty()

	# Apophis: any off-beat miss wipes all stacks
	if PlayerStats.has_curse_of_apophis:
		if attack_key == "left_click" or attack_key == "right_click":
			_apophis_reset_all_stacks()

	if attack_key == "left_click" or attack_key == "right_click" or attack_key == "dash":
		StyleMeter.on_attack_missed()

	if attack_key == "e" or attack_key == "r" or attack_key == "q":
		combo_on_beat = false
	elif attack_key == "left_click":
		if PlayerStats.combo_mode:
			combo_input("left_click", false)
		else:
			if not can_attack: return
			sword_cooldown = min(sword_cooldown + 0.5, PlayerStats.sword_cooldown_max)
			# The Hunger does not apply to off-beat sword (only to failure hits as configured)
			var sword_fail_dmg = PlayerStats.sword_damage_failure
			if PlayerStats.the_hunger_active:
				sword_fail_dmg *= PlayerStats.hunger_offbeat_multiplier
			spawn_slash(sword_fail_dmg, false)
	elif attack_key == "right_click":
		if PlayerStats.combo_mode:
			combo_input("right_click", false)
		else:
			if not can_attack: return
			spear_cooldown = min(spear_cooldown + 0.5, PlayerStats.spear_cooldown_max)
			var spear_fail_dmg = PlayerStats.spear_damage_failure
			if PlayerStats.the_hunger_active:
				spear_fail_dmg *= PlayerStats.hunger_offbeat_multiplier
			spawn_spear(spear_fail_dmg, false)
	elif attack_key == "dash":
		_try_dash(false)

func _apply_queens_penalty() -> void:
	current_health -= PlayerStats.queens_gambit_penalty_amount
	current_health = maxf(current_health, 0.0)
	PlayerStats.current_health = current_health
	Signals.Player_Damaged.emit(current_health, max_health)
	if current_health <= 0 and not is_dead:
		is_dead = true
		Signals.Player_Died.emit()

func heal(amount: float) -> void:
	if is_dead: return
	current_health += amount
	current_health = minf(current_health, max_health)
	PlayerStats.current_health = current_health
	Signals.Player_Damaged.emit(current_health, max_health)

# ── Combo init / timeout ──────────────────────────────────────────────────────

func on_combo_init(combo_type: String):
	if combo_timer_ref != null:
		combo_timer_ref.timeout.disconnect(_on_combo_timeout)

	PlayerStats.combo_mode = true
	PlayerStats.active_combo = combo_type
	combo_seq_input = []
	combo_on_beat = false
	can_attack = true
	combo_time_remaining = combo_timer
	melee_cooldown = 0.0
	Signals.Reset_Already_Pressed.emit()

	combo_timer_ref = get_tree().create_timer(combo_timer)
	combo_timer_ref.timeout.connect(_on_combo_timeout)

func _on_combo_timeout():
	combo_timer_ref = null
	if PlayerStats.combo_mode:
		StyleMeter.on_combo_broken()
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = []
		Signals.Combo_Ended.emit()

# ── Spawn helpers ─────────────────────────────────────────────────────────────

# Called by weapon_slash after a hit lands, so we can apply per-hit effects.
# weapon_slash.gd should call: attacker.on_hit_landed(enemy, on_beat) if attacker has method.
func on_hit_landed(enemy: Node2D, on_beat: bool) -> void:
	# Burning Blade — always on any hit
	if PlayerStats.has_burning_blade:
		_try_apply_burn(enemy)

	# Eye of Ra — burn chance on on-beat hits only
	if PlayerStats.eye_of_ra_active and on_beat:
		if randf() <= PlayerStats.eye_of_ra_burn_chance:
			_try_apply_burn(enemy)

	# Curse of Apophis — stack venom on on-beat hits only
	if PlayerStats.has_curse_of_apophis and on_beat:
		_apophis_add_stack(enemy)

	# Queen's Gambit heal on any hit
	if PlayerStats.has_queens_gambit:
		heal(PlayerStats.queens_gambit_heal_amount)

func spawn_slash(damage: float, on_beat: bool):
	if not can_attack: return
	can_attack = false
	var slash = weapon_slash.instantiate()
	slash.slash_type = "short"
	slash.damage = damage * StyleMeter.get_damage_multiplier()
	slash.on_beat = on_beat
	slash.scale *= PlayerStats.sword_size_scale   # Obsidian Khopesh size
	add_child(slash)
	slash.position = Vector2(0, 0)
	await get_tree().create_timer(AudioConductor.beat_interval * 0.5).timeout
	Signals.Reset_Already_Pressed.emit()
	can_attack = true

func spawn_spear(damage: float, on_beat: bool):
	if not can_attack: return
	can_attack = false
	var spear = weapon_slash.instantiate()
	spear.slash_type = "long"
	spear.damage = damage * StyleMeter.get_damage_multiplier()
	spear.on_beat = on_beat
	add_child(spear)
	spear.position = Vector2(0, 0)
	await get_tree().create_timer(AudioConductor.beat_interval * 0.5).timeout
	Signals.Reset_Already_Pressed.emit()
	can_attack = true

func spawn_e_combo(damage: float):
	var e_combo = weapon_slash.instantiate()
	e_combo.slash_type = "e_combo"
	e_combo.damage = damage * StyleMeter.get_damage_multiplier()
	e_combo.on_beat = true
	add_child(e_combo)
	e_combo.position = Vector2(0, 0)

func spawn_r_combo(damage: float):
	var boomerang = boomerang_scene.instantiate()
	boomerang.damage = damage * StyleMeter.get_damage_multiplier()
	boomerang.on_beat = true
	get_parent().add_child(boomerang)
	boomerang.global_position = global_position

func spawn_q_combo(damage: float):
	var q_combo = weapon_slash.instantiate()
	q_combo.slash_type = "big_upslash"
	q_combo.damage = damage * StyleMeter.get_damage_multiplier()
	q_combo.on_beat = true
	add_child(q_combo)
	q_combo.position = Vector2(0, 0)

# ── Combo input handling ──────────────────────────────────────────────────────

func combo_input(attack_key: String, on_beat: bool):
	if not PlayerStats.combo_mode: return
	if not on_beat:
		StyleMeter.on_combo_broken()
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = []
		Signals.Combo_Ended.emit()
		return

	var active_seq: Array
	if PlayerStats.active_combo == "e":   active_seq = E_COMBO_SEQ
	elif PlayerStats.active_combo == "r": active_seq = R_COMBO_SEQ
	elif PlayerStats.active_combo == "q": active_seq = Q_COMBO_SEQ

	if combo_seq_input.size() >= active_seq.size(): return

	combo_seq_input.append(attack_key)
	var latest_i = combo_seq_input.size() - 1

	if combo_seq_input[latest_i] != active_seq[latest_i]:
		StyleMeter.on_combo_broken()
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = []
		Signals.Combo_Ended.emit()
		return

	StyleMeter.add_combo_step()

	var damage: float = PlayerStats.sword_damage_success
	match latest_i:
		0, 1:
			can_attack = true
			if PlayerStats.active_combo == "e":   spawn_slash(damage, true)
			elif PlayerStats.active_combo == "r": spawn_spear(damage, true)
		2:
			can_attack = true
			if PlayerStats.active_combo == "e":
				spawn_slash(damage, true)
				await Signals.Attack_Finished
				combo_attack("e")
			elif PlayerStats.active_combo == "r":
				spawn_spear(damage, true)
				await Signals.Attack_Finished
				combo_attack("r")
			if PlayerStats.active_combo == "e" or PlayerStats.active_combo == "r":
				_reset_combo_state(false)
		3:
			can_attack = true
			combo_attack("r")
		4, 5:
			can_attack = true
			spawn_slash(damage, true)
		6:
			can_attack = true
			spawn_slash(damage, true)
			await Signals.Attack_Finished
			combo_attack("q")
			_reset_combo_state(true)

func _reset_combo_state(is_ultimate: bool = false):
	if is_ultimate:
		StyleMeter.award_ultimate()
	else:
		StyleMeter.award_combo_finish()
	PlayerStats.combo_mode = false
	PlayerStats.active_combo = ""
	combo_seq_input = []
	Signals.Combo_Ended.emit()

func combo_attack(combo_key: String):
	var damage: float = PlayerStats.combo_e_damage if combo_on_beat else PlayerStats.combo_e_damage * 0.3
	if combo_key == "e":   spawn_e_combo(PlayerStats.combo_e_damage)
	elif combo_key == "r": spawn_r_combo(PlayerStats.combo_r_damage)
	elif combo_key == "q": spawn_q_combo(PlayerStats.combo_q_damage)

# ── Take damage / death (Osiris Reborn hook lives here) ───────────────────────

func take_damage(amount: float) -> void:
	if is_dead: return
	if is_invincible:
		Signals.Player_Dodged.emit()
		return

	# Flat damage reduction (Scarab Shell + Mummy's Wraps stack additively)
	amount = maxf(amount - PlayerStats.flat_damage_reduction, 0.0)

	current_health -= amount
	current_health = maxf(current_health, 0.0)
	PlayerStats.current_health = current_health
	Signals.Player_Damaged.emit(current_health, max_health)
	StyleMeter.on_player_damaged()

	if current_health <= 0:
		# Osiris Reborn — intercept death once
		if PlayerStats.has_osiris_reborn and PlayerStats.osiris_revive_available:
			PlayerStats.osiris_revive_available = false
			current_health = PlayerStats.max_health * PlayerStats.osiris_revive_hp_percent
			PlayerStats.current_health = current_health
			Signals.Player_Damaged.emit(current_health, max_health)
			# Brief invincibility so the player isn't immediately killed again
			extra_invincibility_timer = 1.5
			_start_invincibility()
			return
		is_dead = true
		Signals.Player_Died.emit()

func _on_hitbox_area_entered(area: Area2D) -> void:
	var parent = area.get_parent()
	if parent.is_in_group("enemies") and parent.get("melee_damage") != null and melee_cooldown <= 0:
		take_damage(parent.melee_damage)
		melee_cooldown = 1.0

# ── Visibility / shader helpers ───────────────────────────────────────────────

func _update_ghost_visibility() -> void:
	if is_invincible:
		ghost_sprite.visible = false
		return
	if _overhead_layer == null:
		ghost_sprite.visible = false
		return
	var map_pos: Vector2i = _overhead_layer.local_to_map(
		_overhead_layer.to_local(global_position)
	)
	ghost_sprite.visible = _overhead_layer.get_cell_source_id(map_pos) != -1

func _update_overhead_shader_uniform() -> void:
	RenderingServer.global_shader_parameter_set("player_pos", global_position)

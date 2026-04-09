extends CharacterBody2D

var max_health: float = 100.0
var current_health: float = max_health
var is_dead: bool = false
var melee_cooldown: float = 0.0

# weapon cooldowns, read from PlayerStats
var sword_cooldown: float = 1.0
var spear_cooldown: float = 1.5
var can_attack: bool = true

var sword_cooldown_remaining: float = 0.0
var spear_cooldown_remaining: float = 0.0

var combo_timer: float = 10.0 
var combo_on_beat: bool = false 
const E_COMBO_SEQ = ["left_click", "right_click", "left_click"] 
const R_COMBO_SEQ = ["right_click", "left_click", "right_click"] 
const Q_COMBO_SEQ = ["left_click", "right_click", "left_click", "right_click", "left_click", "right_click", "left_click"]
var combo_seq_input: Array = [] 

var combo_time_remaining: float = 0.0

# dash settings
var dash_speed = PlayerStats.dash_speed
var dash_duration = PlayerStats.dash_duration
var dash_cooldown = PlayerStats.dash_cooldown

# --- KING'S CHARIOT VARIABLES ---
var bashed_enemies: Array = [] 
var extra_invincibility_timer: float = 0.0 
# We use this to prevent console spam while still debugging
var _debug_chariot_notified: bool = false

# dash state
var is_dashing: bool = false
var is_invincible: bool = false   
var dash_timer: float = 0.0       
var dash_cooldown_timer: float = 0.0  
var dash_direction: Vector2 = Vector2.ZERO

@onready var weapon_slash = preload("res://objects/weapon_slash.tscn")
@onready var boomerang_scene = preload("res://objects/boomerang.tscn")
@onready var sprite = $Sprite/%CrashbeatCharacter1
@onready var ghost_sprite: Sprite2D = %GhostSprite

var _overhead_layer: TileMapLayer = null

func _ready():
	Signals.Attack_Success.connect(attack_success)
	Signals.Attack_Failure.connect(attack_failure)
	Signals.Combo_Initiated.connect(on_combo_init)
	$HitBox.area_entered.connect(_on_hitbox_area_entered)
	
	max_health = PlayerStats.max_health
	current_health = max_health
	PlayerStats.stats_changed.connect(_on_stats_changed)
	Signals.Player_Damaged.emit(current_health, max_health)
	
	var overhead_nodes = get_tree().get_nodes_in_group("overhead_tiles")
	if overhead_nodes.size() > 0:
		_overhead_layer = overhead_nodes[0] as TileMapLayer
	
	print("PLAYER READY. Chariot Upgrade Status: ", PlayerStats.has_kings_chariot)

func _on_stats_changed() -> void:
	max_health = PlayerStats.max_health
	current_health = PlayerStats.current_health 
	dash_speed = PlayerStats.dash_speed
	dash_duration = PlayerStats.dash_duration
	dash_cooldown = PlayerStats.dash_cooldown
	sword_cooldown = PlayerStats.sword_cooldown
	spear_cooldown = PlayerStats.spear_cooldown
	
	# Force refresh check for King's Chariot
	if PlayerStats.has_kings_chariot and not _debug_chariot_notified:
		print("PLAYER SCRIPT: King's Chariot upgrade detected and active!")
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
		
		# Important: move_and_slide returns true if a collision occurred
		move_and_slide() 
		
		# We check for the upgrade directly from PlayerStats to be safe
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
	_update_ghost_visibility()

func _check_chariot_collisions() -> void:
	var space = get_world_2d().direct_space_state

	var query = PhysicsShapeQueryParameters2D.new()
	
	# Use the player's own collision shape, expanded slightly for forgiveness
	var shape = $CollisionShape2D.shape  # adjust node path if needed
	query.shape = shape
	query.transform = $CollisionShape2D.global_transform
	query.collision_mask = 2  # ← SET THIS to whichever layer your enemies live on
	query.exclude = [self]    # don't detect ourselves

	var results = space.intersect_shape(query, 10)  # max 10 hits

	for result in results:
		var body = result["collider"]
		if body != null and body.is_in_group("enemies"):
			print("DIRECT SCAN HIT: ", body.name)
			_attempt_bash(body)

func _attempt_bash(enemy: Node2D):
	if not bashed_enemies.has(enemy):
		# PRINT A: Did we touch them?
		print("CONTACT WITH: ", enemy.name, " | Invincible: ", is_invincible)
		
		if is_invincible:
			_do_chariot_bash(enemy)
		else:
			# PRINT B: This prints if you hit them but weren't on-beat
			print("BASH FAILED: Dash was off-beat (Not Invincible)")

func _do_chariot_bash(enemy: Node2D) -> void:
	print("!!! KINGS CHARIOT BASH: ", enemy.name, " !!!")
	bashed_enemies.append(enemy)
	
	if enemy.has_method("take_damage"):
		enemy.take_damage(PlayerStats.chariot_bash_damage)
	
	if enemy.has_method("apply_knockback"):
		enemy.apply_knockback(dash_direction * PlayerStats.chariot_knockback_force)
	
	extra_invincibility_timer = PlayerStats.chariot_invincibility_bonus
	_start_invincibility()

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
			spawn_slash(PlayerStats.sword_damage_success, true)
	elif attack_key == "right_click":
		if PlayerStats.combo_mode:
			combo_input("right_click", true)
		else:
			if not can_attack: return
			if spear_cooldown > PlayerStats.spear_cooldown:
				spear_cooldown -= 0.5 
			spawn_spear(PlayerStats.spear_damage_success, true)
	elif attack_key == "dash":
		_try_dash(true)

func attack_failure(attack_key: String):
	if PlayerStats.has_queens_gambit:
		_apply_queens_penalty()
	if attack_key == "e" or attack_key == "r" or attack_key == "q":
		combo_on_beat = false 
	elif attack_key == "left_click":
		if PlayerStats.combo_mode:
			combo_input("left_click", false)
		else:
			if not can_attack: return
			sword_cooldown = min(sword_cooldown + 0.5, PlayerStats.sword_cooldown_max) 
			spawn_slash(PlayerStats.sword_damage_failure, false)
	elif attack_key == "right_click":
		if PlayerStats.combo_mode:
			combo_input("right_click", false)
		else:
			if not can_attack: return
			spear_cooldown = min(spear_cooldown + 0.5, PlayerStats.spear_cooldown_max) 
			spawn_spear(PlayerStats.spear_damage_failure, false)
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

func on_combo_init(combo_type: String):
	PlayerStats.combo_mode = true
	PlayerStats.active_combo = combo_type
	combo_seq_input = []
	combo_on_beat = false 
	can_attack = true
	combo_time_remaining = combo_timer
	melee_cooldown = 0.0
	Signals.Reset_Already_Pressed.emit() 
	await get_tree().create_timer(combo_timer).timeout 
	if PlayerStats.combo_mode:
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = []
		Signals.Combo_Ended.emit()

func spawn_slash(damage: float, on_beat: bool):
	if not can_attack: return
	can_attack = false
	if not on_beat and not PlayerStats.combo_mode:
		sword_cooldown_remaining = sword_cooldown
	var slash = weapon_slash.instantiate()
	slash.slash_type = "short"
	slash.damage = damage 
	add_child(slash) 
	slash.position = Vector2(0, 0)
	if not on_beat and not PlayerStats.combo_mode:
		await get_tree().create_timer(sword_cooldown).timeout 
	Signals.Reset_Already_Pressed.emit()
	can_attack = true

func spawn_spear(damage: float, on_beat: bool):
	if not can_attack: return
	can_attack = false
	if not on_beat and not PlayerStats.combo_mode:
		spear_cooldown_remaining = spear_cooldown
	var spear = weapon_slash.instantiate()
	spear.slash_type = "long"
	spear.damage = damage
	add_child(spear)
	spear.position = Vector2(0, 0)
	if not on_beat and not PlayerStats.combo_mode:
		await get_tree().create_timer(spear_cooldown).timeout
	Signals.Reset_Already_Pressed.emit()
	can_attack = true

func spawn_e_combo(damage: float):
	var e_combo = weapon_slash.instantiate()
	e_combo.slash_type = "e_combo"
	e_combo.damage = damage
	add_child(e_combo)
	e_combo.position = Vector2(0, 0)
	
func spawn_r_combo(damage: float):
	var boomerang = boomerang_scene.instantiate()
	boomerang.damage = damage
	get_parent().add_child(boomerang)
	boomerang.global_position = global_position
	
func spawn_q_combo(damage: float):
	var q_combo = weapon_slash.instantiate()
	q_combo.slash_type = "big_upslash"
	q_combo.damage = damage
	add_child(q_combo)
	q_combo.position = Vector2(0, 0)
	
func combo_input(attack_key: String, on_beat: bool):
	if not PlayerStats.combo_mode: return
	if not on_beat: 
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = []
		Signals.Combo_Ended.emit()
		return
	
	var active_seq: Array
	if PlayerStats.active_combo == "e": active_seq = E_COMBO_SEQ
	elif PlayerStats.active_combo == "r": active_seq = R_COMBO_SEQ
	elif PlayerStats.active_combo == "q": active_seq = Q_COMBO_SEQ
	
	if combo_seq_input.size() >= active_seq.size(): return
		
	combo_seq_input.append(attack_key)
	var latest_i = combo_seq_input.size() - 1 
	
	if combo_seq_input[latest_i] != active_seq[latest_i]:
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = []
		Signals.Combo_Ended.emit()
		return
	
	var damage: float = PlayerStats.sword_damage_success 
	match latest_i:
		0, 1:
			can_attack = true
			if PlayerStats.active_combo == "e": spawn_slash(damage, true)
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
				_reset_combo_state()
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
			_reset_combo_state()

func _reset_combo_state():
	PlayerStats.combo_mode = false
	PlayerStats.active_combo = ""
	combo_seq_input = []
	Signals.Combo_Ended.emit()

func combo_attack(combo_key: String):
	var damage: float = PlayerStats.combo_e_damage if combo_on_beat else PlayerStats.combo_e_damage * 0.3
	if combo_key == "e": spawn_e_combo(PlayerStats.combo_e_damage)
	elif combo_key == "r": spawn_r_combo(PlayerStats.combo_r_damage)
	elif combo_key == "q": spawn_q_combo(PlayerStats.combo_q_damage)

func take_damage(amount: float) -> void:
	if is_dead or is_invincible: return
	current_health -= amount
	current_health = maxf(current_health, 0.0)
	PlayerStats.current_health = current_health 
	Signals.Player_Damaged.emit(current_health, max_health)
	if current_health <= 0:
		is_dead = true
		Signals.Player_Died.emit()

func _on_hitbox_area_entered(area: Area2D) -> void:
	var parent = area.get_parent()
	if parent.is_in_group("enemies") and parent.get("melee_damage") != null and melee_cooldown <= 0:
		take_damage(parent.melee_damage)
		melee_cooldown = 1.0

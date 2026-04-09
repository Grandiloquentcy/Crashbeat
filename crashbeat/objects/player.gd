extends CharacterBody2D

var max_health: float = 100.0
var current_health: float = max_health
var is_dead: bool = false
var melee_cooldown: float = 0.0

# weapon cooldowns, read from PlayerStats
var sword_cooldown: float = 1.0
var spear_cooldown: float = 1.5
var can_attack: bool = true

# keeps track of how much of weapon cooldown is left (for ui cooldown bar)
var sword_cooldown_remaining: float = 0.0
var spear_cooldown_remaining: float = 0.0

var combo_timer: float = 10.0 # how long player has to complete combo after pressing e
var combo_timer_ref: SceneTreeTimer = null
var combo_on_beat: bool = false # tracks whether a combo press was on beat
const E_COMBO_SEQ = ["left_click", "right_click", "left_click"] # sequence to complete e combo
const R_COMBO_SEQ = ["right_click", "left_click", "right_click"] # sequence to complete r combo
const Q_COMBO_SEQ = ["left_click", "right_click", "left_click", "right_click", "left_click", "right_click", "left_click"]
var combo_seq_input: Array = [] # empty array to keep track of keys already pressed towards given combo attack 

# keeps track of how much time remaining for user to input combo (for ui combo indicator)
var combo_time_remaining: float = 0.0

# dash settings — read from PlayerStats
var dash_speed: float = 1200.0    # how fast the dash travels
var dash_duration: float = 0.15   # how long the dash lasts in seconds
var dash_cooldown: float = 0.5    # minimum time between dashes

# dash state
var is_dashing: bool = false
var is_invincible: bool = false   # true during a successful on-beat dash
var dash_timer: float = 0.0       # counts down during dash
var dash_cooldown_timer: float = 0.0  # counts down between dashes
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
	# read starting values from PlayerStats
	max_health = PlayerStats.max_health
	current_health = max_health
	PlayerStats.stats_changed.connect(_on_stats_changed)
	Signals.Player_Damaged.emit(current_health, max_health)
	var overhead_nodes = get_tree().get_nodes_in_group("overhead_tiles")
	if overhead_nodes.size() > 0:
		_overhead_layer = overhead_nodes[0] as TileMapLayer

func _on_stats_changed() -> void:
	max_health = PlayerStats.max_health
	current_health = PlayerStats.current_health  # sync current health from stats
	dash_speed = PlayerStats.dash_speed
	dash_duration = PlayerStats.dash_duration
	dash_cooldown = PlayerStats.dash_cooldown
	sword_cooldown = PlayerStats.sword_cooldown
	spear_cooldown = PlayerStats.spear_cooldown
	Signals.Player_Damaged.emit(current_health, max_health)  # update health UI

func _physics_process(delta):
	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	melee_cooldown = maxf(melee_cooldown - delta, 0.0)
	sword_cooldown_remaining = maxf(sword_cooldown_remaining - delta, 0.0)
	spear_cooldown_remaining = maxf(spear_cooldown_remaining - delta, 0.0)
	combo_time_remaining = maxf(combo_time_remaining - delta, 0.0)

	if is_dashing:
		# during dash, override normal movement with dash direction
		dash_timer -= delta
		velocity = dash_direction * dash_speed
		if dash_timer <= 0.0:
			_end_dash()
	else:
		# normal movement
		var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		velocity = direction * PlayerStats.move_speed

	# horizontally flip sprite based on movement direction
	if velocity.x < 0:
		sprite.flip_h = true
	elif velocity.x > 0:
		sprite.flip_h = false

	ghost_sprite.flip_h = sprite.flip_h
	_update_ghost_visibility()

	move_and_slide()

func _try_dash(on_beat: bool) -> void:
	if is_dashing or dash_cooldown_timer > 0.0:
		return
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction == Vector2.ZERO:
		# if not moving, dash in the direction the sprite is facing
		direction = Vector2(-1, 0) if sprite.flip_h else Vector2(1, 0)
	is_dashing = true
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	dash_direction = direction.normalized()
	if on_beat:
		_start_invincibility()  # on-beat dash grants invincibility frames

func _end_dash() -> void:
	is_dashing = false
	_stop_invincibility()

func _start_invincibility() -> void:
	is_invincible = true
	sprite.modulate = Color(1.5, 1.5, 0.3)  # yellow tint to show invincibility is active
	ghost_sprite.visible = false

func _stop_invincibility() -> void:
	is_invincible = false
	sprite.modulate = Color(1.0, 1.0, 1.0)  # back to normal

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
		combo_on_beat = true # key to initiate combo was pressed on beat
	elif attack_key == "left_click":
		if PlayerStats.combo_mode: # if combo mode is on, then input presses should be counted towards combo rather than typical attack
			combo_input("left_click", true) 
		else: # if no combo, normal left click attack
			if not can_attack: # ignore press entirely if can't attack
				return
			if sword_cooldown > PlayerStats.sword_cooldown:
				sword_cooldown -= 0.5 # decrease cooldown if it was high
			spawn_slash(PlayerStats.sword_damage_success, true)
	elif attack_key == "right_click":
		if PlayerStats.combo_mode:
			combo_input("right_click", true)
		else:
			if not can_attack:
				return
			if spear_cooldown > PlayerStats.spear_cooldown:
				spear_cooldown -= 0.5 # decrease cooldown if it was high
			spawn_spear(PlayerStats.spear_damage_success, true)
	elif attack_key == "dash":        # on beat dash — with invincibility
		_try_dash(true)

func attack_failure(attack_key: String):
	if attack_key == "e" or attack_key == "r" or attack_key == "q":
		combo_on_beat = false # key was pressed off beat; final combo attack should do less damage
	elif attack_key == "left_click":    # if this was slashing attack
		if PlayerStats.combo_mode:
			combo_input("left_click", false)
		else:
			if not can_attack:
				return
			sword_cooldown = min(sword_cooldown + 0.5, PlayerStats.sword_cooldown_max) # increase cooldown to discourage spamming attack
			spawn_slash(PlayerStats.sword_damage_failure, false)
	elif attack_key == "right_click":
		if PlayerStats.combo_mode:
			combo_input("right_click", false)
		else:
			if not can_attack:
				return
			spear_cooldown = min(spear_cooldown + 0.5, PlayerStats.spear_cooldown_max) # increase cooldown to discourage spamming attack
			spawn_spear(PlayerStats.spear_damage_failure, false)
	elif attack_key == "dash":   # off beat dash — no invincibility
		_try_dash(false)

func on_combo_init(combo_type: String):
	# cancel any existing combo timer (from prev combos)
	if combo_timer_ref != null:
		combo_timer_ref.timeout.disconnect(_on_combo_timeout)
		
	PlayerStats.combo_mode = true
	PlayerStats.active_combo = combo_type
	combo_seq_input = []
	combo_on_beat = false # set default of combo not being on beat; will update based on attack_success(key)
	PlayerStats.active_combo = combo_type
	can_attack = true
	combo_time_remaining = combo_timer
	melee_cooldown = 0.0
	Signals.Reset_Already_Pressed.emit() # ensures player can start combo inputs immediately
	
	combo_timer_ref = get_tree().create_timer(combo_timer)
	combo_timer_ref.timeout.connect(_on_combo_timeout)

func _on_combo_timeout():
	combo_timer_ref = null
	if PlayerStats.combo_mode:
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = []
		Signals.Combo_Ended.emit()

func spawn_slash(damage: float, on_beat: bool):
	if not can_attack:
		return
	can_attack = false
	if not on_beat and not PlayerStats.combo_mode: # only track remaining cooldown time when cooldown is happening
		sword_cooldown_remaining = sword_cooldown
	var slash = weapon_slash.instantiate()
	slash.slash_type = "short"
	slash.damage = damage  # set amount of damage to be dealt by slash, if interacting w/ enemy
	add_child(slash)       # add slash as child of player scene (easiest for position)
	slash.position = Vector2(0, 0)
	if not on_beat and not PlayerStats.combo_mode:
		await get_tree().create_timer(sword_cooldown).timeout  # implement cooldown for sword
	Signals.Reset_Already_Pressed.emit()
	can_attack = true

func spawn_spear(damage: float, on_beat: bool):
	if not can_attack:
		return
	can_attack = false
	if not on_beat and not PlayerStats.combo_mode: # only track remaining cooldown time when cooldown is happening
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
	get_parent().add_child(boomerang) # note we add boomerang instance to parent scene instead of player;
	# this is bc we don't want the boomerang to be tied to player movement; it goes away and then returns to player independently
	boomerang.global_position = global_position
	
func spawn_q_combo(damage: float):
	var q_combo = weapon_slash.instantiate()
	q_combo.slash_type = "big_upslash"
	q_combo.damage = damage
	add_child(q_combo)
	q_combo.position = Vector2(0, 0)
	
func combo_input(attack_key: String, on_beat: bool):
	if not PlayerStats.combo_mode: # check in case timer was up, don't want to do anything w/ inputs. avoids error when combo_seq_input cleared on timer up
		return
		
	if not on_beat: # cancel combo if user pressed one of inputs off beat
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = []
		Signals.Combo_Ended.emit()
		return
	
	var active_seq: Array
	if PlayerStats.active_combo == "e":
		active_seq = E_COMBO_SEQ
	elif PlayerStats.active_combo == "r":
		active_seq = R_COMBO_SEQ
	elif PlayerStats.active_combo == "q":
		active_seq = Q_COMBO_SEQ
	
	if combo_seq_input.size() >= active_seq.size(): # prevents out of bound error, which can occur if user spams
		return
		
	combo_seq_input.append(attack_key) # add input to current sequence
	var latest_i = combo_seq_input.size() - 1 # enables us to check just latest input
	
	if combo_seq_input[latest_i] != active_seq[latest_i]:
		# wrong key was pressed, so combo needs to be cancelled
		PlayerStats.combo_mode = false
		PlayerStats.active_combo = ""
		combo_seq_input = [] # reset inputs for this combo
		Signals.Combo_Ended.emit()
		return
	
	var damage: float = PlayerStats.sword_damage_success # keeps track of how much damage to do with each slash
	
	match latest_i: # spawn slash/stabs/boomerangs for intermediate inputs within combo, and on final input of combo intiiate final attack
		0:
			can_attack = true
			if PlayerStats.active_combo == "e":
				spawn_slash(damage, true)
			elif PlayerStats.active_combo == "r":
				spawn_spear(damage, true)
		1:
			can_attack = true
			if PlayerStats.active_combo == "e":
				spawn_slash(damage, true)
			elif PlayerStats.active_combo == "r":
				spawn_spear(damage, true)
			elif PlayerStats.active_combo == "q":
				combo_attack("r") # spawn boomerang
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
				PlayerStats.combo_mode = false # reset combo for next time
				PlayerStats.active_combo = ""
				combo_seq_input = []
				Signals.Combo_Ended.emit()
				return
		3: # only applies for q combo
			can_attack = true
			combo_attack("r") # spawn boomerang
		4:
			can_attack = true
			spawn_slash(damage, true)
		5:
			can_attack = true
			spawn_slash(damage, true)
		6:
			can_attack = true
			spawn_slash(damage, true)
			await Signals.Attack_Finished
			combo_attack("q")
			PlayerStats.combo_mode = false
			PlayerStats.active_combo = ""
			combo_seq_input = []
			Signals.Combo_Ended.emit()
			return
			

func combo_attack(combo_key: String):
	var damage: float # keeps track of how much damage to do for final combo attack
	if combo_on_beat:
		damage = PlayerStats.combo_e_damage
	else:
		damage = PlayerStats.combo_e_damage * 0.3 # does only 30% of damage it otherwise would have
	if combo_key == "e":
		spawn_e_combo(PlayerStats.combo_e_damage)
	elif combo_key == "r":
		spawn_r_combo(PlayerStats.combo_r_damage)
	elif combo_key == "q":
		spawn_q_combo(PlayerStats.combo_q_damage)

func take_damage(amount: float) -> void:
	if is_dead or is_invincible:  # invincibility frames block damage entirely
		return
	current_health -= amount
	current_health = maxf(current_health, 0.0)
	PlayerStats.current_health = current_health  # keep PlayerStats in sync
	Signals.Player_Damaged.emit(current_health, max_health)
	if current_health <= 0:
		is_dead = true
		Signals.Player_Died.emit()

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.get_parent().is_in_group("enemies") and area.get_parent().get("melee_damage") != null and melee_cooldown <= 0:
		take_damage(area.get_parent().melee_damage)
		melee_cooldown = 1.0

extends CharacterBody2D

var max_health: float = 100.0
var current_health: float = max_health
var is_dead: bool = false
var melee_cooldown: float = 0.0

# weapon cooldowns — read from PlayerStats
var sword_cooldown: float = 1.0
var spear_cooldown: float = 1.5
var can_attack: bool = true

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
@onready var sprite = $Sprite/%CrashbeatCharacter1
@onready var ghost_sprite: Sprite2D = %GhostSprite

var _overhead_layer: TileMapLayer = null

func _ready():
	Signals.Attack_Success.connect(attack_success)
	Signals.Attack_Failure.connect(attack_failure)
	$MeleeDetector.body_entered.connect(_on_melee_detector_body_entered)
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
	if attack_key == "left_click":
		spawn_slash(PlayerStats.sword_damage_success, true)
	elif attack_key == "right_click":
		spawn_spear(PlayerStats.spear_damage_success, true)
	elif attack_key == "dash":        # on beat dash — with invincibility
		_try_dash(true)

func attack_failure(attack_key: String):
	if attack_key == "left_click":    # if this was slashing attack
		spawn_slash(PlayerStats.sword_damage_failure, false)
	elif attack_key == "right_click":
		spawn_spear(PlayerStats.spear_damage_failure, false)
	elif attack_key == "dash":        # off beat dash — no invincibility
		_try_dash(false)

func spawn_slash(damage: float, on_beat: bool):
	if not can_attack:
		return
	can_attack = false
	var slash = weapon_slash.instantiate()
	slash.slash_type = "short"
	slash.damage = damage  # set amount of damage to be dealt by slash, if interacting w/ enemy
	add_child(slash)       # add slash as child of player scene (easiest for position)
	slash.position = Vector2(0, 0)
	if not on_beat:
		await get_tree().create_timer(sword_cooldown).timeout  # implement cooldown for sword
	can_attack = true

func spawn_spear(damage: float, on_beat: bool):
	if not can_attack:
		return
	can_attack = false
	var spear = weapon_slash.instantiate()
	spear.slash_type = "long"
	spear.damage = damage
	add_child(spear)
	spear.position = Vector2(0, 0)
	if not on_beat:
		await get_tree().create_timer(spear_cooldown).timeout
	can_attack = true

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

func _on_melee_detector_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies") and body.get("melee_damage") != null and melee_cooldown <= 0:
		take_damage(body.melee_damage)
		melee_cooldown = 1.0

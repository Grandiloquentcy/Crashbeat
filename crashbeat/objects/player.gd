extends CharacterBody2D

# stores speed of player
const PLAYER_SPEED = 600

var max_health: float = 100.0
var current_health: float = 100.0
var is_dead: bool = false
var melee_cooldown: float = 0.0

# weapon cooldowns
var sword_cooldown: float = 1.0 # how long it takes before you can attack again w/ sword
var spear_cooldown: float = 1.5 # how long it takes before you can attack again w/ spear
var can_attack: bool = true

@onready var weapon_slash = preload("res://objects/weapon_slash.tscn")
@onready var sprite = $Sprite/%CrashbeatCharacter1

func _ready():
	Signals.Attack_Success.connect(attack_success)
	Signals.Attack_Failure.connect(attack_failure)
	$MeleeDetector.body_entered.connect(_on_melee_detector_body_entered)
	Signals.Player_Damaged.emit(current_health, max_health)

func _physics_process(delta):
	# get direction vector so we can move in desired direction
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * PLAYER_SPEED
	# horizontally flip sprite as needed based on which direction player is moving
	if velocity.x < 0:
		sprite.flip_h = true
	elif velocity.x > 0:
		sprite.flip_h = false
	# move sprite at the given velocity (which is based on direction vector)
	move_and_slide()
	melee_cooldown = maxf(melee_cooldown - delta, 0.0)

func attack_success(attack_key: String):
	if attack_key == "left_click": # if this was slashing attack
		spawn_slash(20.0, true)
	elif attack_key == "right_click":
		spawn_spear(20.0, true)
	# will add other attacks w/ other functionality later
	
func attack_failure(attack_key: String):
	if attack_key == "left_click": # if this was slashing attack 
		spawn_slash(5.0, false)
	elif attack_key == "right_click":
		spawn_spear(5.0, false)

func spawn_slash(damage: float, on_beat: bool):
	if not can_attack:
		return
	can_attack = false
	var slash = weapon_slash.instantiate()
	slash.slash_type = "short"
	slash.damage = damage # set amount of damage to be dealt by slash, if interacting w/ enemy
	add_child(slash) # add slash as child of player scene (easiest for position)
	slash.position = Vector2(0, 0) # set slash to start at player's position. note it is offset already from center of node in sword_slash scene
	# so it does not overlap with player
	if not on_beat:
		await get_tree().create_timer(sword_cooldown).timeout # implement cooldown for sword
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
	if is_dead:
		return
	current_health -= amount
	current_health = maxf(current_health, 0.0)
	Signals.Player_Damaged.emit(current_health, max_health)
	if current_health <= 0:
		is_dead = true
		Signals.Player_Died.emit()

func _on_melee_detector_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies") and body.get("melee_damage") != null and melee_cooldown <= 0:
		take_damage(body.melee_damage)
		melee_cooldown = 1.0

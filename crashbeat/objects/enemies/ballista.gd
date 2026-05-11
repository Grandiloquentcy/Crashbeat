extends CharacterBody2D
# lots of claude, lots of editing
# --- stats ---
var max_health: float = 200.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

var detection_radius: float = 500.0
var charge_duration: float = 0.4     # how long the charge-up takes
var fire_duration: float = 0.4       # how long to hold on the firing frame before reload
var reload_duration: float = 2       # how long the reload anim plays before looping

# --- state ---
enum State { IDLE, CHARGE, FIRING, RELOAD }
var state = State.IDLE
var _locked_dir: Vector2 = Vector2.UP

var player: Node2D = null
var state_timer: float = 0.0
@export var currency_dropped: int = 2

const BULLET = preload("res://objects/flame_arrow.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection: Area2D = $DetectionArea
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

func _ready() -> void:
	var shape = detection.get_node("CollisionShape2D").shape
	shape.radius = detection_radius
	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)
	_play_anim("idle")

func _physics_process(delta: float) -> void:
	if _is_dying:
		return
	# always face the player when they're in range
	if player:
		_face_player()
	match state:
		State.CHARGE:  _do_charge(delta)
		State.FIRING:  _do_firing(delta)
		State.RELOAD:  _do_reload(delta)
	# ballista doesn't move — no move_and_slide needed

# ---- state handlers ----

func _do_charge(delta: float) -> void:
	state_timer -= delta
	# tint from white toward red as charge builds
	var progress = clamp(1.0 - (state_timer / charge_duration), 0.0, 1.0)
	sprite.modulate = Color(1.0, 1.0 - 0.7 * progress, 1.0 - 0.7 * progress)
	if state_timer <= 0.0:
		_enter_firing()

func _do_firing(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:
		_enter_reload()

func _do_reload(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:
		# loop back or return to idle depending on whether player is still present
		if player:
			_enter_charge()
		else:
			_enter_idle()

# ---- state transitions ----

func _enter_idle() -> void:
	state = State.IDLE
	sprite.modulate = Color.WHITE
	_play_anim("idle")

func _enter_charge() -> void:
	state = State.CHARGE
	state_timer = charge_duration
	sprite.modulate = Color.WHITE
	_play_anim("idle")
	# lock the aim direction at the moment charging begins
	if player:
		_locked_dir = (player.global_position - global_position).normalized()
		rotation = atan2(_locked_dir.y, _locked_dir.x) + PI / 2.0

func _enter_firing() -> void:
	state = State.FIRING
	state_timer = fire_duration
	sprite.modulate = Color.WHITE
	_play_anim("firing")
	_fire_bolt()

func _enter_reload() -> void:
	state = State.RELOAD
	state_timer = reload_duration
	sprite.modulate = Color.WHITE
	_play_anim("reloading")

# ---- helpers ----

func _face_player() -> void:
	if player == null:
		return
	if state == State.RELOAD:
		var dir = player.global_position - global_position
		rotation = atan2(dir.y, dir.x) + PI / 2.0

func _play_anim(anim_name: String) -> void:
	if sprite.animation != anim_name:
		sprite.play(anim_name)

func _fire_bolt() -> void:
	if player == null:
		return
	var bullet = BULLET.instantiate()
	bullet.global_position = global_position
	bullet.direction = _locked_dir
	get_tree().root.add_child(bullet)

# ---- detection ----

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		if state == State.IDLE:
			_enter_charge()

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = null
		# if still charging, cancel and go idle — don't fire a phantom shot
		if state == State.CHARGE:
			_enter_idle()
		# if mid-reload or firing, let it finish — _do_reload will catch the null player

# ---- damage / death (same as sniper) ----

func take_damage(amount: float) -> void:
	if _is_dying: return  
	current_health -= amount
	_flash_hit() 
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
	collision_layer = 0
	collision_mask = 0
	
	call_deferred("_spawn_currency")
	
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

func _spawn_currency():
	# spawn currency at enemy position
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8, 8), randf_range(-8, 8)) # scatter coins randomly so they dont just overlap 

func apply_knockback(force: Vector2):
	velocity += force * 0

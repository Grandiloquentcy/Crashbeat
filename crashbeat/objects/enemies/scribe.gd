extends CharacterBody2D

# Scribe of Thoth
# Stationary caster. Each cast places several glyph circles scattered around
# the player. Each circle is its own attack:
#   - Red glyphs: each detonates as an explosion
#   - Blue glyphs: each spawns one scarab
# All circles in a single cast share the same type.

# --- stats ---
var max_health: float = 90.0
var current_health: float = max_health
var _is_dying: bool = false
var _hit_tween: Tween

@export var currency_dropped: int = 8

# --- pacing ---
var detection_radius: float = 1600.0
var windup_duration: float = 0.6
var glyph_duration: float = 1.4       # how long each circle sits before firing
var glyph_stagger: float = 0.08       # delay between placing each circle (visual ripple)
var cooldown_duration: float = 3.5

# --- glyph placement ---
var glyph_count: int = 4              # number of separate attacks per cast
var glyph_spread: float = 90.0        # radius of the area the glyphs scatter in
var glyph_circle_size: float = 14.0   # visual size of each circle
var explosion_color: Color = Color(1.0, 0.25, 0.25, 0.85)
var summon_color: Color = Color(0.3, 0.55, 1.0, 0.85)

# --- state ---
enum State { IDLE, WINDUP, CASTING, COOLDOWN }
var state = State.IDLE

enum GlyphType { EXPLOSION, SUMMON }
var current_glyph: GlyphType = GlyphType.EXPLOSION

var player: Node2D = null
var _player_in_range: bool = false
var state_timer: float = 0.0

const EXPLOSION = preload("res://objects/explosion.tscn")
const SCARAB = preload("res://objects/enemies/scarab.tscn")  # adjust path if needed

@onready var sprite: Sprite2D = $Sprite2D
@onready var detection: Area2D = $DetectionArea
@onready var CURRENCY_SCENE = preload("res://objects/currency.tscn")

func _ready() -> void:
	add_to_group("enemies")
	var collision = detection.get_node("CollisionShape2D")
	collision.shape = collision.shape.duplicate()
	collision.shape.radius = detection_radius
	detection.body_entered.connect(_on_player_entered)
	detection.body_exited.connect(_on_player_exited)

func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	if player:
		_face_player()

	match state:
		State.WINDUP:   _do_windup(delta)
		State.COOLDOWN: _do_cooldown(delta)
		# CASTING is driven by awaits inside _do_cast

# ---- state handlers ----

func _do_windup(delta: float) -> void:
	state_timer -= delta
	var progress = clamp(1.0 - (state_timer / windup_duration), 0.0, 1.0)
	sprite.modulate = Color(1.0, 1.0 - 0.7 * progress, 1.0 - 0.7 * progress)
	if state_timer <= 0.0:
		_enter_cast()

func _do_cooldown(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:
		if _player_in_range:
			_enter_windup()
		else:
			state = State.IDLE

# ---- state transitions ----

func _enter_windup() -> void:
	state = State.WINDUP
	state_timer = windup_duration
	sprite.modulate = Color.WHITE

	# pick glyph type for this entire cast
	current_glyph = GlyphType.EXPLOSION if randi() % 2 == 0 else GlyphType.SUMMON

func _enter_cast() -> void:
	if not _player_in_range or player == null:
		state = State.IDLE
		sprite.modulate = Color.WHITE
		return

	state = State.CASTING
	sprite.modulate = Color.WHITE
	_do_cast()

func _enter_cooldown() -> void:
	state = State.COOLDOWN
	state_timer = cooldown_duration
	sprite.modulate = Color.WHITE

# ---- casting ----

func _do_cast() -> void:
	# snapshot the player's position at the moment of casting
	var center = player.global_position
	var glyph_color = explosion_color if current_glyph == GlyphType.EXPLOSION else summon_color

	# place each glyph one at a time with a small stagger for a nicer visual
	for i in glyph_count:
		if _is_dying:
			return

		var offset = Vector2(
			randf_range(-glyph_spread, glyph_spread),
			randf_range(-glyph_spread, glyph_spread)
		)
		var pos = center + offset

		# spawn an independent glyph that handles its own timer and fires itself
		var glyph = _Glyph.new()
		glyph.global_position = pos
		glyph.color = glyph_color
		glyph.circle_size = glyph_circle_size
		glyph.duration = glyph_duration
		glyph.glyph_type = current_glyph
		get_tree().root.add_child(glyph)

		if glyph_stagger > 0.0:
			await get_tree().create_timer(glyph_stagger).timeout

	# enter cooldown immediately; glyphs continue ticking on their own
	_enter_cooldown()

# ---- helpers ----

func _face_player() -> void:
	if player == null:
		return
	sprite.flip_h = player.global_position.x > global_position.x

# ---- detection ----

func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		_player_in_range = true
		if state == State.IDLE:
			_enter_windup()

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		if state == State.WINDUP:
			sprite.modulate = Color.WHITE
			state = State.IDLE

# ---- damage / death ----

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

func _spawn_currency() -> void:
	for i in currency_dropped:
		var currency = CURRENCY_SCENE.instantiate()
		get_parent().add_child(currency)
		currency.global_position = global_position
		currency.global_position += Vector2(randf_range(-8, 8), randf_range(-8, 8))

func apply_knockback(force: Vector2):
	velocity += force * 0


# -----------------------------------------------------------------------------
# A single glyph attack. Draws itself as a solid colored circle, ticks down
# its own timer, and on expiration either spawns an explosion or a scarab.
# -----------------------------------------------------------------------------
class _Glyph extends Node2D:
	var color: Color = Color.WHITE
	var circle_size: float = 14.0
	var duration: float = 1.4
	var glyph_type: int = 0  # matches Scribe.GlyphType

	const _EXPLOSION = preload("res://objects/explosion.tscn")
	const _SCARAB = preload("res://objects/enemies/scarab.tscn")  # adjust path if needed

	var _timer: float = 0.0

	func _ready() -> void:
		_timer = duration
		queue_redraw()

	func _process(delta: float) -> void:
		_timer -= delta
		# pulse the circle slightly so it feels alive
		queue_redraw()
		if _timer <= 0.0:
			if is_inside_tree():
				_fire()
			queue_free()

	func _draw() -> void:
		# fade in slightly during the first portion, then hold
		var fade_in = clamp((duration - _timer) / 0.15, 0.0, 1.0)
		var c = Color(color.r, color.g, color.b, color.a * fade_in)
		draw_circle(Vector2.ZERO, circle_size, c)

	func _fire() -> void:
		if not is_inside_tree():
			return
		if get_tree().current_scene == null:
			return
		# 0 = EXPLOSION, 1 = SUMMON  (matches the enum order in Scribe)
		if glyph_type == 0:
			var explosion = _EXPLOSION.instantiate()
			explosion.global_position = global_position
			explosion.scale = Vector2(0.65, 0.65) / scale 
			get_tree().current_scene.add_child(explosion)
		else:
			var scarab = _SCARAB.instantiate()
			get_tree().current_scene.add_child(scarab)
			scarab.global_position = global_position

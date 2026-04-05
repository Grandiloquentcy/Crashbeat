extends Area2D

var damage: float = 30.0
var expand_speed: float = 350.0
var max_radius: float = 700.0
var ring_thickness: float = 24.0
var hitbox_count: int = 16
var bodies_hit: Array = []
var current_radius: float = 10.0
var ring_color: Color = Color(1.0, 0.3, 0.3, 1.0)

@onready var visual: Node2D = $RingVisual
var hitbox_shapes: Array = []

func _ready() -> void:
	call_deferred("_setup")

func _setup() -> void:
	for i in hitbox_count:
		var col = CollisionShape2D.new()
		var shape = CircleShape2D.new()
		shape.radius = ring_thickness
		col.shape = shape
		add_child(col)
		hitbox_shapes.append(col)

	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	current_radius += expand_speed * delta

	# only start fading in the last 0.5 seconds
	var time_remaining = (max_radius - current_radius) / expand_speed
	if time_remaining < 0.5:
		damage = 0
		ring_color.a = clamp(time_remaining / 0.5, 0.0, 1.0)
	else:
		ring_color.a = 1.0

	visual.queue_redraw()
	_update_hitboxes()
	if current_radius >= max_radius:
		queue_free()

func _update_hitboxes() -> void:
	for i in hitbox_shapes.size():
		var angle = (TAU / hitbox_count) * i
		hitbox_shapes[i].position = Vector2.from_angle(angle) * current_radius

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not body in bodies_hit:
		bodies_hit.append(body)
		if body.has_method("take_damage"):
			body.take_damage(damage)

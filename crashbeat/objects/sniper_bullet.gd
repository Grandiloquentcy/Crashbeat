extends Area2D

var speed: float = 1000.0
var direction: Vector2 = Vector2.ZERO
var lifetime: float = 2.0  # auto-delete after this many seconds

func _ready() -> void:
	rotation = direction.angle()  # rotate sprite to face travel direction
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()  # delete bullet if it travels too long without hitting anything

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# TODO: deal damage here later
		queue_free()

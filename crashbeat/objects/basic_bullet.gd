extends Area2D

var speed: float = 150.0
var direction: Vector2 = Vector2.ZERO
var lifetime: float = 2.0  # auto-delete after this many seconds
var damage: float = 10.0

func _ready() -> void:
	rotation = direction.angle()  # rotate sprite to face travel direction
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()  # delete bullet if it travels too long without hitting anything

func _on_area_entered(area: Area2D) -> void:
	if area.get_parent().is_in_group("player"):
		area.get_parent().take_damage(damage)
		queue_free()

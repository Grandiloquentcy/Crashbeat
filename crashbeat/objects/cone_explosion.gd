extends Area2D

var damage: float = 10.0
var has_hit: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	sprite.play("default")
	sprite.animation_finished.connect(queue_free)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not has_hit:
		has_hit = true
		# disable collision immediately so it cant hit again
		$CollisionShape2D.set_deferred("disabled", true)
		if body.has_method("take_damage"):
			body.take_damage(damage)

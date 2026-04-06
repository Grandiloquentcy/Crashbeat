extends Node2D

var damage: float # damage boomerang deals
var speed: float = 400.0 # boomerang speed
var max_dist: float = 300.0 # max distance boomerang will travel
var returning: bool = false # keeps track of whether boomerang is returning to player or going away from player
var dir: Vector2 = Vector2.ZERO # stores direction boomerang is traveling
var start_pos: Vector2 = Vector2.ZERO # boomerang starting pos
var bodies_in_range: Array = [] # tracks which enemies are in hitbox at given moment. important for boomerang to deal cont. damage

const DAMAGE_INTERVAL: float = 0.15 # frequency at which damage is dealt while boomerang is traveling
var damage_timer: float = 0.0

var initialized: bool = false

func _ready():
	%BoomerangHitbox.body_entered.connect(_on_body_entered)
	%BoomerangHitbox.body_exited.connect(_on_body_exited)
	%BoomerangAnimation.play("boomerang")

func _process(delta):
	if not initialized: # set up beginning position of boomerang on first frame
		start_pos = global_position
		var mouse_pos = get_global_mouse_position()
		dir = (mouse_pos - global_position).normalized() # calculates (unit) direction vector for boomerang to travel
		initialized = true
		return
		
	# every frame, want to tick damage timer down and deal damage to enemies in range this frame
	damage_timer -= delta
	if damage_timer <= 0.0:
		damage_timer = DAMAGE_INTERVAL
		for body in bodies_in_range:
			if is_instance_valid(body) and body.has_method("take_damage"):
				body.take_damage(damage) # deal damage
	
	if not returning:
		global_position += dir * speed * delta # increase global pos away from player while not returning
		if global_position.distance_to(start_pos) >= max_dist: # if has traveled max dist already, return boomerang
			returning = true
	else:
		# need to get player position at each frame in case they're moving and boomerang trajectory needs to be updated
		var player = get_tree().get_first_node_in_group("player")
		if player == null:
			queue_free()
			return
		var to_player = (player.global_position - global_position) # vector storing dir to player
		if to_player.length() <= 20.0: # very close to player, so consider return done. this ends boomerang attack
			Signals.Attack_Finished.emit()
			queue_free()
			return
		# if not reached player yet/still returning, recalc trajectory of boomerang w/ new data
		global_position += to_player.normalized() * speed * delta
		rotation = to_player.angle()

func _on_body_entered(body: Node2D):
	if body.is_in_group("enemies"):
		bodies_in_range.append(body)

func _on_body_exited(body: Node2D):
	bodies_in_range.erase(body)

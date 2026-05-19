extends Label

const HOLD_TIME: float = 2.0      # seconds fully visible
const FADE_TIME: float = 0.5      # seconds spent fading out
const SLIDE_IN_TIME: float = 0.15 # quick slide-in animation
const SLIDE_IN_OFFSET: float = 30.0  # pixels it slides in from the right

var _elapsed: float = 0.0
var _start_offset: float = 0.0

func setup(bonus_name: String, points: float) -> void:
	text = "%s +%d" % [bonus_name, int(points)]
	if points >= 1000.0:
		modulate = Color(1.0, 0.302, 1.0, 1.0)
	elif points >= 500.0:
		modulate = Color(0.6, 0.592, 1.0, 1.0)
	elif points >= 250.0:
		modulate = Color(0.527, 0.979, 1.0, 1.0)
	else:
		modulate = Color(0.888, 0.918, 1.0, 1.0)

func _ready() -> void:
	_start_offset = SLIDE_IN_OFFSET
	position.x += _start_offset

func _process(delta: float) -> void:
	_elapsed += delta
	
	# Slide in from the right at the start
	if _elapsed < SLIDE_IN_TIME:
		var t: float = _elapsed / SLIDE_IN_TIME
		position.x = _start_offset * (1.0 - t)
	else:
		position.x = 0.0
	
	# Hold fully visible, then fade out
	if _elapsed < HOLD_TIME:
		modulate.a = 1.0
	elif _elapsed < HOLD_TIME + FADE_TIME:
		var t: float = (_elapsed - HOLD_TIME) / FADE_TIME
		modulate.a = 1.0 - t
	else:
		queue_free()

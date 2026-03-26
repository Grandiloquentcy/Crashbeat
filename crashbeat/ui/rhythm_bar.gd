extends Control

const BAR_WIDTH: float = 300.0 # desired width for overall rhythm bar
const TRAVEL_DIST: float = BAR_WIDTH / 2.0 # how far each progress bar will travel before being deleted (distance from edge to center of rhythm bar)
const BARS_PER_SIDE: int = 3 # how many upcoming bars/curves to show on either side of rhythm bar

@onready var bar_sprite: Sprite2D = $Curve # moving progress bars we will spawn; this serves as a template for creating them
@onready var center_dot = $CenterDot

var total_time: float = 0.0 # tracks total time (in ms), enabling us to display progress in rhythm bar based on progress towards next beat
var hit_window = GameSettings.HIT_WINDOW

var spawned_initial_bars: bool = false
var active_bars: Array = []

var dot_radius: float = 0.0 # variable to store radius of center dot (for bar offset in center)

func _ready():
	Signals.Beat_Pass.connect(beat_pass)
	# position center dot at center of rhythm bar
	center_dot.position.x = BAR_WIDTH / 2
	dot_radius = (center_dot.texture.get_width() * center_dot.scale.x) / 2.0
	bar_sprite.visible = false # hide the template bar
	
func _process(delta):
	if not spawned_initial_bars:
		spawn_bars()
		spawned_initial_bars = true
	# Note: I used Claude Sonnet 4.6 to help generate much of this function. I then made edits as needed, and provided my own comments.
	total_time += delta * 1000.0 # add how much time has passed (units are ms)
	var beat_interval = AudioConductor.beat_interval * 1000.0 # beat interval of song in ms
	# keep track of bar speed across rhythm bar
	var speed = TRAVEL_DIST / beat_interval # speed of bar, in px/ms
	for bar_data in active_bars.duplicate():
		var bar: Sprite2D = bar_data["node"]
		var side: String = bar_data["side"]
		if side == "left":
			bar.position.x += speed * delta * 1000.0
			if bar.position.x > BAR_WIDTH / 2 - dot_radius: # if bar reached center
				bar.queue_free() # despawn it
				active_bars.erase(bar_data)
		else:
			bar.position.x -= speed * delta * 1000.0
			if bar.position.x < BAR_WIDTH / 2 + dot_radius:
				bar.queue_free()
				active_bars.erase(bar_data)
	
func spawn_bars():
	for i in range(1, BARS_PER_SIDE + 1):
		for side in ["left", "right"]: # spawn bars from left and right side of rhythm bar
			var bar: Sprite2D = bar_sprite.duplicate() # create new instance of bar
			bar.visible = true
			
			var half_w = (bar.texture.get_width() * bar.scale.x) / 2.0 # sprite2d positions are from center of sprite, so need to offset by half the width for accurate positioningg
			bar.position.y = bar_sprite.position.y # set vertical position of duplicated curves to same as template curve
			
			var offset = (i - 1) * TRAVEL_DIST # each bar starts 1 extra beat_interval "distance" from center
			
			if side == "left":
				bar.position.x = half_w - offset # spawn on left side of rhythm bar
				bar.rotation = PI/2 # does not need to be rotated, as template sprite's rotation makes it face toward center from left
			else:
				bar.position.x = BAR_WIDTH - half_w + offset # spawn on right side of rhythm bar
				bar.rotation = -PI/2 # flip curve so faces right direction
			
			add_child(bar)
			active_bars.append({"node": bar, "side": side})
		
func beat_pass():
	spawn_bars()
	center_dot.modulate = Color.GREEN # change center dot color to green for visual feedback on beat pass
	$CenterDot/RhythmAnimationPlayer.play("circle")
	await get_tree().create_timer(AudioConductor.beat_interval * 0.25).timeout # leave dot green for fraction of beat_interval; adjusts based on song wpm
	center_dot.modulate = Color.WHITE # reset center dot color to normal

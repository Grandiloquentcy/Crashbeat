extends Control

const BAR_WIDTH: float = 300.0 # desired width for overall rhythm bar
const TRAVEL_DIST: float = BAR_WIDTH / 2.0 # how far each progress bar will travel before being deleted (distance from edge to center of rhythm bar)
const BARS_PER_SIDE: int = 3 # how many upcoming bars/curves to show on either side of rhythm bar

@onready var bar_sprite: Sprite2D = $Bar # moving progress bars we will spawn; this serves as a template for creating them
@onready var center_dot = $CenterDot
@onready var anim_player = $CenterDot/RhythmAnimationPlayer

var total_time: float = 0.0 # tracks total time (in ms), enabling us to display progress in rhythm bar based on progress towards next beat
var hit_window = GameSettings.HIT_WINDOW

var spawned_initial_bars: bool = false
var active_bars: Array = []

var skip_first_beat: bool = true

var combo_active: bool = false # tracks whether half bars need to be displayed or not
var half_beat_bars: Array = [] # track half beat bars separately

var dot_radius: float = 0.0 # variable to store radius of center dot (for bar offset in center)

var anim_played: bool = false # bool to keep track of whether the animation for the center dot has already been played or not

func _ready():
	Signals.Beat_Pass.connect(beat_pass)
	Signals.Half_Beat_Pass.connect(half_beat_pass)
	Signals.Combo_Initiated.connect(on_combo_start)
	Signals.Combo_Ended.connect(on_combo_end)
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
		if not is_instance_valid(bar): # skip this bar if already queue_freed its node
			active_bars.erase(bar_data) # avoid this bar respawning
			continue # skips to next iteration of loop, for next bar in active_bars
		var side: String = bar_data["side"]
		
		if side == "left":
			bar.position.x += speed * delta * 1000.0
			if bar.position.x > BAR_WIDTH / 2 - dot_radius: # if bar reached center
				bar.queue_free() # despawn it
				active_bars.erase(bar_data)
				half_beat_bars.erase(bar_data)
		else:
			bar.position.x -= speed * delta * 1000.0
			if bar.position.x < BAR_WIDTH / 2 + dot_radius:
				bar.queue_free()
				active_bars.erase(bar_data)
				half_beat_bars.erase(bar_data)
	
	# begin animation half hit-window before the beat so its length is adjusted to hit window
	var half_window_sec: float = (hit_window / 1000.0) / 2.0
	if AudioConductor.time_until_next_beat <= half_window_sec and not anim_played: # if half a hit window off beat
		anim_played = true 
		play_pulse() # perform animation for center circle
	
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
				bar.rotation = PI # set so vertical
			else:
				bar.position.x = BAR_WIDTH - half_w + offset # spawn on right side of rhythm bar
				bar.rotation = -PI # set so vertical. if it was not symmetric this would flip it too (in case we want to change bar in future)
			
			add_child(bar)
			active_bars.append({"node": bar, "side": side})
			
func on_combo_start(combo_type: String):
	combo_active = true
	# spawn half beat bars, offset halfway between edge and center
	spawn_half_beat_bars(0.5)

func on_combo_end():
	combo_active = false
	for bar_data in half_beat_bars:
		if is_instance_valid(bar_data["node"]): # ensures the bar in the array still exists as node; otherwise, if it is queue_freed separately (like when it reaches center), would cause error
			bar_data["node"].queue_free()
		active_bars.erase(bar_data) # remove all half_beat bars from active bars array
	half_beat_bars.clear() # clear half beat bars array so new bars are not respawned anymore
	
func half_beat_pass():
	if not combo_active:
		return
	spawn_half_beat_bars(0.0) # spawn bars from left & right edges, like normal
	
func spawn_half_beat_bars(offset_fraction: float = 0.0):
	# very similar logic to spawning full beat bars normally, but w/ offset as needed & different color tint + size to distinguish from full beat bars
	for side in ["left", "right"]:
		var bar: Sprite2D = bar_sprite.duplicate()
		bar.visible = true
		bar.modulate = Color(1.0, 0.2, 0.8, 1.0) # yellow tint for bars, turning them green for visual difference
		bar.scale *= 0.9 # smaller size than full beat bars
		
		var half_w = (bar.texture.get_width() * bar.scale.x) / 2.0
		bar.position.y = bar_sprite.position.y
		
		if side == "left":
			# offset_fraction = 0.5 indicates spawning bar halfway in, and 0.0 means spawning at edge
			bar.position.x = half_w + (TRAVEL_DIST * offset_fraction)
			bar.rotation = PI
		else:
			bar.position.x = BAR_WIDTH - half_w - (TRAVEL_DIST * offset_fraction)
			bar.rotation = -PI
			
		add_child(bar)
		var bar_data = {"node": bar, "side": side}
		active_bars.append(bar_data)
		half_beat_bars.append(bar_data) # note: we track the half beat bars in both arrays to ensure movement still works as updated in process func
		
func play_pulse():
	var hit_window_sec: float = hit_window / 1000.0 # convert hit window to seconds from ms
	anim_player.speed_scale = anim_player.get_animation("circle").length / hit_window_sec # adjust animation length for center dot based on hit window
	anim_player.play("circle")
	await anim_player.animation_finished # don't reset animation bool to false until animation is done
	anim_played = false

func beat_pass():
	if skip_first_beat:
		skip_first_beat = false
		return
	spawn_bars()

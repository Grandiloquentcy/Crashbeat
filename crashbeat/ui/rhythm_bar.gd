extends Control

const BAR_WIDTH: float = 300.0 # desired width for overall rhythm bar
const TRAVEL_DIST: float = BAR_WIDTH / 2.0 # how far each progress bar will travel before being deleted (distance from edge to center of rhythm bar)
const BARS_PER_SIDE: int = 3 # how many upcoming bars/curves to show on either side of rhythm bar

@onready var bar_sprite: Sprite2D = $Bar # moving progress bars we will spawn; this serves as a template for creating them
@onready var center_dot = $CenterDot
@onready var anim_player = $CenterDot/RhythmAnimationPlayer

var total_time: float = 0.0 # tracks total time (in ms), enabling us to display progress in rhythm bar based on progress towards next beat
var hit_window = GameSettings.HIT_WINDOW

var active_bars: Array = []

var combo_active: bool = false # tracks whether half bars need to be displayed or not
var half_beat_bars: Array = [] # track half beat bars separately

var center_x: float = 0.0 # x position of the center dot in local space (screen center)
var dot_radius: float = 0.0 # variable to store radius of center dot (for bar offset in center)

var anim_played: bool = false # bool to keep track of whether the animation for the center dot has already been played or not

var current_generation: int = 0 # tracks which "wave" of bars currently active

func _ready():
	Signals.Beat_Pass.connect(beat_pass)
	Signals.Half_Beat_Pass.connect(half_beat_pass)
	Signals.Combo_Initiated.connect(on_combo_start)
	Signals.Combo_Ended.connect(on_combo_end)
	# position center dot at horizontal center of screen
	center_x = get_viewport().get_visible_rect().size.x / 2.0
	center_dot.position.x = center_x
	dot_radius = (center_dot.texture.get_width() * center_dot.scale.x) / 2.0
	bar_sprite.visible = false # hide the template bar
	
func _process(delta):
	# Note: I used Claude Sonnet 4.6 to help generate much of this function. I then made edits as needed, and provided my own comments.
	var capped_delta = min(delta, 0.05) # cap at 50ms (equiv to 20fps); avoids issues due to lag where bars overshoot despawn threshold
	total_time += capped_delta * 1000.0 # add how much time has passed (units are ms)
	var beat_interval = AudioConductor.beat_interval * 1000.0 # beat interval of song in ms
	# keep track of bar speed across rhythm bar
	var speed = TRAVEL_DIST / beat_interval # speed of bar, in px/ms
	for i in range(active_bars.size() -1, -1, -1):
		var bar_data = active_bars[i]
		var bar: Sprite2D = bar_data["node"]
		if not is_instance_valid(bar): # skip this bar if already queue_freed its node
			active_bars.remove_at(i) # avoid this bar respawning
			continue # skips to next iteration of loop, for next bar in active_bars
		var side: String = bar_data["side"]
		
		if side == "left":
			bar.position.x += speed * capped_delta * 1000.0
			bar.visible = bar.position.x < center_x - dot_radius # hide when inside dot
		else:
			bar.position.x -= speed * capped_delta * 1000.0
			bar.visible = bar.position.x > center_x + dot_radius # hide when inside dot
	
	# begin animation half hit-window before the beat so its length is adjusted to hit window
	var half_window_sec: float = (hit_window / 1000.0) / 2.0
	if AudioConductor.time_until_next_beat <= half_window_sec and not anim_played: # if half a hit window off beat
		anim_played = true 
		play_pulse() # perform animation for center circle
	
func spawn_bars():
	var gen = current_generation # track current generation for bars spawned
	for i in range(1, BARS_PER_SIDE + 1):
		for side in ["left", "right"]: # spawn bars from left and right side of rhythm bar
			var bar: Sprite2D = bar_sprite.duplicate() # create new instance of bar
			bar.visible = true
			
			var half_w = (bar.texture.get_width() * bar.scale.x) / 2.0 # sprite2d positions are from center of sprite, so need to offset by half the width for accurate positioningg
			bar.position.y = bar_sprite.position.y # set vertical position of duplicated curves to same as template curve
			
			var offset = (i - 1) * TRAVEL_DIST # each bar starts 1 extra beat_interval "distance" from center
			
			if side == "left":
				bar.position.x = center_x - TRAVEL_DIST + half_w - offset # spawn on left side of rhythm bar
				bar.rotation = PI # set so vertical
			else:
				bar.position.x = center_x + TRAVEL_DIST - half_w + offset # spawn on right side of rhythm bar
				bar.rotation = -PI # set so vertical. if it was not symmetric this would flip it too (in case we want to change bar in future)
			
			add_child(bar)
			active_bars.append({"node": bar, "side": side, "generation": gen})
			
func on_combo_start(combo_type: String):
	combo_active = true
	# spawn half beat bars, offset halfway between edge and center
	spawn_half_beat_bars(0.5)

func on_combo_end():
	combo_active = false
	var nodes_to_remove = []
	for bar_data in half_beat_bars:
		if is_instance_valid(bar_data["node"]): 
			bar_data["node"].queue_free()
		nodes_to_remove.append(bar_data["node"])
	for i in range(active_bars.size() - 1, -1, -1):
		if active_bars[i]["node"] in nodes_to_remove:
			active_bars.remove_at(i)
	half_beat_bars.clear() # clear half beat bars array so new bars are not respawned anymore
	
func half_beat_pass():
	if not combo_active:
		return
	# clear previous half beat bars before spawning new ones
	for i in range(active_bars.size() - 1, -1, -1):
		if half_beat_bars.has(active_bars[i]):
			if is_instance_valid(active_bars[i]["node"]):
				active_bars[i]["node"].queue_free()
			active_bars.remove_at(i)
	half_beat_bars.clear()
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
			bar.position.x = center_x - TRAVEL_DIST + half_w + (TRAVEL_DIST * offset_fraction)
			bar.rotation = PI
		else:
			bar.position.x = center_x + TRAVEL_DIST - half_w - (TRAVEL_DIST * offset_fraction)
			bar.rotation = -PI
			
		add_child(bar)
		var bar_data = {"node": bar, "side": side, "generation": current_generation}
		active_bars.append(bar_data)
		half_beat_bars.append(bar_data) # note: we track the half beat bars in both arrays to ensure movement still works as updated in process func
		
func play_pulse():
	var hit_window_sec: float = hit_window / 1000.0 # convert hit window to seconds from ms
	anim_player.speed_scale = anim_player.get_animation("circle").length / hit_window_sec # adjust animation length for center dot based on hit window
	anim_player.play("circle")
	await anim_player.animation_finished # don't reset animation bool to false until animation is done
	anim_played = false

func beat_pass():
	current_generation += 1 # increment generation to identify old bars that we need to clear
	# remove all bars from prev generation
	for i in range(active_bars.size() - 1, -1, -1):
		var bar_data = active_bars[i]
		if bar_data["generation"] < current_generation and not half_beat_bars.has(bar_data): # remove all bars older than last gen, except half beat bars that are managed separately
			if is_instance_valid(bar_data["node"]):
				bar_data["node"].queue_free()
			active_bars.remove_at(i)
	spawn_bars()

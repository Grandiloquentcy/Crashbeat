extends Control

const BAR_WIDTH: float = 300.0 # desired width of the hit window rect on the rhythm bar

@onready var needle = $NeedleArrow
@onready var hit_window_rect = $HitWindow
@onready var center_dot = $CenterDot

var total_time: float = 0.0 # tracks total time (in ms), enabling us to display progress in rhythm bar based on progress towards next beat
var hit_window = GameSettings.HIT_WINDOW

func _ready():
	Signals.Beat_Pass.connect(beat_pass)
	# position center dot at center of rhythm bar
	center_dot.position.x = BAR_WIDTH / 2
	# make the hit window zone span 2 times the hit window value total (one on either side of center, for before & after beat passes)
	hit_window_rect.size.x = BAR_WIDTH
	hit_window_rect.position.x = 0
	# set the needle to start at left edge of bar
	needle.position.x = 0
	
func _process(delta):
	# Note: I used Claude SOnnet 4.6 to help generate much of this function. I then made edits as needed, and provided my own comments.
	total_time += delta * 1000.0 # add how much time has passed (units are ms)
	
	# change the needle position based on time (at left when hit window seconds away from beat, at right when hit window seconds after beat)
	var beat_interval = AudioConductor.beat_interval * 1000.0 # beat interval of song in ms
	var time_in_beat = fmod(total_time, beat_interval) # tracks time where we are in current beat
	
	# offset from center of needle, so that center is at hit_window ms into beat
	var offset = time_in_beat - hit_window 
	offset = clamp(offset, -hit_window, hit_window) # clamps needle to window
	
	# map time to needle position along bar
	var progress = (offset + hit_window) / (hit_window * 2)
	needle.position.x = progress * BAR_WIDTH

func beat_pass():
	center_dot.modulate = Color.GREEN # change center dot color to green for visual feedback on beat pass
	await get_tree().create_timer(AudioConductor.beat_interval * 0.25).timeout # leave dot green for fraction of beat_interval; adjusts based on song wpm
	center_dot.modulate = Color.WHITE # reset center dot color to normal

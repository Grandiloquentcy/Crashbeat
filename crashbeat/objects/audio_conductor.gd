extends Node2D

# access players as variables
@onready var music_player = %MusicPlayer
@onready var metronome_player = %MetronomePlayer

# will keep track of whdether we want to use the metronome (rhythm fighting) 
# or we want to play music by itself (main menu)
var metronome_enabled: bool = false
var beat_interval: float
var current_bpm: float: # stores bpm of current song
	set(new_bpm): # this is a setter, which will run logic whenever the current_bpm gets updated. I learned 
		# this syntax by asking Claude whether it was best practice to use getters and setters in an autoload
		# node like this audio conductor, or whether I could access properties directly and make logic changes
		# happen in some other way (the answer is yes!) 
		current_bpm = new_bpm
		# calculates interval at which each beat should play based on bpm
		beat_interval = 60.0 / current_bpm
# counts running total of time elapsed every frame
var frame_time_counter: float = 0.0
var time_until_next_beat: float: # variable that is dynamically set to keep track of time remaining until next beat
	get:
		if not metronome_enabled:
			return beat_interval
		return beat_interval - frame_time_counter

func _process(delta): # runs every visual frame of game. will use to keep track of elapsed time in song
	if metronome_enabled:
		frame_time_counter += delta # add elapsed time from last frame
		if frame_time_counter >= beat_interval: # detects when beat occurs based on frame time
			# var time_off = frame_time_counter - beat_interval 
			# if we find that latency is too high, can pass in time off to adjust user input to signal. this causes some complexity issues though
			beat_passed() 
			frame_time_counter -= beat_interval # reset the running total of time elapsed for next comparison
			# note the reason we avoid resetting it to 0 is so any time that is off will avoid carrying over into 
			# the next beat; the carryover will adjust it back
	
# function to make metronome tick and emit beat signal
func beat_passed():
	Signals.Beat_Pass.emit() # signal that beat has occurred
	await get_tree().create_timer(beat_interval * 0.5).timeout # set up timer to determine when half beat occurs
	# this way lets us reuse logic we already wrote for single beat passing
	Signals.Half_Beat_Pass.emit()
	
	# play the tick sound
	metronome_player.play_tick(preload("res://music/tick.wav"))
	
# helper function using MusicPlayer child node's methods to play music tracks
func play_music(stream, bpm):
	current_bpm = bpm # update bpm to match current song
	music_player.play_track(stream) # play the song
	
func stop_music():
	music_player.stop_track()
	if metronome_enabled:
		metronome_player.stop_metronome() # turn off metronome along w/ song

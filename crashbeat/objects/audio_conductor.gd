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
var last_beat_emit_time: float = -999.0

# init variables to store both normal and boss music tracks; enables switching music back and forth
var _normal_stream: AudioStream = null
var _normal_bpm: float = 0.0
var _boss_stream: AudioStream = null
var _boss_bpm: float = 0.0

func _ready():
	# initialize music and sfx to half volume
	set_volume("Music", 5.0)
	set_volume("SFX", 5.0)
	Signals.Boss_Fight_Started.connect(_on_boss_fight_started)
	Signals.Boss_Fight_Ended.connect(_on_boss_fight_ended)

func _process(delta): # runs every visual frame of game. will use to keep track of elapsed time in song
	if metronome_enabled and music_player.playing:
		var previous_time = frame_time_counter
		var song_pos = music_player.get_playback_position() + AudioServer.get_output_latency()
		frame_time_counter = fmod(song_pos, beat_interval)
		
		# check for half beat 
		if previous_time < beat_interval * 0.5 and frame_time_counter >= beat_interval * 0.5:
			Signals.Half_Beat_Pass.emit()
		# check for full beat
		if frame_time_counter < previous_time: 
			# note the reason we avoid resetting it to 0 is so any time that is off will avoid carrying over into 
			# the next beat; the carryover will adjust it back
			beat_passed() 
	
# function to make metronome tick and emit beat signal
func beat_passed():
	var now = Time.get_ticks_msec() / 1000.0
	if (now - last_beat_emit_time) < beat_interval * 0.5: # if time since last beat emitted is less than half a beat interval, means lag spike caused duplicate trigger so we ignore it
		return
	last_beat_emit_time = now
	Signals.Beat_Pass.emit() # signal that beat has occurred
	# play the tick sound
	metronome_player.play_tick(preload("res://music/tick.wav"))
	
# function to set volume for different audio buses (music, sfx, etc.)
func set_volume(bus: String, value: float):
	var bus_index = AudioServer.get_bus_index(bus)
	if value == 0: # should mute all sound instead of mapping it to quiet value
		AudioServer.set_bus_mute(bus_index, true)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, lerp(-40.0, 0.0, value / 10.0))
	
# helper function using MusicPlayer child node's methods to play music tracks
func play_music(stream, bpm):
	_normal_stream = stream
	_normal_bpm = bpm
	current_bpm = bpm # update bpm to match current song
	music_player.play_track(stream) # play the song
	
func stop_music():
	music_player.stop_track()
	if metronome_enabled:
		metronome_player.stop_metronome() # turn off metronome along w/ song

func set_boss_music(stream, bpm):
	_boss_stream = stream
	_boss_bpm = bpm
	
func _on_boss_fight_started():
	# play boss music and calculate rhythm based components using boss music bpm
	if _boss_stream == null:
		return
	current_bpm = _boss_bpm
	music_player.play_track(_boss_stream)
	
func _on_boss_fight_ended():
	# return to normal music
	if _normal_stream == null:
		return
	current_bpm = _normal_bpm
	music_player.play_track(_normal_stream)

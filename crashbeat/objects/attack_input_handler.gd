extends Node

# export annotation makes key_name variable editable in inspector for easier modification
# these variables define the attack keys we check whether the user is on beat for
@export var q_attack: String = "q"
@export var e_attack: String = "e"
@export var r_attack: String = "r"
@export var right_attack: String = "right_click"
@export var left_attack: String = "left_click"
@export var dash: String = "dash"  # dash key

# TODO: in future add different grading based on different closeness ranges (eg. perfect, great, etc.)
# we can then use that for different attack strengths
var HIT_WINDOW = GameSettings.HIT_WINDOW  # amt of ms user has to be within beat to count as successful press
var HALF_HIT_WINDOW = GameSettings.HALF_HIT_WINDOW

# pressed_key will keep track of which key was inputted to distinguish between attack types
var pressed_key: String = ""

# last_press_time will keep track of when attack key is pressed (in ms)
var last_press_time: float = -999999.9  # set this to an arbitrary low value to make sure it is out of hit window after each new beat

# beat_time will keep track of when beat is hit (in ms) using beat signal we already emitted through Audio Conductor
var beat_time: float

# last beat time will keep track of when last beat happened for post-beat input detection
var last_beat_time: float = -999999.9  # set this to an arbitrary low value to make sure it is out of hit window by default
var last_half_beat_time: float = -999999.9 # same as above, for half beat time
var combo_press_time: float = -999999.9 # separate tracker for timing of combo press
var combo_press_key: String = "" # tracks which key initiated combo/which combo type it is

# already_pressed will keep track of whether user has pressed an attack key this beat already (so they cannot spam)
var already_pressed: bool = false

func _ready():
	Signals.Beat_Pass.connect(beat_pass)
	Signals.Half_Beat_Pass.connect(half_beat_pass)
	Signals.Reset_Already_Pressed.connect(reset_attack)

func _input(event):  # I asked Claude how to keep time precisely, and it let me know I could use _input instead of _process together w/ Time.get_ticks_msec()
	# evaluate combo presses separately from standard attack presses, to avoid timing interference
	if event.is_action_pressed(e_attack) and not PlayerStats.combo_mode:
		combo_press_time = Time.get_ticks_msec()
		combo_press_key = e_attack
		already_pressed = false
		Signals.Combo_Initiated.emit("e") # signal received by player.gd; activates combo and resets already_pressed
		return
		
	if event.is_action_pressed(r_attack) and not PlayerStats.combo_mode:
		combo_press_time = Time.get_ticks_msec()
		combo_press_key = r_attack
		already_pressed = false
		Signals.Combo_Initiated.emit("r")
		return
		
	if event.is_action_pressed(q_attack) and not PlayerStats.combo_mode:
		combo_press_time = Time.get_ticks_msec()
		combo_press_key = q_attack
		already_pressed = false
		Signals.Combo_Initiated.emit("q")
		return
	
	# evaluate non-combo presses
	if event.is_action_pressed(left_attack):
		pressed_key = left_attack
	elif event.is_action_pressed(right_attack):
		pressed_key = right_attack
	elif event.is_action_pressed(dash):  # dash input
		pressed_key = dash
	else:
		# if no relevant key was pressed, we don't need to do any handling so we just escape this iteration
		return

	if already_pressed: 
		Signals.Attack_Failure.emit(pressed_key)
	else:
		var press_time = Time.get_ticks_msec()
		already_pressed = true  # after input, set already_pressed to true to indicate user pressed once this beat
		
		var is_on_beat: bool # keeps track of whether attack was executed on beat/half-beat/etc
		
		if PlayerStats.combo_mode:
			# during combo, successful rhythm attack if on full or half beat within hit window
			is_on_beat = abs(press_time - last_beat_time) <= HIT_WINDOW or abs(press_time - last_half_beat_time) <= HIT_WINDOW
			Signals.Clear_Feedback.emit()
			if is_on_beat:
				Signals.Attack_Success.emit(pressed_key)
			else:
				Signals.Attack_Failure.emit(pressed_key)
			pressed_key = ""
			last_press_time = -999999.9
		else: 
			# normal attack, full beat only counts for success
			is_on_beat = abs(press_time - last_beat_time) <= HIT_WINDOW
		
			if is_on_beat:  # check if press still within hit window of previous beat
				Signals.Clear_Feedback.emit()
				Signals.Attack_Success.emit(pressed_key)
				pressed_key = "" # reset pressed key so doesn't carry over during cooldown of one weapon
				last_press_time = -999999.9 # beat pass will now ignore the press once the next beat happens
			else:
				last_press_time = press_time  # set up the press for the next beat if within window

func reset_attack():
	already_pressed = false
	
func half_beat_pass():
	last_half_beat_time = Time.get_ticks_msec()
	
	# only want to evaluate presses on half beat if in combo mode
	if not PlayerStats.combo_mode:
		return
		
	already_pressed = false # reset so player can press on half beat
	
	if combo_press_time != -999999.9:
		if abs(last_half_beat_time - combo_press_time) <= HIT_WINDOW:
			Signals.Attack_Success.emit(combo_press_key)
		else:
			Signals.Attack_Failure.emit(combo_press_key)
		combo_press_time = -999999.9
		combo_press_key = ""

func beat_pass():
	last_beat_time = Time.get_ticks_msec()
	already_pressed = false
	Signals.Clear_Feedback.emit()  # clear previous feedback on each beat
	beat_time = last_beat_time
	
	# evaluate combo press separately to determine combo_on_beat in player.gd
	if combo_press_time != -999999.9:
		if abs(beat_time - combo_press_time) <= HIT_WINDOW:
			Signals.Attack_Success.emit(combo_press_key)
		else:
			Signals.Attack_Failure.emit(combo_press_key)
		combo_press_time = -999999.9
		combo_press_key = ""
	
	# evaluate non-combo attack key press
	if last_press_time == -999999.9:
		pass  # if the user didn't press any keys this beat, we don't want to do anything
	elif PlayerStats.combo_mode:
		pass # since half beat will handle evaluation for all combo mode inputs
	elif abs(beat_time - last_press_time) <= HIT_WINDOW:  # if the user pressed the key within the defined beat window
		Signals.Attack_Success.emit(pressed_key)
		last_press_time = -999999.9 # reset last press time so same attack press doesn't count for next beat
		pressed_key = "" # reset pressed key so doesn't cary over during cooldown of one weapon
	else:  # user pressed key off beat
		Signals.Attack_Failure.emit(pressed_key)
		last_press_time = -999999.9
		pressed_key = ""

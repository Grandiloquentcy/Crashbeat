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

# pressed_key will keep track of which key was inputted to distinguish between attack types
var pressed_key: String = ""

# last_press_time will keep track of when attack key is pressed (in ms)
var last_press_time: float = -999999.9  # set this to an arbitrary low value to make sure it is out of hit window after each new beat

# beat_time will keep track of when beat is hit (in ms) using beat signal we already emitted through Audio Conductor
var beat_time: float

# last beat time will keep track of when last beat happened for post-beat input detection
var last_beat_time: float = -999999.9  # set this to an arbitrary low value to make sure it is out of hit window by default

# already_pressed will keep track of whether user has pressed an attack key this beat already (so they cannot spam)
var already_pressed: bool = false

func _ready():
	Signals.Beat_Pass.connect(beat_pass)

func _input(event):  # I asked Claude how to keep time precisely, and it let me know I could use _input instead of _process together w/ Time.get_ticks_msec()
	if already_pressed:
		return  # don't do anything on user presses anymore if they already pressed once this beat
	if event.is_action_pressed(q_attack):
		pressed_key = q_attack
	elif event.is_action_pressed(e_attack):
		pressed_key = e_attack
	elif event.is_action_pressed(r_attack):
		pressed_key = r_attack
	elif event.is_action_pressed(left_attack):
		pressed_key = left_attack
	elif event.is_action_pressed(right_attack):
		pressed_key = right_attack
	elif event.is_action_pressed(dash):  # dash input
		pressed_key = dash
	else:
		# if no attack key was pressed, we don't need to do any handling so we just escape this iteration
		return

	var press_time = Time.get_ticks_msec()
	already_pressed = true  # after input, set already_pressed to true to indicate user pressed once this beat
	if abs(press_time - last_beat_time) <= HIT_WINDOW:  # check if press still within hit window of previous beat
		Signals.Clear_Feedback.emit()
		Signals.Attack_Success.emit(pressed_key)
		pressed_key = "" # reset pressed key so doesn't carry over during cooldown of one weapon
		last_press_time = -999999.9 # beat pass will now ignore the press once the next beat happens
	else:
		last_press_time = press_time  # set up the press for the next beat if within window

func beat_pass():
	already_pressed = false  # reset already_pressed for next beat
	last_beat_time = Time.get_ticks_msec()
	Signals.Clear_Feedback.emit()  # clear previous feedback on each beat
	beat_time = last_beat_time
	if last_press_time == -999999.9:
		pass  # if the user didn't press any keys this beat, we don't want to do anything
	elif abs(beat_time - last_press_time) <= HIT_WINDOW:  # if the user pressed the key within the defined beat window
		Signals.Attack_Success.emit(pressed_key)
	else:  # user pressed key off beat
		Signals.Attack_Failure.emit(pressed_key)
	last_press_time = -999999.9 # reset last_press_time again so same attack press doesn't count for next beat
	pressed_key = "" # reset pressed key so doesn't carry over during cooldown of one weapon

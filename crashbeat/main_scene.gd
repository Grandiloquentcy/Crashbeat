extends Node2D

func _ready():
	AudioConductor.metronome_enabled = true
	AudioConductor.play_music(preload("res://music/Creo - Dimension.mp3"), 120.0)

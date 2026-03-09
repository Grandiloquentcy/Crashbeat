extends Node2D

func _ready():
	AudioConductor.play_music(preload("res://music/Creo - Dimension.mp3"), 115.0)
	#await get_tree().create_timer(60.0/230.0-60.0/900.0).timeout
	AudioConductor.metronome_enabled = true
	$NavigationRegion2D.bake_navigation_polygon()

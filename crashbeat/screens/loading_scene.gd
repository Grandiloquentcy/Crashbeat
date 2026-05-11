extends Node

const MAIN_SCENE = "res://screens/main_scene.tscn"

@onready var progress_bar: ProgressBar = $CanvasLayer/Background/Center/VBoxContainer/ProgressBar
@onready var percent_label: Label = $CanvasLayer/Background/Center/VBoxContainer/PercentLabel

func _ready() -> void:
	ResourceLoader.load_threaded_request(MAIN_SCENE)

func _process(_delta: float) -> void:
	var progress = []
	var status = ResourceLoader.load_threaded_get_status(MAIN_SCENE, progress)
	if progress.size() > 0:
		var pct = int(progress[0] * 100.0)
		progress_bar.value = pct
		percent_label.text = str(pct) + "%"
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(MAIN_SCENE))
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		push_error("Failed to load main scene")

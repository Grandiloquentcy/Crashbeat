extends CanvasLayer

@onready var progress_bar: ProgressBar = $Background/VBoxContainer/ProgressBar
@onready var percent_label: Label = $Background/VBoxContainer/PercentLabel

func _ready() -> void:
	Signals.Dungeon_Gen_Progress.connect(_on_progress)

func _on_progress(phase: int, total: int) -> void:
	var pct = float(phase) / float(total) * 100.0
	progress_bar.value = pct
	percent_label.text = str(int(pct)) + "%"
	if phase == total:
		queue_free()

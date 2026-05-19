extends CanvasLayer

@onready var rank_label: RichTextLabel = $VBoxContainer/RankLabel
@onready var score_label: Label = $VBoxContainer/ScoreLabel
@onready var bonus_container: VBoxContainer = $VBoxContainer/BonusContainer

const BONUS_POPUP = preload("res://ui/bonus_popup.tscn")

const RANK_BBCODE: Array[String] = [
	"[color=hotpink]D[/color][color=cyan]ull[/color]",
	"[color=hotpink]C[/color][color=cyan]asual[/color]",
	"[color=hotpink]B[/color][color=cyan]right[/color]",
	"[color=hotpink]A[/color][color=cyan]stounding[/color]",
	"[color=hotpink]S[/color][color=cyan]tarstruck[/color]",
	"[color=cyan]exce[/color][color=hotpink]SS[/color][color=cyan]ive[/color]",
	"[color=cyan]cra[/color][color=hotpink]SSS[/color][color=cyan]hbeat[/color]"
]

func _ready() -> void:
	# Ensure BBCode and sizing are set up correctly via code
	rank_label.bbcode_enabled = true
	rank_label.fit_content = true
	rank_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	
	StyleMeter.style_changed.connect(_on_style_changed)
	StyleMeter.bonus_triggered.connect(_on_bonus_triggered)
	_update_hud(StyleMeter.score, StyleMeter.current_rank)

func _on_style_changed(score: float, rank: int, _rank_name: String) -> void:
	_update_hud(score, rank)

func _on_bonus_triggered(bonus_name: String, points: float) -> void:
	var popup = BONUS_POPUP.instantiate()
	bonus_container.add_child(popup)
	bonus_container.move_child(popup, 0)  # <-- pushes it to the top of the list
	popup.setup(bonus_name, points)

func _update_hud(score: float, rank: int) -> void:
	rank_label.text = RANK_BBCODE[rank]
	score_label.text = str(int(score))

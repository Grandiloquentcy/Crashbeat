extends CanvasLayer
# claude sonnet wrote the base of this and I made some edits
signal cutscene_finished

# how long each animation phase takes
var slide_duration : float = 0.8
var hold_duration  : float = 2.5

@onready var bar_top          : ColorRect = $BlackBarTop
@onready var bar_bottom       : ColorRect = $BlackBarBottom
@onready var card             : Control   = $Card
@onready var boss_name        : Label     = $Card/BossName
@onready var health_container : Control   = $HealthBarContainer
@onready var health_fill      : ColorRect = $HealthBarContainer/HealthBarFill
@onready var boss_name_label  : Label     = $HealthBarContainer/BossNameLabel

# store starting (hidden) and visible positions for each element
var bar_top_hidden  : Vector2
var bar_top_visible : Vector2
var bar_bot_hidden  : Vector2
var bar_bot_visible : Vector2
var card_hidden     : Vector2
var card_visible    : Vector2

var health_bar_width : float = 700.0  # match the width set in the Inspector

func _ready() -> void:
	bar_top.visible = false
	bar_bottom.visible = false
	card.visible = false
	health_container.modulate.a = 0.0
	visible = true  # keep canvas layer always visible

	# store positions
	bar_top_hidden = bar_top.position
	bar_bot_hidden = bar_bottom.position
	card_hidden    = card.position

	bar_top_visible = Vector2(bar_top.position.x, 0)
	bar_bot_visible = Vector2(bar_bottom.position.x, get_viewport().get_visible_rect().size.y - bar_bottom.size.y)
	card_visible    = Vector2(get_viewport().get_visible_rect().size.x - card.size.x - 40, card.position.y)

func play() -> void:
	visible = true
	await _slide_in()
	await get_tree().create_timer(hold_duration).timeout
	await _slide_out()
	# hide just the cutscene elements, not the whole canvas layer
	bar_top.visible = false
	bar_bottom.visible = false
	card.visible = false
	cutscene_finished.emit()

func show_healthbar(display_name: String) -> void:
	boss_name_label.text = display_name
	visible = true  # canvas layer stays visible for the healthbar
	# fade the healthbar in
	var tween = create_tween()
	tween.tween_property(health_container, "modulate:a", 1.0, 0.5)

func update_health(current: float, maximum: float) -> void:
	# smoothly shrink the bar as boss takes damage
	var percent = clamp(current / maximum, 0.0, 1.0)
	var tween = create_tween()
	tween.tween_property(health_fill, "size:x", health_bar_width * percent, 0.15)

func _slide_in() -> void:
	bar_top.visible = true
	bar_bottom.visible = true
	card.visible = true
	var tween = create_tween().set_parallel(true)
	tween.tween_property(bar_top,    "position", bar_top_visible, slide_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.tween_property(bar_bottom, "position", bar_bot_visible, slide_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.tween_property(card,       "position", card_visible,    slide_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	await tween.finished

func _slide_out() -> void:
	var tween = create_tween().set_parallel(true)
	tween.tween_property(bar_top,    "position", bar_top_hidden, slide_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	tween.tween_property(bar_bottom, "position", bar_bot_hidden, slide_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	tween.tween_property(card,       "position", card_hidden,    slide_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	await tween.finished

func hide_healthbar() -> void:
	var tween = create_tween()
	tween.tween_property(health_container, "modulate:a", 0.0, 0.5)

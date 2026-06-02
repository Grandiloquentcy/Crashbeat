extends CanvasLayer

signal upgrade_selected(upgrade_id: String)

var slide_duration: float = 0.4
var upgrades: Array = []

@onready var background    : TextureRect   = $Root/Background
@onready var top_accent    : ColorRect     = $Root/TopAccent
@onready var bottom_accent : ColorRect     = $Root/BottomAccent
@onready var left_accent   : ColorRect     = $Root/LeftAccent
@onready var right_accent  : ColorRect     = $Root/RightAccent
@onready var cards         : VBoxContainer = $Root/CardsContainer
@onready var card_nodes    : Array = [
	$Root/CardsContainer/Card1,
	$Root/CardsContainer/Card2,
	$Root/CardsContainer/Card3
]

var top_hidden    : Vector2 = Vector2(0, -30)
var bottom_hidden : Vector2 = Vector2(0, 648)
var left_hidden   : Vector2 = Vector2(-30, 0)
var right_hidden  : Vector2 = Vector2(1154, 0)

var top_visible    : Vector2 = Vector2(0, 0)
var bottom_visible : Vector2 = Vector2(0, 618)
var left_visible   : Vector2 = Vector2(0, 0)
var right_visible  : Vector2 = Vector2(1124, 0)

func _input(event: InputEvent) -> void:
	if visible:
		if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
			get_viewport().set_input_as_handled()

# pool_data shape: { "common": Array, "rare": Array, "rare_chance": float }
func _pick_random_upgrades(pool_data: Dictionary) -> void:
	var common_pool = pool_data.get("common", []).duplicate()
	var rare_pool   = pool_data.get("rare",   []).duplicate()
	var rare_chance = pool_data.get("rare_chance", 0.0)

	common_pool.shuffle()
	upgrades.clear()

	if rare_pool.size() > 0 and randf() <= rare_chance and common_pool.size() >= 2:
		rare_pool.shuffle()
		upgrades.append(rare_pool[0])
		upgrades.append(common_pool[0])
		upgrades.append(common_pool[1])
	else:
		upgrades = common_pool.slice(0, min(3, common_pool.size()))

	upgrades.shuffle()

func _setup_cards() -> void:
	for i in card_nodes.size():
		var card    = card_nodes[i]
		var upgrade = upgrades[i]

		card.get_node("CardContent/UpgradeName").text = upgrade["name"]
		card.get_node("CardContent/UpgradeDesc").text = upgrade["desc"]

		var is_rare     = upgrade.has("rarity") and upgrade["rarity"] == "rare"
		var base_color  = Color(1.0, 0.84, 0.0) if is_rare else Color(1.0, 1.0, 1.0)
		var hover_color = Color(1.3, 1.1, 0.5)  if is_rare else Color(1.3, 1.3, 1.0)

		card.modulate = base_color
		var id = upgrade["id"]

		card.mouse_entered.connect(func():
			var t = create_tween()
			t.tween_property(card, "modulate", hover_color, 0.1)
		)
		card.mouse_exited.connect(func():
			var t = create_tween()
			t.tween_property(card, "modulate", base_color, 0.1)
		)
		card.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_on_card_clicked(id)
		)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cards.modulate.a = 0.0
	visible = false

func play(pool_data: Dictionary) -> void:
	_pick_random_upgrades(pool_data)
	_setup_cards()

	layer = 10
	get_tree().paused = true
	visible = true
	background.modulate.a = 0.0

	var card_tween = create_tween().set_parallel(true)
	card_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	card_tween.tween_property(background, "modulate:a", 1.0, 0.4)
	card_tween.tween_property(cards,      "modulate:a", 1.0, 0.4)
	await card_tween.finished

	var accent_tween = create_tween().set_parallel(true)
	accent_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	accent_tween.tween_property(top_accent,    "position", top_visible,    slide_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	accent_tween.tween_property(bottom_accent, "position", bottom_visible, slide_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	accent_tween.tween_property(left_accent,   "position", left_visible,   slide_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	accent_tween.tween_property(right_accent,  "position", right_visible,  slide_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	await accent_tween.finished

func _slide_out() -> void:
	var tween = create_tween().set_parallel(true)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(background,    "modulate:a", 0.0,           slide_duration)
	tween.tween_property(cards,         "modulate:a", 0.0,           slide_duration)
	tween.tween_property(top_accent,    "position",   top_hidden,    slide_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	tween.tween_property(bottom_accent, "position",   bottom_hidden, slide_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	tween.tween_property(left_accent,   "position",   left_hidden,   slide_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	tween.tween_property(right_accent,  "position",   right_hidden,  slide_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	await tween.finished

func _on_card_clicked(upgrade_id: String) -> void:
	get_tree().paused = false
	upgrade_selected.emit(upgrade_id)
	await _slide_out()
	visible = false
	var player = get_tree().get_nodes_in_group("player")[0]
	player.set_process_input(true)
	player.set_physics_process(true)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(true)
		enemy.set_process(true)
	queue_free()

func _on_close_button_pressed() -> void:
	get_tree().paused = false
	await _slide_out()
	visible = false
	var player = get_tree().get_nodes_in_group("player")[0]
	player.set_process_input(true)
	player.set_physics_process(true)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(true)
		enemy.set_process(true)
	queue_free()

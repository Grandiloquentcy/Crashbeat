extends CanvasLayer

signal upgrade_selected(upgrade_id: String)

var slide_duration: float = 0.4

# full upgrade pool — all possible upgrades
var upgrade_pool: Array = [
	{
		"id": "upgrade_med_speed",
		"name": "Light Armor",
		"desc": "Move speed increased by 25%, Health decreased by 10."
	},
	{
		"id": "upgrade_med_sword",
		"name": "Sharper Edge",
		"desc": "Sword damage increased by 50%."
	},
	{
		"id": "upgrade_med_health",
		"name": "Iron Will",
		"desc": "Max health increased by 25."
	},
	{
		"id": "upgrade_med_beat",
		"name": "War Drum",
		"desc": "Beat hit window increased by 50%."
	},
	{
		"id": "upgrade_med_cd",
		"name": "Nimble Hands",
		"desc": "Failed attack cooldowns decreased by 50%."
	},
	{
		"id": "upgrade_med_onbeat",
		"name": "Battle Hymn",
		"desc": "On beat attack damage increased by 70%."
	},
	{
		"id": "upgrade_med_offbeat",
		"name": "Blood Tithe",
		"desc": "Off beat damage increased by 100%."
	},
	{
		"id": "upgrade_med_spear",
		"name": "Executioner's Weight",
		"desc": "Spear damage doubled, off beat cooldown also doubled."
	},
	{
		"id": "upgrade_med_charge",
		"name": "Shadow Step",
		"desc": "Invincible dash window increased by 50%."
	},
	{
		"id": "upgrade_med_heavyarmor",
		"name": "Bastion",
		"desc": "Max health increased by 75, movespeed decreased by 15%."
	},
]

# the 3 upgrades picked for this offering — populated in _ready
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

# hidden positions (where each accent starts, off screen)
var top_hidden    : Vector2 = Vector2(0, -30)
var bottom_hidden : Vector2 = Vector2(0, 648)
var left_hidden   : Vector2 = Vector2(-30, 0)
var right_hidden  : Vector2 = Vector2(1154, 0)

# visible positions (where each accent slides to)
var top_visible    : Vector2 = Vector2(0, 0)
var bottom_visible : Vector2 = Vector2(0, 618)
var left_visible   : Vector2 = Vector2(0, 0)
var right_visible  : Vector2 = Vector2(1124, 0)

# blocks all inputs except left click while menu is open
func _input(event: InputEvent) -> void:
	if visible:
		if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
			get_viewport().set_input_as_handled()

func _pick_random_upgrades() -> void:
	# shuffle a copy of the pool and take the first 3
	var pool_copy = upgrade_pool.duplicate()
	pool_copy.shuffle()
	upgrades = pool_copy.slice(0, 3)

func _ready() -> void:
	# set accents to hidden positions
	top_accent.position    = top_hidden
	bottom_accent.position = bottom_hidden
	left_accent.position   = left_hidden
	right_accent.position  = right_hidden

	# pick 3 random upgrades from the pool
	_pick_random_upgrades()

	# populate cards with upgrade data and connect clicks
	for i in card_nodes.size():
		var card = card_nodes[i]
		card.get_node("CardContent/UpgradeName").text = upgrades[i]["name"]
		card.get_node("CardContent/UpgradeDesc").text = upgrades[i]["desc"]
		var id = upgrades[i]["id"]

		# hover highlight
		card.mouse_entered.connect(func():
			var t = create_tween()
			t.tween_property(card, "modulate", Color(1.3, 1.3, 1.0), 0.1)
		)
		card.mouse_exited.connect(func():
			var t = create_tween()
			t.tween_property(card, "modulate", Color(1.0, 1.0, 1.0), 0.1)
		)

		# click to select
		card.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_on_card_clicked(id)
		)

	cards.modulate.a = 0.0
	visible = false

func play() -> void:
	visible = true
	background.modulate.a = 0.0  # start transparent

	# fade background and cards in together
	var card_tween = create_tween().set_parallel(true)
	card_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	card_tween.tween_property(background, "modulate:a", 1.0, 0.4)
	card_tween.tween_property(cards, "modulate:a", 1.0, 0.4)
	await card_tween.finished

	# accents slide in after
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
	upgrade_selected.emit(upgrade_id)
	await _slide_out()
	visible = false

	# unfreeze player
	var player = get_tree().get_nodes_in_group("player")[0]
	player.set_process_input(true)
	player.set_physics_process(true)

	# unfreeze all enemies
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(true)
		enemy.set_process(true)

	queue_free()

extends CanvasLayer

signal upgrade_selected(upgrade_id: String)

var slide_duration: float = 0.4

# full upgrade pool — all possible upgrades
var upgrade_pool: Array = [
	{
		"id": "upgrade_med_speed",
		"name": "Light Armor",
		"desc": "Move speed increased by 25%, Health decreased by 10.",
		"cost": 3
	},
	{
		"id": "upgrade_med_sword",
		"name": "Sharper Edge",
		"desc": "Sword damage increased by 50%.",
		"cost": 3
	},
	{
		"id": "upgrade_med_health",
		"name": "Iron Will",
		"desc": "Max health increased by 25.",
		"cost": 3
	},
	{
		"id": "upgrade_med_beat",
		"name": "War Drum",
		"desc": "Beat hit window increased by 50%.",
		"cost": 3
	},
	{
		"id": "upgrade_med_cd",
		"name": "Nimble Hands",
		"desc": "Failed attack cooldowns decreased by 50%.",
		"cost": 3
	},
	{
		"id": "upgrade_med_onbeat",
		"name": "Battle Hymn",
		"desc": "On beat attack damage increased by 70%.",
		"cost": 3
	},
	{
		"id": "upgrade_med_offbeat",
		"name": "Blood Tithe",
		"desc": "Off beat damage increased by 100%.",
		"cost": 4
	},
	{
		"id": "upgrade_med_spear",
		"name": "Executioner's Weight",
		"desc": "Spear damage doubled, off beat cooldown also doubled.",
		"cost": 4
	},
	{
		"id": "upgrade_med_charge",
		"name": "Shadow Step",
		"desc": "Invincible dash window increased by 50%.",
		"cost": 4
	},
	{
		"id": "upgrade_med_heavyarmor",
		"name": "Bastion",
		"desc": "Max health increased by 75, movespeed decreased by 15%.",
		"cost": 5
	},
]

var rare_upgrade_pool: Array = [
	{
		"id": "upgrade_rare_chariot",
		"name": "The King's Chariot",
		"desc": "Perfect dash into enemies to bash them, dealing huge damage and extending invincibility.",
		"rarity": "rare",
		"cost": 8
	},
	{
		"id": "upgrade_rare_burning",
		"name": "Burning Blade",
		"desc": "Hitting an enemy with any attack deals additional damage over time.",
		"rarity": "rare",
		"cost": 8
	},
	{
		"id": "upgrade_rare_queens",
		"name": "The Queen's Gambit",
		"desc": "Hits heal 1 HP. Missing a beat removes 6 HP.",
		"rarity": "rare",
		"cost": 8
	}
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
	var pool_copy = upgrade_pool.duplicate()
	pool_copy.shuffle()
	upgrades.clear()
	
	# 20% chance for a rare upgrade
	if randf() <= 1:
		var rare_copy = rare_upgrade_pool.duplicate()
		rare_copy.shuffle()
		upgrades.append(rare_copy[0]) # Add 1 rare
		upgrades.append(pool_copy[0]) # Add 2 standard
		upgrades.append(pool_copy[1])
	else:
		upgrades = pool_copy.slice(0, 3) # 3 standard
		
	upgrades.shuffle() # Mix the rare card into a random position

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # ensure upgrade code runs even when game is paused
	_pick_random_upgrades()

	for i in card_nodes.size():
		var card = card_nodes[i]
		var upgrade = upgrades[i]
		var cost = upgrade.get("cost", 0)
		var can_afford = PlayerStats.currency >= cost # keeps track of whether player can afford upgrade
		card.get_node("CardContent/UpgradeName").text = upgrades[i]["name"]
		card.get_node("CardContent/UpgradeDesc").text = upgrades[i]["desc"]
		card.get_node("CardContent/UpgradeCost/CountLabel").text = "X" + str(cost)

		# Rare embellishment logic
		var is_rare = upgrades[i].has("rarity") and upgrades[i]["rarity"] == "rare"
		var base_color = Color(1.0, 0.84, 0.0) if is_rare else Color(1.0, 1.0, 1.0) # Gold if rare
		var hover_color = Color(1.3, 1.1, 0.5) if is_rare else Color(1.3, 1.3, 1.0)
		
		# grey out card color if player can't afford it rn
		if not can_afford:
			base_color = Color(0.4, 0.4, 0.4)
			hover_color = Color(0.4, 0.4, 0.4)
			
		card.modulate = base_color
		var id = upgrade["id"]

		card.mouse_entered.connect(func():
			if PlayerStats.currency >= cost:
				var t = create_tween()
				t.tween_property(card, "modulate", hover_color, 0.1)
		)
		card.mouse_exited.connect(func():
			if PlayerStats.currency >= cost:
				var t = create_tween()
				t.tween_property(card, "modulate", base_color, 0.1)
		)

		card.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				if PlayerStats.currency >= cost:
					_on_card_clicked(id, cost)
		)
		
	cards.modulate.a = 0.0
	visible = false

func play() -> void:
	layer = 10 # set to high layer so it renders over everything else (previously style hud was still visible)
	get_tree().paused = true # pause game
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

func _on_card_clicked(upgrade_id: String, cost: int) -> void:
	get_tree().paused = false # unpause game
	PlayerStats.currency -= cost # make player pay for upgrade
	Signals.Currency_Changed.emit(PlayerStats.currency)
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


func _on_close_button_pressed() -> void:
	get_tree().paused = false # unpause game
	await _slide_out()
	visible = false
	var player = get_tree().get_nodes_in_group("player")[0]
	player.set_process_input(true)
	player.set_physics_process(true)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(true)
		enemy.set_process(true)
	queue_free()

extends Node

var ui_preload = preload("res://ui/upgrade_ui.tscn")

# ── POOL 1 ────────────────────────────────────────────────────────────────────
var _pool_1_common: Array = [
	{"id": "upgrade_med_speed",      "name": "Light Armor",         "desc": "Move speed increased by 25%. Health decreased by 10."},
	{"id": "upgrade_med_sword",      "name": "Sharper Edge",         "desc": "Sword damage increased by 50%."},
	{"id": "upgrade_med_health",     "name": "Iron Will",            "desc": "Max health increased by 25."},
	{"id": "upgrade_med_beat",       "name": "War Drum",             "desc": "Beat hit window increased by 50%."},
	{"id": "upgrade_med_cd",         "name": "Nimble Hands",         "desc": "Failed attack cooldowns decreased by 50%."},
	{"id": "upgrade_med_onbeat",     "name": "Battle Hymn",          "desc": "On beat attack damage increased by 70%."},
	{"id": "upgrade_med_offbeat",    "name": "Blood Tithe",          "desc": "Off beat damage increased by 100%."},
	{"id": "upgrade_med_spear",      "name": "Executioner's Weight", "desc": "Spear damage doubled, off beat cooldown also doubled."},
	{"id": "upgrade_med_charge",     "name": "Shadow Step",          "desc": "Invincible dash window increased by 50%."},
	{"id": "upgrade_med_heavyarmor", "name": "Bastion",              "desc": "Max health increased by 75. Move speed decreased by 15%."},
]
var _pool_1_rare: Array = [
	{"id": "upgrade_rare_chariot", "name": "The King's Chariot", "desc": "Perfect dash into enemies to bash them, dealing huge damage and extending invincibility.", "rarity": "rare"},
	{"id": "upgrade_rare_burning", "name": "Burning Blade",      "desc": "Hitting an enemy with any attack deals additional damage over time.",                      "rarity": "rare"},
	{"id": "upgrade_rare_queens",  "name": "The Queen's Gambit", "desc": "Hits heal 1 HP. Missing a beat removes 6 HP.",                                             "rarity": "rare"},
]
var _pool_1_rare_chance: float = 0.2

# ── POOL 2 — Ancient Egypt ────────────────────────────────────────────────────
var _pool_2_common: Array = [
	{"id": "upgrade_eg_eyeofra",    "name": "Eye of Ra",         "desc": "On-beat attacks deal +30% damage and have a 25% chance to ignite enemies."},
	{"id": "upgrade_eg_scarab",     "name": "Scarab Shell",      "desc": "Reduce all incoming damage by 3, flat."},
	{"id": "upgrade_eg_sandveil",   "name": "Sand Veil",         "desc": "Invincible dash window increased by 50%. Dash speed increased by 25%."},
	{"id": "upgrade_eg_nile",       "name": "Nile's Blessing",   "desc": "Max health increased by 45. Heal to full."},
	{"id": "upgrade_eg_ankh",       "name": "Ankh Stride",       "desc": "Move speed increased by 20%. Dash speed increased by 25%."},
	{"id": "upgrade_eg_mummy",      "name": "Mummy's Wraps",     "desc": "Move speed decreased by 15%. Max health increased by 50. Incoming damage reduced by 1."},
	{"id": "upgrade_eg_dance",      "name": "Pharaoh's Dance",   "desc": "Beat hit window increased by 25%. Move speed increased by 10%."},
	{"id": "upgrade_eg_hunger",     "name": "The Hunger",        "desc": "Off-beat attacks deal 200% more damage. Lose 15 max health."},
	{"id": "upgrade_eg_khopesh",    "name": "Obsidian Khopesh",  "desc": "Sword size increased by 25%. Sword damage increased by 35%."},
	{"id": "upgrade_eg_rite",       "name": "Rite of Passage",   "desc": "Combo attacks deal 70% more damage."},
	{"id": "upgrade_eg_jackal",     "name": "Jackal's Edge",     "desc": "On-beat attacks deal 80% more damage."},
]
var _pool_2_rare: Array = [
	{"id": "upgrade_eg_osiris",   "name": "Osiris Reborn",    "desc": "Upon death, revive once at 50% health. Max health reduced by 25.", "rarity": "rare"},
	{"id": "upgrade_eg_prowess",  "name": "Musical Prowess",  "desc": "Style bonus multiplier increased by 25%.",                         "rarity": "rare"},
	{"id": "upgrade_eg_apophis",  "name": "Curse of Apophis", "desc": "On-beat hits stack venom on enemies. At 5 stacks, deal 150 burst damage. Missing a beat resets all stacks on all enemies.", "rarity": "rare"},
]
var _pool_2_rare_chance: float = 0.2

# ── POOL 3 — Cyberpunk (placeholders) ────────────────────────────────────────
var _pool_3_common: Array = [
	{"id": "upgrade_cy_01", "name": "Neural Spike",      "desc": "[Placeholder — Pool 3]"},
	{"id": "upgrade_cy_02", "name": "Subdermal Plating", "desc": "[Placeholder — Pool 3]"},
	{"id": "upgrade_cy_03", "name": "Overclock",         "desc": "[Placeholder — Pool 3]"},
	{"id": "upgrade_cy_04", "name": "Ghost Protocol",    "desc": "[Placeholder — Pool 3]"},
	{"id": "upgrade_cy_05", "name": "Reflex Loop",       "desc": "[Placeholder — Pool 3]"},
]
var _pool_3_rare: Array = [
	{"id": "upgrade_cy_rare_01", "name": "The Grid", "desc": "[Rare Placeholder — Pool 3]", "rarity": "rare"},
]
var _pool_3_rare_chance: float = 0.2

# ── Lookup (auto-built, no duplicate data) ────────────────────────────────────
var _upgrade_lookup: Dictionary = {}

func _ready() -> void:
	_build_upgrade_lookup()

func _build_upgrade_lookup() -> void:
	var all_pools = [
		_pool_1_common, _pool_1_rare,
		_pool_2_common, _pool_2_rare,
		_pool_3_common, _pool_3_rare,
	]
	for pool in all_pools:
		for upgrade in pool:
			_upgrade_lookup[upgrade["id"]] = upgrade

func _get_pool_data(pool_id: int) -> Dictionary:
	match pool_id:
		1: return {"common": _pool_1_common, "rare": _pool_1_rare, "rare_chance": _pool_1_rare_chance}
		2: return {"common": _pool_2_common, "rare": _pool_2_rare, "rare_chance": _pool_2_rare_chance}
		3: return {"common": _pool_3_common, "rare": _pool_3_rare, "rare_chance": _pool_3_rare_chance}
	push_warning("UpgradeManager: unknown pool_id %d — defaulting to pool 1" % pool_id)
	return {"common": _pool_1_common, "rare": _pool_1_rare, "rare_chance": _pool_1_rare_chance}

func show_upgrade_ui(pool_id: int = 1) -> void:
	var player = get_tree().get_nodes_in_group("player")[0]
	player.set_process_input(false)
	player.set_physics_process(false)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
		enemy.set_process(false)

	var ui = ui_preload.instantiate()
	get_tree().root.add_child(ui)
	ui.play(_get_pool_data(pool_id))
	ui.upgrade_selected.connect(func(id: String): _apply_upgrade(id))

func _apply_upgrade(id: String) -> void:
	match id:
		# ── Pool 1 ────────────────────────────────────────────────────────────
		"upgrade_med_speed":
			PlayerStats.move_speed *= 1.25
			PlayerStats.max_health -= 10.0
			PlayerStats.current_health -= 10.0
		"upgrade_med_sword":
			PlayerStats.sword_damage_success *= 1.5
			PlayerStats.sword_damage_failure *= 1.5
		"upgrade_med_health":
			PlayerStats.max_health += 25.0
			PlayerStats.current_health = minf(PlayerStats.current_health + 25.0, PlayerStats.max_health)
		"upgrade_med_beat":
			GameSettings.HIT_WINDOW *= 1.5
		"upgrade_med_cd":
			PlayerStats.spear_cooldown *= 0.5
			PlayerStats.sword_cooldown *= 0.5
		"upgrade_med_onbeat":
			PlayerStats.sword_damage_success *= 1.7
			PlayerStats.spear_damage_success *= 1.7
		"upgrade_med_offbeat":
			PlayerStats.sword_damage_failure *= 2.0
			PlayerStats.spear_damage_failure *= 2.0
		"upgrade_med_spear":
			PlayerStats.spear_damage_success *= 2.0
			PlayerStats.spear_cooldown *= 2.0
		"upgrade_med_charge":
			PlayerStats.dash_duration *= 1.5
		"upgrade_med_heavyarmor":
			PlayerStats.max_health += 75.0
			PlayerStats.current_health = minf(PlayerStats.current_health + 75.0, PlayerStats.max_health)
			PlayerStats.move_speed *= 0.85
		"upgrade_rare_chariot":
			PlayerStats.has_kings_chariot = true
		"upgrade_rare_burning":
			PlayerStats.has_burning_blade = true
		"upgrade_rare_queens":
			PlayerStats.has_queens_gambit = true

		# ── Pool 2 — Egypt ────────────────────────────────────────────────────

		"upgrade_eg_eyeofra":
			# Flags handled in player.gd attack_success; burn reuses burning blade system
			PlayerStats.eye_of_ra_active = true

		"upgrade_eg_scarab":
			# Stacks additively with Mummy's Wraps reduction
			PlayerStats.scarab_shell_active = true
			PlayerStats.flat_damage_reduction += 3.0

		"upgrade_eg_sandveil":
			PlayerStats.dash_duration *= 1.5
			PlayerStats.dash_speed *= 1.25

		"upgrade_eg_nile":
			PlayerStats.max_health += 45.0
			PlayerStats.current_health = PlayerStats.max_health   # heal to full

		"upgrade_eg_ankh":
			PlayerStats.move_speed *= 1.20
			PlayerStats.dash_speed *= 1.25

		"upgrade_eg_mummy":
			PlayerStats.move_speed *= 0.85
			PlayerStats.max_health += 50.0
			PlayerStats.current_health = minf(PlayerStats.current_health + 50.0, PlayerStats.max_health)
			PlayerStats.flat_damage_reduction += 1.0

		"upgrade_eg_dance":
			GameSettings.HIT_WINDOW *= 1.25
			PlayerStats.move_speed *= 1.10

		"upgrade_eg_hunger":
			PlayerStats.the_hunger_active = true
			PlayerStats.hunger_offbeat_multiplier = 3.0           # ×3 total (200% more = original + 200%)
			PlayerStats.max_health -= 15.0
			PlayerStats.current_health = minf(PlayerStats.current_health, PlayerStats.max_health)

		"upgrade_eg_khopesh":
			PlayerStats.sword_size_scale *= 1.25
			PlayerStats.sword_damage_success *= 1.35
			PlayerStats.sword_damage_failure *= 1.35

		"upgrade_eg_rite":
			PlayerStats.rite_of_passage_active = true
			PlayerStats.combo_damage_multiplier *= 1.70
			# Bake multiplier into combo damage values so no per-spawn overhead
			PlayerStats.combo_e_damage *= PlayerStats.combo_damage_multiplier
			PlayerStats.combo_r_damage *= PlayerStats.combo_damage_multiplier
			PlayerStats.combo_q_damage *= PlayerStats.combo_damage_multiplier

		"upgrade_eg_jackal":
			PlayerStats.jackals_edge_active = true
			PlayerStats.jackals_edge_multiplier = 1.80            # +80%

		# ── Pool 2 Rares ──────────────────────────────────────────────────────

		"upgrade_eg_osiris":
			PlayerStats.has_osiris_reborn = true
			PlayerStats.osiris_revive_available = true
			PlayerStats.max_health -= 25.0
			PlayerStats.current_health = minf(PlayerStats.current_health, PlayerStats.max_health)

		"upgrade_eg_prowess":
			PlayerStats.has_musical_prowess = true
			PlayerStats.style_bonus_multiplier *= 1.25

		"upgrade_eg_apophis":
			PlayerStats.has_curse_of_apophis = true

		# ── Pool 3 (TODO) ─────────────────────────────────────────────────────
		"upgrade_cy_01", "upgrade_cy_02", "upgrade_cy_03", "upgrade_cy_04", "upgrade_cy_05":
			pass
		"upgrade_cy_rare_01":
			pass

	if _upgrade_lookup.has(id):
		PlayerStats.collected_upgrades.append(_upgrade_lookup[id])
	PlayerStats.stats_changed.emit()
	print("Applied upgrade: ", id)

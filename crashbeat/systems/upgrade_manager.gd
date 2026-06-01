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
	{"id": "upgrade_eg_osiris",  "name": "Osiris Reborn",    "desc": "Upon death, revive once at 50% health. Max health reduced by 25.",                                                                "rarity": "rare"},
	{"id": "upgrade_eg_prowess", "name": "Musical Prowess",  "desc": "Style bonus multiplier increased by 25%.",                                                                                        "rarity": "rare"},
	{"id": "upgrade_eg_apophis", "name": "Curse of Apophis", "desc": "On-beat hits stack venom on enemies. At 5 stacks, deal 150 burst damage. Missing a beat resets all stacks on all enemies.",      "rarity": "rare"},
]
var _pool_2_rare_chance: float = 0.2

# ── POOL 3 — Cyberpunk ────────────────────────────────────────────────────────
var _pool_3_common: Array = [
	{"id": "upgrade_cy_neural",    "name": "Neural Spike",        "desc": "Spear damage doubled. Move speed reduced by 5%."},
	{"id": "upgrade_cy_ghost",     "name": "Ghost Protocol",      "desc": "Dash invincibility window increased by 20%. Move speed increased by 15%. Dodge style bonus doubled."},
	{"id": "upgrade_cy_overclock", "name": "Overclock",           "desc": "Combo attacks deal double damage."},
	{"id": "upgrade_cy_splice",    "name": "Splice Armor",        "desc": "Max health increased by 125. Move speed reduced by 15%. Dash speed reduced by 20%."},
	{"id": "upgrade_cy_blackice",  "name": "Black Ice Blade",     "desc": "Sword damage doubled. Off-beat attacks no longer deal sword damage."},
	{"id": "upgrade_cy_eyeaug",    "name": "Eye Augmentation",    "desc": "Combo attacks deal 25% more damage. Long distance style bonus is 5x more effective."},
	{"id": "upgrade_cy_siphon",    "name": "Data Siphon",         "desc": "Killing an enemy while in a combo heals 5 HP."},
	{"id": "upgrade_cy_legs",      "name": "Leg Implants",        "desc": "Max health reduced by 50. Move speed increased by 35%. Dash speed increased by 25%."},
	{"id": "upgrade_cy_mental",    "name": "Mental Fortification","desc": "All style rank damage bonuses are 25% more effective."},
	{"id": "upgrade_cy_cyberplate","name": "Cyber Plating",       "desc": "Max health increased by 50. Move speed increased by 10%."},
]
var _pool_3_rare: Array = [
	{"id": "upgrade_cy_flatline", "name": "Flatline",        "desc": "HP is set to 1. All attacks deal 3x damage. Combos deal 4x damage. All style bonuses are worth double.",   "rarity": "rare"},
	{"id": "upgrade_cy_vr",       "name": "Virtual Reality", "desc": "Your style rank cannot drop below Bright. You can never fall below 500 style score.",                       "rarity": "rare"},
	{"id": "upgrade_cy_locked",   "name": "Locked In",       "desc": "You can no longer lose style. All style gains are 80% less effective. Style thresholds are 50% higher.",    "rarity": "rare"},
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
			PlayerStats.eye_of_ra_active = true
		"upgrade_eg_scarab":
			PlayerStats.scarab_shell_active = true
			PlayerStats.flat_damage_reduction += 3.0
		"upgrade_eg_sandveil":
			PlayerStats.dash_duration *= 1.5
			PlayerStats.dash_speed *= 1.25
		"upgrade_eg_nile":
			PlayerStats.max_health += 45.0
			PlayerStats.current_health = PlayerStats.max_health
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
			PlayerStats.hunger_offbeat_multiplier = 3.0
			PlayerStats.max_health -= 15.0
			PlayerStats.current_health = minf(PlayerStats.current_health, PlayerStats.max_health)
		"upgrade_eg_khopesh":
			PlayerStats.sword_size_scale *= 1.25
			PlayerStats.sword_damage_success *= 1.35
			PlayerStats.sword_damage_failure *= 1.35
		"upgrade_eg_rite":
			PlayerStats.rite_of_passage_active = true
			PlayerStats.combo_damage_multiplier *= 1.70
			PlayerStats.combo_e_damage *= PlayerStats.combo_damage_multiplier
			PlayerStats.combo_r_damage *= PlayerStats.combo_damage_multiplier
			PlayerStats.combo_q_damage *= PlayerStats.combo_damage_multiplier
		"upgrade_eg_jackal":
			PlayerStats.jackals_edge_active = true
			PlayerStats.jackals_edge_multiplier = 1.80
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

		# ── Pool 3 — Cyberpunk ────────────────────────────────────────────────

		"upgrade_cy_neural":
			PlayerStats.spear_damage_success *= 2.0
			PlayerStats.spear_damage_failure *= 2.0
			PlayerStats.move_speed *= 0.95

		"upgrade_cy_ghost":
			PlayerStats.ghost_protocol_active = true
			PlayerStats.dash_duration *= 1.20
			PlayerStats.move_speed *= 1.15
			# StyleMeter.award_dodge() reads ghost_protocol_active and doubles the bonus.

		"upgrade_cy_overclock":
			# Bake ×2 directly into combo damage values, consistent with Rite of Passage.
			PlayerStats.combo_e_damage *= 2.0
			PlayerStats.combo_r_damage *= 2.0
			PlayerStats.combo_q_damage *= 2.0

		"upgrade_cy_splice":
			PlayerStats.max_health += 125.0
			PlayerStats.current_health = minf(PlayerStats.current_health + 125.0, PlayerStats.max_health)
			PlayerStats.move_speed *= 0.85
			PlayerStats.dash_speed *= 0.80

		"upgrade_cy_blackice":
			PlayerStats.black_ice_blade_active = true
			PlayerStats.sword_damage_success *= 2.0
			# Zero out off-beat sword damage. The flag prevents other upgrades from
			# restoring it after this point (enforced in player.gd spawn_slash).
			PlayerStats.sword_damage_failure = 0.0

		"upgrade_cy_eyeaug":
			PlayerStats.eye_augmentation_active = true
			# Bake the +25% combo bonus into combo damage values.
			PlayerStats.combo_e_damage *= 1.25
			PlayerStats.combo_r_damage *= 1.25
			PlayerStats.combo_q_damage *= 1.25
			# StyleMeter.award_long_distance() reads eye_augmentation_active for the ×5.

		"upgrade_cy_siphon":
			PlayerStats.data_siphon_active = true
			# player.gd connects StyleMeter.combo_kill in _ready() and heals on it.

		"upgrade_cy_legs":
			PlayerStats.max_health -= 50.0
			PlayerStats.current_health = minf(PlayerStats.current_health, PlayerStats.max_health)
			PlayerStats.move_speed *= 1.35
			PlayerStats.dash_speed *= 1.25

		"upgrade_cy_mental":
			PlayerStats.mental_fortification_active = true
			PlayerStats.rank_damage_mult_bonus *= 1.25
			# StyleMeter.get_damage_multiplier() multiplies by rank_damage_mult_bonus.

		"upgrade_cy_cyberplate":
			PlayerStats.max_health += 50.0
			PlayerStats.current_health = minf(PlayerStats.current_health + 50.0, PlayerStats.max_health)
			PlayerStats.move_speed *= 1.10

		# ── Pool 3 Rares ──────────────────────────────────────────────────────

		"upgrade_cy_flatline":
			PlayerStats.has_flatline = true
			# Force HP to 1, clamp current health
			PlayerStats.current_health = 1.0
			PlayerStats.flatline_global_damage_multiplier = 3.0
			# Combo damage should be ×4 total. Base ×3 comes from flatline_global_damage_multiplier.
			# So combos need an extra ×(4/3) on top. We bake it into the combo values directly
			# to avoid a separate multiplier path — cleanest with the existing spawn architecture.
			PlayerStats.combo_e_damage *= (4.0 / 3.0)
			PlayerStats.combo_r_damage *= (4.0 / 3.0)
			PlayerStats.combo_q_damage *= (4.0 / 3.0)
			# StyleMeter._award_bonus() doubles all bonus points when has_flatline is true.

		"upgrade_cy_vr":
			PlayerStats.has_virtual_reality = true
			# StyleMeter._drop_ranks() and _set_score() enforce the 500 floor.

		"upgrade_cy_locked":
			PlayerStats.has_locked_in = true
			PlayerStats.locked_in_gain_multiplier = 0.20
			PlayerStats.locked_in_threshold_scale = 1.50
			# StyleMeter: decay disabled, penalties disabled, _add_score multiplies by 0.20,
			# _calculate_rank uses _get_threshold() which scales by 1.50.

	if _upgrade_lookup.has(id):
		PlayerStats.collected_upgrades.append(_upgrade_lookup[id])
	PlayerStats.stats_changed.emit()
	print("Applied upgrade: ", id)

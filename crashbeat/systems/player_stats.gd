extends Node

# core stats
var max_health: float = 100.0
var current_health: float = 100.0
var move_speed: float = 200.0
var dash_speed: float = 650.0
var dash_duration: float = 0.15
var dash_cooldown: float = 0.5
var style: int = 0
var score: int = 0

# weapon stats
var sword_damage_success: float = 10.0
var sword_damage_failure: float = 5.0
var spear_damage_success: float = 20.0
var combo_e_damage: float = 50.0
var combo_r_damage: float = 30.0
var combo_q_damage: float = 200.0
var spear_damage_failure: float = 10.0
var sword_cooldown: float = 0.5
var spear_cooldown: float = 1.5
var sword_cooldown_max: float = 7.0
var spear_cooldown_max: float = 8.0
var sword_size_scale: float = 1.0

var combo_mode: bool = false
var active_combo: String = ""

var currency: int = 0
var collected_upgrades: Array = []

# --- POOL 1 RARE UPGRADES ---
var has_kings_chariot: bool = false
var chariot_bash_damage: float = 40.0
var chariot_invincibility_bonus: float = 0.8
var chariot_knockback_force: float = 800.0

var has_burning_blade: bool = false
var burning_blade_dot_damage: float = 5.0
var burning_blade_stackable: bool = true

var has_queens_gambit: bool = false
var queens_gambit_heal_amount: float = 1.0
var queens_gambit_penalty_amount: float = 6.0

# boss rng info
var boss_index: int = 0

# --- POOL 2 UPGRADES ---

var eye_of_ra_active: bool = false
var eye_of_ra_damage_bonus: float = 0.30
var eye_of_ra_burn_chance: float = 0.25

var scarab_shell_active: bool = false
var flat_damage_reduction: float = 0.0

var the_hunger_active: bool = false
var hunger_offbeat_multiplier: float = 1.0

var rite_of_passage_active: bool = false
var combo_damage_multiplier: float = 1.0

var jackals_edge_active: bool = false
var jackals_edge_multiplier: float = 1.0

# --- POOL 2 RARE UPGRADES ---

var has_osiris_reborn: bool = false
var osiris_revive_available: bool = false
var osiris_revive_hp_percent: float = 0.50

var has_musical_prowess: bool = false
var style_bonus_multiplier: float = 1.0

var has_curse_of_apophis: bool = false
var apophis_venom_burst_damage: float = 150.0
var apophis_stacks_required: int = 5

# --- POOL 3 UPGRADES ---

# Neural Spike — spear damage ×2, move speed -5% (baked on pickup)

# Ghost Protocol — dash i-frames +20%, move speed +15%, dodge style bonus ×2
# dash_duration and move_speed baked on pickup; StyleMeter reads dodge_bonus_multiplier
var ghost_protocol_active: bool = false

# Overclock — combo attacks ×2 (baked into combo_X_damage on pickup)

# Splice Armor — max health +125, move speed -15%, dash speed -20% (baked on pickup)

# Black Ice Blade — sword ×2, off-beat sword zeroed. Flag prevents any further
# multipliers from re-enabling sword_damage_failure.
var black_ice_blade_active: bool = false

# Eye Augmentation — combo +25% (baked on pickup), long distance style bonus ×5
# StyleMeter reads long_distance_bonus_multiplier
var eye_augmentation_active: bool = false

# Data Siphon — heal 5hp when player lands the killing blow during combo mode
var data_siphon_active: bool = false
var data_siphon_heal_amount: float = 5.0

# Leg Implants — max health -50, move speed +35%, dash speed +25% (baked on pickup)

# Mental Fortification — rank damage multipliers all ×1.25
# StyleMeter reads rank_damage_mult_bonus and applies it on top of base values
var mental_fortification_active: bool = false
var rank_damage_mult_bonus: float = 1.0  # starts at 1.0 (no effect); set to 1.25 on pickup

# Cyber Plating — max health +50, move speed +10% (baked on pickup)

# --- POOL 3 RARE UPGRADES ---

# Flatline — HP set to 1, global damage ×3, combo damage ×4 (×3 base × additional ×1.333)
# global_damage_multiplier is applied in player.gd on top of all other multipliers
var has_flatline: bool = false
var flatline_global_damage_multiplier: float = 1.0   # set to 3.0 on pickup
var flatline_combo_extra_multiplier: float = 1.0     # set to 1.333 on pickup (3 × 1.333 ≈ 4)

# Virtual Reality — style score cannot drop below 500
var has_virtual_reality: bool = false
var virtual_reality_score_floor: float = 500.0

# Locked In — no style loss; all style gains ×0.20; thresholds ×1.50
var has_locked_in: bool = false
var locked_in_gain_multiplier: float = 1.0    # set to 0.20 on pickup
var locked_in_threshold_scale: float = 1.0    # set to 1.50 on pickup

signal stats_changed

func reset() -> void:
	currency = 0
	max_health = 100.0
	current_health = max_health
	collected_upgrades = []
	sword_damage_success = 10.0
	sword_damage_failure = 5.0
	spear_damage_success = 20.0
	combo_e_damage = 50.0
	combo_r_damage = 30.0
	combo_q_damage = 200.0
	spear_damage_failure = 10.0
	sword_cooldown = 0.5
	spear_cooldown = 1.5
	sword_cooldown_max = 7.0
	spear_cooldown_max = 8.0
	sword_size_scale = 1.0
	style = 0
	score = 0
	move_speed = 200.0
	dash_speed = 650.0
	dash_duration = 0.15
	dash_cooldown = 0.5
	combo_mode = false
	active_combo = ""
	# pool 1 rares
	has_kings_chariot = false
	has_burning_blade = false
	has_queens_gambit = false
	# pool 2
	eye_of_ra_active = false
	eye_of_ra_damage_bonus = 0.30
	eye_of_ra_burn_chance = 0.25
	scarab_shell_active = false
	flat_damage_reduction = 0.0
	the_hunger_active = false
	hunger_offbeat_multiplier = 1.0
	rite_of_passage_active = false
	combo_damage_multiplier = 1.0
	jackals_edge_active = false
	jackals_edge_multiplier = 1.0
	# pool 2 rares
	has_osiris_reborn = false
	osiris_revive_available = false
	has_musical_prowess = false
	style_bonus_multiplier = 1.0
	has_curse_of_apophis = false
	# pool 3
	ghost_protocol_active = false
	black_ice_blade_active = false
	eye_augmentation_active = false
	data_siphon_active = false
	data_siphon_heal_amount = 5.0
	mental_fortification_active = false
	rank_damage_mult_bonus = 1.0
	# pool 3 rares
	has_flatline = false
	flatline_global_damage_multiplier = 1.0
	flatline_combo_extra_multiplier = 1.0
	has_virtual_reality = false
	has_locked_in = false
	locked_in_gain_multiplier = 1.0
	locked_in_threshold_scale = 1.0
	stats_changed.emit()

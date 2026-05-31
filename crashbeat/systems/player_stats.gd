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
var sword_size_scale: float = 1.0  # multiplier applied to weapon_slash scale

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

# Eye of Ra — on-beat bonus damage multiplier + burn chance
var eye_of_ra_active: bool = false
var eye_of_ra_damage_bonus: float = 0.30      # additive % added to on-beat multiplier
var eye_of_ra_burn_chance: float = 0.25        # 25% chance to apply burn on on-beat hit

# Scarab Shell — flat incoming damage reduction
var scarab_shell_active: bool = false
var flat_damage_reduction: float = 0.0         # subtracted from every hit before applying

# Sand Veil — dash i-frame window and speed bonuses (applied directly to dash_duration / dash_speed)
# No separate flag needed; values are baked into dash_duration and dash_speed on pickup.

# Nile's Blessing — max health increase (applied on pickup, heals to full in _apply_upgrade)

# Ankh Stride — move speed and dash speed (applied directly on pickup)

# Mummy's Wraps — move speed penalty, health bonus, and flat reduction (stacks with Scarab Shell)

# Pharaoh's Dance — beat window and move speed (beat window stored in GameSettings.HIT_WINDOW)

# The Hunger — off-beat damage multiplier, max hp loss
var the_hunger_active: bool = false
var hunger_offbeat_multiplier: float = 1.0     # starts at 1×; set to 3.0 on pickup (200% more = ×3)

# Obsidian Khopesh — sword size scale handled via sword_size_scale; damage baked in on pickup

# Rite of Passage — combo damage multiplier
var rite_of_passage_active: bool = false
var combo_damage_multiplier: float = 1.0       # applied to all combo_X_damage values when spawning

# Jackal's Edge — on-beat flat damage multiplier
var jackals_edge_active: bool = false
var jackals_edge_multiplier: float = 1.0       # starts at 1×; set to 1.80 on pickup (+80%)

# --- POOL 2 RARE UPGRADES ---

# Osiris Reborn — one-time revive
var has_osiris_reborn: bool = false
var osiris_revive_available: bool = false       # set true on pickup, consumed on trigger
var osiris_revive_hp_percent: float = 0.50

# Musical Prowess — style bonus multiplier
var has_musical_prowess: bool = false
var style_bonus_multiplier: float = 1.0        # StyleMeter reads this; set to 1.25 on pickup

# Curse of Apophis — venom stacking (stack tracking lives on the player node, but the flag lives here)
var has_curse_of_apophis: bool = false
var apophis_venom_burst_damage: float = 150.0  # fixed burst when 5 stacks detonate
var apophis_stacks_required: int = 5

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
	stats_changed.emit()

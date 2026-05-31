extends Node

# core stats — all upgrades modify these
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

var combo_mode: bool = false
var active_combo: String = ""

# currency
var currency: int = 0;

var collected_upgrades: Array = []

# --- RARE UPGRADES ---
var has_kings_chariot: bool = false
var chariot_bash_damage: float = 40.0
var chariot_invincibility_bonus: float = 0.8 # Extra time added to invincibility after bash
var chariot_knockback_force: float = 800.0

var has_burning_blade: bool = false
var burning_blade_dot_damage: float = 5.0 # Damage per tick
var burning_blade_stackable: bool = true  # Set to false if you only want 1 burn active at a time

var has_queens_gambit: bool = false
var queens_gambit_heal_amount: float = 1.0
var queens_gambit_penalty_amount: float = 6.0

# boss rng info
var boss_index: int = 0

func reset() -> void: # reset stats on death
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
	style = 0
	score = 0
	move_speed = 200.0
	dash_speed = 650.0
	dash_duration = 0.15
	dash_cooldown = 0.5
	has_kings_chariot = false
	has_burning_blade = false
	has_queens_gambit = false
	stats_changed.emit()

signal stats_changed

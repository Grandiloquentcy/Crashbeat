extends Node

# core stats — all upgrades modify these
var max_health: float = 100.0
var current_health: float = 100.0
var move_speed: float = 200.0
var dash_speed: float = 400.0
var dash_duration: float = 0.15
var dash_cooldown: float = 0.5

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

var combo_mode: bool = false # keeps track of whether player currently executing combo
var active_combo: String = "" # stores which combo is active, by initiation key

# emit this whenever stats change so anything listening can update
signal stats_changed

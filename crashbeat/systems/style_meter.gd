extends Node

# --- Rank definitions ---
enum Rank { DULL, CASUAL, BRIGHT, ASTOUNDING, STARSTRUCK, EXCESSIVE, CRASSHBEAT }

const RANK_NAMES: Array[String] = [
	"Dull",
	"Casual",
	"Bright",
	"Astounding",
	"Starstruck",
	"exceSSive",
	"craSSShbeat",
]

# Base score thresholds — Locked In scales these at runtime via _get_threshold()
const RANK_THRESHOLDS: Array[float] = [
	0.0,     # Dull
	250.0,   # Casual
	500.0,   # Bright
	1500.0,  # Astounding
	3000.0,  # Starstruck
	4500.0,  # exceSSive
	6000.0,  # craSSShbeat
]

# Base damage multipliers per rank — Mental Fortification scales these at runtime
# via get_damage_multiplier(); the const array is never mutated.
const RANK_DAMAGE_MULT: Array[float] = [
	1.0,   # Dull
	1.10,  # Casual
	1.25,  # Bright
	1.45,  # Astounding
	1.70,  # Starstruck
	2.00,  # exceSSive
	2.50,  # craSSShbeat
]

# --- Score gain values ---
const SCORE_ON_BEAT_HIT: float = 75.0
const SCORE_OFF_BEAT_HIT: float = 0.0
const SCORE_COMBO_FINISH: float = 750.0
const SCORE_COMBO_STEP: float = 100.0

# --- Bonus point values ---
const BONUS_KILL: float = 100.0
const BONUS_OVERKILL: float = 350.0
const BONUS_LONG_DISTANCE: float = 300.0
const BONUS_DODGE: float = 250.0
const BONUS_TRUCK: float = 500.0
const BONUS_COMBO_FINISH: float = 750.0
const BONUS_ULTIMATE: float = 2500.0
const BONUS_MULTIKILL_2: float = 200.0
const BONUS_MULTIKILL_3: float = 500.0
const BONUS_MULTIKILL_4: float = 1000.0
const BONUS_MULTIKILL_5_PLUS: float = 1750.0

# --- Bonus tuning thresholds ---
const OVERKILL_EXCESS_THRESHOLD: float = 50.0
const LONG_DISTANCE_THRESHOLD: float = 200.0
const MULTIKILL_WINDOW: float = 1

# --- Decay & penalty ---
const DECAY_PER_SECOND: float = 25.0
const DECAY_GRACE_PERIOD: float = 2.5
const PENALTY_MISS_ATTACK: int = 1
const PENALTY_MISS_COMBO: int = 2
const PENALTY_TAKE_DAMAGE: int = 1

# --- Debug ---
const DEBUG_PRINTS: bool = true

# --- State ---
var score: float = 0.0
var current_rank: int = Rank.DULL
var _grace_timer: float = 0.0

var _multikill_count: int = 0
var _multikill_timer: float = 0.0

signal style_changed(score: float, rank: int, rank_name: String)
signal rank_increased(new_rank: int, rank_name: String)
signal rank_decreased(new_rank: int, rank_name: String)
signal bonus_triggered(bonus_name: String, points: float)
# Emitted when an enemy is killed while the player is in combo mode.
# player.gd connects this for Data Siphon healing.
signal combo_kill()


func _ready() -> void:
	Signals.Enemy_Killed.connect(_on_enemy_killed)
	Signals.Player_Dodged.connect(_on_player_dodged)
	_dprint("StyleMeter ready.")


func _process(delta: float) -> void:
	if _multikill_timer > 0.0:
		_multikill_timer -= delta
		if _multikill_timer <= 0.0:
			_resolve_multikill()

	if _grace_timer > 0.0:
		_grace_timer -= delta
		return

	# Locked In: no decay at all
	if PlayerStats.has_locked_in:
		return

	if score > 0.0:
		_set_score(score - DECAY_PER_SECOND * delta)


# --- Runtime threshold helper ---
# Returns the effective threshold for rank i, scaled by Locked In if active.
func _get_threshold(rank_index: int) -> float:
	return RANK_THRESHOLDS[rank_index] * PlayerStats.locked_in_threshold_scale


# --- Public API: small per-hit gains ---

func add_on_beat_hit() -> void:
	_dprint("[STYLE] On-beat hit (+%.0f)" % SCORE_ON_BEAT_HIT)
	_add_score(SCORE_ON_BEAT_HIT)

func add_off_beat_hit() -> void:
	_dprint("[STYLE] Off-beat hit (+%.0f)" % SCORE_OFF_BEAT_HIT)
	_add_score(SCORE_OFF_BEAT_HIT)

func add_combo_step() -> void:
	_dprint("[STYLE] Combo step (+%.0f)" % SCORE_COMBO_STEP)
	_add_score(SCORE_COMBO_STEP)


# --- Public API: bonus events ---

func award_kill() -> void:
	_award_bonus("KILL", BONUS_KILL)

func award_overkill() -> void:
	_award_bonus("OVERKILL", BONUS_OVERKILL)

func award_long_distance() -> void:
	# Eye Augmentation: long distance bonus ×5
	var mult: float = 5.0 if PlayerStats.eye_augmentation_active else 1.0
	_award_bonus("LONG DISTANCE", BONUS_LONG_DISTANCE * mult)

func award_dodge() -> void:
	# Ghost Protocol: dodge bonus ×2
	var mult: float = 2.0 if PlayerStats.ghost_protocol_active else 1.0
	_award_bonus("DODGE", BONUS_DODGE * mult)

func award_truck() -> void:
	_award_bonus("TRUCK", BONUS_TRUCK)

func award_combo_finish() -> void:
	_award_bonus("COMBO", BONUS_COMBO_FINISH)

func award_ultimate() -> void:
	_award_bonus("ULTIMATE", BONUS_ULTIMATE)


# --- Penalties ---

func on_attack_missed() -> void:
	# Locked In: no style loss
	if PlayerStats.has_locked_in:
		return
	_dprint("[STYLE] PENALTY: Attack missed — dropping %d rank(s)" % PENALTY_MISS_ATTACK)
	_drop_ranks(PENALTY_MISS_ATTACK)

func on_combo_broken() -> void:
	if PlayerStats.has_locked_in:
		return
	_dprint("[STYLE] PENALTY: Combo broken — dropping %d rank(s)" % PENALTY_MISS_COMBO)
	_drop_ranks(PENALTY_MISS_COMBO)

func on_player_damaged() -> void:
	if PlayerStats.has_locked_in:
		return
	_dprint("[STYLE] PENALTY: Player damaged — dropping %d rank(s)" % PENALTY_TAKE_DAMAGE)
	_drop_ranks(PENALTY_TAKE_DAMAGE)


# --- Helpers ---

func get_damage_multiplier() -> float:
	# Mental Fortification scales every rank's damage multiplier by rank_damage_mult_bonus.
	# style_bonus_multiplier (Musical Prowess) is applied on top of that.
	return RANK_DAMAGE_MULT[current_rank] \
		* PlayerStats.rank_damage_mult_bonus \
		* PlayerStats.style_bonus_multiplier

func get_rank_name() -> String:
	return RANK_NAMES[current_rank]

func reset() -> void:
	_dprint("[STYLE] Reset")
	_set_score(0.0)
	_multikill_count = 0
	_multikill_timer = 0.0


# --- Centralized kill handler ---

func _on_enemy_killed(enemy: Node, damage_overkill: float, attacker_position: Vector2, kill_source: String) -> void:
	var enemy_name: String = "<freed>"
	if is_instance_valid(enemy):
		enemy_name = enemy.name
	_dprint("[STYLE] Enemy_Killed: enemy=%s overkill=%.1f source=%s" % [enemy_name, damage_overkill, kill_source])

	award_kill()

	if damage_overkill >= OVERKILL_EXCESS_THRESHOLD:
		award_overkill()

	if enemy != null and enemy is Node2D:
		var dist: float = (enemy as Node2D).global_position.distance_to(attacker_position)
		_dprint("[STYLE] Kill distance: %.1f px (threshold %.1f)" % [dist, LONG_DISTANCE_THRESHOLD])
		if dist >= LONG_DISTANCE_THRESHOLD:
			award_long_distance()

	if kill_source == "chariot_bash":
		award_truck()

	# Data Siphon: notify player to heal when killing in combo mode
	if PlayerStats.combo_mode:
		combo_kill.emit()

	_multikill_count += 1
	_multikill_timer = MULTIKILL_WINDOW
	_dprint("[STYLE] Multi-kill chain: %d (timer reset)" % _multikill_count)

func _on_player_dodged() -> void:
	_dprint("[STYLE] Player_Dodged received")
	award_dodge()

func _resolve_multikill() -> void:
	match _multikill_count:
		0, 1:
			pass
		2:
			_award_bonus("DOUBLE KILL", BONUS_MULTIKILL_2)
		3:
			_award_bonus("TRIPLE KILL", BONUS_MULTIKILL_3)
		4:
			_award_bonus("QUAD KILL", BONUS_MULTIKILL_4)
		_:
			_award_bonus("MASSACRE", BONUS_MULTIKILL_5_PLUS)
	_multikill_count = 0


# --- Internal ---

func _award_bonus(bonus_name: String, points: float) -> void:
	# Flatline: all style bonuses ×2
	if PlayerStats.has_flatline:
		points *= 2.0
	_dprint("[STYLE] BONUS: %s (+%.0f)" % [bonus_name, points])
	_add_score(points)
	bonus_triggered.emit(bonus_name, points)

func _add_score(amount: float) -> void:
	if amount <= 0.0:
		return
	# Locked In: gains are only 20% as effective
	amount *= PlayerStats.locked_in_gain_multiplier
	_grace_timer = DECAY_GRACE_PERIOD
	_set_score(score + amount)

func _drop_ranks(rank_count: int) -> void:
	if rank_count <= 0:
		return
	var target_rank: int = max(current_rank - rank_count, Rank.DULL)
	var target_score: float = _get_threshold(target_rank)

	# Virtual Reality: score cannot drop below 500
	if PlayerStats.has_virtual_reality:
		target_score = maxf(target_score, PlayerStats.virtual_reality_score_floor)

	_set_score(target_score)

func _set_score(new_score: float) -> void:
	# Virtual Reality floor applied during any score change, not just penalties
	var floor_score: float = 0.0
	if PlayerStats.has_virtual_reality:
		floor_score = PlayerStats.virtual_reality_score_floor

	var max_score: float = _get_threshold(Rank.CRASSHBEAT) + 500.0
	score = clampf(new_score, floor_score, max_score)

	var new_rank: int = _calculate_rank(score)
	if new_rank != current_rank:
		var old_rank: int = current_rank
		current_rank = new_rank
		if new_rank > old_rank:
			_dprint("[STYLE] RANK UP: %s -> %s" % [RANK_NAMES[old_rank], RANK_NAMES[new_rank]])
			rank_increased.emit(new_rank, RANK_NAMES[new_rank])
		else:
			_dprint("[STYLE] RANK DOWN: %s -> %s" % [RANK_NAMES[old_rank], RANK_NAMES[new_rank]])
			rank_decreased.emit(new_rank, RANK_NAMES[new_rank])

	style_changed.emit(score, current_rank, RANK_NAMES[current_rank])

func _calculate_rank(s: float) -> int:
	# Uses scaled thresholds so Locked In's ×1.5 is respected during rank calculation
	var r: int = Rank.DULL
	for i in range(RANK_THRESHOLDS.size()):
		if s >= _get_threshold(i):
			r = i
		else:
			break
	return r

func _dprint(msg: String) -> void:
	if DEBUG_PRINTS:
		print(msg)

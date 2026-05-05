extends Node2D

var damage: float
var slash_type: String
var on_beat: bool = false  # <-- ADDED (set by player when spawning, used for style hit gain)

func _ready():
	%SwordHitbox.monitoring = false
	%SpearHitbox.monitoring = false
	%BigUpslashHitbox.monitoring = false
	%SwordHitboxShape.visible = false
	%SpearHitboxShape.visible = false
	%BigUpslashHitboxShape.visible = false
	%EComboHitbox.monitoring = false
	%EComboHitboxShape.visible = false
	var mouse_pos = get_local_mouse_position()
	var is_left = mouse_pos.x < 0
	var is_up = mouse_pos.y < 0 and abs(mouse_pos.x) <= 100
	var is_down = mouse_pos.y > 0 and abs(mouse_pos.x) <= 100
	look_at(get_global_mouse_position())
	if slash_type == "short":
		%SwordHitbox.monitoring = true
		%SwordHitboxShape.visible = true
		%SwordAnimation.play("slash", -1, 2.0)
	elif slash_type == "long":
		%SpearHitbox.monitoring = true
		%SpearHitboxShape.visible = true
		%Spear.visible = true
		%SpearAnimation.play("spear", -1, 2.0)
	elif slash_type == "e_combo":
		%EComboHitbox.monitoring = true
		%EComboHitboxShape.visible = true
		%ECombo.visible = true
		%EComboAnimation.play("e_combo", -1, 2.0)
	elif slash_type == "big_upslash":
		%BigUpslashHitbox.monitoring = true
		%BigUpslashHitboxShape.visible = true
		%BigUpslash.visible = true
		%BigUpslashAnimation.play("big_upslash", -1, 1)

func _on_sword_animation_animation_finished(anim_name: StringName) -> void:
	if anim_name == "slash":
		Signals.Attack_Finished.emit()
		queue_free()

func _on_spear_animation_animation_finished(anim_name: StringName) -> void:
		if anim_name == "spear":
			Signals.Attack_Finished.emit()
			queue_free()
			
func _on_e_combo_animation_animation_finished(anim_name: StringName) -> void:
	if anim_name == "e_combo":
		queue_free()
		
func _on_big_upslash_animation_animation_finished(anim_name: StringName) -> void:
	if anim_name == "big_upslash":
		queue_free()

func apply_hit_effects(enemy: Node2D):
	# Queen's Gambit Heal
	if PlayerStats.has_queens_gambit:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			players[0].heal(PlayerStats.queens_gambit_heal_amount)
			
	# Burning Blade DoT
	if PlayerStats.has_burning_blade:
		var burn_effect = preload("res://objects/burn_effect.gd").new()
		burn_effect.name = "BurnEffect"
		enemy.add_child(burn_effect)
		burn_effect.setup(PlayerStats.burning_blade_dot_damage, PlayerStats.burning_blade_stackable)

# --- ADDED: helper to get the player's global position for distance bonuses ---
func _get_attacker_position() -> Vector2:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return (players[0] as Node2D).global_position
	return global_position

# --- ADDED: tag enemy with kill source metadata before damaging ---
func _tag_enemy(enemy: Node2D) -> void:
	enemy.set_meta("last_kill_source", _get_kill_source_tag())
	enemy.set_meta("last_attacker_position", _get_attacker_position())

# --- ADDED: returns kill source string based on slash type ---
func _get_kill_source_tag() -> String:
	match slash_type:
		"short": return "slash"
		"long": return "spear"
		"e_combo": return "combo_e"
		"big_upslash": return "combo_q"
		_: return "slash"

# --- ADDED: award style for landing a hit (only for non-combo attacks) ---
func _award_hit_style() -> void:
	# Combo attacks already get their style gain from the combo step / finish
	if slash_type == "e_combo" or slash_type == "big_upslash":
		return
	if on_beat:
		StyleMeter.add_on_beat_hit()
	else:
		StyleMeter.add_off_beat_hit()

func _on_sword_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			_tag_enemy(body)        # <-- ADDED
			_award_hit_style()      # <-- ADDED
			body.take_damage(damage)
			apply_hit_effects(body)

func _on_spear_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			_tag_enemy(body)        # <-- ADDED
			_award_hit_style()      # <-- ADDED
			body.take_damage(damage)
			apply_hit_effects(body)

func _on_e_combo_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			_tag_enemy(body)        # <-- ADDED
			_award_hit_style()      # <-- ADDED (no-ops for combos but kept for symmetry)
			body.take_damage(damage)
			apply_hit_effects(body)

func _on_big_upslash_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			_tag_enemy(body)        # <-- ADDED
			_award_hit_style()      # <-- ADDED (no-ops for combos but kept for symmetry)
			body.take_damage(damage)
			apply_hit_effects(body)

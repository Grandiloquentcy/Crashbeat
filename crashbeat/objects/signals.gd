extends Node2D

# signal for when a complete beat happens
signal Beat_Pass()
# signal for when a half beat happens (for combo)
signal Half_Beat_Pass()

signal Attack_Success(attack_key: String)
signal Attack_Failure(attack_key: String)

signal Reset_Already_Pressed()

signal Attack_Finished

signal Clear_Feedback()

signal Player_Damaged(current_hp: float, max_hp: float)
signal Player_Died()

signal Combo_Initiated(combo_type: String)
signal Combo_Ended()

signal Menu_Closed # emit signal when menu is closed

signal Currency_Changed(currency: int) # signal fired when player currency updates (for ui)

signal Dungeon_Gen_Progress(phase: int, total: int)

# --- Style bonus system signals ---
# Emitted by enemies when they die. damage_overkill is how far past 0 HP the killing blow went.
# attacker_position is where the attack came from for distance bonuses.
# kill_source is a string tag like "slash", "spear", "boomerang", "chariot_bash", "combo_e", "combo_q", etc.
signal Enemy_Killed(enemy: Node, damage_overkill: float, attacker_position: Vector2, kill_source: String)

# Emitted whenever the player would have been hit but was invincible (dodge bonus)
signal Player_Dodged()

# signal for when boss fight begins; changes music
signal Boss_Fight_Started()
# signal for when boss fight ends; resets music
signal Boss_Fight_Ended()

signal Boss_Defeated(boss: Node, boss_position: Vector2)

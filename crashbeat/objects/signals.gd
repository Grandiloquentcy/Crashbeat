extends Node2D

# signal for when a complete beat happens
signal Beat_Pass()

signal Attack_Success(attack_key: String)

signal Attack_Failure(attack_key: String)

signal Clear_Feedback()

signal Player_Damaged(current_hp: float, max_hp: float)
signal Player_Died()

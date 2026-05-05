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

signal Combo_Initiated(combo_type: String) # signal fired when combo starts, takes in which combo started -- by letter -- as arg
signal Combo_Ended() # signal fired when combo ends, used for rhythm bar combo indication

signal Menu_Closed # emit signal when menu is closed

signal Currency_Changed(currency: int) # signal fired when player currency updates (for ui)

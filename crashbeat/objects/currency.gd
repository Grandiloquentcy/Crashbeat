extends Node2D

func _on_collect_detection_area_area_entered(area: Area2D) -> void:
	if not is_instance_valid(area) or area.owner == null:
		return # avoids error when area is being queue_freed at same time as this runs (eg on player death)
	if area.owner.is_in_group("player"): # player collected coin
		PlayerStats.currency += 1 # add to player currency
		Signals.Currency_Changed.emit(PlayerStats.currency) # emit signal to upgrade player currency for ui
		queue_free() # delete the currency sprite from scene

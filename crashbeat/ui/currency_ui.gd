extends Control

@onready var count_label: RichTextLabel = $DisplayContainer/CountLabel

func _ready():
	Signals.Currency_Changed.connect(_on_currency_changed)
	count_label.text = str("X", PlayerStats.currency) # set initial currency count
	
# function to update currency count text
func _on_currency_changed(amount: int):
	count_label.text = str("X", amount)

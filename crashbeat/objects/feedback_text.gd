extends Control

func SetTextInfo(text: String, color: String):
	$text.text = "[center][color=" + color + "]" + text + "[/color][/center]" # set text content and color. 
	# note use of BBCode tags to center and color text

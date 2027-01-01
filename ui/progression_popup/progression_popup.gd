extends Control

@export var unlock_text_element : RichTextLabel

func _ready() -> void:
	Progression.unlocked_item.connect(on_item_unlock)

func on_item_unlock(unlock : Progression.Unlockable):
	var unlock_text
	match unlock:
		Progression.Unlockable.RED_COLOR:
			unlock_text = "you unlocked the red color"
		Progression.Unlockable.YELLOW_COLOR:
			unlock_text = "you unlocked the yellow color"
		Progression.Unlockable.BLUE_COLOR:
			unlock_text = "you unlocked the blue color"
		_:
			# If the progression unlock isn't something we have above then we have a problem
			unlock_text = "UNREGISTERED UNLOCK! EDIT progression_pickup.gd TO INCLUDE: " + Progression.Unlockable.keys()[unlock]
			printerr(unlock_text)
	unlock_text_element.text = unlock_text
	get_tree().paused=true
	show()

func _input(event: InputEvent) -> void:
	if !visible: return
	# Input events also include mouse and stick movement, which we don't want no thanks!
	if event is InputEventKey and event.is_pressed() and not event.is_echo() or InputEventJoypadButton and event.is_pressed() and not event.is_echo() and event is not InputEventMouseMotion and event is not InputEventJoypadMotion:
		hide()
		get_tree().paused=false

extends Control
class_name FileSelect

signal closed

func open() -> void:
	$Panel/HBoxContainer/Start.grab_focus()
	show()

func _on_button_back_pressed() -> void:
	closed.emit()

func _on_button_start_pressed() -> void:
	get_tree().change_scene_to_file("res://ui/cutscene/opening_cutscene.tscn")

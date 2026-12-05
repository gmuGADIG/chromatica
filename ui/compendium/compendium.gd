extends Control

signal page_turned(right_page)
@export var currentRightPage = 2
@export var totalPages = 6

func _on_right_button_pressed() -> void:
	if(currentRightPage + 2 <= totalPages):
		currentRightPage += 2
		page_turned.emit(currentRightPage)
	if(currentRightPage == totalPages):
		$RightButton.hide()
	$LeftButton.show()
	

func _on_left_button_pressed() -> void:
	if(currentRightPage - 2 >= 2):
		currentRightPage -= 2
		page_turned.emit(currentRightPage)
	if(currentRightPage == 2):
		$LeftButton.hide()
	$RightButton.show()

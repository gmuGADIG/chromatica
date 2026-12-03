extends Control

@export var pageNumber = 1
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$Label.text = str(pageNumber)
	if(pageNumber % 2 == 0):
		position.x += 800
	
	
		


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_compendium_page_turned(right_page: Variant) -> void:
	print(right_page)
	if(pageNumber == right_page or pageNumber == right_page - 1):
		show()
	else:
		hide()

extends Control

@onready var pause_menu: PauseMenu = $PauseMenu

func _ready() -> void:
	#var player : Player = get_tree().get_first_node_in_group("player")
	$CompendiumButton.pressed.connect(_on_compendium_button_pressed)
	pause_menu.pause_menu_opened.connect(_on_game_paused)
	pause_menu.pause_menu_closed.connect(_on_game_unpaused)

func _on_compendium_button_pressed() -> void:
	if Dialogue.is_playing(): return
	$Compendium.visible = !$Compendium.visible
	get_tree().paused = !get_tree().paused
	
func _on_game_paused() -> void:
	$CompendiumButton.hide()
func _on_game_unpaused() -> void:
	$CompendiumButton.show()

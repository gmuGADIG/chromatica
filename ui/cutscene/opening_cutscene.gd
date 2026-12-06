extends Control
## Placeholder opening cutscene: plays the cutscene theme over a blank screen.

const NEXT_SCENE: String = "res://world/world/testing_world.tscn"

@export var song: Song

var _finished := false


func _ready() -> void:
	MainMusicPlayer.song_finished.connect(_finish)
	MainMusicPlayer.play_song(song)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	MainMusicPlayer.song_finished.disconnect(_finish)
	get_tree().change_scene_to_file(NEXT_SCENE)

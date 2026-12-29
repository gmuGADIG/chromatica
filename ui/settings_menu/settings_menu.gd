extends Control
class_name SettingsMenu

signal closed

@onready var _sliders: Dictionary[String, HSlider] = {
	"Master": $TextureRect/VBoxContainer/HBoxContainer/MasterVolumeSlider,
	"BGM": $TextureRect/VBoxContainer/HBoxContainer2/BGMVolumeSlider,
	"SFX": $TextureRect/VBoxContainer/HBoxContainer3/SFXVolumeSlider,
}

func open() -> void:
	for bus in _sliders:
		_sliders[bus].set_value_no_signal(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))))
	%BackButton.grab_focus()
	show()

func _on_button_pressed() -> void:
	closed.emit()
	hide()

# when the Master volume slider is changed
func _on_master_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(value))
	
# when the SFX volume slider is changed
func _on_sfx_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(value))

# when the BGM volume slider is changed
func _on_bgm_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), linear_to_db(value))

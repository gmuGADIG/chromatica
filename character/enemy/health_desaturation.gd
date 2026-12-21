extends Node

@export var health : HealthComponent
@export var desat_component : DesaturationComponent
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if health:
		health.health_changed.connect(_on_health_changed)

func _on_health_changed(new_hp : int) -> void:
	var sat_val : float = clampf(1.0-float(new_hp)/float(health.maximum_hp),0,1)
	desat_component.red_scale = sat_val
	desat_component.yellow_scale = sat_val
	desat_component.blue_scale = sat_val

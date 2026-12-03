extends Node2D

class_name ComboEffects

@export var exposion_packed : PackedScene

@export var Knock_back_strength : float
@export var stun_time : float

var EnemyBase

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	EnemyBase = get_node("EnemyBase")
	pass # Replace with function body.



func _on_colorable_component_combo_triggered(combo_color: Paint.Hue) -> void:
	match combo_color:
		Paint.Hue.ORANGE:
			## creates orange explosion
			var new_explosion = exposion_packed.instantiate()
			add_child(new_explosion)
			new_explosion.global_position = global_position
			pass
			
		Paint.Hue.GREEN:
			## stuns enemie for short period of time
			
			pass
			
		Paint.Hue.PURPLE:
			## knocks back enemie
			EnemyBase.velocity += Knock_back_strength
			pass
		
	pass # Replace with function body.

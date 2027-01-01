extends Node
class_name PaintHitParticles

@export var particle_packed : PackedScene

func create(pos : Vector2, direction : Vector2, color : Paint.Hue) -> void:
	var new_part : PaintSplash = particle_packed.instantiate()
	new_part.direction = direction
	new_part.modulate = Paint.get_color(color)
	add_child(new_part)
	new_part.global_position = pos
	new_part.activate()

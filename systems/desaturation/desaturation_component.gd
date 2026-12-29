@tool
extends Node
class_name DesaturationComponent

@export var shader : Shader
@export var targets : Array[CanvasItem]:
	set(val):
		if not shader:
			push_error("Target refused. Desaturation shader not attached")
			return
		##Remove old shader
		for target : CanvasItem in targets:
			if target != null:
				target.material = null
		targets = val
		print("AA")
		for target : CanvasItem in targets:
			if target == null:
				continue
			
			var shader_mat : ShaderMaterial = ShaderMaterial.new()
			shader_mat.shader = shader
			target.material = shader_mat
		#if target != null and target != val:
			#if target.material is ShaderMaterial:
				#if target.material.shader == shader:
					#target.material = null
		#target = val
		

@export_range(0,1.0,0.01) var red_scale : float = 1.0:
	set(val):
		red_scale = val
		if not targets.is_empty():
			update_shader_parameters()
@export_range(0,1.0,0.01) var yellow_scale : float = 1.0:
	set(val):
		yellow_scale = val
		if not targets.is_empty():
			update_shader_parameters()
@export_range(0,1.0,0.01) var blue_scale : float = 1.0:
	set(val):
		blue_scale = val
		if not targets.is_empty():
			update_shader_parameters()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func update_shader_parameters() -> void:
	for target : CanvasItem in targets:
		if not target.material is ShaderMaterial:
			push_error("Trying to operate on non-shader material")
			return
		var shader_mat : ShaderMaterial = target.material
		shader_mat.set_shader_parameter("red_scale",red_scale)
		shader_mat.set_shader_parameter("yellow_scale",yellow_scale)
		shader_mat.set_shader_parameter("blue_scale",blue_scale)


#func _process(delta: float) -> void:
	#red_scale = move_toward(red_scale,0.0,0.05*delta)
	#yellow_scale = move_toward(yellow_scale,0.0,0.05*delta)
	#blue_scale = move_toward(blue_scale,0.0,0.05*delta)


func _on_colorable_component_color_changed(new_color: Paint.Hue) -> void:
	match new_color:
		Paint.Hue.RED:
			red_scale = move_toward(red_scale,1.0,0.5)
		Paint.Hue.YELLOW:
			yellow_scale = move_toward(yellow_scale,1.0,0.5)
		Paint.Hue.BLUE:
			blue_scale = move_toward(blue_scale,1.0,0.5)

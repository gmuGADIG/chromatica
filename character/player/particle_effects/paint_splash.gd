extends CPUParticles2D
class_name PaintSplash

# Called when the node enters the scene tree for the first time.
func activate() -> void:
	print("Created!")
	emitting = true
	await finished

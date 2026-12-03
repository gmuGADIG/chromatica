extends Node2D

@export var explosion_time : float =.2

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	await get_tree().create_timer(explosion_time).timeout
	queue_free()
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

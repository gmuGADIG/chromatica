extends Pickup

@export var item: Progression.Unlockable

func pickup() -> void:
	Progression.unlock(item)
	queue_free()

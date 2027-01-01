class_name RestStop extends Node2D

# Stores the location the player respawns at
static var playerRespawnPosition: Vector2

# Stores whether the position has already been set
static var playerRespawnSet: bool = false

# Allows the checkpoint to be interactable
@export var interactRegion: Interactable


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# When the interact region is interacted with, set_respawn is called
	interactRegion.interacted.connect(set_respawn)
	update_visuals()

func set_respawn() -> void:
	# Respawn position is set to the position of this instance
	playerRespawnPosition = self.global_position
	update_visuals()

# Updates the visuals of the rest stop to communicate if it is set
func update_visuals() -> void:
	if playerRespawnPosition == self.global_position:
		$Sprite2D.modulate = Color(1,1,1,1)
	else:
		$Sprite2D.modulate = Color(0,0,0,1)

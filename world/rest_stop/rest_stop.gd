class_name RestStop extends Node2D

static var playerRespawnPosition: Vector2

@export var interactRegion: Interactable


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	interactRegion.interacted.connect(set_respawn)

func set_respawn() -> void:
	playerRespawnPosition = self.global_position

extends Resource
## A container for a NPCData Textures. Not only limited to NPC's.
class_name NPCData

## The NPC's name.
@export var name : String

## NPC Sprite to be displayed in the world
@export var world_sprite : Texture

## NPC Sprite to be displayed in a dialogue box
@export var portrait_sprite : Texture

## Base pitch of the NPC's talking sound. Acts like a multiplier (2.0 = twice as high)
@export var voice_pitch : float = 1.0

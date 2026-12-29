extends Resource
class_name DomainMusic

## Rooms whose LDtk name starts with this play this domain's music.
@export var room_prefix: String
## The domain plays its saturated song once this color is unlocked.
@export var color: Progression.Unlockable
@export var saturated: Song
@export var desaturated: Song


func get_song() -> Song:
	return saturated if Progression.is_unlocked(color) else desaturated

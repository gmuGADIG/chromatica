class_name SaveSystem extends Object

## Data class to store persistent data.
class SavedData:
	## The mapping of unlocked items from the game progression.
	var unlocked_items: Dictionary[Progression.Unlockable, bool]
	## The mapping of beads collected from the game progression.
	var beads_collected: Dictionary[Bead.BeadType, int]
	## The point at which the player's state was last saved.
	var last_save_point: Vector2

## A constant prefix to keep track of where the saves are stored.
const save_path_prefix : String = "user://saves/save"


static func save_state() -> void:
	# TODO: if there will be multiple saves supported,
	# 		maybe add a variable for the script to track which save
	# 		to save/load from? right now it's just hardcoded to save1.save
	var save_file: FileAccess = FileAccess.open(
		"%s1.save" % save_path_prefix, FileAccess.WRITE)
	var save_data: SavedData = SavedData.new()
	save_data.unlocked_items = Progression.unlocked_items
	save_data.beads_collected = Progression.beads_collected
	
	# TODO: replace with bench respawn (once that task is done)
	save_data.last_save_point = Vector2.ZERO
	
	# saves the data object as bytes to the file
	save_file.store_var(save_data, true)
	save_file.close()

static func load_state() -> void:
	var load_file: FileAccess = FileAccess.open(
		"%s1.save" % save_path_prefix, FileAccess.READ)
	
	# loads the data object as bytes from the file
	# TODO: error handling if the file doesn't exist
	var load_data: SavedData = load_file.get_var(true) as SavedData
	Progression.unlocked_items = load_data.unlocked_items
	Progression.beads_collected = load_data.beads_collected
	
	# TODO: once last save point is implemented, 
	# 		use it here to respawn the player

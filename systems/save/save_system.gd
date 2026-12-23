class_name SaveSystem extends Object

class SavedData:
	var unlocked_items: Dictionary[Progression.Unlockable, bool]
	var beads_collected: Dictionary[Bead.BeadType, int]
	var last_save_point: Vector2

const save_path_prefix : String = "user://saves/save"

static func save_state() -> void:
	var save_file: FileAccess = FileAccess.open(
		"%s1.save" % save_path_prefix, FileAccess.WRITE)
	var save_data: SavedData = SavedData.new()
	save_data.unlocked_items = Progression.unlocked_items
	save_data.beads_collected = Progression.beads_collected
	save_data.last_save_point = Vector2.ZERO  # replace with bench respawn
	save_file.store_var(save_data, true)

static func load_state() -> void:
	var load_file: FileAccess = FileAccess.open(
		"%s1.save" % save_path_prefix, FileAccess.READ)
	var load_data: SavedData = load_file.get_var(true) as SavedData
	Progression.unlocked_items = load_data.unlocked_items
	Progression.beads_collected = load_data.beads_collected
	# do something with the save point

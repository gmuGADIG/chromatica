extends Node
class_name EntitySpawner

## The layer from which the entities are spawned.

@export var loaded_enemies : Array[Enemy]

func load_entities(entity_layer : LDTKEntityLayer) -> void:
	##TODO: Unload already existing enemies
	
	
	var enemies : Array
	var room_transitions : Array
	
	for entity in entity_layer:
		if entity_has_tag(entity, "Enemy"):
			enemies.append(entity)
	
	#print("Enemies: ", enemies.size(), ", Room Transitions: ", room_transitions.size())
	
	spawn_enemies(enemies)

## Returns whether the given entity has a specified tag.
func entity_has_tag(entity: Variant, query : String) -> bool:
	if not entity is Dictionary: return false
	
	var definition: Dictionary = entity.get("definition", {})
	if not definition: return false
	
	var tags = definition.get("tags", [])
	return query in tags


func spawn_enemies(enemies : Array) -> void:
	pass

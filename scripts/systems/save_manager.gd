extends Node
## Loaded automatically. One save slot, stored as a small text file.

const PATH := "user://save.json"
# Everything else that belongs to one saved game.
const EXTRA := ["user://ship.json", "user://map.json", "user://inventory.json", "user://weapons.json"]


func has_save() -> bool:
	return not load_game().is_empty()


func save_game(position: Vector3, yaw: float) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the game.")
		return
	file.store_string(JSON.stringify({"x": position.x, "y": position.y, "z": position.z, "yaw": yaw}))


## Returns an empty Dictionary if there is no usable save.
func load_game() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Dictionary and data.has_all(["x", "y", "z", "yaw"]):
		return data
	return {}


func delete_save() -> void:
	for path: String in [PATH] + EXTRA:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

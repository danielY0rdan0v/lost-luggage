class_name SaveGame
extends RefCounted
## Saves the business between days to user://save.json.
## On Windows that is %APPDATA%\Godot\app_userdata\Lost Luggage\save.json.

const PATH := "user://save.json"


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


static func save(state: BusinessState) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state.to_dict(), "  "))


static func load_into(state: BusinessState) -> bool:
	if not exists():
		return false
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return false
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	state.from_dict(data)
	return true


static func erase() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

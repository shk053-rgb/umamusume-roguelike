class_name SaveData
extends RefCounted
## The save file (user://meta_save.json): unlocked upgrades and a little memory between runs.

const PATH := "user://meta_save.json"

static func blank() -> Dictionary:
	return {"unlocked": [], "runs": 0, "best_wins": 0, "endings_seen": [], "ending_first_run": {}, "memory": [], "difficulty": "sometimes", "checkpoint": {}, "seen": {}, "flags": {}, "scenes_seen": [],
		"settings": {"music": 0.8, "sfx": 0.8, "text_speed": 1}}


static func load_save() -> Dictionary:
	var data := blank()
	if not FileAccess.file_exists(PATH):
		return data
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		data.merge(parsed, true)
	return data


static func write(data: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_error("Could not write " + PATH)
		return
	f.store_string(JSON.stringify(data, "\t"))

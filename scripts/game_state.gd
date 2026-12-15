extends Node
## Autoload "GameState": what the current run remembers (stats from story choices)
## and which scene or race comes next. Registered in project.godot.

## Story stats. Choices add to these through "effects" in the scene JSON.
## trust_<name> = how much a character trusts Oguri, mood = her spirits, resolve = her drive.
var stats: Dictionary = {}
var race_id: String = "first_race_tamamo" ## Which data/races/<id>.json the race screen loads.
var scene_id: String = "" ## Which data/scenes/<id>.json the VN screen plays.


func start_run() -> void:
	stats = {"mood": 0, "resolve": 0}
	Meta.begin_run()
	go_to("scene:opening_kasamatsu")


func add(effects: Dictionary) -> void:
	for k: String in effects:
		stats[k] = int(stats.get(k, 0)) + int(effects[k])


func stat(key: String) -> int:
	return int(stats.get(key, 0))


## Targets look like "scene:opening_kasamatsu" or "race:first_race_tamamo".
func go_to(target: String) -> void:
	var parts := target.split(":")
	if parts[0] == "scene":
		scene_id = parts[1]
		get_tree().change_scene_to_file.call_deferred("res://scenes/vn/vn_scene.tscn")
	elif parts[0] == "race":
		race_id = parts[1]
		get_tree().change_scene_to_file.call_deferred("res://scenes/race/race.tscn")
	elif parts[0] == "event": ## set Meta.next_after_event first, it is where the event screen goes when done
		get_tree().change_scene_to_file.call_deferred("res://scenes/meta/event_screen.tscn")
	elif parts[0] == "end":
		get_tree().change_scene_to_file.call_deferred("res://scenes/meta/end_screen.tscn")
	else:
		push_error("Unknown target: " + target)


static func load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("Could not read " + path)
	return {}

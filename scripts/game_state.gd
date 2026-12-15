extends Node
## Autoload "GameState": what the current run remembers (stats from story choices)
## and which scene or race comes next. Registered in project.godot.

## Story stats. Choices add to these through "effects" in the scene JSON.
## trust_<name> = how much a character trusts Oguri, mood = her spirits, resolve = her drive.
var stats: Dictionary = {}
var race_id: String = "first_race_tamamo" ## Which data/races/<id>.json the race screen loads.
var test_mode: bool = false ## Tests set this so go_to() only records the target instead of changing scene.
var last_target: String = ""
## How reactive Tamamo is: "never", "sometimes" (default) or "often". Chosen on the title screen and
## saved. The race reads react_chance() later; nothing in the race uses it yet.
var difficulty: String = "sometimes"
const REACT := {"never": 0.0, "sometimes": 0.25, "often": 0.5}
## Rhythm race settings, saved with the other settings (set on the Settings screen).
## timing_offset_ms: how late the player's taps usually land after the beat (negative = early), from
## the calibration screen. The race judges a tap at (tap_time - timing_offset_ms / 1000).
var timing_offset_ms: float:
	get: return float(Audio.settings.get("timing_offset_ms", 0.0))
	set(v):
		Audio.settings["timing_offset_ms"] = clampf(v, -300.0, 300.0)
		Audio.save_settings()
## true = notes drawn in big, high-contrast colours (white/yellow on black, thick outline).
var high_contrast_notes: bool:
	get: return bool(Audio.settings.get("high_contrast", false))
	set(v):
		Audio.settings["high_contrast"] = v
		Audio.save_settings()
## true = gentler race camera: less shake, softer flashes and camera punches (Settings screen).
var reduce_motion: bool:
	get: return bool(Audio.settings.get("reduce_motion", false))
	set(v):
		Audio.settings["reduce_motion"] = v
		Audio.save_settings()
var scene_id: String = "" ## Which data/scenes/<id>.json the VN screen plays.


## Is a story route switched on? Draft routes (data/routes.json, "enabled": false) are never started by the game.
func route_enabled(id: String) -> bool:
	var routes: Dictionary = load_json("res://data/routes.json").get("routes", {})
	return bool(routes.get(id, {}).get("enabled", false))


func start_run() -> void:
	stats = {"mood": 0, "resolve": 0}
	Meta.begin_run()
	go_to("scene:opening_kasamatsu")


## How fast notes travel down the lane: 0.75 (Slow), 1.0 (Normal), 1.35 (Fast). Multiply the scroll
## speed (or divide the time a note is visible) by this. It must not change when a note is judged.
func note_speed_mult() -> float:
	var i := clampi(int(Audio.settings.get("note_speed", 1)), 0, Audio.NOTE_SPEEDS.size() - 1)
	return float(Audio.NOTE_SPEEDS[i][1])


func react_chance() -> float:
	return float(REACT.get(difficulty, 0.25))


func add(effects: Dictionary) -> void:
	for k: String in effects:
		stats[k] = int(stats.get(k, 0)) + int(effects[k])


func stat(key: String) -> int:
	return int(stats.get(key, 0))


## Targets look like "scene:opening_kasamatsu" or "race:first_race_tamamo".
func go_to(target: String) -> void:
	if test_mode:
		last_target = target
		return
	var parts := target.split(":")
	Audio.play_music(_music_for(parts))
	if parts[0] in ["scene", "race"]:
		Meta.checkpoint(target)
	if parts[0] == "scene" and not parts[1].begins_with("tam_"):
		var interlude := Meta.interlude_before(target)
		if interlude != "":
			parts = PackedStringArray(["scene", interlude])
	if parts[0] == "scene" and Meta.take_event_for(parts[1]):
		Meta.next_after_event = target
		parts = PackedStringArray(["event"])
	if parts[0] == "scene":
		scene_id = parts[1]
		get_tree().change_scene_to_file.call_deferred("res://scenes/vn/vn_scene.tscn")
	elif parts[0] == "race":
		race_id = parts[1]
		get_tree().change_scene_to_file.call_deferred("res://scenes/race/race.tscn")
	elif parts[0] == "event": ## set Meta.next_after_event first, it is where the event screen goes when done
		get_tree().change_scene_to_file.call_deferred("res://scenes/meta/event_screen.tscn")
	elif parts[0] == "title":
		get_tree().change_scene_to_file.call_deferred("res://scenes/meta/title_screen.tscn")
	elif parts[0] == "settings":
		get_tree().change_scene_to_file.call_deferred("res://scenes/meta/settings_screen.tscn")
	elif parts[0] == "gallery":
		get_tree().change_scene_to_file.call_deferred("res://scenes/meta/gallery_screen.tscn")
	elif parts[0] == "ending": ## "ending:pick" = the ending scene chosen from the run's results
		go_to("scene:" + str(Meta.ending().get("scene", "ending_cooked")))
	elif parts[0] == "end":
		get_tree().change_scene_to_file.call_deferred("res://scenes/meta/end_screen.tscn")
	else:
		push_error("Unknown target: " + target)


## Which music goes with a target. Ending scenes and the end screen get the big track.
func _music_for(parts: PackedStringArray) -> String:
	match parts[0]:
		"race":
			return "race"
		"end", "ending":
			return "big_moment"
		"scene":
			return "big_moment" if parts[1].begins_with("ending_") else "story"
	return "story"


static func load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("Could not read " + path)
	return {}


## The race JSON to load. Races that have no data file yet reuse the Tamamo race as a stand-in.
func race_path() -> String:
	var path := "res://data/races/%s.json" % race_id
	return path if FileAccess.file_exists(path) else "res://data/races/first_race_tamamo.json"


## Called when the player presses Continue on the race result. Records it and routes to the
## story scene for that race (data/endings.json "race_to_scene": [win, lose] or [after]).
func finish_race(won: bool, dominant: bool, place: int = -1) -> void:
	Meta.record_race(race_id, won, dominant, place)
	var scenes: Array = Meta.endings.get("race_to_scene", {}).get(race_id, [])
	if scenes.is_empty():
		go_to("end:summary")
	else:
		go_to("scene:" + str(scenes[0] if won or scenes.size() == 1 else scenes[1]))

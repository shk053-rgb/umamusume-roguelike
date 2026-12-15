class_name RaceExtras
extends RefCounted
## Story text that lives outside the race file, merged in when the race loads:
## - data/races/beats.json: the two mid-race beats and any extra choices for this race.
## - data/races/intros.json: an intro card line (name, distance, track, stakes) before the talk.
## - data/races/cutscenes.json: freeze-frame panels ("fires", "finish_win", "finish_lose").


static func apply(data: Dictionary, race_id: String) -> void:
	var b: Dictionary = _json("res://data/races/beats.json").get("races", {}).get(race_id, {})
	if b.has("beats"):
		data.beats = b.beats
		data.choices.merge(b.get("choices", {}), true)
	for key: String in _json("res://data/races/intros.json").get("races", {}):
		var card: Dictionary = _json("res://data/races/intros.json").races[key]
		if card.get("file", key) == race_id:
			var line := "%s. %d m %s, %s. %s" % [card.name, int(card.distance_m), card.surface, card.track, card.get("stakes", "")]
			data.intro = [["", line]] + data.intro
			break


## Panels for a moment, as dialogue lines plus look: [{"line": [speaker, text], "bw": bool, "accent": Color}].
static func panels(race_id: String, moment: String) -> Array:
	var raw: Array = _json("res://data/races/cutscenes.json").get("races", {}).get(race_id, {}).get(moment, [])
	var out: Array = []
	for p: Dictionary in raw:
		out.append({"line": [p.get("speaker", ""), p.get("line", "")], "bw": p.get("look", "color") == "bw",
			"accent": Color(p.get("accent", "#3d7fe0"))})
	return out


## After-race talk from data/race_text/post_race.json (races 2-5): {o, rival: {speaker, line},
## coach: {speaker, line}} for a kind, or {} if this race or kind has none. variant 0 or 1.
static func post_race(race_id: String, kind: String, variant: int) -> Dictionary:
	var options: Array = _json("res://data/race_text/post_race.json").get("races", {}).get(race_id, {}).get(kind, [])
	return {} if options.is_empty() else options[mini(variant, options.size() - 1)]


static func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return parsed if parsed is Dictionary else {}

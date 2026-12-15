class_name Gate
extends RefCounted
## Checks a story condition such as "runs_completed >= 1 and not ending_seen cooked".
## Used by gated VN steps ({"if": cond, "then": [...]}) and the Tamamo interludes' "unlock".
## Format: data/scenes/README.md ("Memory-aware lines"). Everything is false on a first run.


static func check(cond: String, save: Dictionary) -> bool:
	for part in cond.split(" or "):
		var all_true := true
		for atom in part.split(" and "):
			if not _atom(atom.strip_edges(), save):
				all_true = false
				break
		if all_true:
			return true
	return false


static func _atom(atom: String, save: Dictionary) -> bool:
	if atom.begins_with("not "):
		return not _atom(atom.substr(4).strip_edges(), save)
	var memory: Array = save.get("memory", [])
	var last: Dictionary = memory[-1] if not memory.is_empty() else {}
	if atom == "beat_tamamo_before":
		return bool(save.get("flags", {}).get("beat_tamamo", false))
	var rm := RegEx.create_from_string("^race(\\d)_(won|dominant|place)(?: (<=|>=|==|<|>) (\\d+))?$").search(atom)
	if rm: ## this run's results: race4_won, race3_dominant, race4_place <= 2 (place needs finish_race's place)
		var meta_node: Node = (Engine.get_main_loop() as SceneTree).root.get_node("Meta")
		var res: Dictionary = meta_node.results.get(int(rm.get_string(1)), {})
		match rm.get_string(2):
			"won": return bool(res.get("won", false))
			"dominant": return bool(res.get("dominant", false))
		if not res.has("place"):
			return false ## place not recorded: treat as unknown (false)
		var pa := float(res["place"])
		var pb := float(rm.get_string(4))
		match rm.get_string(3):
			"<=": return pa <= pb
			">=": return pa >= pb
			"==": return pa == pb
			"<": return pa < pb
			">": return pa > pb
		return false
	if atom.begins_with("ending_seen "):
		return save.get("endings_seen", []).has("ending_" + atom.substr(12).strip_edges())
	var p := atom.split(" ", false)
	if p.size() != 3:
		push_warning("Gate: can't read '%s'" % atom)
		return false
	if p[0] == "last_ending":
		var seen := str(last.get("ending", "")).trim_prefix("ending_")
		return (seen == p[2]) if p[1] == "==" else (not last.is_empty() and seen != p[2])
	var values := {"runs_completed": save.get("runs", 0), "best_wins": save.get("best_wins", 0),
		"last_wins": last.get("wins", -1)}
	if not values.has(p[0]) or (p[0] == "last_wins" and last.is_empty()):
		return false
	var a := float(values[p[0]])
	var b := float(p[2])
	match p[1]:
		">=": return a >= b
		">": return a > b
		"<=": return a <= b
		"<": return a < b
		"==": return a == b
	return false

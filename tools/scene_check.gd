extends SceneTree
## Checks every story scene without graphics. Run from the project folder:
##   godot --headless --script res://tools/scene_check.gd
## Looks for: bad JSON, unknown characters/backgrounds/expressions, missing goto/next targets,
## then walks every scene taking the first choice and then the last choice.
## Also follows the story from opening_kasamatsu and reports scenes nobody reaches.
## Exits with code 1 if any error is found. Missing race files are only warnings (not built yet).

const EXPRS := ["neutral", "smile", "surprised", "sad", "serious", "smug", "shocked", "determined", "crying"]
const LOOKS := ["color", "bw"]

var errors: Array = []
var warnings: Array = []
var scenes: Dictionary = {}
var chars: Dictionary = {}
var race_map: Dictionary = {}
var edges: Dictionary = {} ## scene id -> targets found by the walks


func _init() -> void:
	chars = _read("res://data/characters.json")
	race_map = _read("res://data/endings.json").get("race_to_scene", {})
	var dir := DirAccess.open("res://data/scenes")
	for f in dir.get_files():
		if f.ends_with(".json"):
			var id := f.get_basename()
			var d := _read("res://data/scenes/" + f)
			if d.is_empty():
				continue
			if d.get("id", id) != id:
				errors.append("%s: id field '%s' does not match file name" % [id, d.get("id")])
			scenes[id] = d
	for id: String in scenes:
		_validate(id)
		for pick in ["first", "last"]:
			_walk(id, pick)
	_reachability()
	print("Scenes checked: %d" % scenes.size())
	for w: String in warnings:
		print("WARN  " + w)
	for e: String in errors:
		print("ERROR " + e)
	print("%d error(s), %d warning(s)" % [errors.size(), warnings.size()])
	quit(1 if errors.size() > 0 else 0)


func _read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	errors.append("Could not read JSON: " + path)
	return {}


func _target_ok(t: String, where: String) -> void:
	var parts := t.split(":")
	if parts.size() != 2:
		errors.append("%s: bad target '%s'" % [where, t])
	elif parts[0] == "scene":
		if not scenes.has(parts[1]):
			errors.append("%s: scene '%s' does not exist" % [where, parts[1]])
	elif parts[0] == "race":
		if not FileAccess.file_exists("res://data/races/%s.json" % parts[1]):
			var w := "%s: race '%s' is not built yet" % [where, parts[1]]
			if not warnings.has(w):
				warnings.append(w)
	elif parts[0] in ["ending", "end", "title", "event", "gallery", "settings"]:
		pass ## meta screens (scripts/game_state.gd go_to)
	else:
		errors.append("%s: unknown target type '%s'" % [where, t])


func _validate(id: String) -> void:
	var s: Dictionary = scenes[id]
	if not s.has("steps") or not s.has("next"):
		errors.append("%s: needs 'steps' and 'next'" % id)
		return
	_target_ok(s.next, id + " next")
	_check_steps(id, s.steps, s.get("backgrounds", {}))


func _check_steps(id: String, steps: Array, bgs: Dictionary) -> void:
	for step: Dictionary in steps:
		if step.has("bg") and not bgs.has(step.bg):
			errors.append("%s: unknown background '%s'" % [id, step.bg])
		if step.has("look") and not LOOKS.has(step.look):
			errors.append("%s: unknown look '%s'" % [id, step.look])
		if step.has("say") and not chars.has(step.say):
			errors.append("%s: unknown speaker '%s'" % [id, step.say])
		for h: String in step.get("hide", []):
			if not chars.has(h):
				errors.append("%s: hide of unknown character '%s'" % [id, h])
		for sh: Dictionary in step.get("show", []):
			if not chars.has(sh.get("id", "")):
				errors.append("%s: show of unknown character '%s'" % [id, sh.get("id", "")])
			if not EXPRS.has(sh.get("expr", "neutral")):
				errors.append("%s: unknown expression '%s'" % [id, sh.get("expr")])
		if step.has("fx"):
			var fxs: Array = step.fx if step.fx is Array else [step.fx]
			for f: Variant in fxs:
				var fname: String = str(f.get("name", "")) if f is Dictionary else str(f)
				if not VnFx.KNOWN.has(fname):
					errors.append("%s: unknown fx '%s'" % [id, fname])
				elif fname == "zoom" and not (f is Dictionary and chars.has(f.get("who", ""))):
					errors.append("%s: zoom fx needs 'who' = a known character" % id)
		if step.has("say") or step.has("narrate"):
			if str(step.get("text", step.get("narrate", ""))).strip_edges() == "":
				errors.append("%s: empty line" % id)
		if step.has("goto"):
			_target_ok(step.goto, id + " goto")
		if step.has("if"):
			if str(step["if"]).strip_edges() == "" or not step.has("then"):
				errors.append("%s: 'if' step needs a condition and 'then' steps" % id)
			_check_steps(id, step.get("then", []), bgs)
		if step.has("choice"):
			var opts: Array = step.get("options", [])
			if opts.is_empty():
				errors.append("%s: choice '%s' has no options" % [id, step.choice])
			for o: Dictionary in opts:
				if not o.has("text"):
					errors.append("%s: option without text" % id)
				_check_steps(id, o.get("then", []), bgs)


## Plays the scene like vn_player.gd does, always picking the first or last option.
func _walk(id: String, pick: String) -> void:
	var queue: Array = scenes[id].get("steps", []).duplicate(true)
	var lines := 0
	var guard := 0
	var out: Array = edges.get(id, [])
	while not queue.is_empty() and guard < 5000:
		guard += 1
		var step: Dictionary = queue.pop_front()
		if step.has("say") or step.has("narrate"):
			lines += 1
		elif step.has("if"):
			## Gates: record any goto in them as a possible edge; play the other lines as if the gate were true.
			for t: String in _gotos(step.get("then", [])):
				if not out.has(t):
					out.append(t)
			var plain: Array = step.get("then", []).filter(func(x: Dictionary) -> bool: return not x.has("goto"))
			queue = plain.duplicate(true) + queue
		elif step.has("choice"):
			var opts: Array = step.get("options", [])
			if opts.is_empty():
				return
			var o: Dictionary = opts[0] if pick == "first" else opts[opts.size() - 1]
			queue = o.get("then", []).duplicate(true) + queue
		elif step.has("goto"):
			out.append(step.goto)
			edges[id] = out
			return
	if guard >= 5000:
		errors.append("%s: loop while walking (%s choices)" % [id, pick])
	if lines == 0:
		errors.append("%s: no lines played (%s choices)" % [id, pick])
	out.append(scenes[id].get("next", ""))
	edges[id] = out


func _reachability() -> void:
	var seen := {"opening_kasamatsu": true}
	var todo: Array = ["opening_kasamatsu"]
	while not todo.is_empty():
		var id: String = todo.pop_back()
		for t: String in edges.get(id, []):
			var parts := t.split(":")
			var nexts: Array = []
			if parts.size() == 2 and parts[0] == "scene":
				nexts = [parts[1]]
			elif parts.size() == 2 and parts[0] == "race":
				nexts = race_map.get(parts[1], [])
			for n: String in nexts:
				if scenes.has(n) and not seen.has(n):
					seen[n] = true
					todo.append(n)
	# The opening currently jumps straight to the Tamamo race, so also start from r1_pre.
	todo = ["r1_pre"]
	seen["r1_pre"] = true
	while not todo.is_empty():
		var id2: String = todo.pop_back()
		for t2: String in edges.get(id2, []):
			var p := t2.split(":")
			var ns: Array = []
			if p.size() == 2 and p[0] == "scene":
				ns = [p[1]]
			elif p.size() == 2 and p[0] == "race":
				ns = race_map.get(p[1], [])
			for n2: String in ns:
				if scenes.has(n2) and not seen.has(n2):
					seen[n2] = true
					todo.append(n2)
	for id3: String in scenes:
		if not seen.has(id3) and not id3.begins_with("ending_") and not id3.begins_with("tam_") and not id3.begins_with("inari_"):
			warnings.append("%s: not reachable from the opening or r1_pre" % id3)


func _gotos(steps: Array) -> Array:
	var found: Array = []
	for st: Dictionary in steps:
		if st.has("goto"):
			found.append(st.goto)
		if st.has("then"):
			found.append_array(_gotos(st.then))
	return found

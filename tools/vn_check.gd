extends SceneTree
## Plays every data/scenes/*.json through the real VN screen, tapping through lines and
## picking choices (first option, then last option). Fails on a stuck scene or a missing target.
## Run: godot --headless --path . --script tools/vn_check.gd   (add `timeout 120` in front)

const MAX_FRAMES := 3000 ## per scene run; a scene needing more is stuck
const TOTAL_MS := 90000 ## hard stop for the whole script

var _t0: int = 0
var _bad: Array[String] = []
var _lines_total: int = 0


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	_run_all.call_deferred()


func _run_all() -> void:
	var gs: Node = root.get_node("GameState")
	var meta: Node = root.get_node("Meta")
	meta._ready() # autoload _ready has not run yet this early
	meta.begin_run()
	gs.test_mode = true
	var ids: Array[String] = []
	for f in DirAccess.get_files_at("res://data/scenes"):
		if f.ends_with(".json"):
			ids.append(f.get_basename())
	ids.sort()
	for id in ids:
		for pick_last in [false, true]:
			await _play(gs, id, pick_last)
	print("%d scenes checked, %d lines tapped, %d problems, %d ms" % [ids.size(), _lines_total, _bad.size(), Time.get_ticks_msec() - _t0])
	for b in _bad:
		print("FAIL ", b)
	quit(1 if _bad.size() > 0 else 0)


func _play(gs: Node, id: String, pick_last: bool) -> void:
	gs.scene_id = id
	gs.last_target = ""
	var vn: Control = load("res://scenes/vn/vn_scene.tscn").instantiate()
	root.add_child(vn)
	var frames := 0
	var lines := 0
	while gs.last_target == "" and frames < MAX_FRAMES:
		await process_frame
		frames += 1
		if Time.get_ticks_msec() - _t0 > TOTAL_MS:
			_bad.append("%s: whole test hit the %d ms limit" % [id, TOTAL_MS])
			quit(2)
			return
		var buttons: Array = vn.dialogue._choices.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
		if not buttons.is_empty():
			(buttons.back() if pick_last else buttons[0]).pressed.emit()
		elif vn.dialogue.waiting:
			vn.dialogue.tap()
			vn.dialogue.tap()
			lines += 1
	_lines_total += lines
	if vn.log_lines.size() < lines:
		_bad.append("%s: backlog has %d entries for %d lines" % [id, vn.log_lines.size(), lines])
	if gs.last_target == "":
		_bad.append("%s (pick_last=%s): stuck after %d frames, %d lines" % [id, pick_last, frames, lines])
	elif not _target_exists(gs.last_target):
		_bad.append("%s: goes to missing target '%s'" % [id, gs.last_target])
	vn.queue_free()
	await process_frame


func _target_exists(t: String) -> bool:
	var p := t.split(":")
	match p[0]:
		"scene":
			return FileAccess.file_exists("res://data/scenes/%s.json" % p[1])
		"race", "ending", "end", "event", "title":
			return true # races may reuse the Tamamo race; the rest are handled by GameState
	return false

extends SceneTree
## Plays the whole game with a bot, from the title screen to an ending and into a second run
## (to see the Tamamo interludes). Prints each screen it reaches and the race results.
## Run: godot --headless --path . --fixed-fps 60 --script tools/run_bot.gd
## Uses a temporary save: backs up and restores user://meta_save.json.

const MAX_FRAMES := 60 * 60 * 40
var f := 0
var last := ""
var path: Array[String] = []
var runs_started := 0
var next_tap := 0.5
var backup := ""
var done := false


func _initialize() -> void:
	if FileAccess.file_exists(SaveData.PATH):
		backup = FileAccess.get_file_as_string(SaveData.PATH)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.PATH))
	root.get_node("Meta")._ready()
	change_scene_to_file.call_deferred("res://scenes/meta/title_screen.tscn")


func _process(_d: float) -> bool:
	f += 1
	var s := current_scene
	if s == null:
		return false
	var gs: Node = root.get_node("GameState")
	var where := s.scene_file_path.get_file().get_basename()
	if where == "vn_scene":
		where = "scene:" + gs.scene_id
	elif where == "race":
		where = "race:" + gs.race_id
	if where != last:
		last = where
		path.append(where)
		print("%6.1fs  %s" % [f / 60.0, where])
		if where == "scene:opening_kasamatsu":
			runs_started += 1
		next_tap = 0.5
	if where.begins_with("race:"):
		_race(s)
	elif where == "title_screen":
		if f % 30 == 0:
			_press(s, "New Run")
	elif where == "end_screen":
		if runs_started >= 2:
			return _finish("FAIL: second run reached the end screen without a Tamamo interlude")
		if f % 20 == 0 and not _press(s, "Start a new run"):
			_press_first(s)
	elif f % 3 == 0:
		if where.begins_with("scene:") and runs_started >= 2 and path.any(func(p: String) -> bool: return p.begins_with("scene:tam_")) and where == "scene:r2_pre":
			return _finish("second run played a Tamamo interlude")
		var d: Variant = s.get("dialogue")
		if d and d.waiting:
			d.tap()
		elif f % 15 == 0:
			_press_first(s)
	if f > MAX_FRAMES:
		return _finish("TIMEOUT")
	return false


func _race(s: Node) -> void:
	if s.results.visible:
		if f % 20 == 0:
			var sim: RaceSim = s.sim
			print("          place %d, burst %s" % [sim.place_of_me(), sim.burst_report()])
			_press(s.results, "Continue the story")
		return
	if s.dialogue.waiting and f % 3 == 0:
		s.dialogue.tap()
		s.dialogue.tap()
		return
	if s.mode == "beat" and not s.dialogue.waiting and f % 20 == 0:
		_press_first(s.dialogue)
	if s.mode in ["race", "tut"]:
		if s.mode == "tut" and s.tut_wait == "lane":
			s._lane(-1)
		if s.mode == "tut" or s.sim.t >= next_tap - 0.02:
			s._stride()
			next_tap = (roundi(s.sim.t / 0.5) + 1) * 0.5
		if s.sim.lanes.gap_dir != 0 and s.sim.t < s.sim.lanes.gap_until:
			s._lane(s.sim.lanes.gap_dir)
		if not s.sim.burst_used and s.sim.me.pos > float(s.sim.cfg.tamamo.fire_at) - 100.0:
			s._down()
		if s.sim.holding and s.sim.held > 6.0:
			s._up()


func _buttons(n: Node, out: Array) -> void:
	if n is Button and n.is_visible_in_tree() and not n.disabled:
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)


func _press(n: Node, text: String) -> bool:
	var bs: Array = []
	_buttons(n, bs)
	for b: Button in bs:
		if b.text.begins_with(text):
			b.pressed.emit()
			return true
	return false


func _press_first(n: Node) -> void:
	var bs: Array = []
	_buttons(n, bs)
	if not bs.is_empty():
		bs[0].emit_signal("button_down")
		bs[0].pressed.emit()


func _finish(why: String) -> bool:
	print("END: " + why)
	print("path: " + " > ".join(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.PATH))
	if backup != "":
		FileAccess.open(SaveData.PATH, FileAccess.WRITE).store_string(backup)
	return true

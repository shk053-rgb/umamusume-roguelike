extends SceneTree
## Checks Skip and Auto in the VN screen. Run: timeout 60 godot --headless --path . --script tools/vn_qol_check.gd

var _fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _new_vn(gs: Node) -> Control:
	gs.last_target = ""
	var vn: Control = load("res://scenes/vn/vn_scene.tscn").instantiate()
	root.add_child(vn)
	return vn


func _go() -> void:
	var gs: Node = root.get_node("GameState")
	var m: Node = root.get_node("Meta")
	gs.test_mode = true
	m.save["seen"] = {}
	gs.scene_id = "opening_kasamatsu"
	# pass 1: read the scene by hand until the first choice (or the end), counting lines
	var vn := _new_vn(gs)
	var read := 0
	for i in 400:
		await process_frame
		if vn.dialogue.waiting:
			vn.dialogue.tap()
			vn.dialogue.tap()
			read += 1
		elif not vn.dialogue._choices.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).is_empty() or gs.last_target != "":
			break
	_check(read >= 3 and (m.save["seen"]["opening_kasamatsu"] as Array).size() >= 3, "lines are marked seen as you read (%d)" % read)
	vn.queue_free()
	await process_frame
	# pass 2: Skip should run through the seen lines with no taps and stop at the choice or the end
	vn = _new_vn(gs)
	await process_frame
	vn.skip_button.button_pressed = true
	var frames := 0
	while frames < 600 and vn.skip_on and gs.last_target == "":
		await create_timer(0.02).timeout
		frames += 1
	var first_unseen: String = vn._line_text
	_check(not vn.skip_on or gs.last_target != "", "Skip stops (at an unseen line, a choice or the end)")
	_check(vn.log_lines.size() > 3, "Skip went through the seen lines (%d in the log)" % vn.log_lines.size())
	_check(first_unseen == "" or not m.is_seen(gs.scene_id, first_unseen), "Skip stopped on an unseen line or a choice")
	vn.queue_free()
	await process_frame
	# Auto: with the delay shrunk it advances by itself
	vn = _new_vn(gs)
	vn.auto_scale = 0.02
	await process_frame
	vn.auto_button.button_pressed = true
	for i in 200:
		await create_timer(0.02).timeout
	_check(vn.log_lines.size() >= 3, "Auto advanced by itself (%d lines in the log)" % vn.log_lines.size())
	vn.queue_free()
	m.save["seen"] = {}
	print("%d problems" % _fails)
	quit(1 if _fails > 0 else 0)

extends SceneTree
## Checks the pause menu and the VN backlog. Run: timeout 60 godot --headless --path . --script tools/pause_check.gd

var _fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _go() -> void:
	var gs: Node = root.get_node("GameState")
	var pm: Node = root.get_node("PauseMenu")
	_check(not paused and not pm.is_open(), "starts unpaused")
	pm.open()
	_check(paused and pm.is_open(), "open() pauses the game")
	pm._settings_page()
	await process_frame
	_check(pm._box.get_child_count() >= 3, "settings page builds inside the pause menu")
	pm._main_page()
	pm.close()
	_check(not paused and not pm.is_open(), "close() resumes")
	pm.open()
	gs.test_mode = true
	pm._quit()
	_check(not paused and gs.last_target == "title:", "Quit to title unpauses and goes to the title")
	# backlog
	gs.scene_id = "opening_kasamatsu"
	var vn: Control = load("res://scenes/vn/vn_scene.tscn").instantiate()
	root.add_child(vn)
	for i in 4:
		await process_frame
		if vn.dialogue.waiting:
			vn.dialogue.tap()
			vn.dialogue.tap()
	_check(vn.log_lines.size() >= 3, "backlog records lines (%d so far)" % vn.log_lines.size())
	vn.toggle_backlog()
	await process_frame
	await process_frame
	_check(vn.backlog.visible and vn.backlog._list.get_child_count() == vn.log_lines.size(), "backlog shows every line")
	vn.toggle_backlog()
	_check(not vn.backlog.visible, "backlog closes")
	print("%d problems" % _fails)
	quit(1 if _fails > 0 else 0)

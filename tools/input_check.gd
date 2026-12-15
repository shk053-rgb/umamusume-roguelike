extends SceneTree
## Checks the input mappings, the touch pad and the controls page.
## Run: timeout 60 godot --headless --path . --script tools/input_check.gd

var _fails := 0
var _got: Array[String] = []


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _has(action: String, test: Callable) -> bool:
	for e in InputMap.action_get_events(action):
		if test.call(e):
			return true
	return false


func _pad(a: String, b: int) -> bool:
	return _has(a, func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == b)


func _key(a: String, k: int) -> bool:
	return _has(a, func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == k)


func _go() -> void:
	_check(_pad("stride", JOY_BUTTON_A) and _pad("advance", JOY_BUTTON_A), "gamepad A = stride and advance")
	_check(_pad("lane_up", JOY_BUTTON_DPAD_UP) and _pad("lane_down", JOY_BUTTON_DPAD_DOWN), "d-pad = lanes")
	_check(_pad("spurt", JOY_BUTTON_B), "B = spurt")
	_check(_has("spurt", func(e: InputEvent) -> bool: return e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_RIGHT), "RT = spurt")
	_check(_pad("pause", JOY_BUTTON_START) and _key("pause", KEY_ESCAPE) and _key("pause", KEY_P), "Start, Esc, P = pause")
	_check(_key("stride", KEY_SPACE) and _key("stride", KEY_F) and _key("stride", KEY_ENTER), "keyboard stride keys")
	_check(_key("lane_up", KEY_W) and _key("lane_up", KEY_UP) and _key("lane_down", KEY_S) and _key("lane_down", KEY_DOWN), "keyboard lane keys")
	_check(_key("spurt", KEY_J) and _key("spurt", KEY_SHIFT) and _key("backlog", KEY_L), "J/Shift spurt, L backlog")
	for row: Array in root.get_node("Controls").TABLE:
		_check(InputMap.has_action(row[0]), "controls page row '%s' is a real action" % row[0])
	# a real event reaches the action system
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_A
	ev.pressed = true
	_check(InputMap.event_is_action(ev, "stride"), "a gamepad A event matches 'stride'")
	# touch pad
	var pad: Control = load("res://scripts/race/touch_pad.gd").new()
	root.add_child(pad)
	await process_frame
	pad.stride.connect(func() -> void: _got.append("stride"))
	pad.lane.connect(func(d: int) -> void: _got.append("lane%d" % d))
	pad.spurt_down.connect(func() -> void: _got.append("spurt_down"))
	pad.spurt_up.connect(func() -> void: _got.append("spurt_up"))
	pad.touch(0, Vector2(900 + 20, 460), true) ## finger 0 holds SPURT
	pad.touch(1, Vector2(1100, 420), true) ## finger 1 taps STRIDE
	pad.touch(1, Vector2(1100, 420), false)
	pad.touch(2, Vector2(60, 380), true) ## UP
	pad.touch(2, Vector2(60, 380), false)
	pad.touch(3, Vector2(60, 500), true) ## DOWN
	pad.touch(3, Vector2(60, 500), false)
	pad.touch(4, Vector2(600, 300), true) ## on the track: ignored
	_check(_got == ["spurt_down", "stride", "lane-1", "lane1"], "touch: multi-touch SPURT + STRIDE, lanes (%s)" % str(_got))
	pad.touch(0, Vector2(0, 0), false)
	_check(_got.back() == "spurt_up", "touch: releasing the SPURT finger ends the spurt")
	pad.queue_free()
	# controls page and touch setting
	var panel: Control = load("res://scripts/meta/settings_panel.gd").new()
	root.add_child(panel)
	await process_frame
	_check(panel.controls_box.get_child_count() == root.get_node("Controls").TABLE.size() + 1, "controls page lists every action")
	root.get_node("Audio").settings["touch"] = "on"
	_check(root.get_node("Controls").touch_enabled(), "touch setting 'on' shows the pad")
	root.get_node("Audio").settings["touch"] = "off"
	_check(not root.get_node("Controls").touch_enabled(), "touch setting 'off' hides the pad")
	print("%d problems" % _fails)
	quit(1 if _fails > 0 else 0)

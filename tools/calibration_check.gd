extends SceneTree
## Checks the timing calibration math, the saved settings and the settings controls.
## Run: timeout 60 godot --headless --path . --script tools/calibration_check.gd
var _fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _go() -> void:
	var Cal: GDScript = load("res://scripts/meta/calibration_panel.gd")
	var errs: Array = []
	for i in 14:
		errs.append(60.0 + (i % 3 - 1) * 8.0)
	errs.append(400.0) ## outlier
	errs.append(-300.0)
	var est: float = Cal.estimate(errs)
	_check(absf(est - 60.0) < 6.0, "estimate ignores outliers (%.1f ms)" % est)
	_check(is_nan(Cal.estimate([10.0, 20.0])), "too few taps -> NAN")
	_check(absf(Cal.tap_error_ms(2.07) - 70.0) < 0.01 and absf(Cal.tap_error_ms(1.94) + 60.0) < 0.01, "tap error vs nearest beat")
	var gs := root.get_node("GameState")
	var audio := root.get_node("Audio")
	gs.timing_offset_ms = 45.0
	_check(is_equal_approx(gs.timing_offset_ms, 45.0) and is_equal_approx(float(audio.settings["timing_offset_ms"]), 45.0), "timing_offset_ms saves into settings")
	gs.timing_offset_ms = 9999.0
	_check(is_equal_approx(gs.timing_offset_ms, 300.0), "offset clamped to +-300")
	gs.timing_offset_ms = 0.0
	audio.settings["note_speed"] = 0
	_check(is_equal_approx(gs.note_speed_mult(), 0.75), "slow = 0.75")
	audio.settings["note_speed"] = 2
	_check(is_equal_approx(gs.note_speed_mult(), 1.35), "fast = 1.35")
	audio.settings["note_speed"] = 1
	gs.high_contrast_notes = true
	_check(gs.high_contrast_notes, "high contrast toggle")
	gs.high_contrast_notes = false
	# the panel itself: feed perfect-but-late taps
	var panel: Control = load("res://scripts/meta/settings_panel.gd").new()
	root.add_child(panel)
	await process_frame
	_check(panel.note_speed_pick.item_count == 3 and panel.contrast_check != null, "settings show note speed and contrast")
	var cal = panel.open_calibration()
	await process_frame
	cal.start()
	var closed := [false]
	cal.closed.connect(func() -> void: closed[0] = true)
	for i in 20:
		cal.register_tap((4 + i) * 0.5 + 0.08)
	_check(cal.mode == "done" and absf(cal.result_ms - 80.0) < 1.0, "16 taps 80 ms late -> %.1f ms" % cal.result_ms)
	cal.save()
	_check(closed[0] and absf(gs.timing_offset_ms - 80.0) < 1.0, "save stores the offset and closes")
	gs.timing_offset_ms = 0.0
	print("%d problems" % _fails)
	quit(_fails)

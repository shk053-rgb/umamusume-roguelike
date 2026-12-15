class_name SettingsPanel
extends VBoxContainer
## The three settings controls (music, sound effects, text speed), saved as they change.
## Used by the Settings screen and by the pause menu.

var music_slider := HSlider.new()
var sfx_slider := HSlider.new()
var speed_pick := OptionButton.new()
var touch_pick := OptionButton.new()
var note_speed_pick := OptionButton.new()
var mode_pick := OptionButton.new()
var contrast_check := CheckButton.new()
var motion_check := CheckButton.new()
var calibrate_button := Button.new()
var offset_label := Label.new()
var controls_box := VBoxContainer.new()


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_row("Music", music_slider, float(Audio.settings["music"]))
	_row("Sound effects", sfx_slider, float(Audio.settings["sfx"]))
	for s: Array in Audio.SPEEDS:
		speed_pick.add_item(s[0])
	speed_pick.select(int(Audio.settings["text_speed"]))
	_row("Text speed", speed_pick, 0.0)
	for t in ["Auto (touch devices)", "Always on", "Off"]:
		touch_pick.add_item(t)
	touch_pick.select(["auto", "on", "off"].find(Audio.settings.get("touch", "auto")))
	_row("Touch buttons in races", touch_pick, 0.0)
	touch_pick.item_selected.connect(func(i: int) -> void: _change("touch", ["auto", "on", "off"][i]))
	var modes := RaceDifficulty.modes()
	for k: String in modes:
		mode_pick.add_item(str(modes[k].get("label", k)))
	mode_pick.select(maxi(0, modes.keys().find(RaceDifficulty.current())))
	_row("Difficulty", mode_pick, 0.0)
	mode_pick.item_selected.connect(func(i: int) -> void: _change("race_mode", modes.keys()[i]))
	_build_rhythm_options()
	_build_controls()
	music_slider.value_changed.connect(func(v: float) -> void: _change("music", v))
	sfx_slider.value_changed.connect(func(v: float) -> void: _change("sfx", v))
	sfx_slider.drag_ended.connect(func(_c: bool) -> void: Audio.play("burst")) ## sample sound
	speed_pick.item_selected.connect(func(i: int) -> void: _change("text_speed", i))


## Note speed, high-contrast notes and the timing calibration button (all read by the rhythm race).
func _build_rhythm_options() -> void:
	for n: Array in Audio.NOTE_SPEEDS:
		note_speed_pick.add_item(n[0])
	note_speed_pick.select(clampi(int(Audio.settings.get("note_speed", 1)), 0, Audio.NOTE_SPEEDS.size() - 1))
	_row("Note speed", note_speed_pick, 0.0)
	note_speed_pick.item_selected.connect(func(i: int) -> void: _change("note_speed", i))
	contrast_check.text = "High-contrast notes"
	contrast_check.button_pressed = bool(Audio.settings.get("high_contrast", false))
	contrast_check.toggled.connect(func(on: bool) -> void: _change("high_contrast", on))
	add_child(contrast_check)
	motion_check.text = "Reduce screen shake and flashes"
	motion_check.button_pressed = bool(Audio.settings.get("reduce_motion", false))
	motion_check.toggled.connect(func(on: bool) -> void: _change("reduce_motion", on))
	add_child(motion_check)
	calibrate_button.text = "Calibrate timing"
	calibrate_button.custom_minimum_size = Vector2(0, 40)
	calibrate_button.pressed.connect(open_calibration)
	add_child(calibrate_button)
	offset_label.add_theme_font_size_override("font_size", 14)
	add_child(offset_label)
	refresh_offset_label()


func refresh_offset_label() -> void:
	offset_label.text = "Timing offset: %+d ms (0 = not calibrated)" % roundi(GameState.timing_offset_ms)


func open_calibration() -> CalibrationPanel:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS ## still works over the paused pause menu
	add_child(layer)
	var cal := CalibrationPanel.new()
	layer.add_child(cal)
	cal.closed.connect(func() -> void:
		refresh_offset_label()
		layer.queue_free())
	return cal


## A "Controls" button that opens or closes the list of keys and gamepad buttons.
func _build_controls() -> void:
	var b := Button.new()
	b.text = "Controls"
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(func() -> void: controls_box.visible = not controls_box.visible)
	add_child(b)
	controls_box.hide()
	add_child(controls_box)
	for row: Array in Controls.TABLE:
		var l := Label.new()
		l.text = "%s:  %s   |   gamepad: %s" % [row[1], row[2], row[3]]
		l.add_theme_font_size_override("font_size", 15)
		controls_box.add_child(l)
	var tip := Label.new()
	tip.text = "Touch: on a phone, big STRIDE / lane / SPURT buttons appear in races. Tap the story to advance."
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(460, 0)
	tip.add_theme_font_size_override("font_size", 14)
	controls_box.add_child(tip)


func _change(key: String, value: Variant) -> void:
	Audio.settings[key] = value
	Audio.apply()
	Audio.save_settings()


func _row(text: String, control: Control, value: float) -> void:
	var l := Label.new()
	l.text = text
	add_child(l)
	if control is HSlider:
		control.min_value = 0.0
		control.max_value = 1.0
		control.step = 0.05
		control.value = value
	control.custom_minimum_size = Vector2(0, 32)
	add_child(control)

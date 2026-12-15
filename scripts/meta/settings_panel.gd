class_name SettingsPanel
extends VBoxContainer
## The three settings controls (music, sound effects, text speed), saved as they change.
## Used by the Settings screen and by the pause menu.

var music_slider := HSlider.new()
var sfx_slider := HSlider.new()
var speed_pick := OptionButton.new()
var touch_pick := OptionButton.new()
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
	_build_controls()
	music_slider.value_changed.connect(func(v: float) -> void: _change("music", v))
	sfx_slider.value_changed.connect(func(v: float) -> void: _change("sfx", v))
	sfx_slider.drag_ended.connect(func(_c: bool) -> void: Audio.play("burst")) ## sample sound
	speed_pick.item_selected.connect(func(i: int) -> void: _change("text_speed", i))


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

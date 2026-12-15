extends Control
## Settings: music volume, sound-effect volume, text speed. Saved as soon as you change them.

var music_slider := HSlider.new()
var sfx_slider := HSlider.new()
var speed_pick := OptionButton.new()


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#14161d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(400, 120)
	box.custom_minimum_size = Vector2(480, 0)
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 34)
	box.add_child(title)
	_row(box, "Music", music_slider, float(Audio.settings["music"]))
	_row(box, "Sound effects", sfx_slider, float(Audio.settings["sfx"]))
	for s: Array in Audio.SPEEDS:
		speed_pick.add_item(s[0])
	speed_pick.select(int(Audio.settings["text_speed"]))
	_row(box, "Text speed", speed_pick, 0.0)
	music_slider.value_changed.connect(func(v: float) -> void: _change("music", v))
	sfx_slider.value_changed.connect(func(v: float) -> void: _change("sfx", v))
	sfx_slider.drag_ended.connect(func(_c: bool) -> void: Audio.play("burst")) ## sample sound
	speed_pick.item_selected.connect(func(i: int) -> void: _change("text_speed", i))
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 48)
	back.pressed.connect(GameState.go_to.bind("title:"))
	box.add_child(back)


func _change(key: String, value: Variant) -> void:
	Audio.settings[key] = value
	Audio.apply()
	Audio.save_settings()


func _row(box: Control, text: String, control: Control, value: float) -> void:
	var l := Label.new()
	l.text = text
	box.add_child(l)
	if control is HSlider:
		control.min_value = 0.0
		control.max_value = 1.0
		control.step = 0.05
		control.value = value
	control.custom_minimum_size = Vector2(0, 32)
	box.add_child(control)

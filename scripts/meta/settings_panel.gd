class_name SettingsPanel
extends VBoxContainer
## The three settings controls (music, sound effects, text speed), saved as they change.
## Used by the Settings screen and by the pause menu.

var music_slider := HSlider.new()
var sfx_slider := HSlider.new()
var speed_pick := OptionButton.new()


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_row("Music", music_slider, float(Audio.settings["music"]))
	_row("Sound effects", sfx_slider, float(Audio.settings["sfx"]))
	for s: Array in Audio.SPEEDS:
		speed_pick.add_item(s[0])
	speed_pick.select(int(Audio.settings["text_speed"]))
	_row("Text speed", speed_pick, 0.0)
	music_slider.value_changed.connect(func(v: float) -> void: _change("music", v))
	sfx_slider.value_changed.connect(func(v: float) -> void: _change("sfx", v))
	sfx_slider.drag_ended.connect(func(_c: bool) -> void: Audio.play("burst")) ## sample sound
	speed_pick.item_selected.connect(func(i: int) -> void: _change("text_speed", i))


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

extends Control
## Settings screen (from the title): the settings panel plus a Back button.

var panel := SettingsPanel.new()
var music_slider: HSlider:
	get: return panel.music_slider
var sfx_slider: HSlider:
	get: return panel.sfx_slider
var speed_pick: OptionButton:
	get: return panel.speed_pick


func _ready() -> void:
	var bg := HalftoneBg.new()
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
	box.add_child(panel)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 48)
	back.pressed.connect(GameState.go_to.bind("title:"))
	box.add_child(back)

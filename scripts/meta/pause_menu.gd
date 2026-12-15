extends CanvasLayer
## Autoload "PauseMenu": Esc (or P) during a story scene or a race opens Resume / Settings /
## Quit to title. Pauses the game while open. Quitting keeps the run's checkpoint, so Continue works.

var _box: VBoxContainer
var _root: Control
var _settings: SettingsPanel


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS ## keep working while the tree is paused
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.hide()
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	_box = VBoxContainer.new()
	_box.position = Vector2(440, 160)
	_box.custom_minimum_size = Vector2(400, 0)
	_box.add_theme_constant_override("separation", 12)
	_root.add_child(_box)
	_main_page()


func is_open() -> bool:
	return _root.visible


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and not e.is_echo():
		if is_open():
			close()
		elif _in_game():
			open()
		get_viewport().set_input_as_handled()


## Only during story scenes and races (the title and other screens have their own buttons).
func _in_game() -> bool:
	var cs := get_tree().current_scene
	return cs != null and (cs.scene_file_path.contains("/vn/") or cs.scene_file_path.contains("/race/"))


func open() -> void:
	_main_page()
	_root.show()
	get_tree().paused = true


func close() -> void:
	_root.hide()
	get_tree().paused = false


func _clear() -> void:
	for c in _box.get_children():
		c.queue_free()
		_box.remove_child(c)


func _main_page() -> void:
	_clear()
	_label("Paused", 34)
	_button("Resume", close).grab_focus() ## so a gamepad can pick right away
	_button("Settings", _settings_page)
	_button("Quit to title", _quit)


func _settings_page() -> void:
	_clear()
	_label("Settings", 34)
	_settings = SettingsPanel.new()
	_box.add_child(_settings)
	_button("Back", _main_page)


func _quit() -> void:
	close()
	GameState.go_to("title:")


func _label(text: String, size: int) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	_box.add_child(l)


func _button(text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(fn)
	_box.add_child(b)
	return b

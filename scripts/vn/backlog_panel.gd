class_name BacklogPanel
extends Control
## Full-screen list of past lines in the current scene, newest at the bottom. Scroll to read.

var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.05, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var title := Label.new()
	title.text = "Backlog"
	title.add_theme_font_size_override("font_size", 28)
	title.position = Vector2(60, 24)
	add_child(title)
	_scroll.position = Vector2(60, 76)
	_scroll.size = Vector2(1160, 560)
	add_child(_scroll)
	_list.custom_minimum_size = Vector2(1130, 0)
	_list.add_theme_constant_override("separation", 14)
	_scroll.add_child(_list)
	var close := Button.new()
	close.text = "Close (L or Esc)"
	close.position = Vector2(60, 650)
	close.custom_minimum_size = Vector2(200, 44)
	close.pressed.connect(hide)
	add_child(close)
	hide()


## lines: array of [speaker name, text].
func show_log(lines: Array) -> void:
	for c in _list.get_children():
		c.queue_free()
		_list.remove_child(c)
	for l: Array in lines:
		var t := Label.new()
		t.text = ("%s:  %s" % [l[0], l[1]]) if str(l[0]) != "" else str(l[1])
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(1100, 0)
		t.add_theme_font_size_override("font_size", 19)
		_list.add_child(t)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show()
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value) ## jump to the newest line

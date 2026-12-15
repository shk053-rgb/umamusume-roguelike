extends Control
## Plays one small random event from Meta.events (index = Meta.event_index), then moves on to Meta.next_after_event.

var _box: VBoxContainer


func _ready() -> void:
	var bg := HalftoneBg.new()
	bg.color = Color("#1b1d27")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_box = VBoxContainer.new()
	_box.position = Vector2(260, 130)
	_box.custom_minimum_size = Vector2(760, 0)
	_box.add_theme_constant_override("separation", 12)
	add_child(_box)
	var ev: Dictionary = Meta.current_event()
	if ev.is_empty():
		_done()
		return
	_label(ev["title"], 32)
	_label(ev["text"], 20)
	for i in ev["options"].size():
		var b := Button.new()
		b.text = ev["options"][i]["text"]
		b.pressed.connect(_choose.bind(ev, i))
		_box.add_child(b)


func _choose(ev: Dictionary, i: int) -> void:
	var result := Meta.choose(ev, i)
	for c in _box.get_children():
		c.queue_free()
	_label(result, 22)
	var b := Button.new()
	b.text = "Continue"
	b.pressed.connect(_done)
	_box.add_child(b)


func _done() -> void:
	GameState.go_to(Meta.next_after_event)


func _label(text: String, size: int) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	if size >= 30: ## headings use the comic title font
		l.add_theme_font_override("font", MangaTheme.display())
	_box.add_child(l)

class_name DialogueBox
extends PanelContainer
## Visual-novel text box: a speaker name, a line, and optional choice buttons.

signal advanced ## Player tapped to continue.
signal chosen(key: String) ## Player picked a choice button.

const TAMAMO_COL := Color("#5fb4ff")
const OGURI_COL := Color("#d6dde4")
const NARRATOR_COL := Color("#ffd23f")

var _who := Label.new()
var _text := Label.new()
var _choices := HBoxContainer.new()
var _blip_at: int = 0 ## last character count that played a blip
var waiting: bool = false ## True while a tap is needed to continue.
var chars_per_sec: float = 70.0 ## Typewriter speed. Tapping shows the whole line at once.


func _ready() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.07, 0.05, 0.9)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(14)
	add_theme_stylebox_override("panel", box)
	var v := VBoxContainer.new()
	add_child(v)
	_who.add_theme_font_size_override("font_size", 18)
	_text.add_theme_font_size_override("font_size", 20)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_choices.add_theme_constant_override("separation", 10)
	v.add_child(_who)
	v.add_child(_text)
	v.add_child(_choices)
	gui_input.connect(_on_input)
	hide()


## Show one line. With wait=true the box stays until the player taps.
func say(line: Array, wait: bool) -> void:
	var who: String = line[0]
	_who.text = who
	_who.modulate = TAMAMO_COL if who.begins_with("Tamamo") else (OGURI_COL if who != "" else NARRATOR_COL)
	_text.text = line[1]
	_text.visible_ratio = 0.0
	chars_per_sec = Audio.text_cps()
	_blip_at = 0
	_clear_choices()
	waiting = wait
	offset_top = -150.0 if wait else -96.0 # quick in-race lines use a smaller box
	show()


## Show choice buttons. Each option is [key, title, hint].
func ask(line: Array, options: Array) -> void:
	say(line, false)
	offset_top = -150.0
	for o: Array in options:
		var b := Button.new()
		b.text = str(o[1]) if str(o[2]) == "" else "%s\n%s" % [o[1], o[2]]
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(240, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_clear_choices()
			hide()
			chosen.emit(o[0]))
		_choices.add_child(b)
		if Controls.gamepad_connected() and _choices.get_child_count() == 1:
			b.grab_focus.call_deferred() ## a gamepad can pick with the d-pad and A


func _process(dt: float) -> void:
	if _text.visible_ratio < 1.0:
		_text.visible_ratio += dt * chars_per_sec / maxf(1.0, _text.text.length())
		var shown := int(_text.visible_ratio * _text.text.length())
		if shown >= _blip_at + 3 and _text.visible_ratio < 1.0:
			_blip_at = shown
			Audio.play("blip")


func tap() -> void:
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0
	elif waiting:
		waiting = false
		advanced.emit()


func _clear_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		tap()

class_name DialogueBox
extends PanelContainer
## Visual-novel text box: a speaker name, a line, and optional choice buttons.

signal advanced ## Player tapped to continue.
signal chosen(key: String) ## Player picked a choice button.

const NAME_COLS := {"Tamamo": "#4aa3ff", "Oguri": "#9fc0ee", "Belno": "#f4a6c8", "Fujimasa": "#e8605a", "Kitahara": "#86c97e", "Genjiro": "#ecc050", "Musaka": "#ecc050", "Norn": "#c9a0e6", "Dicta": "#ff9c4a"}

var _who := Label.new()
var _text := Label.new()
var _choices := HBoxContainer.new()
var accent := Color("#ffd23f") ## name plate colour; the VN player sets it from characters.json before say()
var _plate_name: String = ""
var _accent_set: bool = false
var _blip_at: int = 0 ## last character count that played a blip
var waiting: bool = false ## True while a tap is needed to continue.
var chars_per_sec: float = 70.0 ## Typewriter speed. Tapping shows the whole line at once.


func _ready() -> void:
	var box := StyleBoxFlat.new() ## white manga caption box with a bold ink border and a hard shadow
	box.bg_color = MangaTheme.PAPER
	box.border_color = MangaTheme.INK
	box.set_border_width_all(5)
	box.set_corner_radius_all(2)
	box.shadow_color = MangaTheme.INK
	box.shadow_size = 0
	box.shadow_offset = Vector2(6, 6)
	box.set_content_margin_all(16)
	box.content_margin_top = 22
	add_theme_stylebox_override("panel", box)
	var v := VBoxContainer.new()
	add_child(v)
	_who.hide() ## the name is drawn on the slanted plate (see _draw)
	_text.add_theme_font_size_override("font_size", 23)
	_text.add_theme_color_override("font_color", MangaTheme.INK)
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
	_plate_name = who
	if who != "" and not _accent_set:
		accent = Color(_name_col(who))
	_accent_set = false
	var s: String = str(line[1])
	var inner := s.begins_with("(") and s.ends_with(")") ## inner voice: italic grey
	_text.add_theme_font_override("font", MangaTheme.body(not inner, inner))
	_text.add_theme_color_override("font_color", Color("#5d5d66") if inner else MangaTheme.INK)
	_text.text = s
	queue_redraw()
	_text.visible_ratio = 0.0
	chars_per_sec = Audio.text_cps()
	_blip_at = 0
	_clear_choices()
	waiting = wait
	offset_top = -150.0 if wait else -100.0 # quick in-race lines use a smaller box
	show()


## The VN player gives the exact colour from characters.json; other callers get one by name.
func set_accent(c: Color) -> void:
	accent = c
	_accent_set = true


func _name_col(who: String) -> String:
	for k: String in NAME_COLS:
		if who.begins_with(k):
			return NAME_COLS[k]
	return "#ffd23f"


func _draw() -> void: ## slanted name plate overlapping the top-left corner of the box
	if _plate_name == "":
		return
	var f := MangaTheme.display()
	var w := f.get_string_size(_plate_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 52.0
	var o := Vector2(26, -26)
	var pts := PackedVector2Array([o + Vector2(14, 0), o + Vector2(w + 14, 0), o + Vector2(w, 38), o + Vector2(0, 38)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(5, 5))
	draw_colored_polygon(sh, MangaTheme.INK)
	draw_colored_polygon(pts, accent)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, MangaTheme.INK, 4.0, true)
	var lum := accent.r * 0.3 + accent.g * 0.59 + accent.b * 0.11
	draw_string(f, o + Vector2(26, 29), _plate_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, MangaTheme.INK if lum > 0.45 else Color.WHITE)


## Show choice buttons. Each option is [key, title, hint].
func ask(line: Array, options: Array) -> void:
	say(line, false)
	offset_top = -196.0
	for o: Array in options:
		var b := Button.new()
		b.text = str(o[1]) if str(o[2]) == "" else "%s\n%s" % [o[1], o[2]]
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(240, 62)
		b.add_theme_font_size_override("font_size", 21)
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

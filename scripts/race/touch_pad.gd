class_name TouchPad
extends Control
## On-screen buttons for phones and tablets: lane up/down (left), STRIDE and a held SPURT (right).
## Multi-touch: one finger can hold SPURT while another taps STRIDE. Shown automatically on
## touch devices (see Controls.touch_enabled()). The race screen calls use_zones() so the pad
## reads touches on the HUD's own buttons and the note lane (= STRIDE) instead of drawing its own.

signal stride
signal lane(dir: int)
signal spurt_down
signal spurt_up

const BUTTONS := {
	"up": [Rect2(24, 330, 110, 110), "UP"],
	"down": [Rect2(24, 456, 110, 110), "DOWN"],
	"spurt": [Rect2(900, 440, 150, 130), "HOLD\nSPURT"],
	"stride": [Rect2(1070, 360, 190, 210), "STRIDE"],
}

var rects: Dictionary = {} ## button name -> screen Rect2 ("lane" = the note lane, works as STRIDE)
var _fingers: Dictionary = {} ## touch index -> button name
var _down: Dictionary = {} ## button name -> number of fingers on it


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for name: String in BUTTONS:
		rects[name] = BUTTONS[name][0]
	for name: String in BUTTONS:
		var c := Control.new()
		c.position = (BUTTONS[name][0] as Rect2).position
		c.size = (BUTTONS[name][0] as Rect2).size
		c.mouse_filter = Control.MOUSE_FILTER_STOP ## keeps taps off the track underneath
		c.draw.connect(_draw_button.bind(c, name))
		c.gui_input.connect(_mouse.bind(name)) ## a real mouse, for testing with "Touch buttons: On"
		add_child(c)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		touch(e.index, e.position, e.pressed)


## A finger went down or up at `pos` (screen position).
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		for name: String in rects:
			if (rects[name] as Rect2).has_point(pos):
				_fingers[index] = name
				_press(name)
				return
	elif _fingers.has(index):
		_release(_fingers[index])
		_fingers.erase(index)


func _mouse(e: InputEvent, name: String) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		_press(name) if e.pressed else _release(name)


func _press(name: String) -> void:
	_down[name] = int(_down.get(name, 0)) + 1
	match name:
		"up": lane.emit(-1)
		"down": lane.emit(1)
		"stride", "lane": stride.emit()
		"spurt": spurt_down.emit()
	queue_redraw_buttons()


func _release(name: String) -> void:
	_down[name] = maxi(0, int(_down.get(name, 0)) - 1)
	if name == "spurt" and int(_down[name]) == 0:
		spurt_up.emit()
	queue_redraw_buttons()


## Read touches on these screen rectangles instead of the pad's own drawn buttons.
func use_zones(zones: Dictionary) -> void:
	for c in get_children(): ## the pad's own drawn buttons are not needed any more
		c.queue_free()
	rects = zones


func is_down(name: String) -> bool:
	return int(_down.get(name, 0)) > 0


func queue_redraw_buttons() -> void:
	for c in get_children():
		c.queue_redraw()


func _draw_button(c: Control, name: String) -> void:
	var on := int(_down.get(name, 0)) > 0
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(1, 1, 1, 0.38 if on else 0.16), true)
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(1, 1, 1, 0.7), false, 3.0)
	var font := ThemeDB.fallback_font
	var lines: PackedStringArray = (BUTTONS[name][1] as String).split("\n")
	for i in lines.size():
		var w := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		c.draw_string(font, Vector2((c.size.x - w) / 2.0, c.size.y / 2.0 + 8.0 + (i - (lines.size() - 1) / 2.0) * 26.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

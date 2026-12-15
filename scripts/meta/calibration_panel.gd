class_name CalibrationPanel
extends Control
## Timing calibration: a metronome ticks, the player taps along (STRIDE key, A, click or touch), and the
## average gap between each tap and its beat is saved as GameState.timing_offset_ms.
## It covers audio output delay, display delay and the player's own habit in one number.
## Positive = taps land late. The race should judge a tap at (tap_time - timing_offset_ms / 1000).

signal closed

const BEAT := 0.5 ## seconds between ticks (120 BPM, same as the race stride beat)
const COUNT_IN := 4
const TAPS_NEEDED := 16
const SKIP_FIRST := 2 ## warm-up taps ignored
const OUTLIER_MS := 250.0 ## a tap further than this from a beat is ignored

var mode: String = "idle" ## idle, running, done
var offsets: Array[float] = [] ## ms, every counted tap
var result_ms: float = 0.0
var _t0_us: int = 0
var _last_beat: int = -1
var _flash: float = 0.0
var info := Label.new()
var big := Label.new()
var start_button := Button.new()
var save_button := Button.new()
var cancel_button := Button.new()
var _ring := Control.new()


## The offset in ms from a list of tap errors (tap minus nearest beat): drops outliers, then averages
## the middle half so a few sloppy taps do not skew it. Returns NAN when there are too few taps.
static func estimate(errors: Array) -> float:
	var good: Array[float] = []
	for e: float in errors:
		if absf(e) <= OUTLIER_MS:
			good.append(e)
	if good.size() < 4:
		return NAN
	good.sort()
	var lo := good.size() / 4
	var hi := good.size() - lo
	var sum := 0.0
	for i in range(lo, hi):
		sum += good[i]
	return sum / float(hi - lo)


## Error of a tap at time t (seconds since the first beat) against the nearest beat, in ms.
static func tap_error_ms(t: float) -> float:
	return (t - roundf(t / BEAT) * BEAT) * 1000.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(520, 0)
	box.position = Vector2(380, 120)
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var title := Label.new()
	title.text = "Timing calibration"
	title.add_theme_font_size_override("font_size", 32)
	box.add_child(title)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(520, 0)
	box.add_child(info)
	big.add_theme_font_size_override("font_size", 56)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.custom_minimum_size = Vector2(0, 90)
	box.add_child(big)
	_ring.custom_minimum_size = Vector2(0, 90)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	box.add_child(_ring)
	for b: Button in [start_button, save_button, cancel_button]:
		b.custom_minimum_size = Vector2(0, 46)
		box.add_child(b)
	start_button.pressed.connect(start)
	save_button.pressed.connect(save)
	cancel_button.text = "Cancel"
	cancel_button.pressed.connect(close)
	_show_idle()


func _show_idle() -> void:
	mode = "idle"
	info.text = "Put your headphones or speakers on as you will play. Press Start, listen to the 4 count-in ticks, then tap (Space, F, Enter, gamepad A, or click) on every tick. %d taps." % TAPS_NEEDED
	big.text = ""
	start_button.text = "Start"
	start_button.show()
	save_button.hide()


func start() -> void:
	mode = "running"
	offsets.clear()
	_last_beat = -1
	_t0_us = Time.get_ticks_usec()
	start_button.hide()
	save_button.hide()
	info.text = "Tap on every tick."


## Seconds since the first tick (it is beat 0; the count-in is beats 0 to 3).
func clock() -> float:
	return float(Time.get_ticks_usec() - _t0_us) / 1000000.0


func _process(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * 4.0)
	_ring.queue_redraw()
	if mode != "running":
		return
	var beat := floori(clock() / BEAT)
	if beat > _last_beat:
		_last_beat = beat
		Audio.play("beat")
		_flash = 1.0
		if beat < COUNT_IN:
			big.text = str(COUNT_IN - beat)


func _input(e: InputEvent) -> void:
	var tapped: bool = e.is_action_pressed("stride") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and mode == "running") or (e is InputEventScreenTouch and e.pressed and mode == "running")
	if not tapped or mode != "running":
		return
	get_viewport().set_input_as_handled()
	register_tap(clock())


## Counts a tap made at t seconds. Public so tests can feed taps.
func register_tap(t: float) -> void:
	if t < (COUNT_IN - 0.5) * BEAT:
		return ## still in the count-in
	offsets.append(tap_error_ms(t))
	big.text = "%d / %d" % [mini(offsets.size(), TAPS_NEEDED), TAPS_NEEDED]
	if offsets.size() >= TAPS_NEEDED:
		finish()


func finish() -> void:
	var counted := offsets.slice(SKIP_FIRST)
	result_ms = estimate(counted)
	mode = "done"
	if is_nan(result_ms):
		info.text = "Too few usable taps. Try again and tap on each tick."
		big.text = ""
		start_button.text = "Try again"
		start_button.show()
		return
	big.text = "%+d ms" % roundi(result_ms)
	var how := "late" if result_ms > 0 else "early"
	info.text = "You tap about %d ms %s on average. Save it and the race will shift your taps by that much." % [absi(roundi(result_ms)), how]
	start_button.text = "Try again"
	start_button.show()
	save_button.text = "Save %+d ms" % roundi(result_ms)
	save_button.show()


func save() -> void:
	if not is_nan(result_ms):
		GameState.timing_offset_ms = result_ms
	close()


func close() -> void:
	closed.emit()


func _draw_ring() -> void:
	var c := _ring.size / 2.0
	var r := 28.0 + 14.0 * _flash
	_ring.draw_arc(c, r, 0.0, TAU, 48, Color(1, 0.85, 0.3, 0.4 + 0.6 * _flash), 6.0)

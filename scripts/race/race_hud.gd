class_name RaceHud
extends HBoxContainer
## Bottom panel: place and distance, stamina (red = what the spurt still owes),
## momentum, the gap to Tamamo with her reach zone, and the buttons.

signal stride_pressed
signal burst_down
signal burst_up
signal lane_pressed(dir: int)

const GOLD := Color("#ffd23f")
const BAD := Color("#ff6b5e")
const OK := Color("#7be07b")
const TAM := Color("#5fb4ff")

var sim: RaceSim
var _info := Label.new()
var _note := Label.new()
var _bars := Control.new()
var spurt := Button.new()
var _pad_nodes: Array[Control] = [] ## the lane / STRIDE / SPURT buttons


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(left)
	_info.add_theme_font_size_override("font_size", 18)
	left.add_child(_info)
	_bars.custom_minimum_size = Vector2(0, 72)
	_bars.draw.connect(_draw_bars)
	left.add_child(_bars)
	_note.add_theme_font_size_override("font_size", 13)
	left.add_child(_note)
	var lanes := VBoxContainer.new()
	add_child(lanes)
	_pad_nodes.append(lanes)
	lanes.add_child(_button("▲", Vector2(60, 44), func() -> void: lane_pressed.emit(-1)))
	lanes.add_child(_button("▼", Vector2(60, 44), func() -> void: lane_pressed.emit(1)))
	var stride_button := _button("STRIDE\n(Space)", Vector2(150, 92), func() -> void: stride_pressed.emit())
	add_child(stride_button)
	_pad_nodes.append(stride_button)
	spurt.text = "HOLD\nSPURT (J)"
	spurt.custom_minimum_size = Vector2(130, 92)
	spurt.focus_mode = Control.FOCUS_NONE
	spurt.button_down.connect(func() -> void: burst_down.emit())
	spurt.button_up.connect(func() -> void: burst_up.emit())
	add_child(spurt)
	_pad_nodes.append(spurt)


func set_buttons_visible(on: bool) -> void:
	for n in _pad_nodes:
		n.visible = on


func _button(text: String, min_size: Vector2, on_down: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.button_down.connect(on_down)
	return b


func refresh(beat_open: bool) -> void:
	if sim == null:
		return
	var to_go := maxi(0, ceili(float(sim.cfg.length) - sim.me.pos))
	var combo := "   combo x%d" % sim.stride.combo if sim.stride.combo >= 2 else ""
	_info.text = "Place %s    %dm to go    %s%s" % [_ordinal(sim.place_of_me()), to_go, _state(), combo]
	spurt.disabled = sim.done or (sim.burst_used and not sim.holding and not beat_open)
	if sim.zone.active(sim):
		_set_note("THE ZONE: everything goes quiet...", Color("#9fd0ff"))
	elif sim.tired:
		_set_note("Out of stamina", BAD)
	elif sim.stamina < float(sim.cfg.low_at):
		_set_note("Danger: low stamina, slowing down", BAD)
	elif sim.lanes.drafting:
		_set_note("Drafting: saving stamina", OK)
	elif sim.lanes.blocked:
		_set_note("Blocked! Change lanes", BAD)
	else:
		_set_note("Tap STRIDE with the click. Draft behind runners to save stamina.", Color(1, 1, 1, 0.6))
	_bars.queue_redraw()


func _set_note(t: String, c: Color) -> void:
	_note.text = t
	_note.modulate = c


func _state() -> String:
	if sim.holding:
		return "SPURT %.1fs left%s" % [float(sim.cfg.max_hold) - sim.held, " (half power)" if sim.rattled else ""]
	if sim.rattled and not sim.burst_used:
		return "Rattled: spurt at half power"
	return "Spurt used" if sim.burst_used else "Spurt ready"


func _draw_bars() -> void:
	var w := _bars.size.x
	var font := ThemeDB.fallback_font
	# stamina, with the danger zone marked
	var cap := float(sim.cfg.get("start_stamina", 100.0))
	var s := sim.stamina / cap
	var d := minf(sim.debt, sim.stamina) / cap
	var low := float(sim.cfg.low_at) / cap
	_bars.draw_rect(Rect2(0, 0, w, 16), Color(1, 1, 1, 0.12))
	_bars.draw_rect(Rect2(0, 0, w * low, 16), Color(1, 0.3, 0.3, 0.18))
	var col := BAD if sim.stamina < float(sim.cfg.low_at) else (GOLD if sim.holding else Color("#d6dde4"))
	_bars.draw_rect(Rect2(0, 0, w * (s - d), 16), col)
	_bars.draw_rect(Rect2(w * (s - d), 0, w * d, 16), Color("#c0392b"))
	_bars.draw_string(font, Vector2(4, 13), "STAMINA", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0, 0, 0, 0.7))
	# momentum
	_bars.draw_rect(Rect2(0, 22, w, 10), Color(1, 1, 1, 0.12))
	_bars.draw_rect(Rect2(0, 22, w * sim.stride.mom, 10), GOLD)
	_bars.draw_string(font, Vector2(4, 31), "MOMENTUM", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0, 0, 0, 0.7))
	_draw_gap(w, font)


## Gap meter: Oguri in the middle, Tamamo left (behind) or right (ahead).
## The gold zone is "out of her reach": be that far ahead when she strikes.
func _draw_gap(w: float, font: Font) -> void:
	var y := 40.0
	var span := 70.0
	var reach := float(sim.cfg.tamamo.reach)
	var px := func(g: float) -> float: return w * (0.5 + clampf(g / span, -1.0, 1.0) * 0.5)
	_bars.draw_rect(Rect2(0, y, w, 14), Color(1, 1, 1, 0.08))
	var gap := sim.me.pos - sim.tam.pos
	var text := "she has struck"
	if sim.ai.style != "lightning":
		text = "ahead of her" if gap > 0.0 else "behind her"
	elif sim.ai.state != "fired":
		var x0: float = px.call(-span)
		_bars.draw_rect(Rect2(x0, y, float(px.call(-reach)) - x0, 14), Color(1, 0.82, 0.25, 0.35))
		text = "out of her reach" if gap > reach else "inside her reach"
	_bars.draw_circle(Vector2(w * 0.5, y + 7), 6, GOLD)
	_bars.draw_circle(Vector2(px.call(-gap), y + 7), 6, TAM)
	_bars.draw_string(font, Vector2(0, y + 26), "%s  %+.0fm   %s" % [sim.tam.short_name, -gap, text], HORIZONTAL_ALIGNMENT_CENTER, w, 12)


static func _ordinal(n: int) -> String:
	if n % 100 in [11, 12, 13]:
		return "%dth" % n
	return "%d%s" % [n, ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]]

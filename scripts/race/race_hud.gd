class_name RaceHud
extends HBoxContainer
## Bottom panel: three cards (stamina + momentum, the spurt gauge, place + gap to the rival)
## and the buttons. Each card is drawn by hand so the meters stay simple and readable.

signal stride_pressed
signal burst_down
signal burst_up
signal lane_pressed(dir: int)

const GOLD := Color("#ffd23f")
const BAD := Color("#ff6b5e")
const OK := Color("#7be07b")
const TAM := Color("#5fb4ff")
const BLUE := Color("#5fd0ff")
const MUTE := Color(1, 1, 1, 0.55)

var sim: RaceSim
var spurt := Button.new()
var _cards: Array[Control] = []
var _pad_nodes: Array[Control] = [] ## the lane / STRIDE / SPURT buttons
var buttons: Dictionary = {} ## "up", "down", "spurt", "stride" -> Button (touch zones read these)


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	for f: Callable in [_draw_body, _draw_spurt, _draw_race]:
		_cards.append(_card(f))
	var lanes := VBoxContainer.new()
	add_child(lanes)
	_pad_nodes.append(lanes)
	buttons.up = _button("UP", Vector2(58, 46), func() -> void: lane_pressed.emit(-1))
	buttons.down = _button("DN", Vector2(58, 46), func() -> void: lane_pressed.emit(1))
	lanes.add_child(buttons.up)
	lanes.add_child(buttons.down)
	spurt.text = "SPURT\nhold J"
	spurt.custom_minimum_size = Vector2(120, 96)
	spurt.focus_mode = Control.FOCUS_NONE
	spurt.add_theme_font_size_override("font_size", 20)
	spurt.button_down.connect(func() -> void: burst_down.emit())
	spurt.button_up.connect(func() -> void: burst_up.emit())
	add_child(spurt)
	_pad_nodes.append(spurt)
	buttons.spurt = spurt
	var stride_button := _button("STRIDE\nSpace", Vector2(150, 96), func() -> void: stride_pressed.emit())
	for st: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		stride_button.add_theme_color_override(st, Color("#1a1a1a"))
	stride_button.add_theme_stylebox_override("normal", _box(GOLD, 12))
	stride_button.add_theme_stylebox_override("hover", _box(GOLD.lightened(0.15), 12))
	stride_button.add_theme_stylebox_override("pressed", _box(GOLD.darkened(0.15), 12))
	add_child(stride_button)
	_pad_nodes.append(stride_button)
	buttons.stride = stride_button


func set_buttons_visible(on: bool) -> void:
	for n in _pad_nodes:
		n.visible = on


## Touch mode: the buttons stay on screen but TouchPad reads the fingers (multi-touch),
## so the buttons themselves ignore the mouse that touch would also send.
func set_touch_mode() -> void:
	for b: Button in buttons.values():
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stride_hint("STRIDE\ntap here or the notes")
	spurt.text = "SPURT\nhold"


func stride_hint(t: String) -> void:
	(buttons.stride as Button).text = t


## Screen rectangles for TouchPad, a little bigger than the buttons so thumbs don't miss.
func touch_zones() -> Dictionary:
	var out := {}
	for k: String in buttons:
		out[k] = (buttons[k] as Control).get_global_rect().grow(6.0)
	return out


## Show which buttons a finger is on (they ignore the mouse in touch mode, so no pressed look).
func show_touch(pad: TouchPad) -> void:
	for k: String in buttons:
		if pad.is_down(k):
			(buttons[k] as Control).modulate = Color(0.75, 0.75, 0.75)
		elif k != "spurt": ## refresh() sets the spurt button's "ready" glow
			(buttons[k] as Control).modulate = Color.WHITE


## Screen rectangle of HUD card i (0 body, 1 spurt gauge, 2 place/gap); the tutorial points at it.
func card_rect(i: int) -> Rect2:
	return _cards[i].get_global_rect() if i < _cards.size() else Rect2()


func _card(draw_fn: Callable) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _box(Color("#13231a"), 12, 12))
	add_child(panel)
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 72)
	c.draw.connect(func() -> void: draw_fn.call(c))
	panel.add_child(c)
	return c


static func _box(col: Color, radius: int, pad: int = 6) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = col
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(pad)
	return b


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
	spurt.disabled = sim.done or (sim.burst_used and not sim.holding and not beat_open)
	spurt.modulate = BLUE.lightened(0.4) if not sim.burst_used and sim.stride.gauge >= 60.0 else Color.WHITE
	for c in _cards:
		c.queue_redraw()


func _bar(c: Control, y: float, frac: float, col: Color, hgt: float = 12.0) -> void:
	c.draw_rect(Rect2(0, y, c.size.x, hgt), Color(1, 1, 1, 0.1))
	c.draw_rect(Rect2(0, y, c.size.x * clampf(frac, 0.0, 1.0), hgt), col)


func _text(c: Control, y: float, left: String, right: String = "", col: Color = MUTE, fs: int = 14) -> void:
	var font := MangaTheme.body()
	c.draw_string(font, Vector2(0, y), left, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, MUTE)
	if right != "":
		c.draw_string(font, Vector2(0, y), right, HORIZONTAL_ALIGNMENT_RIGHT, c.size.x, fs, col)


## Stamina (red = what the spurt still owes, pink = danger zone) and momentum.
func _draw_body(c: Control) -> void:
	var cap := float(sim.cfg.get("start_stamina", 100.0))
	var low := float(sim.cfg.low_at)
	var d := minf(sim.debt, sim.stamina)
	var note := "%d" % roundi(sim.stamina)
	var col := MUTE
	if sim.zone.active(sim):
		note = "THE ZONE"
		col = Color("#9fd0ff")
	elif sim.tired:
		note = "out of stamina"
		col = BAD
	elif sim.stamina < low:
		note = "danger: slowing"
		col = BAD
	elif sim.lanes.drafting:
		note = "drafting: saving"
		col = OK
	elif sim.lanes.blocked:
		note = "blocked! change lanes"
		col = BAD
	_text(c, 12, "STAMINA", note, col)
	c.draw_rect(Rect2(0, 18, c.size.x, 14), Color(1, 1, 1, 0.1))
	c.draw_rect(Rect2(0, 18, c.size.x * low / cap, 14), Color(1, 0.3, 0.3, 0.2))
	var fill := BAD if sim.stamina < low else (OK if sim.lanes.drafting else Color("#e8ecef"))
	c.draw_rect(Rect2(0, 18, c.size.x * (sim.stamina - d) / cap, 14), fill)
	c.draw_rect(Rect2(c.size.x * (sim.stamina - d) / cap, 18, c.size.x * d / cap, 14), Color("#c0392b"))
	_text(c, 52, "MOMENTUM", "%d combo" % sim.stride.combo if sim.stride.combo >= 2 else "", MUTE)
	_bar(c, 58, sim.stride.mom, GOLD, 10.0)


## Spurt gauge: charges with good hits. While held: a timer bar with the gold release window.
func _draw_spurt(c: Control) -> void:
	var mx: float = sim.cfg.max_hold
	var sweet: Array = sim.cfg.get("sweet", [4.5, 6.0])
	if sim.holding:
		var in_gold := sim.held >= float(sweet[0]) and sim.held <= float(sweet[1])
		var tip := "LET GO NOW!" if in_gold else ("hold... wait for gold" if sim.held < float(sweet[0]) else "too long!")
		_text(c, 12, "SPURT" + (" (half power)" if sim.rattled else ""), tip, GOLD if in_gold else MUTE)
		_bar(c, 22, sim.held / mx, Color(BLUE, 0.5), 24.0)
		c.draw_rect(Rect2(c.size.x * float(sweet[0]) / mx, 22, c.size.x * (float(sweet[1]) - float(sweet[0])) / mx, 24), Color(1, 0.82, 0.25, 0.6))
		c.draw_rect(Rect2(c.size.x * sim.held / mx - 1.5, 18, 3, 32), Color.WHITE)
	else:
		var tip := "power %d%%" % roundi(_power_now() * 100.0)
		if sim.burst_used:
			tip = "used: perfect release" if sim.release == "perfect" else "used"
		elif sim.rattled:
			tip = "rattled: half power"
		_text(c, 12, "SPURT", tip)
		_bar(c, 22, 0.0 if sim.burst_used else sim.stride.gauge / 100.0, BLUE, 24.0)
	if not sim.burst_used:
		_text(c, 66, "hits charge it. hold, let go in the gold", "", MUTE, 11)


func _power_now() -> float:
	var mp := float(RaceStride.gauge_cfg(sim.cfg).min_power)
	return mp + (1.0 - mp) * sim.stride.gauge / 100.0


## Place, distance left, and the gap to the rival (gold zone = out of her reach).
func _draw_race(c: Control) -> void:
	var font := MangaTheme.body()
	var to_go := maxi(0, ceili(float(sim.cfg.length) - sim.me.pos))
	c.draw_string(MangaTheme.display(), Vector2(0, 30), _ordinal(sim.place_of_me()), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, GOLD if sim.place_of_me() == 1 else Color.WHITE)
	c.draw_string(font, Vector2(0, 26), "%dm to go" % to_go, HORIZONTAL_ALIGNMENT_RIGHT, c.size.x, 14, MUTE)
	var w := c.size.x
	var y := 40.0
	var span := 70.0
	var reach := float(sim.cfg.tamamo.reach)
	var px := func(g: float) -> float: return w * (0.5 + clampf(g / span, -1.0, 1.0) * 0.5)
	c.draw_rect(Rect2(0, y, w, 12), Color(1, 1, 1, 0.08))
	var gap := sim.me.pos - sim.tam.pos
	var state := ""
	var state_col := MUTE
	if sim.ai.style == "lightning":
		if sim.ai.state == "fired":
			state = "  she has struck"
		else:
			var x0: float = px.call(-span)
			c.draw_rect(Rect2(x0, y, float(px.call(-reach)) - x0, 12), Color(1, 0.82, 0.25, 0.35))
			state = "  OUT OF REACH" if gap > reach else "  IN HER REACH"
			state_col = GOLD if gap > reach else BAD
	c.draw_circle(Vector2(w * 0.5, y + 6), 6, GOLD)
	c.draw_circle(Vector2(px.call(-gap), y + 6), 6, TAM)
	var where := "%s %dm %s" % [sim.tam.short_name, absi(roundi(gap)), "behind" if gap >= 0.0 else "ahead"]
	var tw := font.get_string_size(where + state, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var x := (w - tw) / 2.0
	c.draw_string(font, Vector2(x, y + 27), where, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUTE)
	c.draw_string(font, Vector2(x + font.get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, y + 27), state, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, state_col)


static func _ordinal(n: int) -> String:
	if n % 100 in [11, 12, 13]:
		return "%dth" % n
	return "%d%s" % [n, ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]]

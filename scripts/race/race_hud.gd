class_name RaceHud
extends HBoxContainer
## Place, distance left, stamina bar (with the burst's unpaid cost striped red) and the burst button.

signal burst_down
signal burst_up

var sim: RaceSim
var _info := Label.new()
var _bar := Control.new()
var button := Button.new()


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(left)
	_info.add_theme_font_size_override("font_size", 20)
	left.add_child(_info)
	_bar.custom_minimum_size = Vector2(0, 20)
	_bar.draw.connect(_draw_bar)
	left.add_child(_bar)
	var note := Label.new()
	note.text = "Stamina. The red part is what your burst will cost once you let go."
	note.add_theme_font_size_override("font_size", 13)
	note.modulate = Color(1, 1, 1, 0.7)
	left.add_child(note)
	button.text = "HOLD TO BURST\n(or Space)"
	button.custom_minimum_size = Vector2(200, 76)
	button.focus_mode = Control.FOCUS_NONE
	button.button_down.connect(func() -> void: burst_down.emit())
	button.button_up.connect(func() -> void: burst_up.emit())
	add_child(button)


func refresh(beat_open: bool) -> void:
	if sim == null:
		return
	var to_go := maxi(0, ceili(float(sim.cfg.length) - sim.me.pos))
	_info.text = "Place %s     %dm to go     %s" % [_ordinal(sim.place_of_me()), to_go, _state()]
	button.disabled = sim.done or (sim.burst_used and not sim.holding and not beat_open)
	_bar.queue_redraw()


func _state() -> String:
	if sim.tired:
		return "Out of stamina"
	if sim.holding:
		return "Bursting %.1fs left%s" % [float(sim.cfg.max_hold) - sim.held, " (half power)" if sim.rattled else ""]
	if sim.rattled and not sim.burst_used:
		return "Rattled: burst at half power"
	return "Burst used" if sim.burst_used else "Burst ready"


func _draw_bar() -> void:
	var w := _bar.size.x
	var h := _bar.size.y
	_bar.draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.12))
	var s := sim.stamina / 100.0 if sim else 1.0
	var d := minf(sim.debt, sim.stamina) / 100.0 if sim else 0.0
	var col := Color("#ff6b5e") if sim and sim.stamina < float(sim.cfg.low_at) else (Color("#ffd23f") if sim and sim.holding else Color("#d6dde4"))
	_bar.draw_rect(Rect2(0, 0, w * (s - d), h), col)
	_bar.draw_rect(Rect2(w * (s - d), 0, w * d, h), Color("#c0392b"))


static func _ordinal(n: int) -> String:
	if n % 100 in [11, 12, 13]:
		return "%dth" % n
	return "%d%s" % [n, ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]]

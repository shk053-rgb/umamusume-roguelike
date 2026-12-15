class_name RaceHighway
extends Control
## The note lane under the track. Notes slide right to left into the hit ring; tap STRIDE
## as each one touches it. Gold = beat, small white = off-beat (final stretch),
## blue diamonds = during the spurt. Shows PERFECT / GOOD / MISS and the combo.

const HEIGHT := 104.0
const AHEAD := 2.4 ## seconds of notes visible
const GOLD := Color("#ffd23f")
const BLUE := Color("#5fd0ff")
const BAD := Color("#ff8a80")

var sim: RaceSim
var racing: bool = false
var _judge: String = ""
var _judge_t: float = 9.0
var _bursts: Array[Dictionary] = [] ## {"g", "t"}


func judge(grade: String) -> void:
	_judge = grade
	_judge_t = 0.0
	if grade != "miss":
		_bursts.append({"g": grade, "t": 0.0})


## Where the hit ring is on screen (the tutorial points at it).
func ring_rect() -> Rect2:
	var hx := minf(150.0, size.x * 0.14)
	var ring := minf(24.0, size.y * 0.24)
	var c := get_global_rect().position + Vector2(hx, size.y * 0.55)
	return Rect2(c - Vector2(ring, ring), Vector2(ring, ring) * 2.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE ## taps fall through to the track view (= STRIDE)
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -HEIGHT
	offset_bottom = 0.0


func _process(dt: float) -> void:
	_judge_t += dt
	for b in _bursts:
		b.t += dt
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.t < 0.3)
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var w := size.x
	var h := size.y
	var font := MangaTheme.body()
	var big := MangaTheme.display()
	var cy := h * 0.55
	var hx := minf(150.0, w * 0.14)
	var ring := minf(24.0, h * 0.24)
	var pps := (w - hx - 20.0) / AHEAD * GameState.note_speed_mult() ## faster scroll shows fewer seconds
	var bold := GameState.high_contrast_notes
	var beat: float = sim.cfg.beat
	draw_rect(Rect2(0, 0, w, h), Color("#0b140e"))
	var band := BLUE if sim.holding else (GOLD if sim.phase >= 2 else Color.WHITE)
	draw_rect(Rect2(0, cy - ring - 6.0, w, ring * 2.0 + 12.0), Color(band, 0.08))
	var t := sim.t
	var k := ceili(t / beat)
	while hx + (k * beat - t) * pps < w:
		var gx := hx + (k * beat - t) * pps
		draw_rect(Rect2(gx - 1.0, cy - ring - 6.0, 2.0, ring * 2.0 + 12.0), Color(1, 1, 1, 0.06))
		k += 1
	var pulse := 1.0 - fmod(t / beat, 1.0) if racing else 0.0
	draw_arc(Vector2(hx, cy), ring + pulse * 4.0, 0.0, TAU, 40, Color(1, 1, 1, 0.35 + 0.5 * pulse), 3.0 + pulse * 3.0)
	for n: Dictionary in sim.stride.notes:
		var x := hx + (float(n.t) - t) * pps
		if x < hx - ring * 2.0 or x > w + 30.0 or n.hit in ["perfect", "good"]:
			continue
		var r := ring * (0.55 if n.off else 0.8)
		var a := 0.3 if n.hit == "miss" else 1.0
		if bold: ## high-contrast notes: white core, thick black outline
			r *= 1.1
			draw_circle(Vector2(x, cy), r + 3.0, Color(0, 0, 0, a))
		if sim.holding:
			draw_colored_polygon(PackedVector2Array([Vector2(x, cy - r), Vector2(x + r, cy), Vector2(x, cy + r), Vector2(x - r, cy)]), Color(Color.WHITE if bold else BLUE, a))
		else:
			var fill := (Color.WHITE if n.off else Color("#ffe000")) if bold else (Color("#fff6d6") if n.off else GOLD)
			draw_circle(Vector2(x, cy), r, Color(fill, a))
			draw_arc(Vector2(x, cy), r, 0.0, TAU, 24, Color(0, 0, 0, (1.0 if bold else 0.35) * a), 4.0 if bold else 2.0)
	for b in _bursts:
		var q: float = b.t / 0.3
		draw_arc(Vector2(hx, cy), ring + q * 26.0, 0.0, TAU, 40, Color(GOLD if b.g == "perfect" else Color.WHITE, 1.0 - q), 4.0)
		if b.g == "perfect": ## hit sparks: short gold rays flying out of the ring
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0 + 0.2)
				draw_line(Vector2(hx, cy) + d * (ring + q * 30.0), Vector2(hx, cy) + d * (ring + 8.0 + q * 44.0), Color(GOLD, 1.0 - q), 3.0)
	if _judge_t < 0.45:
		var ja := 1.0 - _judge_t / 0.45
		var col := GOLD if _judge == "perfect" else (Color.WHITE if _judge == "good" else BAD)
		draw_string_outline(big, Vector2(hx - 90, 22 - (1.0 - ja) * 6.0), _judge.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 180, 24, 6, Color(0, 0, 0, 0.6 * ja))
		draw_string(big, Vector2(hx - 90, 22 - (1.0 - ja) * 6.0), _judge.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 180, 24, Color(col, ja))
	var combo := sim.stride.combo
	if combo >= 2:
		draw_string(big, Vector2(0, cy + 10), str(combo), HORIZONTAL_ALIGNMENT_CENTER, hx * 0.9 - ring, 36, GOLD if combo >= 20 else Color.WHITE)
		draw_string(font, Vector2(0, cy + 24), "COMBO", HORIZONTAL_ALIGNMENT_CENTER, hx * 0.9 - ring, 11, Color(1, 1, 1, 0.6))
	var tip := "SPURT: KEEP THE BEAT" if sim.holding else ("FINAL STRETCH: DOUBLE TIME" if sim.phase >= 2 else "TAP STRIDE AS EACH NOTE HITS THE RING")
	draw_string(font, Vector2(0, h - 8), tip, HORIZONTAL_ALIGNMENT_RIGHT, w - 14, 12, Color(1, 1, 1, 0.45))
	if racing and sim.t < sim.lanes.gap_until:
		var arrow := "UP GAP!" if sim.lanes.gap_dir < 0 else "DOWN GAP!"
		draw_string(font, Vector2(0, 20), arrow, HORIZONTAL_ALIGNMENT_RIGHT, w - 14, 18, Color("#7be07b"))

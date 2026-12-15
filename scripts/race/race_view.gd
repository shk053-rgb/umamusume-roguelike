class_name RaceView
extends Control
## Draws the track, distance poles, runners and the White Lightning cutscene overlay.

const TURF := Color("#2f7a3c")
const TURF_B := Color("#358544")
const STRIP_H := 56.0

var sim: RaceSim
var cam: float = 0.0
var frozen: bool = false ## True during the cutscene: only Tamamo moves.
var overlay: String = "" ## Big text in the middle (countdown, phase names, WHITE LIGHTNING).
var sub_lines: PackedStringArray = []
var glance: bool = false ## Show "!" over Tamamo when she changes plan.
var head_on_t: float = 0.0 ## Seconds left to show HEAD-ON! over Tamamo.


func _process(dt: float) -> void:
	if sim == null:
		return
	head_on_t = maxf(0.0, head_on_t - dt)
	var target := sim.tam.pos + 8.0 if frozen else sim.me.pos
	cam += (target - cam) * (0.18 if frozen else 0.25)
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var w := size.x
	var h := size.y
	var length: float = sim.cfg.length
	var ppm := maxf(5.0, w / 85.0)
	var font := ThemeDB.fallback_font
	var to_x := func(m: float) -> float: return (m - cam) * ppm + w * 0.45
	draw_rect(Rect2(0, 0, w, h), TURF)
	var first := floorf((cam - w / ppm) / 10.0) * 10.0
	var m := first
	while m < cam + w / ppm:
		if int(m / 10.0) % 2 == 0:
			draw_rect(Rect2(to_x.call(m), STRIP_H, 10.0 * ppm, h), TURF_B)
		if int(m) % 100 == 0 and m > 0.0 and m <= length:
			var x: float = to_x.call(m)
			var label := "FINISH" if m == length else "%dm to go" % int(length - m)
			draw_rect(Rect2(x - 2, STRIP_H + 8, 4 if m == length else 2, h), Color.WHITE if m == length else Color(1, 1, 1, 0.5))
			draw_string(font, Vector2(x - 60, STRIP_H + 4), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 14)
		m += 10.0
	draw_rect(Rect2(0, STRIP_H + 4, w, 4), Color("#f4f4ee"))
	draw_rect(Rect2(0, h - 6, w, 4), Color("#f4f4ee"))
	_draw_strip(w, length)
	var lane_h := (h - STRIP_H - 32.0) / 8.0
	var s := maxf(2.4, lane_h * 0.125)
	var order := sim.runners.duplicate()
	order.sort_custom(func(a: RaceRunner, b: RaceRunner) -> bool: return a.lane < b.lane)
	var t := Time.get_ticks_msec() / 1000.0
	for u: RaceRunner in order:
		var x: float = to_x.call(u.pos)
		if x < -80.0 or x > w + 80.0:
			continue
		var y := STRIP_H + 18.0 + lane_h * (u.lane + 0.5)
		var is_me := u == sim.me
		var is_tam := u == sim.tam
		var ph := 1.0 if frozen and not is_tam else t * 13.0 + u.lane * 1.7
		if is_me or is_tam:
			draw_set_transform(Vector2(x, y + 5.4 * s), 0.0, Vector2(1.0, 0.3))
			draw_arc(Vector2.ZERO, 3.8 * s, 0, TAU, 32, Color("#ffd23f") if is_me else Color("#5fb4ff"), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		RunnerArt.draw(self, u, Vector2(x, y), s, ph, is_tam and sim.ai.state == "fired" and (frozen or sim.t - sim.ai.fired_t < 3.0))
		var col := Color("#ffd23f") if is_me else (Color("#bfe2ff") if is_tam else Color(1, 1, 1, 0.85))
		draw_string(font, Vector2(x - 70, y - 8.4 * s), u.short_name, HORIZONTAL_ALIGNMENT_CENTER, 140, 14, col)
		if is_me and sim.lanes.boxed and sim.holding:
			draw_string(font, Vector2(x - 70, y - 8.4 * s - 18), "BOXED IN", HORIZONTAL_ALIGNMENT_CENTER, 140, 15, Color("#ff8a80"))
		if is_tam and head_on_t > 0.0:
			draw_string(font, Vector2(x - 70, y - 8.4 * s - 18), "HEAD-ON!", HORIZONTAL_ALIGNMENT_CENTER, 140, 16, Color("#5fb4ff"))
		if is_tam and glance:
			draw_string(font, Vector2(x - 20, y - 11.0 * s), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 28, Color("#ffd23f"))
	if frozen:
		draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.08, 0.16, 0.35))
	if overlay != "":
		var fs := int(minf(64.0, w / 12.0))
		draw_string_outline(font, Vector2(0, h * 0.4), overlay, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 8, Color(0, 0, 0, 0.5))
		draw_string(font, Vector2(0, h * 0.4), overlay, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color("#ffe57a"))
		for i in sub_lines.size():
			draw_string(font, Vector2(0, h * 0.4 + 34 + i * 24), sub_lines[i], HORIZONTAL_ALIGNMENT_CENTER, w, 18)


func _draw_strip(w: float, length: float) -> void:
	draw_rect(Rect2(0, 0, w, STRIP_H - 4), Color("#0f2a19"))
	var y := STRIP_H * 0.45
	draw_rect(Rect2(16, y - 1, w - 32, 2), Color(1, 1, 1, 0.25))
	for u in sim.runners:
		var x := 16.0 + (w - 32.0) * minf(1.0, u.pos / length)
		var big := u == sim.me or u == sim.tam
		draw_circle(Vector2(x, y), 6.0 if big else 4.0, u.fit)

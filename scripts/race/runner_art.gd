class_name RunnerArt
extends RefCounted
## Draws a placeholder horse girl (side view, running right) with plain shapes.
## Swap for real sprites later; only this file needs to change.

const SKIN := Color("#f1d0b8")
const LEAN := 0.22


static func draw(ci: CanvasItem, u: RaceRunner, at: Vector2, s: float, ph: float, glow: bool, lunge: float = 0.0) -> void:
	var lean := LEAN + lunge
	var sw := sin(ph)
	ci.draw_set_transform(at + Vector2(0, 5.4 * s), 0.0, Vector2(1.0, 0.27))
	ci.draw_circle(Vector2.ZERO, 3.2 * s, Color(0, 0, 0, 0.25))
	ci.draw_set_transform(at, 0.0, Vector2.ONE)
	if glow:
		ci.draw_circle(Vector2(0, -2.5 * s), 6.0 * s, Color(0.8, 0.92, 1.0, 0.35))
	# tail
	_curve(ci, Vector2(-0.6, -0.2) * s, Vector2(-2.4, -1.4 + sw) * s, Vector2(-3.6, -0.2 + sw * 0.6) * s, u.hair, 1.1 * s)
	# far leg
	var a := 0.85 * sin(ph + PI)
	_limb(ci, Vector2(0, 0.6 * s), a, a - 0.25 - 0.9 * maxf(0.0, cos(ph + PI)), 2.5 * s, SKIN.darkened(0.15), 0.85 * s)
	# leaning upper body
	ci.draw_set_transform(at, lean, Vector2.ONE)
	_limb(ci, Vector2(0.8, -3.0) * s, -0.9 * sw, -0.9 * sw + 1.4, 1.2 * s, u.fit.darkened(0.3), 0.6 * s)
	_seg(ci, Vector2(0, -0.2) * s, Vector2(0.7, -3.2) * s, u.fit, 2.1 * s)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-1.3, 0.9) * s, Vector2(1.3, 0.9) * s, Vector2(0.9, -0.4) * s, Vector2(-0.8, -0.4) * s]), u.trim)
	ci.draw_rect(Rect2(Vector2(-0.3, -2.6) * s, Vector2(1.3, 1.2) * s), Color.WHITE)
	ci.draw_string(ThemeDB.fallback_font, Vector2(-0.3, -1.6) * s, str(u.num), HORIZONTAL_ALIGNMENT_CENTER, 1.3 * s, int(1.1 * s), Color.BLACK)
	# near leg (upright)
	ci.draw_set_transform(at, 0.0, Vector2.ONE)
	a = 0.85 * sin(ph)
	_limb(ci, Vector2(0, 0.6 * s), a, a - 0.25 - 0.9 * maxf(0.0, cos(ph)), 2.5 * s, SKIN, 0.9 * s)
	# head, hair, ears
	ci.draw_set_transform(at, lean, Vector2.ONE)
	_curve(ci, Vector2(0.6, -5.4) * s, Vector2(-1.2, -5.2) * s, Vector2(-2.2, -3.2 + sw * 0.5) * s, u.hair, 1.5 * s)
	ci.draw_circle(Vector2(1.0, -4.9) * s, 1.3 * s, u.hair)
	ci.draw_circle(Vector2(1.55, -4.65) * s, 0.95 * s, SKIN)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0.3, -5.6) * s, Vector2(2.5, -5.5) * s, Vector2(1.9, -4.9) * s, Vector2(0.6, -4.6) * s]), u.hair)
	for ex: float in [0.4, 1.3]:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(ex, -5.9) * s, Vector2(ex - 0.1, -7.3) * s, Vector2(ex + 0.7, -6.1) * s]), u.hair)
	ci.draw_circle(Vector2(2.05, -4.75) * s, 0.17 * s, Color("#2a2a33"))
	_limb(ci, Vector2(0.8, -3.0) * s, 0.9 * sw, 0.9 * sw + 1.4, 1.2 * s, u.fit, 0.65 * s)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Two-part limb (thigh+shin or upper arm+forearm). Angles are from straight down.
static func _limb(ci: CanvasItem, from: Vector2, a1: float, a2: float, l: float, col: Color, w: float) -> void:
	var knee := from + Vector2(sin(a1), cos(a1)) * l
	var foot := knee + Vector2(sin(a2), cos(a2)) * l
	_seg(ci, from, knee, col, w)
	_seg(ci, knee, foot, col, w)


static func _seg(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(a, b, col, w)
	ci.draw_circle(a, w * 0.5, col)
	ci.draw_circle(b, w * 0.5, col)


static func _curve(ci: CanvasItem, a: Vector2, ctrl: Vector2, b: Vector2, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		var k := i / 8.0
		pts.append(a.lerp(ctrl, k).lerp(ctrl.lerp(b, k), k))
	ci.draw_polyline(pts, col, w)
	ci.draw_circle(b, w * 0.5, col)

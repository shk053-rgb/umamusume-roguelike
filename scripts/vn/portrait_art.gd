class_name PortraitArt
extends RefCounted
## Placeholder character bust drawn from shapes (front view). Colours come from
## data/characters.json. Replace with real portrait images later; only this file changes.

const SKIN := Color("#f3d5c0")
const INK := Color("#2a2a33")


## Faces this placeholder can draw. Other names (the final art set's smug, shocked...) use
## the aliases in data/art.json, then neutral.
const FACES := ["neutral", "smile", "surprised", "sad", "serious"]

## at = bottom centre of the bust, h = height in pixels, expr = neutral/smile/surprised/sad/serious.
static func draw(ci: CanvasItem, c: Dictionary, at: Vector2, h: float, expr: String, dim: bool) -> void:
	if not FACES.has(expr):
		var tries: Array = ArtLib.config().get("aliases", {}).get(expr, [])
		var known := tries.filter(func(e: String) -> bool: return FACES.has(e))
		expr = known[0] if not known.is_empty() else "neutral"
	var u := h / 10.0
	var hair := Color(c.get("hair", "#444444"))
	var fit := Color(c.get("outfit", "#555555"))
	var eyes := Color(c.get("eyes", "#333333"))
	var shade := Color(0.55, 0.55, 0.6) if dim else Color.WHITE
	var head := at + Vector2(0, -6.4 * u)
	var hc := hair * shade
	# long hair behind: rounded, tapering down past the shoulders
	if c.get("long_hair", true):
		ci.draw_circle(head + Vector2(0, -0.2 * u), 2.55 * u, hc)
		ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-2.55, -0.2) * u, head + Vector2(2.55, -0.2) * u, head + Vector2(2.9, 4.6) * u, head + Vector2(1.6, 5.2) * u, head + Vector2(-1.6, 5.2) * u, head + Vector2(-2.9, 4.6) * u]), hc)
	# shoulders and collar
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-3.4 * u, 0), at + Vector2(3.4 * u, 0), at + Vector2(2.9 * u, -2.6 * u), at + Vector2(1.6 * u, -3.4 * u), at + Vector2(-1.6 * u, -3.4 * u), at + Vector2(-2.9 * u, -2.6 * u)]), fit * shade)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.9 * u, -3.4 * u), at + Vector2(0.9 * u, -3.4 * u), at + Vector2(0, -2.2 * u)]), SKIN * shade)
	ci.draw_rect(Rect2(head + Vector2(-0.55, 1.6) * u, Vector2(1.1, 1.6) * u), SKIN.darkened(0.08) * shade)
	# face: slightly narrower at the chin
	ci.draw_set_transform(head, 0.0, Vector2(0.92, 1.0))
	ci.draw_circle(Vector2.ZERO, 2.1 * u, SKIN * shade)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# hair top and spiky bangs
	ci.draw_arc(head + Vector2(0, 0.1 * u), 2.15 * u, PI + 0.05, TAU - 0.05, 24, hc, 0.9 * u)
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-2.3, -0.4) * u, head + Vector2(-1.9, -1.9) * u, head + Vector2(0, -2.5) * u, head + Vector2(1.9, -1.9) * u, head + Vector2(2.3, -0.4) * u, head + Vector2(1.7, -0.9) * u, head + Vector2(1.1, -0.5) * u, head + Vector2(0.5, -1.0) * u, head + Vector2(-0.2, -0.6) * u, head + Vector2(-0.9, -1.0) * u, head + Vector2(-1.6, -0.6) * u]), hc)
	if c.get("ears", false):
		for side: float in [-1.0, 1.0]:
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(side * 0.9, -2.2) * u, head + Vector2(side * 1.7, -3.6) * u, head + Vector2(side * 2.1, -1.5) * u]), hc)
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(side * 1.15, -2.2) * u, head + Vector2(side * 1.65, -3.1) * u, head + Vector2(side * 1.9, -1.8) * u]), Color("#e7a9a9") * shade)
	_face(ci, head, u, eyes * shade, expr)


static func _face(ci: CanvasItem, head: Vector2, u: float, eyes: Color, expr: String) -> void:
	var eye_h := 0.75 if expr == "surprised" else (0.35 if expr == "serious" else 0.6)
	for side: float in [-1.0, 1.0]:
		var e := head + Vector2(side * 0.8 * u, 0.25 * u)
		ci.draw_set_transform(e, 0.0, Vector2(1.0, eye_h / 0.45))
		ci.draw_circle(Vector2.ZERO, 0.38 * u, eyes)
		ci.draw_circle(Vector2(-0.15, -0.15) * u, 0.14 * u, Color.WHITE)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var tilt := 0.25 if expr == "serious" else (-0.25 if expr == "sad" else 0.0)
		ci.draw_line(e + Vector2(-0.4 * u, -0.75 * u + side * tilt * u), e + Vector2(0.4 * u, -0.75 * u - side * tilt * u), INK, 0.12 * u)
	var m := head + Vector2(0, 1.2 * u)
	match expr:
		"smile":
			ci.draw_arc(m + Vector2(0, -0.3 * u), 0.5 * u, 0.3, PI - 0.3, 10, INK, 0.16 * u)
		"surprised":
			ci.draw_circle(m, 0.28 * u, INK)
		"sad":
			ci.draw_arc(m + Vector2(0, 0.35 * u), 0.45 * u, PI + 0.4, TAU - 0.4, 10, INK, 0.16 * u)
		_:
			ci.draw_line(m + Vector2(-0.35 * u, 0), m + Vector2(0.35 * u, 0), INK, 0.16 * u)

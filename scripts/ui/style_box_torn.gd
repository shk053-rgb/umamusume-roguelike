class_name StyleBoxTorn
extends StyleBox
## A "torn manga panel": a white paper shape with ragged top and bottom edges, a thick black ink outline
## and an offset ink shadow. Used for the choice and menu buttons.

var fill := Color.WHITE
var ink := Color.BLACK
var border: float = 4.0
var jag: float = 4.0 ## how far the torn edges wander, px
var shadow: float = 5.0 ## ink shadow offset, px (0 = none)


func _init() -> void:
	set_content_margin_all(14)


func _outline(rect: Rect2) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rect.size.x * 31.0 + rect.size.y * 17.0) ## same size, same tear: no flicker
	var pts := PackedVector2Array()
	var step := 16.0
	var j := jag
	var x := 0.0
	while x < rect.size.x - 8.0: ## top edge, left to right
		pts.append(rect.position + Vector2(x, rng.randf_range(0.0, j)))
		x += step * rng.randf_range(0.7, 1.3)
	pts.append(rect.position + Vector2(rect.size.x, rng.randf_range(0.0, j)))
	var y := rect.size.y * 0.5 ## right edge is nearly straight, with one small notch
	pts.append(rect.position + Vector2(rect.size.x - rng.randf_range(0.0, j * 0.6), y))
	pts.append(rect.position + Vector2(rect.size.x, rect.size.y - rng.randf_range(0.0, j)))
	x = rect.size.x - step * rng.randf_range(0.5, 1.0)
	while x > 8.0: ## bottom edge, right to left
		pts.append(rect.position + Vector2(x, rect.size.y - rng.randf_range(0.0, j)))
		x -= step * rng.randf_range(0.7, 1.3)
	pts.append(rect.position + Vector2(0, rect.size.y - rng.randf_range(0.0, j)))
	pts.append(rect.position + Vector2(rng.randf_range(0.0, j * 0.6), y))
	return pts


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position + Vector2(border, border), rect.size - Vector2(border * 2.0 + shadow, border * 2.0 + shadow))
	var pts := _outline(r)
	if shadow > 0.0:
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p + Vector2(shadow, shadow))
		RenderingServer.canvas_item_add_polygon(to_canvas_item, sh, PackedColorArray([ink]))
	RenderingServer.canvas_item_add_polygon(to_canvas_item, pts, PackedColorArray([fill]))
	var loop := pts.duplicate()
	loop.append(pts[0])
	RenderingServer.canvas_item_add_polyline(to_canvas_item, loop, PackedColorArray([ink]), border, true)

class_name HalftoneBg
extends Control
## Dark ink background with a halftone dot gradient fading in from the bottom-left and top-right corners.
## Drop-in for the old ColorRect backgrounds (it has the same `color` property).

var color := Color("#14161d"):
	set(v):
		color = v
		queue_redraw()
var dots := Color(1, 1, 1, 0.09)
var spacing: float = 16.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
	var reach := size.length() * 0.5
	var row := 0
	var y := 0.0
	while y < size.y + spacing:
		var x := spacing * 0.5 * float(row % 2) ## offset every other row, like a screen tone
		while x < size.x + spacing:
			var d := minf(Vector2(x, y).distance_to(Vector2(0, size.y)), Vector2(x, y).distance_to(Vector2(size.x, 0)))
			var k := 1.0 - d / reach
			if k > 0.05:
				draw_circle(Vector2(x, y), spacing * 0.42 * k, dots)
			x += spacing
		y += spacing * 0.5
		row += 1

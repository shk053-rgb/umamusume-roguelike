class_name RaceCoach
extends Control
## Tutorial "show, don't tell" layer over the race screen:
## - focus(): a pulsing gold outline + arrow on one thing (the note ring, the SPURT button, the lane
##   buttons, a HUD card), with a short caption.
## - demo "tap": a ghost note slides into the ring again and again and flashes TAP! as it lands.
## - toast(): a small coach bubble above the note lane (does not cover the track's middle).

const GOLD := Color("#ffd23f")

var screen: Node ## the race screen (reads highway and hud from it)
var target: String = ""
var caption: String = ""
var demo: String = ""
var _focus_left: float = 0.0 ## seconds; < 0 = until clear()
var _t: float = 0.0
var _toast: Array = [] ## [speaker, text]
var _toast_left: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Point at a target ("ring", "spurt", "lanes", "stride", "stamina", "gauge", "place").
## secs < 0 keeps it until clear().
func focus(what: String, text: String = "", secs: float = -1.0, demo_kind: String = "") -> void:
	target = what
	caption = text
	demo = demo_kind
	_focus_left = secs
	_t = 0.0


func clear() -> void:
	target = ""
	demo = ""


func toast(speaker: String, text: String, secs: float = 3.5) -> void:
	_toast = [speaker, text]
	_toast_left = secs


func _process(dt: float) -> void:
	_t += dt
	if _focus_left > 0.0:
		_focus_left -= dt
		if _focus_left <= 0.0:
			clear()
	_toast_left -= dt
	queue_redraw()


func rect_for(what: String) -> Rect2:
	var hud: RaceHud = screen.hud
	var hw: RaceHighway = screen.highway
	match what:
		"ring": return hw.ring_rect()
		"spurt": return (hud.buttons.spurt as Control).get_global_rect()
		"stride": return (hud.buttons.stride as Control).get_global_rect()
		"lanes": return (hud.buttons.up as Control).get_global_rect().merge((hud.buttons.down as Control).get_global_rect())
		"stamina": return hud.card_rect(0)
		"gauge": return hud.card_rect(1)
		"place": return hud.card_rect(2)
	return Rect2()


func _draw() -> void:
	var font := MangaTheme.body()
	var origin := get_global_rect().position
	if target != "":
		var r := rect_for(target)
		r.position -= origin
		if r.size != Vector2.ZERO:
			var pulse := 0.5 + 0.5 * sin(_t * 7.0)
			draw_rect(r.grow(6.0 + pulse * 5.0), Color(GOLD, 0.55 + 0.45 * pulse), false, 4.0)
			var tip := Vector2(r.get_center().x, r.position.y - 14.0 - pulse * 8.0)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-14, -20), tip + Vector2(14, -20)]), GOLD)
			if caption != "":
				var w := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 28.0
				var box := Rect2(clampf(tip.x - w / 2.0, 8.0, get_viewport_rect().size.x - w - 8.0), tip.y - 62.0, w, 38.0)
				if r.position.y > get_viewport_rect().size.y * 0.75: ## HUD buttons: caption to the left of the target
					var hw_top := (screen.highway as Control).get_global_rect().position.y - origin.y
					box.position = Vector2(clampf(r.get_center().x - w / 2.0, 8.0, get_viewport_rect().size.x - w - 8.0), hw_top - 48.0)
				draw_rect(box, Color(0.04, 0.06, 0.05, 0.92))
				draw_rect(box, GOLD, false, 2.0)
				draw_string(font, box.position + Vector2(14, 27), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GOLD)
			if demo == "tap":
				_draw_tap_demo(r)
	if _toast_left > 0.0 and not _toast.is_empty():
		_draw_toast(font, origin)


## Ghost note: slides in from the right over 1 s, lands in the ring, TAP! flash, repeat.
func _draw_tap_demo(ring: Rect2) -> void:
	var c := ring.get_center()
	var k := fmod(_t, 1.2)
	var r := ring.size.y * 0.33
	if k < 1.0:
		var x := lerpf(c.x + 360.0, c.x, k)
		draw_circle(Vector2(x, c.y), r, Color(GOLD, 0.75))
		draw_arc(Vector2(x, c.y), r, 0.0, TAU, 24, Color(0, 0, 0, 0.5), 2.0)
	else:
		var q := (k - 1.0) / 0.2
		draw_arc(c, ring.size.y * 0.5 + q * 26.0, 0.0, TAU, 40, Color(GOLD, 1.0 - q), 4.0)
		var big := MangaTheme.display()
		draw_string_outline(big, c + Vector2(-60, -ring.size.y * 0.6 - 6.0), "TAP!", HORIZONTAL_ALIGNMENT_CENTER, 120, 34, 8, Color(0, 0, 0, 0.8))
		draw_string(big, c + Vector2(-60, -ring.size.y * 0.6 - 6.0), "TAP!", HORIZONTAL_ALIGNMENT_CENTER, 120, 34, GOLD)


## Small coach bubble at the left, just above the note lane.
func _draw_toast(font: Font, origin: Vector2) -> void:
	var a := clampf(_toast_left / 0.4, 0.0, 1.0)
	var top := (screen.highway as Control).get_global_rect().position.y - origin.y - 62.0
	var text: String = _toast[1]
	var w := maxf(220.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 32.0)
	var box := Rect2(24.0, top, w, 50.0)
	draw_rect(box, Color(0.98, 0.98, 0.96, 0.95 * a))
	draw_rect(box, Color(0, 0, 0, a), false, 3.0)
	draw_string(font, box.position + Vector2(14, -6), str(_toast[0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(GOLD, a))
	draw_string(font, box.position + Vector2(16, 33), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.07, 0.07, 0.07, a))

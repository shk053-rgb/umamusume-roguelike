class_name VnFx
extends Control
## Manga-style effects for the VN player, started by a scene step's "fx" key:
##   "fx": "shake"   or   "fx": ["flash", "speed_lines"]   or   "fx": [{"name": "zoom", "who": "oguri", "amount": 1.3}]
## Names: shake, flash, speed_lines, zoom (needs "who"), slide (panel slides in; use with a bg or cg change).
## Optional per effect: "dur" (seconds), "amount". Every effect ends by itself, and tapping to advance
## (or Skip mode, or `finish()`) snaps them to their end state, so nothing ever blocks the story.

const KNOWN := ["shake", "flash", "speed_lines", "zoom", "slide"]

var stage: VnStage
var shaken: Array[Control] = [] ## nodes that shake with the stage (the stage itself and the B&W layer)
var enabled: bool = true ## off while skipping
var _shake_off := Vector2.ZERO
var _slide_off := Vector2.ZERO
var _flash: float = 0.0
var _lines: float = 0.0
var _lines_seed: int = 1
var _lines_clock: float = 0.0
var _tweens: Array[Tween] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func play(spec: Variant) -> void:
	if not enabled:
		return
	var list: Array = spec if spec is Array else [spec]
	for item: Variant in list:
		var d: Dictionary = item if item is Dictionary else {"name": str(item)}
		match str(d.get("name", "")):
			"shake":
				_tween().tween_method(_set_shake.bind(float(d.get("amount", 14.0))), 1.0, 0.0, float(d.get("dur", 0.45)))
			"flash":
				_flash = 1.0
				_tween().tween_property(self, "_flash", 0.0, float(d.get("dur", 0.4)))
			"speed_lines":
				var t := _tween()
				t.tween_property(self, "_lines", 1.0, 0.1)
				t.tween_interval(float(d.get("dur", 1.4)))
				t.tween_property(self, "_lines", 0.0, 0.3)
			"zoom":
				if stage != null:
					stage.zoom_id = str(d.get("who", ""))
					var k := float(d.get("amount", 1.3))
					_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).tween_method(_set_zoom, k, 1.0, float(d.get("dur", 0.45)))
			"slide":
				_slide_off = Vector2(size.x, 0)
				_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_method(_set_slide, 1.0, 0.0, float(d.get("dur", 0.4)))
	set_process(true)


func _tween() -> Tween:
	var t := create_tween()
	_tweens.append(t)
	return t


## Snap everything to its resting state (the player taps, or a new scene starts).
func finish() -> void:
	for t: Tween in _tweens:
		t.kill()
	_tweens.clear()
	_flash = 0.0
	_lines = 0.0
	_shake_off = Vector2.ZERO
	_slide_off = Vector2.ZERO
	_apply_offsets()
	if stage != null and stage.zoom_k != 1.0:
		stage.zoom_k = 1.0
		stage.queue_redraw()
	queue_redraw()
	set_process(false)


func _set_shake(k: float, amount: float) -> void:
	_shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amount * k
	_apply_offsets()


func _set_slide(k: float) -> void:
	_slide_off = Vector2(size.x * k, 0)
	_apply_offsets()


func _set_zoom(k: float) -> void:
	stage.zoom_k = k
	stage.queue_redraw()


func _apply_offsets() -> void:
	for n: Control in shaken:
		n.position = _shake_off + (_slide_off if n == stage else Vector2.ZERO)


func _process(dt: float) -> void:
	_lines_clock += dt
	if _lines_clock > 0.05: ## the lines jitter, like redrawn ink
		_lines_clock = 0.0
		_lines_seed += 1
	queue_redraw()
	if _tweens.all(func(t: Tween) -> bool: return not t.is_running()):
		finish()


func _draw() -> void:
	if _lines > 0.01:
		var rng := RandomNumberGenerator.new()
		rng.seed = _lines_seed
		var c := size / 2.0
		var reach := size.length()
		for i in 56:
			var a := rng.randf() * TAU
			var r0 := reach * rng.randf_range(0.2, 0.36)
			var r1 := reach * rng.randf_range(0.5, 0.7)
			var w := rng.randf_range(1.5, 5.0)
			draw_line(c + Vector2.from_angle(a) * r0, c + Vector2.from_angle(a) * r1, Color(1, 1, 1, 0.75 * _lines), w)
	if _flash > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash))

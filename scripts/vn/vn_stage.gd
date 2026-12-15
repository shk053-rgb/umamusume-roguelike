class_name VnStage
extends Control
## The picture part of a VN scene: background and up to three character busts.
## Background ids and colours come from the "backgrounds" table in the scene JSON.

const SLOTS := {"left": 0.22, "center": 0.5, "right": 0.78}

var characters: Dictionary = {} ## From data/characters.json
var backgrounds: Dictionary = {}
var bg_id: String = ""
var shown: Dictionary = {} ## character id -> {"at": slot, "expr": expression}
var speaker: String = ""


func show_char(id: String, slot: String, expr: String) -> void:
	shown[id] = {"at": slot, "expr": expr}
	queue_redraw()


func hide_char(id: String) -> void:
	shown.erase(id)
	queue_redraw()


func set_bg(id: String) -> void:
	bg_id = id
	queue_redraw()


func _draw() -> void:
	var bg: Dictionary = backgrounds.get(bg_id, {"top": "#203040", "bottom": "#101820", "label": ""})
	var top := Color(bg.top)
	var bottom := Color(bg.bottom)
	var bands := 24
	for i in bands:
		var r := Rect2(0, size.y * i / bands, size.x, size.y / bands + 1)
		draw_rect(r, top.lerp(bottom, float(i) / bands))
	if bg.get("label", "") != "":
		draw_string(ThemeDB.fallback_font, Vector2(16, 30), "[" + str(bg.label) + "]", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5))
	var h := size.y * 0.66
	for id: String in shown:
		var c: Dictionary = characters.get(id, {})
		var s: Dictionary = shown[id]
		var at := Vector2(size.x * float(SLOTS.get(s.at, 0.5)), size.y - 40.0)
		PortraitArt.draw(self, c, at, h, s.expr, speaker != "" and speaker != id)

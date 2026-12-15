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
var cg_id: String = "" ## full-screen story picture; empty = none
var zoom_id: String = "" ## portrait the "zoom" effect punches in on
var zoom_k: float = 1.0


func show_char(id: String, slot: String, expr: String) -> void:
	shown[id] = {"at": slot, "expr": expr}
	queue_redraw()


func hide_char(id: String) -> void:
	shown.erase(id)
	queue_redraw()


func set_bg(id: String) -> void:
	bg_id = id
	cg_id = ""
	queue_redraw()


func set_cg(id: String) -> void:
	cg_id = id
	queue_redraw()


func _draw() -> void:
	var cg := ArtLib.cg(cg_id) if cg_id != "" else null
	if cg != null: ## a CG covers the whole stage, characters included
		_draw_cover(cg)
		return
	var bg: Dictionary = backgrounds.get(bg_id, {"top": "#203040", "bottom": "#101820", "label": ""})
	var art := ArtLib.background(bg_id)
	if art != null:
		_draw_cover(art)
	else:
		_draw_placeholder_bg(bg)
	var h := size.y * 0.66
	for id: String in shown:
		var c: Dictionary = characters.get(id, {})
		var s: Dictionary = shown[id]
		var at := Vector2(size.x * float(SLOTS.get(s.at, 0.5)), size.y - 40.0)
		var dim := speaker != "" and speaker != id
		var tex := ArtLib.character(id, s.expr)
		var k := zoom_k if id == zoom_id else 1.0
		if tex != null:
			var th := size.y * float(ArtLib.config().get("char_height", 0.92)) * k
			var tw := th * tex.get_width() / tex.get_height()
			draw_texture_rect(tex, Rect2(at.x - tw / 2.0, size.y - th, tw, th), false, Color(0.55, 0.55, 0.6) if dim else Color.WHITE)
		else:
			PortraitArt.draw(self, c, at, h * k, s.expr, dim)


## Scale the picture to fill the screen, cropping the overflow (no stretching).
func _draw_cover(tex: Texture2D) -> void:
	var k := maxf(size.x / tex.get_width(), size.y / tex.get_height())
	var src_w := size.x / k
	var src_h := size.y / k
	var src := Rect2((tex.get_width() - src_w) / 2.0, (tex.get_height() - src_h) / 2.0, src_w, src_h)
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src)


func _draw_placeholder_bg(bg: Dictionary) -> void:
	var top := Color(bg.top)
	var bottom := Color(bg.bottom)
	var bands := 24
	for i in bands:
		var r := Rect2(0, size.y * i / bands, size.x, size.y / bands + 1)
		draw_rect(r, top.lerp(bottom, float(i) / bands))
	if bg.get("label", "") != "":
		draw_string(ThemeDB.fallback_font, Vector2(16, 30), "[" + str(bg.label) + "]", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5))

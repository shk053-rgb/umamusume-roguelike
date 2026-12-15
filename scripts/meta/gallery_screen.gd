extends Control
## Endings gallery: the 5 endings from data/endings.json. Ones the save file has seen show the
## title and a portrait; the others are black silhouettes with "???".

const SILHOUETTE := {"hair": "#000000", "outfit": "#000000", "eyes": "#000000", "ears": true, "long_hair": true}


class Card extends Control:
	var chars: Dictionary
	var open: bool = false
	var cg_id: String = "" ## the ending's CG; locked cards show it as a black silhouette

	func _draw() -> void:
		var cg := ArtLib.cg(cg_id)
		if cg != null:
			var k := maxf(size.x / cg.get_width(), size.y / cg.get_height())
			var sw := size.x / k
			var sh := size.y / k
			var src := Rect2((cg.get_width() - sw) / 2.0, (cg.get_height() - sh) / 2.0, sw, sh)
			draw_texture_rect_region(cg, Rect2(Vector2.ZERO, size), src, Color.WHITE if open else Color(0.04, 0.04, 0.06))
			draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, false, 4.0)
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color("#232634") if open else Color("#0d0e13"))
		PortraitArt.draw(self, chars if open else SILHOUETTE, Vector2(size.x / 2.0, size.y), size.y * 0.9, "smile" if open else "neutral", false)


func _ready() -> void:
	var bg := HalftoneBg.new()
	bg.color = Color("#14161d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var seen: Array = Meta.save.get("endings_seen", [])
	var scenes := {} ## scene id -> title, no duplicates, in rule order
	for e: Dictionary in Meta.endings.get("rules", []):
		scenes[e["scene"]] = e["title"]
	var head := Label.new()
	head.text = "Endings  (%d / %d)" % [scenes.keys().filter(func(k: String) -> bool: return seen.has(k)).size(), scenes.size()]
	head.add_theme_font_size_override("font_size", 38)
	head.add_theme_font_override("font", MangaTheme.display())
	head.position = Vector2(40, 24)
	add_child(head)
	var row := HBoxContainer.new()
	row.position = Vector2(40, 100)
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	var chars := GameState.load_json("res://data/characters.json")
	for id: String in scenes:
		var v := VBoxContainer.new()
		var card := Card.new()
		card.chars = chars.get("oguri", {})
		card.open = seen.has(id)
		card.cg_id = id
		card.custom_minimum_size = Vector2(220, 340)
		v.add_child(card)
		var l := Label.new()
		l.text = scenes[id] if card.open else "???"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		row.add_child(v)
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(40, 600)
	back.custom_minimum_size = Vector2(160, 48)
	back.pressed.connect(GameState.go_to.bind("title:"))
	add_child(back)

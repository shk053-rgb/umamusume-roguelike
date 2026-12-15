extends Control
## Endings gallery (from the title): every ending in data/endings.json "gallery".order. Seen ones show
## their art, title, a summary line and the run that first got them; locked ones are black
## silhouettes with "???" and a vague hint. Saved across runs in the save file (endings_seen).

const SILHOUETTE := {"hair": "#000000", "outfit": "#000000", "eyes": "#000000", "ears": true, "long_hair": true}


class Card extends Control:
	var chars: Dictionary
	var art: Texture2D
	var open: bool = false

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#232634") if open else Color("#0d0e13"))
		if open and art != null:
			## fill the card and crop the sides (the CGs are wide, the cards tall)
			var src_w := minf(art.get_width(), art.get_height() * size.x / size.y)
			var src_h := minf(art.get_height(), src_w * size.y / size.x)
			var src := Rect2((art.get_width() - src_w) / 2.0, (art.get_height() - src_h) / 2.0, src_w, src_h)
			draw_texture_rect_region(art, Rect2(Vector2.ZERO, size), src)
		else:
			PortraitArt.draw(self, chars if open else SILHOUETTE, Vector2(size.x / 2.0, size.y), size.y * 0.9, "smile" if open else "neutral", false)
		if not open:
			draw_string(ThemeDB.fallback_font, Vector2(0, size.y * 0.42), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 96, Color(1, 1, 1, 0.18))
		draw_rect(Rect2(Vector2.ZERO, size), Color("#f2f2f2") if open else Color("#4a4d5c"), false, 3.0)


func _ready() -> void:
	var bg := HalftoneBg.new()
	bg.color = Color("#14161d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var seen: Array = Meta.save.get("endings_seen", [])
	var first: Dictionary = Meta.save.get("ending_first_run", {})
	var info := _info()
	var order: Array = Meta.endings.get("gallery", {}).get("order", info.keys())
	var hints: Dictionary = Meta.endings.get("gallery", {}).get("hints", {})
	var head := Label.new()
	head.text = "Endings  (%d / %d)" % [order.filter(func(k: String) -> bool: return seen.has(k)).size(), order.size()]
	head.add_theme_font_size_override("font_size", 30)
	head.position = Vector2(40, 24)
	add_child(head)
	var row := HBoxContainer.new()
	row.position = Vector2(40, 84)
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	var chars := GameState.load_json("res://data/characters.json")
	for id: String in order:
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(220, 0)
		var card := Card.new()
		card.chars = chars.get("oguri", {})
		card.open = seen.has(id)
		card.art = ArtLib.cg(id) if card.open else null
		card.custom_minimum_size = Vector2(220, 300)
		v.add_child(card)
		v.add_child(_label(str(info.get(id, {}).get("title", id)) if card.open else "???", 20, Color.WHITE))
		if card.open:
			v.add_child(_label(str(info.get(id, {}).get("memory", "")), 14, Color("#c9ccd8")))
			if first.has(id):
				v.add_child(_label("First seen: run %d" % int(first[id]), 13, Color("#8f93a6")))
		else:
			v.add_child(_label(str(hints.get(id, "Not found yet.")), 14, Color("#8f93a6")))
		row.add_child(v)
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(40, 620)
	back.custom_minimum_size = Vector2(160, 48)
	back.pressed.connect(GameState.go_to.bind("title:"))
	add_child(back)


## scene id -> {title, memory} from the first rule that uses it.
func _info() -> Dictionary:
	var out := {}
	for e: Dictionary in Meta.endings.get("rules", []):
		if not out.has(e["scene"]):
			out[e["scene"]] = {"title": e["title"], "memory": e.get("memory", "")}
	return out


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(220, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

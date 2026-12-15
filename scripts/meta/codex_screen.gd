extends Control
## Codex: characters and races from data/codex.json. Unlocked entries show a portrait (or the
## race card) and can be clicked for the bio; locked ones are black silhouettes with "???".
## Scene unlocks use save.scenes_seen.

const SILHOUETTE := {"hair": "#000000", "outfit": "#000000", "eyes": "#000000", "ears": true, "long_hair": true}
const GENERIC := {"hair": "#8a8a98", "outfit": "#5a5e68", "eyes": "#3a3a48", "ears": true, "long_hair": true}

var codex: Dictionary
var chars: Dictionary
var grid: GridContainer
var info: Label
var showing_races: bool = false
var head: Label


class Card extends Control:
	var look: Dictionary
	var open: bool = false
	var caption: String = ""
	var is_race: bool = false
	var selected: bool = false
	var tex: Texture2D ## real art if the file exists, else null (placeholder is drawn)

	## Draws the picture to fill the card: characters from the top (faces), backgrounds from the middle.
	func _draw_tex(dark: bool) -> void:
		var k := maxf(size.x / tex.get_width(), size.y / tex.get_height())
		var src_h := size.y / k
		var src_w := size.x / k
		var y0 := 0.0 if not is_race else (tex.get_height() - src_h) / 2.0
		var x0 := (tex.get_width() - src_w) / 2.0
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2(x0, y0, src_w, src_h), Color.BLACK if dark else Color.WHITE)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#2d3142") if selected else (Color("#232634") if open else Color("#0d0e13")))
		var f := ThemeDB.fallback_font
		if tex != null:
			_draw_tex(not open) ## locked: the same picture as a black silhouette
			draw_rect(Rect2(0, size.y - 28, size.x, 28), Color(0, 0, 0, 0.6))
			draw_string(f, Vector2(8, size.y - 8), caption if open else "???", HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 16, Color.WHITE)
		elif is_race:
			draw_string(f, Vector2(12, size.y * 0.5), caption if open else "???", HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 22, Color.WHITE if open else Color(1, 1, 1, 0.3))
		else:
			PortraitArt.draw(self, look, Vector2(size.x / 2.0, size.y), size.y * 0.9, "smile" if open else "neutral", false)
			draw_rect(Rect2(0, size.y - 28, size.x, 28), Color(0, 0, 0, 0.6))
			draw_string(f, Vector2(8, size.y - 8), caption if open else "???", HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 16, Color.WHITE)


func _ready() -> void:
	codex = GameState.load_json("res://data/codex.json")
	chars = GameState.load_json("res://data/characters.json")
	var bg := HalftoneBg.new()
	bg.color = Color("#14161d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	head = Label.new()
	head.add_theme_font_size_override("font_size", 30)
	head.position = Vector2(40, 20)
	add_child(head)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(500, 20)
	tabs.add_theme_constant_override("separation", 10)
	add_child(tabs)
	for t: Array in [["Characters", false], ["Races", true]]:
		var b := Button.new()
		b.text = t[0]
		b.custom_minimum_size = Vector2(130, 40)
		b.pressed.connect(_show.bind(t[1]))
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40, 80)
	scroll.size = Vector2(700, 500)
	add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	info = Label.new()
	info.position = Vector2(770, 90)
	info.custom_minimum_size = Vector2(460, 0)
	info.size = Vector2(460, 480)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 18)
	add_child(info)
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(40, 610)
	back.custom_minimum_size = Vector2(160, 48)
	back.pressed.connect(GameState.go_to.bind("title:"))
	add_child(back)
	_show(false)


func _show(races: bool) -> void:
	showing_races = races
	for c in grid.get_children():
		c.queue_free()
	var entries: Array = codex.get("races" if races else "characters", [])
	var n_open := 0
	for e: Dictionary in entries:
		var open := is_unlocked(e)
		n_open += 1 if open else 0
		var card := Card.new()
		card.open = open
		card.is_race = races
		card.caption = str(e.get("name", ""))
		card.look = chars.get(e.get("id", ""), GENERIC) if open else SILHOUETTE
		card.tex = ArtLib.background(str(e.get("bg", ""))) if races else ArtLib.character(str(e.get("id", "")), "neutral")
		card.custom_minimum_size = Vector2(160, 200)
		card.gui_input.connect(_on_card_input.bind(e, card))
		grid.add_child(card)
	head.text = "%s  (%d / %d)" % ["Races" if races else "Characters", n_open, entries.size()]
	info.text = "Click an entry."


func _on_card_input(ev: InputEvent, e: Dictionary, card: Card) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	for c in grid.get_children():
		c.selected = false
		c.queue_redraw()
	card.selected = true
	card.queue_redraw()
	info.text = describe(e) if card.open else "???\nPlay on to unlock this entry."


static func describe(e: Dictionary) -> String:
	if e.has("track"):
		var t := "%s\n%s, %d m, %s\n\n%s" % [e.name, e.track, int(e.distance_m), e.surface, e.real_world_note]
		if e.has("guessed"):
			t += "\n\n(Guessed: %s)" % e.guessed
		return t
	var s := "%s\n%s\n\n%s\n\nFun fact: %s (%s)" % [e.name, e.role, e.bio, e.fun_fact, e.get("fact_source", "")]
	if e.has("guessed"):
		s += "\n\n(Guessed: %s)" % e.guessed
	return s


## True if the save and the current run say this entry is unlocked. See the unlock keys in codex.json.
static func is_unlocked(e: Dictionary) -> bool:
	var u: Dictionary = e.get("unlock", {})
	var runs := int(Meta.save.get("runs", 0))
	var seen: Array = Meta.save.get("endings_seen", [])
	if u.get("always", false):
		return true
	if u.has("ending_seen"):
		var id := str(u.ending_seen)
		return seen.has(id) or seen.has("ending_" + id)
	if u.get("ending_seen_any", false):
		return not seen.is_empty()
	if u.get("tam_unlocked", false):
		return runs >= 1
	if u.has("scene"):
		return scene_seen(str(u.scene))
	return false


## Uses save.scenes_seen (written by the VN player). Saves from before that list existed fall
## back to: any finished run counts everything; otherwise the races done this run.
static func scene_seen(id: String) -> bool:
	if Meta.save.get("scenes_seen", []).has(id):
		return true
	if Meta.save.has("scenes_seen") and not Meta.save["scenes_seen"].is_empty():
		return false
	if int(Meta.save.get("runs", 0)) >= 1:
		return true
	var re := RegEx.create_from_string("^r(\\d)_")
	var m := re.search(id)
	var done: int = Meta.results.size()
	if m:
		return done >= int(m.get_string(1)) - 1 and (done > 0 or Meta.has_checkpoint())
	return Meta.has_checkpoint() or done > 0

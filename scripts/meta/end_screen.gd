extends Control
## End-of-run screen: shows the ending, offers upgrades by ending, saves, then starts a new run.

var _picks_left: int = 0
var _box: VBoxContainer


func _ready() -> void:
	var e := Meta.ending()
	_picks_left = int(e.get("awards", 1))
	var bg := HalftoneBg.new()
	bg.color = Color("#14161d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_box = VBoxContainer.new()
	_box.custom_minimum_size = Vector2(760, 0)
	_box.position = Vector2(260, 90)
	_box.add_theme_constant_override("separation", 12)
	add_child(_box)
	_label("%s  (%d / 5 wins)" % [e.get("title", "The End"), Meta.wins()], 34)
	_label(e.get("text", ""), 20)
	_show_offers()


func _show_offers() -> void:
	for c in _box.get_children().slice(2):
		c.queue_free()
	var offers := Meta.offers() if _picks_left > 0 else []
	if offers.is_empty():
		Meta.finish_run()
		var b := Button.new()
		b.text = "Start a new run"
		b.pressed.connect(GameState.start_run)
		_box.add_child(b)
		var t := Button.new()
		t.text = "Title screen"
		t.pressed.connect(GameState.go_to.bind("title:"))
		_box.add_child(t)
		return
	_label("Pick an upgrade (%d left):" % _picks_left, 22)
	for u: Dictionary in offers:
		var b := Button.new()
		b.text = "%s  -  %s" % [u["name"], u["text"]]
		b.pressed.connect(_pick.bind(u["id"]))
		_box.add_child(b)


func _pick(id: String) -> void:
	Meta.unlock(id)
	_picks_left -= 1
	_show_offers()


func _label(text: String, size: int) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	if size >= 30: ## headings use the comic title font
		l.add_theme_font_override("font", MangaTheme.display())
	_box.add_child(l)

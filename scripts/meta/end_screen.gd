extends Control
## End-of-run screen: shows the ending (its CG behind), the season's results, offers upgrades
## by ending, saves, then starts a new run.

var _picks_left: int = 0
var _box: VBoxContainer
var _offers: HBoxContainer


func _ready() -> void:
	var e := Meta.ending()
	_picks_left = int(e.get("awards", 1))
	HubUI.backdrop(self, "", 0.4, ArtLib.cg(str(e.get("scene", ""))))
	_box = HubUI.card(self, Vector2(90, 250), 1100, 10)
	HubUI.tag(_box, "SEASON OVER")
	HubUI.heading(_box, str(e.get("title", "The End")), 48)
	_box.add_child(_results_row())
	HubUI.label(_box, "\"%s\"" % str(e.get("memory", e.get("text", ""))), 20, HubUI.SOFT)
	_offers = HBoxContainer.new()
	_offers.add_theme_constant_override("separation", 14)
	_show_offers()


## One chip per race: gold WIN or grey LOSS, plus the total.
func _results_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for n in range(1, 6):
		var r: Dictionary = Meta.results.get(n, {})
		var won := bool(r.get("won", false))
		var chip := Label.new()
		chip.text = " R%d %s " % [n, "WIN" if won else ("LOSS" if not r.is_empty() else "-")]
		chip.add_theme_font_override("font", MangaTheme.display())
		chip.add_theme_font_size_override("font_size", 20)
		chip.add_theme_color_override("font_color", Color("#1a1a1a") if won else Color.WHITE)
		var sb := StyleBoxFlat.new()
		sb.bg_color = HubUI.GOLD if won else Color("#3a4540")
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(4)
		chip.add_theme_stylebox_override("normal", sb)
		row.add_child(chip)
	var total := Label.new()
	total.text = "   %d / 5 wins" % Meta.wins()
	total.add_theme_font_size_override("font_size", 20)
	row.add_child(total)
	return row


func _show_offers() -> void:
	for c in _box.get_children().slice(4):
		c.queue_free()
	_offers = HBoxContainer.new()
	_offers.add_theme_constant_override("separation", 14)
	var offers := Meta.offers() if _picks_left > 0 else []
	if offers.is_empty():
		Meta.finish_run()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		_box.add_child(row)
		for b: Button in [HubUI.button(row, "Start a new run", GameState.start_run, 54), HubUI.button(row, "Title screen", GameState.go_to.bind("title:"), 54)]:
			b.custom_minimum_size.x = 260
		return
	HubUI.heading(_box, "Pick an upgrade  (%d left)" % _picks_left, 26, Color.WHITE)
	_box.add_child(_offers)
	for u: Dictionary in offers:
		var b := Button.new()
		b.text = "%s\n%s" % [u["name"], u["text"]]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(250, 120)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_pick.bind(u["id"]))
		_offers.add_child(b)


func _pick(id: String) -> void:
	Meta.unlock(id)
	_picks_left -= 1
	_show_offers()

extends Control
## Title screen: New Run, Continue (from the last checkpoint), Endings gallery, Quit,
## and Tamamo's reactivity (difficulty).

const LEVELS := ["never", "sometimes", "often"]
const LABELS := ["Tamamo reacts: Never", "Tamamo reacts: Sometimes", "Tamamo reacts: Often"]

var continue_button: Button
var diff_button: Button


func _ready() -> void:
	HubUI.backdrop(self, "academy_track", 0.55)
	HubUI.panel(self, "tamamo", "smug", Rect2(930, 110, 300, 420), 5.0)
	HubUI.panel(self, "oguri", "determined", Rect2(560, 200, 380, 500), -3.0)
	var slab := Polygon2D.new() ## slanted white ink slab behind the title, like a manga cover banner
	slab.polygon = PackedVector2Array([Vector2(40, 40), Vector2(700, 26), Vector2(678, 166), Vector2(22, 180)])
	slab.color = MangaTheme.PAPER
	add_child(slab)
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(40, 40), Vector2(700, 26), Vector2(678, 166), Vector2(22, 180), Vector2(40, 40)])
	edge.width = 6.0
	edge.default_color = MangaTheme.INK
	add_child(edge)
	var title := Label.new()
	title.text = "GRAY CINDERELLA"
	title.position = Vector2(30, 42)
	title.size = Vector2(660, 90)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", MangaTheme.display())
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", MangaTheme.INK)
	add_child(title)
	var sub := Label.new()
	sub.text = "working title  /  an Oguri Cap story"
	sub.position = Vector2(30, 128)
	sub.size = Vector2(660, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("#55555e"))
	add_child(sub)
	var box := HubUI.card(self, Vector2(60, 214), 380, 8)
	HubUI.button(box, "New Run", GameState.start_run, 50)
	continue_button = HubUI.button(box, "Continue", Meta.resume, 44)
	continue_button.disabled = not Meta.has_checkpoint()
	HubUI.button(box, "Endings", GameState.go_to.bind("gallery:"), 40)
	HubUI.button(box, "Codex", func() -> void: get_tree().change_scene_to_file("res://scenes/meta/codex_screen.tscn"), 40)
	diff_button = HubUI.button(box, "", _cycle, 40)
	diff_button.text = LABELS[LEVELS.find(GameState.difficulty)]
	HubUI.button(box, "Settings", GameState.go_to.bind("settings:"), 40)
	HubUI.button(box, "Quit", get_tree().quit, 40)
	var memo := Meta.last_memory()
	if memo != "":
		var l := HubUI.label(box, "Oguri remembers: \"%s\"" % memo, 14, HubUI.SOFT)
		l.custom_minimum_size = Vector2(336, 0)


func _cycle() -> void:
	var i := (LEVELS.find(GameState.difficulty) + 1) % LEVELS.size()
	GameState.difficulty = LEVELS[i]
	Meta.save["difficulty"] = LEVELS[i]
	SaveData.write(Meta.save)
	diff_button.text = LABELS[i]

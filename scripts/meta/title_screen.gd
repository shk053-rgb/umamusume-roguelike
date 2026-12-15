extends Control
## Title screen: New Run, Continue (from the last checkpoint), Endings gallery, Quit,
## and Tamamo's reactivity (difficulty).

const LEVELS := ["never", "sometimes", "often"]
const LABELS := ["Tamamo reacts: Never", "Tamamo reacts: Sometimes", "Tamamo reacts: Often"]

var continue_button: Button
var diff_button: Button


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#14161d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(460, 150)
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var title := Label.new()
	title.text = "Gray Cinderella\n(working title)"
	title.add_theme_font_size_override("font_size", 38)
	box.add_child(title)
	_button(box, "New Run", GameState.start_run)
	continue_button = _button(box, "Continue", Meta.resume)
	continue_button.disabled = not Meta.has_checkpoint()
	_button(box, "Endings", GameState.go_to.bind("gallery:"))
	_button(box, "Codex", func() -> void: get_tree().change_scene_to_file("res://scenes/meta/codex_screen.tscn"))
	diff_button = _button(box, "", _cycle)
	diff_button.text = LABELS[LEVELS.find(GameState.difficulty)]
	_button(box, "Settings", GameState.go_to.bind("settings:"))
	_button(box, "Quit", get_tree().quit)
	var memo := Meta.last_memory()
	if memo != "":
		var l := Label.new()
		l.text = "Oguri remembers: \"%s\"" % memo
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = Color(1, 1, 1, 0.6)
		box.add_child(l)


func _cycle() -> void:
	var i := (LEVELS.find(GameState.difficulty) + 1) % LEVELS.size()
	GameState.difficulty = LEVELS[i]
	Meta.save["difficulty"] = LEVELS[i]
	SaveData.write(Meta.save)
	diff_button.text = LABELS[i]


func _button(box: Control, text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(fn)
	box.add_child(b)
	return b

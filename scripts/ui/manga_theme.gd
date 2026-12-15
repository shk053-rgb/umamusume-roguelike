class_name MangaTheme
extends RefCounted
## The game-wide look: black ink on white paper. Fonts are OFL (see assets/fonts/CREDITS.md).
## Controls.gd installs build() as the root theme, so every Button, Label and menu picks it up.

const INK := Color("#0b0b0f")
const PAPER := Color("#fbfaf5")
const HILITE := Color("#ffe44d")

static var _fonts: Dictionary = {}


static func font(name: String) -> Font:
	if not _fonts.has(name):
		var path := "res://assets/fonts/%s.ttf" % name
		var f: Font = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
		if f is FontFile and f != ThemeDB.fallback_font: ## symbols and digits the comic fonts lack fall back to Godot's default font
			var ff := (f as FontFile).duplicate() as FontFile
			ff.fallbacks = [ThemeDB.fallback_font]
			f = ff
		_fonts[name] = f
	return _fonts[name]


static func display() -> Font: ## big titles and name plates
	return font("bangers_Bangers-Regular")


static func body(bold := true, italic := false) -> Font:
	return font("comicneue_ComicNeue-" + ("BoldItalic" if bold and italic else "Bold" if bold else "Italic" if italic else "Regular"))


static func torn(fill: Color, shadow := 5.0, jag := 4.0) -> StyleBoxTorn:
	var s := StyleBoxTorn.new()
	s.fill = fill
	s.shadow = shadow
	s.jag = jag
	s.set_content_margin_all(14)
	return s


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = body()
	t.default_font_size = 19
	t.set_color("font_color", "Label", Color("#f4f1ea"))
	for type in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", type, torn(PAPER))
		t.set_stylebox("hover", type, torn(HILITE))
		t.set_stylebox("pressed", type, torn(Color("#d8d4c8"), 1.0))
		t.set_stylebox("disabled", type, torn(Color("#8c8a85"), 3.0))
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = Color("#3d7fe0")
		focus.set_border_width_all(3)
		t.set_stylebox("focus", type, focus)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			t.set_color(c, type, INK)
		t.set_color("font_disabled_color", type, Color("#3a3935"))
		t.set_font_size("font_size", type, 20)
	return t

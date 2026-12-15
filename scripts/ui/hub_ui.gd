class_name HubUI
## Shared look for the screens between races (title, events, end of run), matching the race HUD:
## dimmed background art with halftone, dark rounded cards, gold display-font titles.

const CARD := Color("#13231a")
const CARD_EDGE := Color("#2c4a36")
const GOLD := Color("#ffd23f")
const SOFT := Color("#c9d3cc")


## Background art (data id from assets/bg), darkened, with the halftone over it.
static func backdrop(parent: Control, bg_id: String, dim: float = 0.62, tex: Texture2D = null) -> void:
	var t := tex if tex != null else ArtLib.background(bg_id)
	if t != null:
		var art := TextureRect.new()
		art.texture = t
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(art)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.06, dim if t != null else 1.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(shade)
	var dots := HalftoneBg.new()
	dots.color = Color(0, 0, 0, 0)
	dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dots)


## A dark rounded card (like the race HUD cards) holding a VBox; returns the VBox.
static func card(parent: Control, pos: Vector2, width: float, sep: int = 12) -> VBoxContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(CARD, 0.94)
	sb.border_color = CARD_EDGE
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = pos
	panel.custom_minimum_size = Vector2(width, 0)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", sep)
	panel.add_child(box)
	return box


## Gold display-font heading.
static func heading(box: Control, text: String, size: int = 40, col: Color = GOLD) -> Label:
	var l := label(box, text, size, col)
	l.add_theme_font_override("font", MangaTheme.display())
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	return l


static func label(box: Control, text: String, size: int = 20, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	box.add_child(l)
	return l


## Small caps tag above a heading ("EVENT", "RUN OVER").
static func tag(box: Control, text: String) -> Label:
	var l := label(box, text, 14, Color(SOFT, 0.8))
	l.add_theme_font_override("font", MangaTheme.body(true))
	return l


static func button(box: Control, text: String, fn: Callable, height: float = 48.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.pressed.connect(fn)
	box.add_child(b)
	return b


## Character art as a tilted manga panel: thick ink border, white gutter, picture cropped to fill.
## The character pictures are full illustrations (not cut-outs), so they get a frame.
static func panel(parent: Control, id: String, expr: String, rect: Rect2, angle_deg: float = 0.0) -> Control:
	var t := ArtLib.character(id, expr)
	if t == null:
		return null
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = MangaTheme.PAPER
	sb.border_color = MangaTheme.INK
	sb.set_border_width_all(6)
	sb.set_content_margin_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(8, 8)
	frame.add_theme_stylebox_override("panel", sb)
	frame.position = rect.position
	frame.size = rect.size
	frame.pivot_offset = rect.size / 2.0
	frame.rotation_degrees = angle_deg
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := TextureRect.new()
	art.texture = t
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	parent.add_child(frame)
	return frame

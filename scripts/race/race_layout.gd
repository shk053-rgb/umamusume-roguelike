class_name RaceLayout
extends RefCounted
## Builds the race screen's nodes (top bar, track view, dialogue box, HUD, results).
## Kept apart from race_screen.gd so the flow logic stays short.


static func build(s: Control) -> void:
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#0f2a19")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	s.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	col.add_child(_top_bar(s))
	s.view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.view.clip_contents = true
	col.add_child(s.view)
	s.view.add_child(s.highway)
	s.dialogue.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	s.dialogue.offset_left = 12
	s.dialogue.offset_right = -12
	s.dialogue.offset_top = -150 - RaceHighway.HEIGHT
	s.dialogue.offset_bottom = -12 - RaceHighway.HEIGHT
	s.dialogue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	s.view.add_child(s.dialogue)
	col.add_child(s.hud)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(center)
	center.add_child(s.results)


static func _top_bar(s: Control) -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "%s: Oguri vs %s" % [s.data.title, _rival_name(s.data)]
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	bar.add_child(_label("Rival reacts:"))
	for lvl: Array in s.REACT_LEVELS:
		s.react_pick.add_item(lvl[0])
	s.react_pick.select(1)
	s.react_pick.focus_mode = Control.FOCUS_NONE
	bar.add_child(s.react_pick)
	bar.add_child(_label("Mood: calm"))
	s.mood.min_value = -1.0
	s.mood.max_value = 1.0
	s.mood.step = 0.5
	s.mood.custom_minimum_size = Vector2(90, 0)
	s.mood.focus_mode = Control.FOCUS_NONE
	bar.add_child(s.mood)
	bar.add_child(_label("fired up"))
	s.mute.text = "Sound on"
	s.mute.focus_mode = Control.FOCUS_NONE
	bar.add_child(s.mute)
	return bar


static func _label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	return l


static func _rival_name(data: Dictionary) -> String:
	for r: Dictionary in data.runners:
		if r.get("rival", false):
			return str(r.get("short", r.name))
	return "rival"

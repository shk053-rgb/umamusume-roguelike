class_name RaceResults
extends PanelContainer
## After-race panel: result, Oguri and Tamamo's comments on how you used your burst,
## and a short run history that is saved between sessions.

signal again

const HISTORY_PATH := "user://race_history.json"

var _label := Label.new()
var _continue: Button
var _won: bool = false
var _dominant: bool = false
var _place: int = -1


func _ready() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = MangaTheme.PAPER ## white caption panel with an ink border, like the dialogue box
	box.border_color = MangaTheme.INK
	box.set_border_width_all(5)
	box.set_corner_radius_all(2)
	box.shadow_color = MangaTheme.INK
	box.shadow_offset = Vector2(6, 6)
	box.shadow_size = 0
	box.set_content_margin_all(20)
	add_theme_stylebox_override("panel", box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(620, 0)
	_label.add_theme_font_size_override("font_size", 19)
	_label.add_theme_color_override("font_color", MangaTheme.INK)
	v.add_child(_label)
	var b := Button.new()
	b.text = "Race again"
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func() -> void: again.emit())
	v.add_child(b)
	_continue = Button.new()
	var c := _continue
	c.text = "Continue the story"
	c.custom_minimum_size = Vector2(0, 48)
	c.pressed.connect(func() -> void: GameState.finish_race(_won, _dominant, _place))
	v.add_child(c)
	hide()


func show_result(sim: RaceSim, data: Dictionary, race_id: String = "") -> void:
	var win := sim.place_of_me() == 1
	var kind := sim.burst_report()
	var talk: Dictionary = data.after[kind]
	var history := _load()
	var repeat: bool = history.size() > 0 and history[-1].get("k", "") == kind and kind != "good" and not win
	history.append({"w": win, "k": kind})
	_save(history.slice(-20))
	var lengths := absf(sim.tam.fin - sim.me.fin) * 17.0 / 2.5
	_won = win
	_place = sim.place_of_me()
	_dominant = win and lengths >= float(Meta.endings.get("dominant_lengths", 3))
	var lines: PackedStringArray = []
	var rival := sim.tam.display_name
	lines.append("YOU WIN!" if win else "You finish %s." % RaceHud._ordinal(sim.place_of_me()))
	lines.append("Margin: about %.1f lengths." % maxf(0.1, lengths))
	if not win:
		lines.append(str(data.tips[_tip(sim)]))
	lines.append("")
	var bank := {} if win else RaceExtras.post_race(race_id, _mistake(sim, kind), 1 if repeat else 0)
	if bank.is_empty():
		lines.append("Oguri Cap:  " + ("(Again...) " if repeat else "") + str(talk.get("win_o", talk.o) if win else talk.o))
		lines.append(rival + ":  \"" + str(data.win_tamamo if win else talk.t) + "\"")
	else: ## race-specific lines from data/race_text/post_race.json
		lines.append("Oguri Cap:  (" + str(bank.o).trim_prefix("(").trim_suffix(")") + ")")
		lines.append("%s:  \"%s\"" % [bank.rival.speaker, bank.rival.line])
		lines.append("%s:  \"%s\"" % [bank.coach.speaker, bank.coach.line])
	lines.append("")
	var st := sim.stride.stats
	lines.append("Strides: %d perfect, %d good, %d missed. Overtakes: %d. Drafting: %ds." % [st.perfect, st.good, st.miss, st.overtakes, roundi(st.drafted)])
	if sim.ai.style != "front_fade":
		lines.append("%s struck around the %dm-to-go mark." % [sim.tam.short_name, int(float(sim.cfg.length) - sim.ai.fire_at)])
	if sim.ai.reacted:
		lines.append("She changed plan and went early this time.")
	var chips: PackedStringArray = []
	for hrec: Dictionary in history.slice(-8):
		chips.append(("Win" if hrec.w else "Loss") + ": " + str(data.after[hrec.k].label))
	lines.append("Recent: " + " | ".join(chips))
	_label.text = "\n".join(lines)
	show()
	if Controls.gamepad_connected():
		_continue.grab_focus()


## The post-race bank kind: the spurt report, or a race-craft mistake when that was the problem.
func _mistake(sim: RaceSim, kind: String) -> String:
	var st: Dictionary = sim.stride.stats
	if st.miss > sim.stride.taps() * 0.35:
		return "missed_beats"
	if float(st.blocked) > 4.0:
		return "boxed_in"
	if kind == "good" and float(st.drafted) < 1.0:
		return "no_draft"
	return kind


## Which tip to show after a loss (texts under "tips" in the race JSON).
func _tip(sim: RaceSim) -> String:
	var taps := sim.stride.taps()
	if taps < 40:
		return "few_taps"
	if sim.stride.stats.miss > taps * 0.35:
		return "misses"
	if sim.rattled:
		return "rattled"
	return "tired" if sim.tired else "close"


func _load() -> Array:
	if not FileAccess.file_exists(HISTORY_PATH):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(HISTORY_PATH))
	return parsed if parsed is Array else []


func _save(history: Array) -> void:
	var f := FileAccess.open(HISTORY_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(history))

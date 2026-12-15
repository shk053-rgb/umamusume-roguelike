extends Control
## Plays a visual-novel scene from data/scenes/<GameState.scene_id>.json.
## Each step can set the background ("bg"), show a full-screen picture ("cg"), switch looks ("look": "color" or "bw"
## with an "accent" colour), show/hide characters, then say a line, offer a
## choice, or jump somewhere ("goto"). "fx" adds shake/flash/speed_lines/zoom/slide (see vn_fx.gd). See data/scenes/README.md for the format.

var scene: Dictionary
var characters: Dictionary
var _queue: Array = []
var _options: Array = []

var stage := VnStage.new()
var fx := VnFx.new()
var bw := ColorRect.new()
var dialogue := DialogueBox.new()
var stats_label := Label.new()
var backlog := BacklogPanel.new()
var skip_on: bool = false ## fast-forward lines read in earlier runs
var auto_on: bool = false ## advance by itself after a delay based on line length
var auto_scale: float = 1.0 ## tests shrink this
var skip_button := Button.new()
var auto_button := Button.new()
var _line_text: String = "" ## text of the line on screen, "" while a choice is up
var _wait: float = 0.0
var log_lines: Array = [] ## [speaker name, text] for each line shown so far


func _ready() -> void:
	characters = GameState.load_json("res://data/characters.json")
	scene = GameState.load_json("res://data/scenes/%s.json" % GameState.scene_id)
	_build()
	stage.characters = characters
	stage.backgrounds = scene.get("backgrounds", {})
	dialogue.advanced.connect(_run)
	dialogue.chosen.connect(_on_chosen)
	_queue = scene.steps.duplicate()
	Meta.mark_scene_seen(GameState.scene_id)
	_run()


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true ## shake and slide must not draw outside the screen
	var backdrop := ColorRect.new() ## shows in the gap while a panel slides in
	backdrop.color = Color.BLACK
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	for n: Control in [stage, bw]:
		n.set_anchors_preset(Control.PRESET_FULL_RECT)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(n)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/manga_bw.gdshader")
	bw.material = mat
	bw.hide()
	fx.stage = stage
	fx.shaken = [stage, bw]
	add_child(fx)
	dialogue.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue.offset_left = 40
	dialogue.offset_right = -40
	dialogue.offset_top = -190
	dialogue.offset_bottom = -24
	add_child(dialogue)
	stats_label.position = Vector2(16, 690)
	stats_label.modulate = Color(1, 1, 1, 0.45)
	stats_label.add_theme_font_size_override("font_size", 13)
	add_child(stats_label)
	var log_button := Button.new()
	log_button.text = "Log (L)"
	log_button.focus_mode = Control.FOCUS_NONE
	log_button.position = Vector2(1170, 8)
	log_button.pressed.connect(toggle_backlog)
	add_child(log_button)
	for pair: Array in [[skip_button, "Skip", 1030.0, "skip_on"], [auto_button, "Auto", 1100.0, "auto_on"]]:
		var b: Button = pair[0]
		b.text = pair[1]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(pair[2], 8)
		b.toggled.connect(func(on: bool) -> void: set(pair[3], on); _wait = 0.0)
		add_child(b)
	add_child(backlog)


func _process(dt: float) -> void:
	if backlog.visible or not (skip_on or auto_on):
		return
	if not dialogue.waiting: ## a choice is up (or nothing yet): fast-forward stops here
		if _line_text == "" and skip_on:
			skip_button.button_pressed = false
		return
	if skip_on:
		if not Meta.is_seen(GameState.scene_id, _line_text):
			skip_button.button_pressed = false ## unseen line: stop and let the player read it
			return
		_wait += dt
		if _wait >= 0.05:
			_wait = 0.0
			dialogue.tap()
			dialogue.tap()
		return
	if dialogue._text.visible_ratio >= 1.0: ## Auto: wait longer for longer lines
		_wait += dt
		if _wait >= (1.0 + 0.045 * _line_text.length()) * auto_scale:
			_wait = 0.0
			dialogue.tap()


func toggle_backlog() -> void:
	if backlog.visible:
		backlog.hide()
	else:
		backlog.show_log(log_lines)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("backlog") and not e.is_echo():
		toggle_backlog()
		return
	if backlog.visible: ## reading the log: Esc closes it, nothing else advances the story
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			backlog.hide()
			get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
		backlog.show_log(log_lines)
		return
	if e.is_action_pressed("advance") and not e.is_echo():
		dialogue.tap()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		dialogue.tap()


## Runs steps until one needs the player (a line or a choice).
func _run() -> void:
	fx.finish() ## moving on snaps any running effect to its end
	if _line_text != "": ## the player is moving past this line: remember they have read it
		Meta.mark_seen(GameState.scene_id, _line_text)
		_line_text = ""
	while not _queue.is_empty():
		var step: Dictionary = _queue.pop_front()
		if step.has("if"): ## gated lines: only when the story memory condition is true
			if Gate.check(str(step["if"]), Meta.save):
				_queue = (step.get("then", []) as Array) + _queue
			continue
		_apply_staging(step)
		if step.has("say") or step.has("narrate"):
			var who: String = step.get("say", "")
			stage.speaker = who
			stage.queue_redraw()
			var display: String = characters.get(who, {}).get("name", who.capitalize()) if who != "" else ""
			var line: String = step.get("text", step.get("narrate", ""))
			log_lines.append([display, line])
			_line_text = line
			_wait = 0.0
			if who != "" and characters.get(who, {}).has("accent"):
				dialogue.set_accent(Color(characters[who].accent))
			dialogue.say([display, line], true)
			return
		if step.has("choice"):
			_options = step.options
			_line_text = ""
			var opts: Array = []
			for i in _options.size():
				opts.append([str(i), _options[i].text, ""])
			var who: String = step.get("speaker", scene.get("speaker", _main_speaker()))
			stage.speaker = who
			log_lines.append([characters.get(who, {}).get("name", who.capitalize()), step.choice])
			if characters.get(who, {}).has("accent"):
				dialogue.set_accent(Color(characters[who].accent))
			dialogue.ask([characters.get(who, {}).get("name", who.capitalize()), step.choice], opts)
			return
		if step.has("goto"):
			GameState.go_to(step.goto)
			return
	GameState.go_to(scene.get("next", "race:first_race_tamamo"))


## Who picks the choices: the character with the most lines in this scene (Oguri usually,
## Tamamo in her interludes).
func _main_speaker() -> String:
	if GameState.scene_id.begins_with("tam_"): ## Tamamo's interludes are hers
		return "tamamo"
	var count := {}
	for st: Dictionary in scene.steps:
		var w: String = st.get("say", "")
		if w != "":
			count[w] = int(count.get(w, 0)) + 1
	if count.has("oguri"): ## the player's own thoughts: choices are always Oguri's in her scenes
		return "oguri"
	var best := "oguri"
	for w: String in count:
		if int(count[w]) > int(count.get(best, 0)):
			best = w
	return best


func _apply_staging(step: Dictionary) -> void:
	if step.has("bg"):
		stage.set_bg(step.bg)
	if step.has("cg"):
		stage.set_cg(str(step.cg))
	if step.has("look"):
		bw.visible = step.look == "bw"
		(bw.material as ShaderMaterial).set_shader_parameter("accent", Color(step.get("accent", "#3d7fe0")))
	for id: String in step.get("hide", []):
		stage.hide_char(id)
	for s: Dictionary in step.get("show", []):
		stage.show_char(s.id, s.get("at", "center"), s.get("expr", "neutral"))
	if step.has("fx"):
		fx.enabled = not skip_on
		fx.play(step.fx)


func _on_chosen(key: String) -> void:
	var opt: Dictionary = _options[int(key)]
	log_lines.append(["", "> " + str(opt.text)])
	GameState.add(opt.get("effects", {}))
	stats_label.text = "Story stats (debug): " + JSON.stringify(GameState.stats)
	var then: Array = opt.get("then", [])
	_queue = then + _queue
	_run()

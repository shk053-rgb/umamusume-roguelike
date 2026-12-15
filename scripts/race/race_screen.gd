extends Control
## First race vs Tamamo. Builds the screen and runs the flow:
## intro talk -> countdown -> Opening -> beat -> Middle -> beat -> Final stretch -> results.
## Controls (actions are set up in scripts/meta/controls.gd): STRIDE on each note (Space/F/Enter, A,
## or tap), lanes (W/S, arrows, d-pad), hold SPURT once (J/Shift, B/RT). Touch devices get TouchPad.

const REACT_LEVELS := [["Never (fixed timing)", 0.0], ["Sometimes (first race)", 0.25], ["Often", 0.5], ["Always (hard)", 1.0]]
const STEP := 1.0 / 60.0

var data: Dictionary
var sim: RaceSim
var caller: RaceAnnouncer
var mode: String = "intro" ## intro, count, race, beat, cut, panel, tut (paused by a tutorial prompt), done
var race_id: String
var tutorial: RaceTutorial
var pad: TouchPad = null ## on-screen touch controls (phones/tablets), or null
var _fires_shown: bool = false
var _was_drafting: bool = false
var _draft_call_at: float = 0.0
var acc: float = 0.0
var count: float = 0.0
var pressed: bool = false
var line_timer: float = 0.0
var overlay_timer: float = 0.0
var beat_data: Dictionary = {}
var _queue: Array = []
var _queue_done: Callable

var view := RaceView.new()
var highway := RaceHighway.new()
var dialogue := DialogueBox.new()
var hud := RaceHud.new()
var results := RaceResults.new()
var sfx := RaceSfx.new()
var cut := RaceCut.new()
var react_pick := OptionButton.new()
var mood := HSlider.new()
var mute := Button.new()
var coach := RaceCoach.new() ## tutorial highlights and coach bubbles
var tut_wait: String = "" ## what the paused tutorial prompt waits for: stride, spurt or lane
var bw := ColorRect.new() ## black-and-white manga look for freeze-frame panels


func _ready() -> void:
	data = GameState.load_json(GameState.race_path())
	race_id = GameState.race_path().get_file().get_basename()
	RaceExtras.apply(data, race_id)
	RaceLayout.build(self)
	bw.set_anchors_preset(Control.PRESET_FULL_RECT)
	bw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bw.material = ShaderMaterial.new()
	(bw.material as ShaderMaterial).shader = load("res://shaders/manga_bw.gdshader")
	bw.hide()
	view.add_child(bw)
	view.move_child(bw, 0)
	add_child(sfx)
	coach.screen = self
	add_child(coach)
	cut.finished.connect(_on_cut_done)
	dialogue.advanced.connect(_next_line)
	dialogue.chosen.connect(_on_chosen)
	hud.stride_pressed.connect(_stride)
	hud.lane_pressed.connect(_lane)
	hud.burst_down.connect(_down)
	hud.burst_up.connect(_up)
	view.gui_input.connect(_on_view_input)
	if Controls.touch_enabled():
		_add_touch_pad()
	results.again.connect(start)
	react_pick.item_selected.connect(func(_i: int) -> void: start())
	mood.drag_ended.connect(func(_changed: bool) -> void: start())
	mute.pressed.connect(func() -> void:
		var bus := AudioServer.get_bus_index("SFX")
		AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))
		mute.text = "Sound off" if AudioServer.is_bus_mute(bus) else "Sound on")
	_pick_story_difficulty()
	mood.value = Meta.tamamo_mood() ## how fired up Tamamo is, from the story so far
	start()


## Use the run's difficulty setting (title screen) when the game has one.
func _pick_story_difficulty() -> void:
	if not GameState.has_method("react_chance"):
		return
	var chance: float = GameState.call("react_chance")
	for i in REACT_LEVELS.size():
		if is_equal_approx(REACT_LEVELS[i][1], chance):
			react_pick.select(i)


func start() -> void:
	data.tuning.react = REACT_LEVELS[react_pick.selected][1]
	data.tuning.mood = mood.value
	var number: int = Meta.race_number(race_id)
	sim = RaceSim.new(RaceDifficulty.apply(RaceMods.apply(data, Meta.mods(), number > 0 and Meta.zone_open(number))), randi())
	coach.clear()
	_dialogue_at_top(false)
	_warm_bw_shader()
	caller = RaceAnnouncer.new(data, race_id)
	tutorial = RaceTutorial.new(race_id, int(Meta.save.get("runs", 0)))
	_fires_shown = false
	sim.tap_offset = GameState.timing_offset_ms / 1000.0
	view.sim = sim
	highway.sim = sim
	highway.racing = false
	hud.sim = sim
	cut.setup(self)
	view.cam = 0.0
	view.frozen = false
	view.glance = false
	view.racing = false
	view.overlay = ""
	view.call_text = ""
	results.hide()
	mode = "intro"
	_play(data.intro, func() -> void:
		mode = "count"
		count = 3.0)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton or e is InputEventScreenTouch or e.is_echo():
		return
	if e.is_action_pressed("stride"):
		_stride()
	elif e.is_action_pressed("lane_up"):
		_lane(-1)
	elif e.is_action_pressed("lane_down"):
		_lane(1)
	elif e.is_action_pressed("spurt"): ## works for keys, B and the RT trigger
		_down()
	elif e.is_action_released("spurt"):
		_up()


## Phones: TouchPad reads every finger on the HUD buttons and on the note lane (tap = STRIDE),
## so SPURT can be held with one thumb while the other taps the notes.
func _add_touch_pad() -> void:
	pad = TouchPad.new()
	add_child(pad)
	pad.stride.connect(func() -> void:
		if not dialogue.waiting: ## story lines advance through the track tap instead
			_stride())
	pad.lane.connect(_lane)
	pad.spurt_down.connect(_down)
	pad.spurt_up.connect(_up)
	hud.set_touch_mode()


func _update_touch_zones() -> void:
	var z := hud.touch_zones()
	z["lane"] = highway.get_global_rect()
	pad.use_zones(z)
	hud.show_touch(pad)


func _on_view_input(e: InputEvent) -> void:
	if pad and not dialogue.waiting and e.position.y >= view.size.y - RaceHighway.HEIGHT:
		return ## touch mode: the pad already turned this note-lane tap into a STRIDE
	if e is InputEventScreenTouch and e.pressed:
		_stride()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		_stride()


func _stride() -> void:
	if dialogue.waiting:
		dialogue.tap()
		return
	if mode == "tut": ## the paused tutorial prompt waits for the first STRIDE tap
		if tut_wait == "stride":
			_end_tut()
			sim.tap_stride()
		return
	if mode != "race":
		return
	sim.tap_stride() ## the judgment shows through the "stride" event


## Back to racing after a pause; notes due in the next beat are dropped so nobody gets a free MISS.
func _resume() -> void:
	mode = "race"
	sim.stride.clear_until(sim.t + float(sim.cfg.beat))
	if not sim.zone.active(sim):
		Audio.sync_music("race", sim.t + float(sim.cfg.get("music_offset", 0.0)))


## Draw the black-and-white panel shader once, invisibly, so it compiles now and not with a
## stutter when White Lightning's panels open.
func _warm_bw_shader() -> void:
	bw.modulate.a = 0.01
	bw.show()
	await get_tree().process_frame
	await get_tree().process_frame
	if mode != "panel":
		bw.hide()
	bw.modulate.a = 1.0


## The player did what the paused tutorial prompt asked: carry on racing.
func _end_tut() -> void:
	_resume()
	dialogue.hide()
	coach.clear()
	_dialogue_at_top(false)


## Paused tutorial prompts move the dialogue box to the top of the track, so the highlighted
## note ring / buttons at the bottom stay clear.
func _dialogue_at_top(on: bool) -> void:
	dialogue.anchor_top = 0.0 if on else 1.0
	dialogue.anchor_bottom = 0.0 if on else 1.0
	dialogue.offset_top = (RaceView.STRIP_H + 14.0) if on else (-150.0 - RaceHighway.HEIGHT)
	dialogue.offset_bottom = (RaceView.STRIP_H + 124.0) if on else (-12.0 - RaceHighway.HEIGHT)
	dialogue.grow_vertical = Control.GROW_DIRECTION_END if on else Control.GROW_DIRECTION_BEGIN


func _lane(dir: int) -> void:
	if mode == "tut" and tut_wait == "lane":
		_end_tut()
	if mode == "race":
		sim.move_lane(dir)


func _down() -> void:
	pressed = true
	if mode == "tut" and tut_wait == "spurt":
		_end_tut()
	if mode == "race":
		sim.press_burst()


func _up() -> void:
	pressed = false
	if mode == "race" or mode == "cut":
		sim.release_burst()


func _process(dt: float) -> void:
	match mode:
		"count":
			count -= dt
			view.overlay = str(ceili(count))
			view.sub_lines = ["OPENING"]
			if count <= 0.0:
				mode = "race"
				view.racing = true
				highway.racing = true
				view.announce(caller.line("start", sim))
				Audio.play("start_gun")
				Audio.sync_music("race", float(sim.cfg.get("music_offset", 0.0))) ## notes ride the music's beat
				Audio.start_crowd()
				_flash("OPENING")
		"race":
			var beat_before := floori(sim.t / float(sim.cfg.beat))
			var half_before := floori(sim.t * 2.0 / float(sim.cfg.beat))
			acc += dt
			while acc >= STEP and mode == "race":
				sim.step(STEP)
				acc -= STEP
				_handle_events()
				if sim.done:
					_finish()
			if mode == "race":
				if floori(sim.t / float(sim.cfg.beat)) > beat_before:
					_music_beat(floori(sim.t / float(sim.cfg.beat)))
				elif floori(sim.t * 2.0 / float(sim.cfg.beat)) > half_before and not Audio.has_music("race"):
					Audio.play("hat")
				var call := caller.update(sim)
				if call != "":
					view.announce(call)
				_check_story_moments()
		"cut":
			cut.update(dt)
	var p := clampf(sim.me.pos / float(sim.cfg.length), 0.0, 1.0)
	var racing := mode == "race" or mode == "cut"
	var in_zone := sim.zone.active(sim) and mode == "race"
	if mode == "race":
		bw.visible = in_zone
		if in_zone:
			(bw.material as ShaderMaterial).set_shader_parameter("accent", Color("#3d7fe0"))
	sfx.crowd = 0.0 if in_zone else (0.06 + 0.24 * p * p + (0.08 if sim.ai.state == "fired" else 0.0)) if racing else 0.04
	if line_timer > 0.0:
		line_timer -= dt
		if line_timer <= 0.0 and mode != "beat" and not dialogue.waiting:
			dialogue.hide()
	if overlay_timer > 0.0:
		overlay_timer -= dt
		if overlay_timer <= 0.0 and mode == "race":
			view.overlay = ""
	hud.refresh(mode == "beat")
	if pad:
		_update_touch_zones()


func _handle_events() -> void:
	var lines: Dictionary = data.race_lines
	for e: Dictionary in sim.events:
		match e.k:
			"stride":
				highway.judge(e.grade)
				Audio.play(e.grade)
				if e.grade != "miss":
					view.spark(e.grade)
				if e.combo in [10, 25, 50, 100]:
					view.pop("%d COMBO!" % e.combo, Color("#ffd23f"), 22)
			"burst":
				_say(lines.burst, 1.0)
				Audio.play("burst")
				view.spurt_start()
				_flash("SPURT!", ["power %d%%" % roundi(float(e.power) * 100.0)])
				view.announce(caller.line("burst", sim))
			"release":
				if e.kind == "perfect":
					Audio.play("release")
					view.release_burst()
					_flash("PERFECT RELEASE", ["half the cost back, full momentum"])
				elif e.kind == "overrun":
					Audio.play("overrun")
					view.pop("OVERRUN", Color("#ff8a80"), 22)
			"gap": Audio.play("gap")
			"habit":
				var habit_lines: Dictionary = data.get("habit_lines", {})
				if habit_lines.has(e.kind):
					view.announce(str(habit_lines[e.kind]))
			"overtake":
				Audio.play("overtake")
				view.pop("OVERTAKE!", Color("#7be07b"), 22)
				var passed: RaceRunner = sim.lanes.front
				view.announce(caller.line("overtake", sim, passed.display_name if passed else ""))
				view.kick_shake(3.0)
			"tired": _say(lines.tired, 2.0)
			"headon":
				view.head_on_t = 1.5
				view.announce(caller.line("headon", sim))
				_say(lines.headon, 1.6)
			"cue":
				_say(lines.cue1, 1.1)
				view.announce(caller.line("fade" if sim.ai.style == "front_fade" else "cue", sim))
				get_tree().create_timer(1.1, false).timeout.connect(func() -> void:
					if mode == "race": _say(lines.cue2, 1.6))
			"notice":
				view.glance = true
				get_tree().create_timer(1.5, false).timeout.connect(func() -> void: view.glance = false)
				_say(lines.notice, 1.6)
				view.announce(caller.line("notice", sim))
			"kick":
				view.announce(caller.line("kick", sim))
				view.kick_shake(5.0)
				_show_panels("fires", func() -> void: _say(lines.get("kick", lines.cue2), 1.8))
			"zone":
				view.pop("THE ZONE", Color("#9fd0ff"), 26)
				Audio.play_music("big_moment")
				_show_panels("zone", func() -> void: _say(["Oguri Cap", "(...Quiet. I can hear my own heartbeat.)"], 2.0))
			"phase": _start_beat(int(e.n))
			"fire":
				mode = "cut"
				dialogue.hide()
				Audio.play("white_lightning")
				Audio.play_music("big_moment")
				view.lightning()
				view.announce(caller.line("fire", sim))
				cut.begin(e)
	sim.events.clear()


func _on_cut_done(safe: bool) -> void:
	_show_panels("fires", func() -> void: _say(data.race_lines.safe if safe else data.race_lines.passed, 2.3))


## Freeze the race and play cutscene panels for a moment, then carry on (then = what to do after).
func _show_panels(moment: String, then: Callable) -> void:
	_fires_shown = _fires_shown or moment == "fires"
	var list := RaceExtras.panels(race_id, moment)
	if list.is_empty():
		if mode != "done":
			_resume()
		then.call()
		return
	var was_done := mode == "done"
	mode = "panel"
	view.overlay = ""
	view.frozen = true
	_play(list, func() -> void:
		bw.hide()
		view.frozen = false
		if was_done:
			mode = "done"
		else:
			_resume()
		then.call())


## March's fast start (her "fires" panels) and the race 1 tutorial prompts.
func _check_story_moments() -> void:
	if sim.lanes.drafting and not _was_drafting and sim.t > _draft_call_at and sim.lanes.front:
		_draft_call_at = sim.t + 12.0
		view.announce(caller.line("draft", sim, sim.lanes.front.display_name))
	_was_drafting = sim.lanes.drafting
	if sim.ai.style == "front_fade" and not _fires_shown and sim.t > 3.0 and sim.ranking()[0] == sim.tam:
		_show_panels("fires", func() -> void: pass)
		return
	var p := tutorial.update(sim) if tutorial else {}
	if p.is_empty():
		return
	if p.pause:
		mode = "tut"
		tut_wait = str(p.wait_for)
		view.overlay = ""
		dialogue.say([p.speaker, p.line], false)
		_dialogue_at_top(true)
		coach.focus(p.focus, p.caption, -1.0, p.demo)
	else:
		coach.toast(p.speaker, p.hint if str(p.hint) != "" else p.line)
		if p.get("urgent", false):
			_flash(p.line)
		if str(p.focus) != "":
			coach.focus(p.focus, "", 2.5)


func _start_beat(n: int) -> void:
	mode = "beat"
	beat_data = data.beats[n - 1]
	_play(beat_data.lines, func() -> void: dialogue.ask(beat_data.question, beat_data.options))


func _on_chosen(key: String) -> void:
	sim.choose(data.choices[key])
	if not pressed:
		sim.release_burst()
	_resume()
	_flash(beat_data.name)


func _finish() -> void:
	mode = "done"
	view.racing = false
	highway.racing = false
	Audio.play("finish")
	Audio.stop_crowd()
	sim.release_burst()
	while sim.finish_order.size() < sim.runners.size() and sim.t < 200.0:
		sim.done = false
		sim.step(1.0 / 30.0)
	sim.done = true
	sim.events.clear()
	dialogue.hide()
	var win := sim.place_of_me() == 1
	view.announce(caller.line("win" if win else "lose", sim))
	Audio.play("win")
	Audio.play_music("victory" if win else "defeat")
	_show_panels("finish_win" if sim.place_of_me() == 1 else "finish_lose", func() -> void: results.show_result(sim, data, race_id))


## On each beat: a soft click (only with no race music file, a generated kick and snare
## instead) and a rising blip while the spurt is held.
func _music_beat(n: int) -> void:
	if Audio.has_music("race"):
		Audio.play("beat")
	else:
		Audio.play("kick")
		if sim.phase >= 2 and n % 2 == 1:
			Audio.play("snare")
	if sim.holding:
		Audio.play("spurt_note")


func _say(line: Array, secs: float) -> void:
	dialogue.say(line, false)
	line_timer = secs


func _flash(text: String, sub: PackedStringArray = []) -> void:
	view.overlay = text
	view.sub_lines = sub
	overlay_timer = 1.1


func _play(lines: Array, done: Callable) -> void:
	_queue = lines.duplicate()
	_queue_done = done
	_next_line()


func _next_line() -> void:
	if _queue.is_empty():
		dialogue.hide()
		if _queue_done.is_valid():
			var d := _queue_done
			_queue_done = Callable()
			d.call()
		return
	var item: Variant = _queue.pop_front()
	if item is Dictionary: ## a cutscene panel: line plus colour or black-and-white look
		bw.visible = item.bw
		(bw.material as ShaderMaterial).set_shader_parameter("accent", item.accent)
		dialogue.say(item.line, true)
	else:
		dialogue.say(item, true)

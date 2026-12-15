extends Control
## First race vs Tamamo. Builds the screen and runs the flow:
## intro talk -> countdown -> Opening (2x speed) -> beat -> Middle -> beat -> Final stretch -> results.

const REACT_LEVELS := [["Never (fixed timing)", 0.0], ["Sometimes (first race)", 0.25], ["Often", 0.5], ["Always (hard)", 1.0]]
const STEP := 1.0 / 60.0

var data: Dictionary
var sim: RaceSim
var mode: String = "intro" ## intro, count, race, beat, cut, done
var acc: float = 0.0
var count: float = 0.0
var pressed: bool = false
var line_timer: float = 0.0
var overlay_timer: float = 0.0
var beat_data: Dictionary = {}
var cut: Dictionary = {}
var _queue: Array = []
var _queue_done: Callable

var view := RaceView.new()
var dialogue := DialogueBox.new()
var hud := RaceHud.new()
var results := RaceResults.new()
var react_pick := OptionButton.new()
var mood := HSlider.new()


func _ready() -> void:
	data = GameState.load_json("res://data/races/%s.json" % GameState.race_id)
	RaceLayout.build(self)
	dialogue.advanced.connect(_next_line)
	dialogue.chosen.connect(_on_chosen)
	hud.burst_down.connect(_down)
	hud.burst_up.connect(_up)
	results.again.connect(start)
	react_pick.item_selected.connect(func(_i: int) -> void: start())
	mood.drag_ended.connect(func(_changed: bool) -> void: start())
	start()


func start() -> void:
	data.tuning.react = REACT_LEVELS[react_pick.selected][1]
	data.tuning.mood = mood.value
	sim = RaceSim.new(data, randi())
	view.sim = sim
	hud.sim = sim
	view.cam = 0.0
	view.frozen = false
	view.glance = false
	view.overlay = ""
	results.hide()
	mode = "intro"
	_play(data.intro, func() -> void:
		mode = "count"
		count = 3.0)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.keycode == KEY_SPACE and not e.echo:
		_down() if e.pressed else _up()


func _down() -> void:
	pressed = true
	if dialogue.waiting:
		dialogue.tap()
	elif mode == "race":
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
				_flash("OPENING")
		"race":
			acc += dt * (2.0 if sim.phase == 0 else 1.0)
			while acc >= STEP and mode == "race":
				sim.step(STEP)
				acc -= STEP
				_handle_events()
				if sim.done:
					_finish()
		"cut":
			_update_cut(dt)
	if line_timer > 0.0:
		line_timer -= dt
		if line_timer <= 0.0 and mode != "beat" and not dialogue.waiting:
			dialogue.hide()
	if overlay_timer > 0.0:
		overlay_timer -= dt
		if overlay_timer <= 0.0 and mode == "race":
			view.overlay = ""
	hud.refresh(mode == "beat")


func _handle_events() -> void:
	var lines: Dictionary = data.race_lines
	for e: Dictionary in sim.events:
		match e.k:
			"burst": _say(lines.burst, 1.2)
			"tired": _say(lines.tired, 2.0)
			"boxed": _say(lines.boxed, 1.2)
			"gap": _say(lines.gap, 1.0)
			"headon":
				view.head_on_t = 1.5
				_say(lines.headon, 1.6)
			"cue":
				_say(lines.cue1, 1.1)
				get_tree().create_timer(1.1).timeout.connect(func() -> void:
					if mode == "race": _say(lines.cue2, 1.6))
			"notice":
				view.glance = true
				get_tree().create_timer(1.5).timeout.connect(func() -> void: view.glance = false)
				_say(lines.notice, 1.6)
			"phase": _start_beat(int(e.n))
			"fire": _start_cut(e)
	sim.events.clear()


func _start_beat(n: int) -> void:
	mode = "beat"
	beat_data = data.beats[n - 1]
	_play(beat_data.lines, func() -> void: dialogue.ask(beat_data.question, beat_data.options))


func _on_chosen(key: String) -> void:
	sim.choose(data.choices[key])
	if not pressed:
		sim.release_burst()
	mode = "race"
	_flash(beat_data.name)


func _start_cut(e: Dictionary) -> void:
	mode = "cut"
	dialogue.hide()
	cut = e.duplicate()
	cut.t = 0.0
	cut.dur = 2.6 + 0.25 * e.passed.size()
	sim.tam.pos = e.from
	view.frozen = true
	view.overlay = "WHITE LIGHTNING"


func _update_cut(dt: float) -> void:
	cut.t += dt
	var k: float = cut.t / cut.dur
	var ease := clampf((k - 0.25) / 0.55, 0.0, 1.0)
	sim.tam.pos = lerpf(cut.from, cut.to, 1.0 - pow(1.0 - ease, 3.0))
	var names: Array = cut.passed
	var shown := clampi(int((k - 0.3) / 0.5 * names.size()) + 1, 0, names.size()) if k > 0.3 else 0
	view.sub_lines = []
	if shown > 0:
		view.sub_lines.append("Passes " + ", ".join(names.slice(0, shown)))
	if k > 0.8:
		view.sub_lines.append("Oguri is out of her reach!" if cut.safe else "She flashed past Oguri. Burst at half power.")
	if k >= 1.0:
		sim.tam.pos = cut.to
		view.frozen = false
		view.overlay = ""
		view.sub_lines = []
		mode = "race"
		_say(data.race_lines.safe if cut.safe else data.race_lines.passed, 2.3)


func _finish() -> void:
	mode = "done"
	sim.release_burst()
	while sim.finish_order.size() < sim.runners.size() and sim.t < 200.0:
		sim.done = false
		sim.step(1.0 / 30.0)
	sim.done = true
	sim.events.clear()
	dialogue.hide()
	results.show_result(sim, data)


func _say(line: Array, secs: float) -> void:
	dialogue.say(line, false)
	line_timer = secs


func _flash(text: String) -> void:
	view.overlay = text
	view.sub_lines = []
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
	dialogue.say(_queue.pop_front(), true)

extends Node
## Frame-rate probe (only when the game starts with --perf-race): plays the Tamamo race on its
## own (on-beat taps, spurt, release) and prints the frame rate once a second with what is on
## screen (SPURT held, White Lightning cutscene, ...). Used to check the web build.

var _t := 0.0
var _frames := 0
var _worst := 0.0
var _tags := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.go_to("race:first_race_tamamo")


func _process(dt: float) -> void:
	_t += dt
	_frames += 1
	_worst = maxf(_worst, dt)
	var s := get_tree().current_scene
	if s != null and s.get("sim") != null:
		_drive(s)
	if _t >= 1.0:
		var tag := ",".join(_tags.keys())
		print("PERF fps=%d worst_ms=%d %s" % [_frames, roundi(_worst * 1000.0), tag])
		_t = 0.0
		_frames = 0
		_worst = 0.0
		_tags.clear()


func _drive(s: Node) -> void:
	var sim: RaceSim = s.sim
	var d: Node = s.dialogue
	if s.mode == "tut" or (d.waiting and Engine.get_process_frames() % 20 == 0):
		s._stride()
	elif s.mode == "beat" and Engine.get_process_frames() % 30 == 0:
		s._on_chosen(s.data.choices.keys()[0])
	elif s.mode == "race":
		for n: Dictionary in sim.stride.notes:
			if n.hit == "" and absf(float(n.t) - sim.t) < 0.02:
				s._stride()
				break
		if not sim.burst_used and sim.me.pos > float(sim.cfg.tamamo.fire_at) - 160.0:
			s._down()
		if sim.holding and sim.held > 5.2:
			s._up()
	_tags[s.mode] = true
	if sim.holding:
		_tags["spurt"] = true
	if s.view.punch > 0.02:
		_tags["punch"] = true
	if s.view.sparks.size() > 6:
		_tags["sparks"] = true
	if s.results.visible:
		print("PERF done")
		set_process(false)

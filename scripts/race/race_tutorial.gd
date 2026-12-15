class_name RaceTutorial
extends RefCounted
## Coaching prompts from data/races/tutorial.json ("races": {race id: [prompts]}), one mechanic
## per race: race 1 teaches rhythm and the spurt, race 2 lanes. A prompt fires once, on a distance
## ({"at": metres}) or a race moment ({"event": name}). On a first run the full prompt shows; a
## "pause" prompt freezes the race until the player does "wait_for" (stride, spurt or lane), with
## "focus" (ring, spurt, lanes, stride, stamina, gauge, place) highlighted on screen. Later runs
## only get the short recap. {stride} {spurt} {lanes} become the right button names.
## Moments: race_start, combo_3, first_miss, march_leads, draft_on, blocked, gap_flash,
## stamina_low, spurt_ready, in_window, spurt_ended.

var prompts: Array = []
var veteran: bool = false
var _done: Dictionary = {}
var _quiet_until: float = 0.0
var _quiet: float = 4.0 ## seconds between prompts, so there is time to read


func _init(race_id: String, runs_done: int) -> void:
	var t := RaceExtras._json("res://data/races/tutorial.json")
	if t.has("races"):
		prompts = t.races.get(race_id, [])
	elif t.get("race", "") == race_id:
		prompts = t.get("prompts", [])
	_quiet = float(t.get("quiet_secs", 4.0))
	veteran = runs_done > 0 and t.get("first_run_only", true)


func active() -> bool:
	return not prompts.is_empty()


## The next prompt due now, or {} . Returned prompt: {speaker, line, hint, pause}.
func update(sim: RaceSim) -> Dictionary:
	if prompts.is_empty():
		return {}
	var moments := _moments(sim)
	for p: Dictionary in prompts:
		if _done.has(p.id):
			continue
		if sim.t < _quiet_until and not p.get("urgent", false):
			continue
		var trig: Dictionary = p.trigger
		var due: bool = moments.has(trig.get("event", "-")) or (trig.has("at") and sim.me.pos >= float(trig.at))
		if not due:
			continue
		_done[p.id] = true
		if veteran and str(p.get("recap", "")) == "":
			continue
		_quiet_until = sim.t + _quiet
		if veteran:
			return {"speaker": p.speaker, "line": _fill(p.recap), "hint": "", "pause": false, "focus": ""}
		return {"speaker": p.speaker, "line": _fill(p.line), "hint": _fill(p.get("hint", "")),
			"pause": p.get("pause", false), "focus": p.get("focus", ""), "wait_for": p.get("wait_for", "stride"),
			"demo": p.get("demo", ""), "caption": _fill(p.get("caption", "")), "urgent": p.get("urgent", false)}
	return {}


func _moments(sim: RaceSim) -> Array:
	var m: Array = []
	if sim.t > 0.0:
		m.append("race_start")
	if sim.stride.combo >= 3:
		m.append("combo_3")
	if int(sim.stride.stats.get("miss", 0)) > 0:
		m.append("first_miss")
	if sim.holding and sim.held >= float(sim.cfg.get("sweet", [4.5, 6.0])[0]):
		m.append("in_window")
	if sim.t > 3.0 and sim.ranking()[0] == sim.tam:
		m.append("march_leads")
	if sim.lanes.drafting:
		m.append("draft_on")
	if sim.lanes.blocked:
		m.append("blocked")
	if sim.t < sim.lanes.gap_until:
		m.append("gap_flash")
	if sim.stamina < float(sim.cfg.low_at):
		m.append("stamina_low")
	if not sim.burst_used and sim.me.pos >= float(sim.cfg.tamamo.fire_at) - 100.0:
		m.append("spurt_ready")
	if sim.burst_used and not sim.holding:
		m.append("spurt_ended")
	return m


## Button names for the device in use (the Controls autoload; plain text in headless checks).
static func _fill(text: String) -> String:
	var c: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Controls")
	return c.call("fill", text) if c else text

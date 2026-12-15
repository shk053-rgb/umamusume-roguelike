class_name RaceTutorial
extends RefCounted
## Race 1 coaching prompts from data/races/tutorial.json. A prompt fires once, on a distance
## ({"at": metres}) or a race moment ({"event": name}). On a first run the full line shows
## (the first STRIDE prompt pauses the race until you tap); after that only the short recap.
## Moments it watches for: race_start, combo_3, march_leads, draft_on, blocked, gap_flash,
## stamina_low, spurt_ready, spurt_ended.

var prompts: Array = []
var veteran: bool = false
var _done: Dictionary = {}
var _quiet_until: float = 0.0


func _init(race_id: String, runs_done: int) -> void:
	var t := RaceExtras._json("res://data/races/tutorial.json")
	if t.get("race", "") != race_id:
		return
	prompts = t.get("prompts", [])
	veteran = runs_done > 0 and t.get("first_run_only", true)


func active() -> bool:
	return not prompts.is_empty()


## The next prompt due now, or {} . Returned prompt: {speaker, line, hint, pause}.
func update(sim: RaceSim) -> Dictionary:
	if prompts.is_empty() or sim.t < _quiet_until:
		return {}
	var moments := _moments(sim)
	for p: Dictionary in prompts:
		if _done.has(p.id):
			continue
		var trig: Dictionary = p.trigger
		var due: bool = moments.has(trig.get("event", "-")) or (trig.has("at") and sim.me.pos >= float(trig.at))
		if not due:
			continue
		_done[p.id] = true
		if veteran and str(p.get("recap", "")) == "":
			continue
		_quiet_until = sim.t + 2.5
		if veteran:
			return {"speaker": p.speaker, "line": p.recap, "hint": "", "pause": false}
		return {"speaker": p.speaker, "line": p.line, "hint": p.get("hint", ""), "pause": p.get("pause", false)}
	return {}


func _moments(sim: RaceSim) -> Array:
	var m: Array = []
	if sim.t > 0.0:
		m.append("race_start")
	if sim.stride.combo >= 3:
		m.append("combo_3")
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

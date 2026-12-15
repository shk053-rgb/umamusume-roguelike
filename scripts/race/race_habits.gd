class_name RaceHabits
extends RefCounted
## Light habits for named rivals, set per runner in the race JSON: "habit": {"kind": ...}.
## - "pressure" (Michelle My Baby): runs hard; close beside or behind Oguri she makes her
##   burn extra stamina ("drain" per second within "gap" m and 1 lane).
## - "rattle" (Obey Your Master): sits mid-pack near Tamamo; time spent close to her
##   before she strikes makes her White Lightning a little slower ("slow" m/s at most).
## - "marker" (Tony Bianca): holds the lane beside Tamamo, level with her, walling off
##   that side until Tamamo strikes.

var rattle: float = 0.0 ## 0..1, how unsettled Tamamo is
var pressured: bool = false ## Oguri is under pressure this step
var _called: Dictionary = {} ## habit kinds already announced


## Extra speed rule for a runner with a habit. v = her normal speed.
func speed(sim: RaceSim, u: RaceRunner, v: float) -> float:
	var h: Dictionary = u.habit
	if h.get("kind", "") == "marker" and sim.ai.state != "fired":
		var want := sim.tam.pos + float(h.get("ahead", 1.0))
		return clampf(sim.tam.v + (want - u.pos) * 0.6, v - 1.0, v + 1.5)
	return v


## True if this runner steers herself (no random lane drifting).
func steers(u: RaceRunner) -> bool:
	return u.habit.get("kind", "") == "marker"


func update(sim: RaceSim, dt: float) -> void:
	pressured = false
	for u in sim.runners:
		var h: Dictionary = u.habit
		match h.get("kind", ""):
			"pressure":
				var d := u.pos - sim.me.pos
				if d > -float(h.gap) and d < 1.5 and absf(u.lane - sim.me.lane) <= 1.1 and not sim.tired:
					pressured = true
					sim.stamina -= float(h.drain) * dt
					_call(sim, "pressure", u)
			"rattle":
				if sim.ai.state != "fired" and absf(u.pos - sim.tam.pos) < float(h.gap) and absf(u.lane - sim.tam.lane) <= 1.5:
					rattle = minf(1.0, rattle + dt / float(h.get("secs", 12.0)))
					if rattle > 0.3:
						_call(sim, "rattle", u)
			"marker":
				if sim.ai.state != "fired":
					var side := 1.0 if sim.me.lane >= sim.tam.lane else -1.0
					u.target_lane = clampf(roundf(sim.tam.lane) + side, 0.0, float(sim.cfg.lanes) - 1.0)
					u.lane = move_toward(u.lane, u.target_lane, dt / 0.8)
					if absf(u.pos - sim.me.pos) < 12.0:
						_call(sim, "marker", u)


## How much slower Tamamo's strike is because she was rattled.
func tam_slow(sim: RaceSim) -> float:
	for u in sim.runners:
		if u.habit.get("kind", "") == "rattle":
			return rattle * float(u.habit.slow)
	return 0.0


func _call(sim: RaceSim, kind: String, u: RaceRunner) -> void:
	if not _called.has(kind):
		_called[kind] = true
		sim.events.append({"k": "habit", "kind": kind, "who": u.display_name})

class_name RaceHabits
extends RefCounted
## Light habits for named rivals, set per runner in the race JSON: "habit": {"kind": ...}
## or a list of them. Kinds:
## - "pressure" (Michelle My Baby): close beside or behind Oguri she makes her burn extra
##   stamina ("drain" per second within "gap" m and 1 lane).
## - "rattle" (Obey Your Master): time spent near Tamamo before she strikes makes her White
##   Lightning a little slower ("slow" m/s at most, full after "secs").
## - "surge" (Obey Your Master): "add" m/s once she has "to_go" metres left.
## - "break_fade" (Tony Bianca): at "at" (share of the race) she breaks from the pack, "add" m/s
##   for "secs", then fades by "fade" m/s per second down to "floor". With chance "fracture"
##   she breaks down instead (drops to "hurt" m/s), a drama beat.
## - "marker": holds the lane beside Tamamo, level with her, until Tamamo strikes.
## Oguri's story beat lives in tuning "late_surge" {to_go, add}: a late kick in the last
## metres when the Zone has not fired (the Japan Cup's comeback to third).
## Each kind gets one announcer line from the race's "habit_lines" (race_screen.gd).

var rattle: float = 0.0 ## 0..1, how unsettled Tamamo is
var _called: Dictionary = {} ## habit kinds already announced
var _state: Dictionary = {} ## runner id -> {"t0": break time, "hurt": bool} (break_fade)


static func of(u: RaceRunner) -> Array:
	return u.habit if u.habit is Array else ([] if (u.habit as Dictionary).is_empty() else [u.habit])


## Extra speed rule for a runner with habits. v = her normal speed.
func speed(sim: RaceSim, u: RaceRunner, v: float) -> float:
	for h: Dictionary in of(u):
		match h.get("kind", ""):
			"marker":
				if sim.ai.state != "fired":
					var want := sim.tam.pos + float(h.get("ahead", 1.0))
					v = clampf(sim.tam.v + (want - u.pos) * 0.6, v - 1.0, v + 1.5)
			"surge":
				if float(sim.cfg.length) - u.pos <= float(h.to_go):
					_call(sim, "surge", u)
					v += float(h.add)
			"break_fade":
				v = _break_fade(sim, u, h, v)
	return v


func _break_fade(sim: RaceSim, u: RaceRunner, h: Dictionary, v: float) -> float:
	var st: Dictionary = _state.get(u.id, {})
	if st.is_empty():
		if u.pos >= float(sim.cfg.length) * float(h.at):
			_state[u.id] = {"t0": sim.t, "hurt": sim.rng.randf() < float(h.get("fracture", 0.0))}
			_call(sim, "break", u)
		return v
	var dt := sim.t - float(st.t0)
	if dt < float(h.secs):
		return v + float(h.add)
	if st.hurt:
		_call(sim, "fracture", u)
		return float(h.get("hurt", 12.0))
	return maxf(float(h.floor), v - float(h.fade) * (dt - float(h.secs)))


## Oguri's late kick (tuning "late_surge"), only if the Zone has not fired this race.
func oguri_bonus(sim: RaceSim) -> float:
	var ls: Dictionary = sim.cfg.get("late_surge", {})
	if ls.is_empty() or sim.zone.used or sim.tired or float(sim.cfg.length) - sim.me.pos > float(ls.to_go):
		return 0.0
	_call(sim, "late_surge", sim.me)
	return float(ls.add)


## True if this runner steers herself (no random lane drifting).
func steers(u: RaceRunner) -> bool:
	return of(u).any(func(h: Dictionary) -> bool: return h.get("kind", "") == "marker")


func update(sim: RaceSim, dt: float) -> void:
	for u in sim.runners:
		for h: Dictionary in of(u):
			match h.get("kind", ""):
				"pressure":
					var d := u.pos - sim.me.pos
					if d > -float(h.gap) and d < 1.5 and absf(u.lane - sim.me.lane) <= 1.1 and not sim.tired:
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
		for h: Dictionary in of(u):
			if h.get("kind", "") == "rattle":
				return rattle * float(h.slow)
	return 0.0


func _call(sim: RaceSim, kind: String, u: RaceRunner) -> void:
	if not _called.has(kind):
		_called[kind] = true
		sim.events.append({"k": "habit", "kind": kind, "who": u.display_name})

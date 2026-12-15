class_name RaceLanes
extends RefCounted
## Where Oguri runs, and the two rules that come with it (numbers in the race JSON):
## - Boxed in: on the inside rail, runners right ahead can block her. Her burst is weak
##   until she finds a gap and slides out.
## - Head-on: Tamamo never loses side by side. If Oguri runs level with her (not wide),
##   Tamamo gets a short speed boost and a stronger finish.
## Running wide avoids both but costs a little speed.

var mode: String = "middle" ## inside, middle or outside
var box_risk: bool = false ## Rolled when Oguri picks the inside; not every race gets boxed.
var boxed: bool = false
var box_t: float = 0.0
var level_t: float = 0.0
var head_on_cd: float = 0.0
var tam_boost_until: float = -1.0
var tam_resolve: int = 0


func set_lane(sim: RaceSim, lane: String) -> void:
	mode = lane
	sim.me.lane = float(sim.data_lanes.get(lane, 3.0))
	if lane == "inside":
		box_risk = sim.rng.randf() < float(sim.cfg.box.chance)


func update(sim: RaceSim, dt: float) -> void:
	var b: Dictionary = sim.cfg.box
	boxed = false
	if mode == "inside" and box_risk:
		for u in sim.runners:
			if not u.filler.is_empty() and u.lane < 3.0 and u.pos > sim.me.pos and u.pos - sim.me.pos < float(b.ahead):
				boxed = true
	if boxed and sim.holding:
		if box_t == 0.0:
			sim.events.append({"k": "boxed"})
		box_t += dt
		if box_t >= float(b.escape):
			set_lane(sim, "middle")
			boxed = false
			sim.events.append({"k": "gap"})
	var h: Dictionary = sim.cfg.head_on
	if sim.phase >= 1 and mode != "outside" and absf(sim.me.pos - sim.tam.pos) < float(h.gap):
		level_t += dt
	else:
		level_t = 0.0
	if level_t >= float(h.secs) and sim.t >= head_on_cd:
		tam_boost_until = sim.t + float(h.boost_secs)
		tam_resolve = mini(int(h.max_stacks), tam_resolve + 1)
		head_on_cd = sim.t + float(h.cooldown)
		level_t = 0.0
		sim.events.append({"k": "headon"})


## Multiplies Oguri's burst power.
func burst_factor(sim: RaceSim) -> float:
	return float(sim.cfg.box.power) if boxed else 1.0


## Speed Oguri loses for running the long way round.
func wide_cost(sim: RaceSim) -> float:
	return float(sim.cfg.wide_cost) if mode == "outside" else 0.0


## Extra speed for Tamamo from head-on fights (short boost, plus lasting resolve after she fires).
func tamamo_bonus(sim: RaceSim, fired: bool) -> float:
	var v := float(sim.cfg.head_on.boost) if sim.t < tam_boost_until else 0.0
	if fired:
		v += tam_resolve * float(sim.cfg.head_on.resolve)
	return v

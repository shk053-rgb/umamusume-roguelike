class_name RaceLanes
extends RefCounted
## Lanes and traffic (numbers in the race JSON):
## - Drafting: tucked a few metres behind a runner in your lane, you burn less stamina
##   and get a small pull.
## - Blocked: right on her heels, you can't go faster than her.
## - Gap: while stuck behind someone, a free lane beside you flashes. Take it quickly
##   for a momentum kick (an overtake).
## - Head-on: Tamamo never loses side by side. Run level with her and she gets a short
##   boost and a stronger finish.
## - Running wide (outside lane 4) costs a little speed.

var target: float = 3.0 ## Lane Oguri is moving to.
var drafting: bool = false
var blocked: bool = false
var front: RaceRunner = null ## Runner just ahead in Oguri's lane, if close.
var gap_dir: int = 0
var gap_until: float = -1.0
var level_t: float = 0.0
var head_on_cd: float = 0.0
var tam_boost_until: float = -1.0
var tam_resolve: int = 0


func move(sim: RaceSim, dir: int) -> void:
	var to := clampf(roundf(target) + dir, 0.0, float(sim.cfg.lanes) - 1.0)
	if to == target:
		return
	if gap_dir == dir and sim.t < gap_until:
		sim.stride.mom = minf(1.0, sim.stride.mom + float(sim.cfg.overtake_gain))
		sim.stride.stats.overtakes += 1
		sim.events.append({"k": "overtake"})
		gap_until = -1.0
	target = to


func update(sim: RaceSim, dt: float) -> void:
	var c := sim.cfg
	var me := sim.me
	me.lane = move_toward(me.lane, target, dt / float(c.lane_time))
	for u in sim.runners:
		if not u.filler.is_empty() and not sim.habits.steers(u):
			_drift(sim, u, dt)
	front = ahead(sim, me, me.lane, float(c.draft.max))
	var gap := front.pos - me.pos if front else 99.0
	drafting = front != null and gap >= float(c.draft.min) and not sim.holding
	blocked = front != null and gap < float(c.block)
	if drafting:
		sim.stride.stats.drafted += dt
	if blocked:
		sim.stride.stats.blocked += dt
	if front and gap < 4.0 and sim.t > gap_until + 0.5:
		for d: int in [-1, 1]:
			if lane_free(sim, roundf(me.lane) + d, -1.5, 5.0):
				gap_dir = d
				gap_until = sim.t + float(c.overtake_window)
				sim.events.append({"k": "gap", "dir": d})
				break
	_head_on(sim, dt)


## Background runners drift a lane now and then, opening and closing gaps.
## They never take Tamamo's lane (4) or cut right across Oguri's nose.
func _drift(sim: RaceSim, u: RaceRunner, dt: float) -> void:
	if sim.t > u.next_move:
		u.next_move = sim.t + 5.0 + sim.rng.randf() * 7.0
		var to := u.target_lane + (-1.0 if sim.rng.randf() < 0.5 else 1.0)
		var cuts_off := absf(sim.me.lane - to) < 0.7 and u.pos > sim.me.pos and u.pos - sim.me.pos < 6.0
		var crowded := false
		for o in sim.runners:
			if o != u and absf(o.lane - to) < 0.7 and absf(o.pos - u.pos) < 3.0:
				crowded = true
		if to >= 0.0 and to < float(sim.cfg.lanes) and to != 4.0 and not cuts_off and not crowded:
			u.target_lane = to
	u.lane = move_toward(u.lane, u.target_lane, dt / 0.8)


func _head_on(sim: RaceSim, dt: float) -> void:
	if sim.ai.style != "lightning":
		return
	var h: Dictionary = sim.cfg.head_on
	var level := absf(sim.me.lane - sim.tam.lane) <= float(h.lanes) and absf(sim.me.pos - sim.tam.pos) < float(h.gap)
	level_t = level_t + dt if sim.phase >= 1 and level else 0.0
	if level_t >= float(h.secs) and sim.t >= head_on_cd:
		tam_boost_until = sim.t + float(h.boost_secs)
		tam_resolve = mini(int(h.max_stacks), tam_resolve + 1)
		head_on_cd = sim.t + float(h.cooldown)
		level_t = 0.0
		sim.events.append({"k": "headon"})


## Nearest runner ahead of u in a lane, within max_gap metres.
func ahead(sim: RaceSim, u: RaceRunner, lane: float, max_gap: float) -> RaceRunner:
	var best: RaceRunner = null
	for o in sim.runners:
		if o != u and absf(o.lane - lane) < 0.6 and o.pos > u.pos and o.pos - u.pos < max_gap:
			if best == null or o.pos < best.pos:
				best = o
	return best


## True if nobody is in that lane between from and to metres from Oguri.
func lane_free(sim: RaceSim, lane: float, from: float, to: float) -> bool:
	if lane < 0.0 or lane >= float(sim.cfg.lanes):
		return false
	for o in sim.runners:
		if o != sim.me and absf(o.lane - lane) < 0.7 and o.pos > sim.me.pos + from and o.pos < sim.me.pos + to:
			return false
	return true


## Speed Oguri loses for running the long way round.
func wide_cost(sim: RaceSim) -> float:
	return maxf(0.0, sim.me.lane - 4.0) * float(sim.cfg.wide_cost)


## Extra speed for Tamamo from head-on fights (short boost, plus lasting resolve after she fires).
func tamamo_bonus(sim: RaceSim, fired: bool) -> float:
	var v := float(sim.cfg.head_on.boost) if sim.t < tam_boost_until else 0.0
	if fired:
		v += tam_resolve * float(sim.cfg.head_on.resolve)
	return v

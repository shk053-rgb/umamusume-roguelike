class_name RaceSim
extends RefCounted
## Race rules: Oguri's stamina, momentum (RaceStride), lanes (RaceLanes), the one-time
## spurt, and the story-beat phases. Tamamo's decisions live in TamamoAI.
## All numbers come from the race JSON "tuning".

var cfg: Dictionary
var stride := RaceStride.new()
var lanes := RaceLanes.new()
var zone := RaceZone.new()
var habits := RaceHabits.new()
var rng := RandomNumberGenerator.new()
var runners: Array[RaceRunner] = []
var me: RaceRunner
var tam: RaceRunner
var ai: TamamoAI
var t: float = 0.0
var done: bool = false
var stamina: float = 100.0
var debt: float = 0.0 ## Stamina the spurt still owes; paid back after release.
var holding: bool = false
var burst_used: bool = false
var burst_t: float = -1.0
var held: float = 0.0
var kick_until: float = -1.0 ## a PERFECT RELEASE gives a short speed kick (tuning "sweet_kick")
var burst_gauge: float = 0.0 ## spurt gauge when SPURT was pressed
var release: String = "" ## "", "perfect", "early", "late", "overrun"
var tired: bool = false
var rattled: bool = false ## Tamamo flashed past: spurt works at reduced power.
var shaken_until: float = -1.0
var phase: int = 0
var power_bonus: float = 0.0
var tap_offset: float = 0.0 ## seconds the player usually taps late (calibration); taps are judged that much earlier
var finish_order: Array[RaceRunner] = []
var events: Array[Dictionary] = [] ## Things the screen should react to (lines, sounds, cutscene...).


func _init(data: Dictionary, seed_value: int) -> void:
	cfg = data.tuning
	rng.seed = seed_value
	stride.mom = float(cfg.get("start_mom", 0.3))
	stride.setup(cfg)
	stamina = float(cfg.get("start_stamina", 100.0))
	for d: Dictionary in data.runners:
		var r := RaceRunner.from_data(d)
		r.wobble = rng.randf() * 6.0
		r.offset = (rng.randf() * 2.0 - 1.0) * 0.25
		if not r.filler.is_empty():
			r.pos = rng.randf() * 3.0
			r.next_move = 4.0 + rng.randf() * 6.0
		runners.append(r)
		if d.get("player", false):
			me = r
			lanes.target = r.lane
		if d.get("rival", false):
			tam = r
	ai = TamamoAI.new(self)


## Player taps STRIDE. Returns the grade ("" if ignored).
func tap_stride() -> String:
	if done or tired:
		return ""
	var g := stride.tap(cfg, t - tap_offset)
	if g != "":
		events.append({"k": "stride", "grade": g, "combo": stride.combo, "tapped": true})
	return g


func move_lane(dir: int) -> void:
	if not done:
		lanes.move(self, dir)


func press_burst() -> void:
	if burst_used or tired or done:
		return
	holding = true
	burst_used = true
	burst_t = t
	burst_gauge = stride.gauge
	stride.gauge = 0.0
	events.append({"k": "burst", "power": spurt_power()})


## Let go of SPURT. Inside the gold window (tuning "sweet", seconds held) it is a PERFECT
## RELEASE: part of the cost back and full momentum. auto = held to the limit (overrun).
func release_burst(auto: bool = false) -> void:
	if not holding:
		return
	holding = false
	var sweet: Array = cfg.get("sweet", [4.5, 6.0])
	if not auto and held >= float(sweet[0]) and held <= float(sweet[1]):
		debt *= 1.0 - float(cfg.get("sweet_refund", 0.5))
		stride.mom = maxf(stride.mom, float(cfg.get("sweet_mom", 1.0)))
		stride.stats.release += 1
		release = "perfect"
		kick_until = t + float(cfg.get("sweet_kick", {}).get("secs", 0.0))
	else:
		release = "overrun" if auto else ("early" if held < float(sweet[0]) else "late")
		if auto:
			var o: Dictionary = cfg.get("overrun", {"debt": 8.0, "mom": 0.2})
			debt += float(o.debt)
			stride.mom = float(o.mom)
	events.append({"k": "release", "kind": release})


## Spurt strength from the gauge when it was pressed: min_power..1.
func spurt_power() -> float:
	var mp := float(RaceStride.gauge_cfg(cfg).min_power)
	return mp + (1.0 - mp) * burst_gauge / 100.0


## Apply a story-beat choice (effects are listed under "choices" in the JSON).
func choose(effects: Dictionary) -> void:
	stamina = minf(float(cfg.get("start_stamina", 100.0)), stamina + float(effects.get("stamina", 0.0)))
	me.pos += float(effects.get("distance", 0.0))
	if effects.has("momentum"):
		stride.mom = float(effects.momentum)
	ai.cue_bonus += float(effects.get("cue_bonus", 0.0))
	power_bonus += float(effects.get("power_bonus", 0.0))


func step(dt: float) -> void:
	if done:
		return
	t += dt
	stride.decay(cfg, dt)
	stride.add_notes(cfg, t, phase)
	for i in stride.expire(cfg, t, tired):
		events.append({"k": "stride", "grade": "miss", "combo": 0, "tapped": false})
	lanes.update(self, dt)
	habits.update(self, dt)
	zone.update(self)
	_update_stamina(dt)
	for u in runners:
		u.v = speed_of(u) - float(uphill(u.pos).get("slow", 0.0))
		if u == me: ## the hill: a tired Oguri climbs slower (uphill "low_slow" at 0 stamina)
			u.v -= float(uphill(u.pos).get("low_slow", 0.0)) * (1.0 - stamina / float(cfg.get("start_stamina", 100.0)))
		if u == me and lanes.blocked:
			u.v = minf(u.v, lanes.front.v + 0.4)
		u.pos += u.v * dt
	var phases: Array = cfg.phases
	if phase < phases.size() and me.pos >= float(phases[phase]):
		phase += 1
		events.append({"k": "phase", "n": phase})
	ai.update(self)
	for u in runners:
		if u.fin < 0.0 and u.pos >= float(cfg.length):
			u.fin = t
			finish_order.append(u)
	_check_stop()
	if me.fin >= 0.0 and tam.fin >= 0.0:
		done = true


## Mini-races (tuning "stop_when_ahead": from, gap): the rival stops the race once Oguri is
## "gap" metres in front after "from" metres. Everyone is given a finish time from where they are.
func _check_stop() -> void:
	var s: Dictionary = cfg.get("stop_when_ahead", {})
	if s.is_empty() or done or me.pos < float(s.from) or me.pos - tam.pos < float(s.gap):
		return
	for u in ranking():
		if u.fin < 0.0:
			u.fin = t + (me.pos - u.pos) / maxf(1.0, u.v)
			finish_order.append(u)
	events.append({"k": "stopped"})
	done = true


func speed_of(u: RaceRunner) -> float:
	if u == me:
		return _my_speed()
	if u == tam:
		return ai.speed(self)
	var f := u.filler
	var v: float = f.v0 if u.pos / float(cfg.length) < float(f.at) else f.v1
	return habits.speed(self, u, v + u.offset + sin(t * 0.5 + u.wobble) * 0.25)


func _my_speed() -> float:
	if tired:
		return cfg.tired_v
	var k := minf(1.0, stamina / float(cfg.low_at))
	## mom_curve below 1 makes low momentum count for more (a softer floor for beginners)
	var top: float = float(cfg.base) + pow(stride.mom, float(cfg.get("mom_curve", 1.0))) * float(cfg.mom_max)
	var v: float = cfg.tired_v + (top - float(cfg.tired_v)) * k
	if holding:
		var power: float = float(cfg.rattled_power) if rattled else 1.0
		var ramp := minf(1.0, (t - burst_t) / float(cfg.get("spurt_ramp", 0.4)))
		## past the gold window the spurt fades out (tuning "late_fade", seconds), so letting go
		## in the window always beats holding on
		var sweet: Array = cfg.get("sweet", [4.5, 6.0])
		var fade := clampf(1.0 - (held - float(sweet[1])) / float(cfg.get("late_fade", 0.8)), 0.0, 1.0)
		v += float(cfg.burst_add) * (1.0 + power_bonus) * power * spurt_power() * ramp * fade
	if t < kick_until:
		var kick: Dictionary = cfg.sweet_kick
		v += float(kick.add) * (kick_until - t) / float(kick.secs)
	if lanes.drafting:
		v += float(cfg.draft.speed)
	v += zone.bonus(self)
	v += catch_up() + habits.oguri_bonus(self)
	if t < shaken_until:
		v -= float(cfg.shake_slow)
	return v - lanes.wide_cost(self)


func _update_stamina(dt: float) -> void:
	if holding:
		held += dt
		debt += float(cfg.debt_rate) * dt
		if held >= float(cfg.max_hold):
			release_burst(true)
	var drain: float = float(cfg.drain) + stride.mom * float(cfg.mom_drain)
	drain += float(uphill(me.pos).get("drain", 0.0))
	var loss := drain * (float(cfg.draft.save) if lanes.drafting else 1.0) * dt
	if not holding and debt > 0.0:
		var pay := minf(debt, float(cfg.pay_rate) * dt)
		debt -= pay
		loss += pay
	if tired or zone.active(self):
		return
	stamina -= loss
	if stamina <= 0.0:
		stamina = 0.0
		debt = 0.0
		tired = true
		holding = false
		events.append({"k": "tired"})


## Beginner safety net (tuning "catch_up": from, per_m, max): a little extra speed while
## Oguri is more than "from" metres behind the rival, growing per metre up to "max" m/s.
func catch_up() -> float:
	var c: Dictionary = cfg.get("catch_up", {})
	if c.is_empty():
		return 0.0
	var behind := tam.pos - me.pos - float(c.from)
	return clampf(behind * float(c.per_m), 0.0, float(c.max))


## The uphill stretch (tuning "uphill": from, to, slow, drain, low_slow) if pos is on it, else {}.
func uphill(pos: float) -> Dictionary:
	var h: Dictionary = cfg.get("uphill", {})
	return h if not h.is_empty() and pos >= float(h.from) and pos < float(h.to) else {}


## Runners sorted front to back.
func ranking() -> Array[RaceRunner]:
	var r := runners.duplicate()
	r.sort_custom(func(a: RaceRunner, b: RaceRunner) -> bool: return a.pos > b.pos)
	return r


func place_of(u: RaceRunner) -> int:
	if u.fin >= 0.0:
		return finish_order.find(u) + 1
	return ranking().find(u) + 1


func place_of_me() -> int:
	return place_of(me)


## How the player used the spurt. Picks Oguri's after-race comment.
func burst_report() -> String:
	if not burst_used:
		return "never"
	if tired:
		return "gassed"
	if ai.fired_t >= 0.0 and burst_t >= ai.fired_t:
		return "late"
	if ai.fired_t >= 0.0 and ai.fired_t - burst_t > 10.0:
		return "early"
	if held < 3.5:
		return "short"
	if rattled:
		return "rattled"
	return "good"

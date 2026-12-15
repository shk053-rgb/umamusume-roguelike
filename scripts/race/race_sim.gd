class_name RaceSim
extends RefCounted
## Race rules: Oguri's stamina and burst, the pack, and the story-beat phases.
## Tamamo's decisions live in TamamoAI. All numbers come from the race JSON.

var cfg: Dictionary
var data_lanes: Dictionary = {} ## Lane name -> drawing row, from the race JSON.
var lanes := RaceLanes.new()
var rng := RandomNumberGenerator.new()
var runners: Array[RaceRunner] = []
var me: RaceRunner
var tam: RaceRunner
var ai: TamamoAI
var t: float = 0.0
var done: bool = false
var stamina: float = 100.0
var debt: float = 0.0 ## Stamina the burst still owes; paid back after release.
var holding: bool = false
var burst_used: bool = false
var burst_t: float = -1.0
var held: float = 0.0
var tired: bool = false
var rattled: bool = false ## Tamamo flashed past: burst works at reduced power.
var shaken_until: float = -1.0
var phase: int = 0
var power_bonus: float = 0.0
var finish_order: Array[RaceRunner] = []
var events: Array[Dictionary] = [] ## Things the screen should react to (lines, cutscene...).


func _init(data: Dictionary, seed_value: int) -> void:
	cfg = data.tuning
	data_lanes = data.get("lanes", {})
	rng.seed = seed_value
	for d: Dictionary in data.runners:
		var r := RaceRunner.from_data(d)
		r.wobble = rng.randf() * 6.0
		r.offset = (rng.randf() * 2.0 - 1.0) * 0.3
		runners.append(r)
		if d.get("player", false):
			me = r
		if d.get("rival", false):
			tam = r
	ai = TamamoAI.new(self)


func press_burst() -> void:
	if burst_used or tired or done:
		return
	holding = true
	burst_used = true
	burst_t = t
	events.append({"k": "burst"})


func release_burst() -> void:
	if holding:
		holding = false


## Apply a story-beat choice (effects are listed under "choices" in the JSON).
func choose(effects: Dictionary) -> void:
	stamina = minf(100.0, stamina + float(effects.get("stamina", 0.0)))
	me.pos += float(effects.get("distance", 0.0))
	ai.cue_bonus += float(effects.get("cue_bonus", 0.0))
	power_bonus += float(effects.get("power_bonus", 0.0))
	if effects.has("lane"):
		lanes.set_lane(self, effects.lane)


func step(dt: float) -> void:
	if done:
		return
	t += dt
	_update_stamina(dt)
	lanes.update(self, dt)
	for u in runners:
		u.pos += speed_of(u) * dt
	var phases: Array = cfg.phases
	if phase < phases.size() and me.pos >= float(phases[phase]):
		phase += 1
		events.append({"k": "phase", "n": phase})
	ai.update(self)
	for u in runners:
		if u.fin < 0.0 and u.pos >= float(cfg.length):
			u.fin = t
			finish_order.append(u)
	if me.fin >= 0.0 and tam.fin >= 0.0:
		done = true


func speed_of(u: RaceRunner) -> float:
	if u == me:
		return _my_speed()
	if u == tam:
		return ai.speed(self)
	var f := u.filler
	var v: float = f.v0 if u.pos / float(cfg.length) < float(f.at) else f.v1
	return v + u.offset + sin(t * 0.5 + u.wobble) * 0.25


func _my_speed() -> float:
	if tired:
		return cfg.tired_v
	var k := minf(1.0, stamina / float(cfg.low_at))
	var v: float = cfg.tired_v + (float(cfg.base) - float(cfg.tired_v)) * k
	if holding:
		var power: float = float(cfg.rattled_power) if rattled else 1.0
		v += float(cfg.burst_add) * (1.0 + power_bonus) * power * lanes.burst_factor(self)
	v -= lanes.wide_cost(self)
	if t < shaken_until:
		v -= float(cfg.shake_slow)
	return v


func _update_stamina(dt: float) -> void:
	if holding:
		held += dt
		debt += float(cfg.debt_rate) * dt
		if held >= float(cfg.max_hold):
			release_burst()
	var drain: float = float(cfg.drain) + (float(cfg.wind_drain) if is_leading() else 0.0)
	var loss := drain * dt
	if not holding and debt > 0.0:
		var pay := minf(debt, float(cfg.pay_rate) * dt)
		debt -= pay
		loss += pay
	if tired:
		return
	stamina -= loss
	if stamina <= 0.0:
		stamina = 0.0
		debt = 0.0
		tired = true
		holding = false
		events.append({"k": "tired"})


func is_leading() -> bool:
	for u in runners:
		if u != me and u.pos >= me.pos:
			return false
	return true


func place_of_me() -> int:
	if me.fin >= 0.0:
		return finish_order.find(me) + 1
	var ahead := 0
	for u in runners:
		if u != me and u.pos > me.pos:
			ahead += 1
	return ahead + 1


## How the player used the burst. Picks Oguri's after-race comment.
func burst_report() -> String:
	if not burst_used:
		return "never"
	if tired:
		return "gassed"
	if ai.fired_t >= 0.0 and burst_t >= ai.fired_t:
		return "late"
	if ai.fired_t >= 0.0 and ai.fired_t - burst_t > 10.0:
		return "early"
	if held < 4.5:
		return "short"
	if rattled:
		return "rattled"
	return "good"

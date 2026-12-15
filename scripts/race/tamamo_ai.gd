class_name TamamoAI
extends RefCounted
## Tamamo Cross: hangs back, gives a tell, then strikes with White Lightning,
## flashing past everyone within reach. She may change plan and go early if
## Oguri pulls away ("react" in the race JSON is how likely that is).
## It gets the race passed in on each call (not stored) to avoid a reference loop.
## Other rivals reuse this brain with a "style" in the race JSON's rival block ("tamamo"):
## - "lightning" (default): Tamamo's White Lightning, with the freeze-frame cutscene.
## - "kick": waits mid-pack, then kicks at fire_at with a strong finish. No cutscene, no pass-jump.
## - "front_fade": goes out fast ("early" speed), then from fire_at fades by "fade" m/s each second.

var c: Dictionary
var state: String = "stalk" ## stalk -> cue -> fired
var fire_at: float
var luck: float
var cue_bonus: float = 0.0
var fired_t: float = -1.0
var react_rolled: bool = false
var react_at: float = -1.0
var reacted: bool = false
var early: float = 0.0
var lead_at_fire: float = 0.0
var style: String = "lightning"
var fade_t: float = -1.0 ## front_fade: when she started to tire.


func _init(s: RaceSim) -> void:
	c = s.cfg.tamamo
	style = c.get("style", "lightning")
	luck = (s.rng.randf() * 2.0 - 1.0) * float(c.luck)
	var jitter := (s.rng.randf() * 2.0 - 1.0) * float(c.jitter)
	fire_at = float(c.fire_at) - float(s.cfg.mood) * float(c.mood_shift) + jitter


func speed(sim: RaceSim) -> float:
	if style == "front_fade":
		var tired_for := sim.t - fade_t if fade_t >= 0.0 else 0.0
		return maxf(float(c.floor), float(c.early) + luck - float(c.fade) * tired_for) + sin(sim.t * 0.7) * float(c.noise)
	if state == "fired":
		var resolve := sim.lanes.tam_resolve * float(sim.cfg.head_on.resolve)
		var v: float = float(c.after) + luck + resolve - float(c.early_cost) * early - float(c.fade) * (sim.t - fired_t)
		return maxf(float(c.floor), v - sim.habits.tam_slow(sim)) + sim.lanes.tamamo_bonus(sim, false)
	return float(c.early) + sin(sim.t * 0.7) * float(c.noise) + sim.lanes.tamamo_bonus(sim, false)


func update(sim: RaceSim) -> void:
	if style == "front_fade":
		if fade_t < 0.0 and sim.tam.pos >= fire_at:
			fade_t = sim.t
			sim.events.append({"k": "cue"})
		return
	var gap := sim.me.pos - sim.tam.pos
	if state == "stalk" and not react_rolled and sim.tam.pos > float(sim.cfg.length) * 0.4 \
			and gap > float(c.reach) - float(c.react_margin):
		react_rolled = true
		if sim.rng.randf() < float(sim.cfg.react):
			react_at = sim.t + lerpf(float(c.react_delay[0]), float(c.react_delay[1]), sim.rng.randf())
	if react_at >= 0.0 and sim.t >= react_at and state == "stalk":
		_go_early(sim)
	if state == "stalk" and sim.tam.pos >= fire_at - float(c.early) * (float(c.cue_secs) + cue_bonus):
		state = "cue"
		sim.events.append({"k": "cue"})
	if state == "cue" and sim.tam.pos >= fire_at:
		_fire(sim)


func _go_early(sim: RaceSim) -> void:
	react_at = -1.0
	reacted = true
	var new_fire: float = sim.tam.pos + float(c.early) * float(c.react_cue)
	early = maxf(0.0, fire_at - new_fire)
	fire_at = minf(fire_at, new_fire)
	state = "cue"
	sim.events.append({"k": "notice"})


func _fire(sim: RaceSim) -> void:
	state = "fired"
	fired_t = sim.t
	if style == "kick":
		lead_at_fire = sim.me.pos - sim.tam.pos
		sim.events.append({"k": "kick"})
		return
	var from := sim.tam.pos
	var reach: float = from + float(c.reach) + (float(c.react_reach) if reacted else 0.0)
	var passed: Array[RaceRunner] = []
	var far := from
	for u in sim.runners:
		if u != sim.tam and u.pos > from and u.pos < reach:
			passed.append(u)
			far = maxf(far, u.pos)
	passed.sort_custom(func(a: RaceRunner, b: RaceRunner) -> bool: return a.pos < b.pos)
	var to := minf(reach, far + 2.0) if passed.size() > 0 else from
	sim.tam.pos = to
	lead_at_fire = sim.me.pos - to
	var caught := passed.has(sim.me)
	if caught:
		sim.shaken_until = sim.t + float(sim.cfg.shake_secs)
		sim.rattled = true
	var names: Array = passed.map(func(u: RaceRunner) -> String: return u.short_name)
	sim.events.append({"k": "fire", "from": from, "to": to, "passed": names, "safe": not caught})

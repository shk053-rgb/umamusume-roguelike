class_name RaceBot
extends RefCounted
## A pretend player for balance checks (tools/sim_check.gd, tools/race_check.gd).
## It taps STRIDE on the notes with human-like timing errors, takes gaps, may draft, and
## spurts once, about "lead" metres before the rival's usual strike point (a habit a player
## learns), letting go "hold" seconds after the middle of the gold release window
## (inside the window = perfect release; 99 = never lets go).

const SKILLS := {
	"none": {"tap": 0.0, "sigma": 0.1, "lanes": false, "draft": false, "lead": 100.0, "hold": 0.75},
	"sloppy": {"tap": 0.7, "sigma": 0.11, "lanes": false, "draft": false, "lead": 100.0, "hold": -1.25},
	"decent": {"tap": 0.92, "sigma": 0.065, "lanes": true, "draft": false, "lead": 100.0, "hold": 0.35},
	"good": {"tap": 0.98, "sigma": 0.045, "lanes": true, "draft": true, "lead": 90.0, "hold": 0.25},
	"decent_late": {"tap": 0.92, "sigma": 0.065, "lanes": true, "draft": false, "lead": 20.0, "hold": 0.35},
	"decent_no_release": {"tap": 0.92, "sigma": 0.065, "lanes": true, "draft": false, "lead": 100.0, "hold": 99.0},
	"decent_no_spurt": {"tap": 0.92, "sigma": 0.065, "lanes": true, "draft": false, "lead": -9999.0, "hold": 0.75},
}


## Plays one race and returns the finished sim. Middle choice: calm-type (first option), then rhythm.
static func play(data: Dictionary, seed_value: int, sk: Dictionary) -> RaceSim:
	var sim := RaceSim.new(data, seed_value)
	var c := sim.cfg
	var length := float(c.length)
	var spurt_at := clampf(float(c.tamamo.fire_at) - float(sk.lead), length * 0.3, length - 80.0)
	if float(sk.lead) < -1000.0:
		spurt_at = 1e9
	var br := RandomNumberGenerator.new()
	br.seed = seed_value * 31 + 7
	var sweet: Array = c.get("sweet", [4.5, 6.0])
	var hold_for: float = float(sk.hold) if float(sk.hold) > 50.0 else (float(sweet[0]) + float(sweet[1])) / 2.0 + float(sk.hold)
	var planned_until := 0.0 ## notes up to this time already have a planned tap (or a skip)
	var taps: Array[float] = []
	var last_lane := 0.0
	var t0 := 0.0
	while not sim.done:
		for n: Dictionary in sim.stride.notes:
			if float(n.t) > planned_until:
				planned_until = n.t
				if br.randf() < float(sk.tap):
					taps.append(float(n.t) + br.randfn(0.0, sk.sigma))
					taps.sort()
		while not taps.is_empty() and sim.t >= taps[0]:
			taps.pop_front()
			sim.tap_stride()
		if sk.lanes and sim.t - last_lane > 0.6:
			last_lane = sim.t
			_steer(sim, sk)
		if not sim.burst_used and sim.me.pos >= spurt_at:
			sim.press_burst()
			t0 = sim.t
		if sim.holding and sim.t - t0 >= hold_for:
			sim.release_burst()
		sim.step(1.0 / 60.0)
		for e: Dictionary in sim.events:
			if e.k == "phase":
				var opts: Array = data.beats[e.n - 1].options
				var keys: Array = opts.map(func(o: Array) -> String: return o[0])
				sim.choose(data.choices[keys[0] if e.n == 1 or not keys.has("rhythm") else "rhythm"])
		sim.events.clear()
	return sim


## Take gaps when they flash; drafting bots also slide behind runners.
static func _steer(sim: RaceSim, sk: Dictionary) -> void:
	var l := sim.lanes
	if l.gap_dir != 0 and sim.t < l.gap_until:
		sim.move_lane(l.gap_dir)
	elif sk.draft and not l.drafting and not sim.holding:
		for d: int in [-1, 1]:
			var lane := roundf(sim.me.lane) + d
			var f := l.ahead(sim, sim.me, lane, float(sim.cfg.draft.max))
			if f and f.pos - sim.me.pos > 2.0 and l.lane_free(sim, lane, -2.0, 1.5) and lane != 4.0:
				sim.move_lane(d)
				break


## Win rate (0-100, finishing 1st) for a skill over n races, with the rival never reacting early.
static func win_rate(data: Dictionary, skill: String, n: int = 150) -> Dictionary:
	data.tuning.react = 0.0
	var wins := 0
	var tired := 0
	for i in range(1, n + 1):
		var sim := play(data, i * 7919, SKILLS[skill])
		wins += 1 if sim.place_of_me() == 1 else 0
		tired += 1 if sim.tired else 0
	return {"win": roundi(wins * 100.0 / n), "gassed": tired}

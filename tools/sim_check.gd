extends SceneTree
## Balance check without graphics. Run from the project folder:
##   godot --headless --script res://tools/sim_check.gd
## Bots of different skill play 150 races each (Tamamo never reacts early).
## Targets: sloppy rarely wins, decent wins about 2 in 3, good wins most.

const SKILLS := {
	"none": {"tap": 0.0, "sigma": 0.1, "lanes": false, "draft": false, "spurt": 560.0},
	"sloppy": {"tap": 0.7, "sigma": 0.12, "lanes": false, "draft": false, "spurt": 560.0},
	"decent": {"tap": 0.9, "sigma": 0.07, "lanes": true, "draft": false, "spurt": 560.0},
	"good": {"tap": 1.0, "sigma": 0.045, "lanes": true, "draft": true, "spurt": 570.0},
	"decent_late": {"tap": 0.9, "sigma": 0.07, "lanes": true, "draft": false, "spurt": 640.0},
	"decent_no_spurt": {"tap": 0.9, "sigma": 0.07, "lanes": true, "draft": false, "spurt": 9999.0},
}


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/first_race_tamamo.json"))
	data.tuning.react = 0.0
	for k: String in SKILLS:
		var wins := 0
		var tired := 0
		var drafted := 0.0
		for i in range(1, 151):
			var sim := _play(data, i * 7919, SKILLS[k])
			wins += 1 if sim.me.fin < sim.tam.fin else 0
			tired += 1 if sim.tired else 0
			drafted += sim.stride.stats.drafted
		print("%-16s win %3d%%   gassed %3d   drafting %.1fs" % [k, roundi(wins / 1.5), tired, drafted / 150.0])
	quit()


func _play(data: Dictionary, seed_value: int, sk: Dictionary) -> RaceSim:
	var sim := RaceSim.new(data, seed_value)
	var c := sim.cfg
	var br := RandomNumberGenerator.new()
	br.seed = seed_value * 31 + 7
	var next_tap: float = c.beat + br.randfn(0.0, sk.sigma)
	var last_lane := 0.0
	var t0 := 0.0
	while not sim.done:
		if sk.tap > 0.0 and sim.t >= next_tap:
			if br.randf() < sk.tap:
				sim.tap_stride()
			next_tap = (roundi(sim.t / c.beat) + 1) * float(c.beat) + br.randfn(0.0, sk.sigma)
		if sk.lanes and sim.t - last_lane > 0.6:
			last_lane = sim.t
			_steer(sim, sk)
		if not sim.burst_used and sim.me.pos >= sk.spurt:
			sim.press_burst()
			t0 = sim.t
		if sim.holding and sim.t - t0 >= 6.0:
			sim.release_burst()
		sim.step(1.0 / 60.0)
		for e: Dictionary in sim.events:
			if e.k == "phase":
				sim.choose(data.choices["calm" if e.n == 1 else "rhythm"])
		sim.events.clear()
	return sim


## Take gaps when they flash; good bots also slide behind runners to draft.
func _steer(sim: RaceSim, sk: Dictionary) -> void:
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

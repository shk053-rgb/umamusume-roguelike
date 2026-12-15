extends SceneTree
## Win-rate check for any race file, without graphics. Run from the project folder:
##   godot --headless --script res://tools/race_check.gd -- <race id>
## Tries a grid of burst plans (when to start, how long to hold) over 100 races each.
## "Typical" is the average of plans that start between 45% and 75% of the race and hold 4 to 7 seconds.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[0] if args.size() > 0 else "first_race_tamamo"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/%s.json" % id))
	data.tuning.react = 0.0
	var length := float(data.tuning.length)
	print("%s (%d m in the sim)   win %% for burst start (rows) and hold seconds (columns)" % [id, int(length)])
	print("start      hold 4s  hold 5s  hold 6s  hold 7s")
	var typical := 0.0
	var count := 0
	var best := 0
	for frac: float in [0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75, 0.80]:
		var row := "%4d m    " % int(frac * length)
		for hold: float in [4.0, 5.0, 6.0, 7.0]:
			var w := _wins(data, frac * length, hold)
			row += "  %4d   " % w
			best = maxi(best, w)
			if frac >= 0.45 and frac <= 0.75:
				typical += w
				count += 1
		print(row)
	print("best plan: %d%%   typical plan: %d%%" % [best, int(typical / count)])
	quit()


func _wins(data: Dictionary, start: float, hold: float) -> int:
	var wins := 0
	for i in 100:
		var sim := RaceSim.new(data, (i + 1) * 7919)
		while not sim.done:
			if not sim.burst_used and sim.me.pos >= start:
				sim.press_burst()
			if sim.holding and sim.t - sim.burst_t >= hold:
				sim.release_burst()
			sim.step(1.0 / 30.0)
			for e: Dictionary in sim.events:
				if e.k == "phase":
					sim.choose(data.choices["pack" if e.n == 1 else "rhythm"])
			sim.events.clear()
		if sim.me.fin < sim.tam.fin:
			wins += 1
	return wins

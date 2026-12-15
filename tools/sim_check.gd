extends SceneTree
## Balance check without graphics. Run from the project folder:
##   godot --headless --script res://tools/sim_check.gd
## Prints how often a fixed burst plan beats Tamamo over 100 races.


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/first_race_tamamo.json"))
	data.tuning.react = 0.0
	print("burst at   hold 5s  hold 6s  hold 7s   (wins out of 100, no reactions)")
	for start: float in [450.0, 500.0, 540.0, 580.0, 620.0]:
		var row := "%4dm    " % int(start)
		for hold: float in [5.0, 6.0, 7.0]:
			row += "  %5d  " % _wins(data, start, hold)
		print(row)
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

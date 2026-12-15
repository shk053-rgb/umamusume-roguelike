extends SceneTree
## Win-rate check for one race file, without graphics. Run from the project folder:
##   godot --headless --script res://tools/race_check.gd -- <race id>
## Prints each bot skill's win rate (tools/race_bot.gd), then how "good" play does when
## it spurts earlier or later than usual.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[0] if args.size() > 0 else "first_race_tamamo"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/%s.json" % id))
	RaceExtras.apply(data, id)
	print("%s (%d m in the sim)" % [id, int(data.tuning.length)])
	for k: String in RaceBot.SKILLS:
		var r := RaceBot.win_rate(data, k)
		print("  %-16s win %3d%%   gassed %3d" % [k, r.win, r.gassed])
	print("good play, spurt N metres before her usual strike point:")
	var row := ""
	for lead: float in [200.0, 150.0, 120.0, 90.0, 60.0, 30.0]:
		var sk: Dictionary = RaceBot.SKILLS.good.duplicate()
		sk.lead = lead
		var wins := 0
		for i in range(1, 101):
			var sim := RaceBot.play(data, i * 7919, sk)
			wins += 1 if sim.place_of_me() == 1 else 0
		row += "  %dm: %d%%" % [int(lead), wins]
	print(row)
	quit()

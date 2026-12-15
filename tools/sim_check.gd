extends SceneTree
## Balance check for every race, without graphics. Run from the project folder:
##   godot --headless --script res://tools/sim_check.gd
## Bots of different skill (tools/race_bot.gd) play 150 races each; the rival never reacts early.
## Targets: Gold Junior 60-70% decent, Mainichi Okan ~50% decent, Tenno Sho ~2/3 decent,
## Japan Cup 15-25% good, Arima Kinen ~40% good.

const RACES := ["gold_junior_march", "mainichi_okan", "first_race_tamamo", "japan_cup", "arima_kinen"]


func _init() -> void:
	var head := "%-20s" % "race"
	for k: String in RaceBot.SKILLS:
		head += "%9s" % k.left(9)
	print(head)
	for id: String in RACES:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/%s.json" % id))
		RaceExtras.apply(data, id)
		var row := "%-20s" % id
		for k: String in RaceBot.SKILLS:
			row += "%8d%%" % RaceBot.win_rate(data, k).win
		print(row)
	quit()

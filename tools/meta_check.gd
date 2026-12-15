extends SceneTree
## Headless check of the meta layer: godot --headless --path . --script tools/meta_check.gd

func _initialize() -> void:
	var m: Node = root.get_node("Meta")
	var gs: Node = root.get_node("GameState")
	m._ready() # autoload _ready has not run yet inside _initialize
	m.begin_run()
	print("events picked: ", m.events.size(), " first=", m.events[0]["id"])
	print(m.choose(m.events[0], 0))
	print("stats: ", gs.stats, " mods: ", m.mods(), " tamamo_mood: ", m.tamamo_mood())
	var cases := {"0 wins": [], "only r1": [1], "r2,r3": [2, 3], "r3,r5": [3, 5], "r1,r2,r3,r4": [1, 2, 3, 4], "all": [1, 2, 3, 4, 5]}
	for name: String in cases:
		m.results = {}
		for n in 5:
			m.record_race(m.endings["race_order"][n], cases[name].has(n + 1), true)
		gs.stats["resolve"] = 4
		gs.stats["trust_tamamo"] = 2
		print(name, " -> ", m.ending()["scene"])
	gs.stats["resolve"] = 0
	print("all wins, low resolve -> ", m.ending()["scene"])
	for id in ["gold_junior_march", "japan_cup", "arima_kinen"]:
		print(id, " number ", m.race_number(id), " path ", (func() -> String:
			gs.race_id = id
			return gs.race_path()).call())
	m.save = SaveData.blank()
	m.unlock("the_zone")
	print("zone race 4/3: ", m.zone_open(4), m.zone_open(3), " offers: ", m.offers(10).map(func(u): return u["id"]))
	print("event before r2_pre: ", m.take_event_for("r2_pre"), " again: ", m.take_event_for("r2_pre"))
	quit()

extends SceneTree
## Headless check of the meta layer: godot --headless --path . --script tools/meta_check.gd

func _init() -> void:
	var m: Node = root.get_node("Meta")
	var gs: Node = root.get_node("GameState")
	gs.stats = {"mood": 0, "resolve": 0}
	for pool in ["stamina", "trust", "mood"]:
		var d: Dictionary = gs.load_json("res://data/events/%s.json" % pool)
		print(pool, ": ", d["events"].size(), " events")
	m.begin_run()
	print("events picked: ", m.events.size(), " first=", m.events[0]["id"])
	print(m.choose(m.events[0], 0))
	print("stats: ", gs.stats, " mods: ", m.mods(), " tamamo_mood: ", m.tamamo_mood())
	for wins in [0, 1, 2, 3, 4, 5]:
		m.results = []
		for i in 5:
			m.record_race(i < wins, i < wins)
		print(wins, " wins -> ", m.ending()["id"])
	m.results = []
	for i in 5:
		m.record_race(true, i < 2)
	print("5 wins, 2 dominant -> ", m.ending()["id"])
	m.save = SaveData.blank()
	print("offers: ", m.offers().map(func(u): return u["id"]))
	m.unlock("the_zone")
	print("zone open race 4/3: ", m.zone_open(4), m.zone_open(3), " offers: ", m.offers(10).map(func(u): return u["id"]))
	quit()

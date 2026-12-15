extends SceneTree
## Whole-run balance check: plays many careers (several runs in a row, upgrades carried over)
## without graphics and prints how often each ending comes up, per run number.
## Run from the project folder:
##   godot --headless --path . --script tools/career_sim.gd -- <skill> <policy> [careers] [runs]
## skill: a RaceBot skill (sloppy, decent, good). policy: how story choices, events and upgrades
## are picked: "random", or "bond" (choices that raise resolve and Tamamo's trust, best upgrades).
## Mirrors GameState.go_to / finish_race routing, uses the real Meta (in memory, never saved).

const PRIORITY := ["the_zone", "long_burst", "iron_lungs", "the_zone_early", "wide_line", "long_burst_2",
	"quick_recovery", "rival_respect", "calm_mind", "quick_recovery_2"]

var meta: Node
var gs: Node
var rng := RandomNumberGenerator.new()
var skill: Dictionary
var policy: String
var _races: Dictionary = {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var skill_name: String = args[0] if args.size() > 0 else "decent"
	policy = args[1] if args.size() > 1 else "random"
	var careers := int(args[2]) if args.size() > 2 else 30
	var runs := int(args[3]) if args.size() > 3 else 4
	skill = RaceBot.SKILLS[skill_name]
	meta = root.get_node("Meta")
	gs = root.get_node("GameState")
	meta._ready()
	gs.test_mode = true
	var table: Array = [] ## per run number: {ending scene: count}
	var wins_sum: Array = []
	for r in runs:
		table.append({})
		wins_sum.append(0)
	for c in careers:
		rng.seed = c * 104729 + 17
		meta.rng.seed = c * 7919 + 3
		meta.save = SaveData.blank()
		for r in runs:
			var end := _play_run(c * 100 + r)
			table[r][end] = int(table[r].get(end, 0)) + 1
			wins_sum[r] += meta.wins()
	print("%s / %s, %d careers" % [skill_name, policy, careers])
	for r in runs:
		var parts: PackedStringArray = []
		for k: String in ["ending_cooked", "ending_lose_most", "ending_win_few", "ending_win_most", "ending_dominant", ""]:
			if table[r].has(k):
				parts.append("%s %d%%" % [k.trim_prefix("ending_") if k != "" else "none", roundi(table[r][k] * 100.0 / careers)])
		print("  run %d (avg wins %.1f): %s" % [r + 1, float(wins_sum[r]) / careers, ", ".join(parts)])
	quit()


## One run from the opening to the ending. Returns the ending scene id.
func _play_run(seed_base: int) -> String:
	meta.results = {}
	meta._shown = []
	meta.events = meta.pick_events(rng.randi_range(1, 2))
	gs.stats = {"mood": 0, "resolve": 0}
	gs.add({"mood": int(meta.mods().get("mood", 0)), "trust_tamamo": int(meta.mods().get("trust_tamamo", 0))})
	var target := "scene:opening_kasamatsu"
	var n := 0
	while not target.begins_with("ending") and not target.begins_with("end:") and n < 60:
		n += 1
		var p := target.split(":")
		if p[0] == "race":
			target = _race(p[1], seed_base * 10 + meta.race_number(p[1]))
		else:
			if meta.take_event_for(p[1]):
				_event(meta.current_event())
			target = _scene(p[1])
	var e: Dictionary = meta.ending()
	_finish(e)
	for i in int(e.get("awards", 0)):
		var offers: Array = meta.offers(3)
		if not offers.is_empty():
			meta.unlock(_pick_upgrade(offers))
	return str(e.get("scene", ""))


## Same bookkeeping as Meta.finish_run, without writing the save file.
func _finish(e: Dictionary) -> void:
	var s: Dictionary = meta.save
	s["runs"] = int(s["runs"]) + 1
	s["best_wins"] = maxi(int(s["best_wins"]), meta.wins())
	if not s["endings_seen"].has(e.get("scene", "")):
		s["endings_seen"].append(e.get("scene", ""))
	s["memory"].append({"ending": e.get("scene", ""), "line": e.get("memory", ""), "wins": meta.wins()})
	s["memory"] = s["memory"].slice(-3)


func _race(id: String, seed_value: int) -> String:
	if not _races.has(id):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/%s.json" % id))
		RaceExtras.apply(d, id)
		_races[id] = d
	var num: int = meta.race_number(id)
	var data := RaceMods.apply(_races[id], meta.mods(), num > 0 and meta.zone_open(num))
	data.tuning.mood = meta.tamamo_mood()
	data.tuning.react = 0.25 ## "Sometimes", the default difficulty
	var sim := RaceBot.play(data, seed_value, skill)
	var won := sim.place_of_me() == 1
	var lengths := absf(sim.tam.fin - sim.me.fin) * 17.0 / 2.5
	if num > 0: ## side races (Dicta's night race) do not count
		meta.results[num] = {"won": won, "dominant": won and lengths >= float(meta.endings.get("dominant_lengths", 3)), "place": sim.place_of_me()}
	if won and num == 3:
		meta.save["flags"] = meta.save.get("flags", {})
		meta.save["flags"]["beat_tamamo"] = true
	var scenes: Array = meta.endings.get("race_to_scene", {}).get(id, [])
	return "end:summary" if scenes.is_empty() else "scene:" + str(scenes[0] if won or scenes.size() == 1 else scenes[1])


## Walks a scene's steps like the VN player: gated steps, choices (with their "then"), goto.
func _scene(id: String) -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes/%s.json" % id))
	var queue: Array = (d.get("steps", []) as Array).duplicate()
	while not queue.is_empty():
		var step: Dictionary = queue.pop_front()
		if step.has("if"):
			if Gate.check(str(step["if"]), meta.save):
				queue = (step.get("then", []) as Array) + queue
			continue
		if step.has("choice"):
			var opt: Dictionary = _pick(step.options)
			gs.add(opt.get("effects", {}))
			queue = (opt.get("then", []) as Array) + queue
		elif step.has("goto"):
			return str(step.goto)
	return str(d.get("next", "end:summary"))


func _event(ev: Dictionary) -> void:
	if not ev.is_empty():
		gs.add(_pick(ev.options).get("effects", {}))


## "bond" picks the option that adds the most resolve + Tamamo trust (+ mood as a tie-break).
func _pick(options: Array) -> Dictionary:
	if policy != "bond":
		return options[rng.randi_range(0, options.size() - 1)]
	var best: Dictionary = options[0]
	var best_score := -999.0
	for o: Dictionary in options:
		var fx: Dictionary = o.get("effects", {})
		var score := float(fx.get("resolve", 0)) + float(fx.get("trust_tamamo", 0)) + 0.1 * float(fx.get("mood", 0))
		if score > best_score:
			best_score = score
			best = o
	return best


func _pick_upgrade(offers: Array) -> String:
	if policy != "bond":
		return offers[rng.randi_range(0, offers.size() - 1)].id
	for id: String in PRIORITY:
		for o: Dictionary in offers:
			if o.id == id:
				return id
	return offers[0].id

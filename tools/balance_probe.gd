extends SceneTree
## Balance probe for upgrades and events. Prints (1) win rate per race with each single upgrade
## vs no upgrades, (2) how a stamina / mood / trust point moves win rate, (3) how often each event
## is drawn. Run: godot --headless --path . --script tools/balance_probe.gd -- <skill> <seeds>
const RACES := ["gold_junior_march", "first_race_tamamo", "mainichi_okan", "japan_cup", "arima_kinen"]
var meta: Node
var gs: Node
## Extra bot skills for this probe: "okay" taps worse than decent; "greedy" holds the spurt too long (runs out of stamina).
const EXTRA := {
	"okay": {"tap": 0.82, "sigma": 0.08, "lanes": true, "draft": false, "lead": 100.0, "hold": 0.35},
	"greedy": {"tap": 0.92, "sigma": 0.065, "lanes": true, "draft": false, "lead": 100.0, "hold": 1.6},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var skill: String = args[0] if args.size() > 0 else "decent"
	var n := int(args[1]) if args.size() > 1 else 60
	meta = root.get_node("Meta")
	gs = root.get_node("GameState")
	meta._ready()
	gs.test_mode = true
	print("== win %% per race (%s, %d seeds). cols: race1..race5" % [skill, n])
	_row("none", {}, 0.0, skill, n)
	for u: Dictionary in meta.upgrades:
		_row(u.id, u.mods, 0.0, skill, n)
	print("== one-point effects (race 1..5)")
	_row("stamina +5", {"stamina": 5}, 0.0, skill, n)
	_row("tamamo mood +0.2 (1 point of mood/trust)", {}, 0.2, skill, n)
	_row("tamamo mood -0.2", {}, -0.2, skill, n)
	if args.size() < 3 or args[2] != "noevents":
		_events()
	quit()


func _rate(id: String, num: int, mods: Dictionary, mood: float, skill: String, n: int) -> int:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/%s.json" % id))
	RaceExtras.apply(d, id)
	var m := {"zone_from_race": 6}
	m.merge(mods, true)
	if int(m.get("zone", 0)) > 0:
		m["zone_from_race"] = 4 - int(m.get("zone_early", 0))
	var data := RaceMods.apply(d, m, int(m.get("zone", 0)) > 0 and num >= int(m["zone_from_race"]))
	data.tuning.mood = mood
	data.tuning.react = 0.25
	var wins := 0
	for i in n:
		var sim := RaceBot.play(data, i * 7919 + num, (EXTRA[skill] if EXTRA.has(skill) else RaceBot.SKILLS[skill]))
		wins += 1 if sim.place_of_me() == 1 else 0
	return roundi(wins * 100.0 / n)


func _row(label: String, mods: Dictionary, mood: float, skill: String, n: int) -> void:
	var cells: PackedStringArray = []
	var total := 0
	for i in RACES.size():
		var r := _rate(RACES[i], i + 1, mods, mood, skill, n)
		total += r
		cells.append("%3d" % r)
	print("%-44s %s  avg %d" % [label, " ".join(cells), total / RACES.size()])


func _events() -> void:
	var counts := {}
	for e: Dictionary in _all_events():
		counts[e.id] = 0
	var runs := 4000
	for i in runs:
		for e: Dictionary in meta.pick_events(2):
			counts[e.id] += 1
	print("== event draws per %d two-event runs (even = %.0f)" % [runs, runs * 2.0 / counts.size()])
	var ids := counts.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return counts[a] < counts[b])
	for id: String in ids:
		print("  %-26s %d" % [id, counts[id]])


func _all_events() -> Array:
	var out: Array = []
	for f: String in meta.EVENT_FILES:
		out.append_array(gs.load_json("res://data/events/%s.json" % f).get("events", []))
	return out

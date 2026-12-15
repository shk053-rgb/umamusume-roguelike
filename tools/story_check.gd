extends SceneTree
## Headless check of story memory: gate conditions, Tamamo interludes, event timing,
## the beat_tamamo flag and race extras. Run: godot --headless --path . --script tools/story_check.gd
## Leaves user://meta_save.json as it found it.

var _fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	_fails += 0 if ok else 1


func _go() -> void:
	var m: Node = root.get_node("Meta")
	var backup := FileAccess.get_file_as_string(SaveData.PATH) if FileAccess.file_exists(SaveData.PATH) else ""
	var fresh := SaveData.blank()
	var vet := SaveData.blank()
	vet.runs = 2
	vet.best_wins = 3
	vet.endings_seen = ["ending_cooked"]
	vet.memory = [{"ending": "ending_win_few", "wins": 2}]
	vet.flags = {"beat_tamamo": true}
	for c: Array in [["runs_completed >= 1", false, true], ["best_wins >= 3 and runs_completed > 1", false, true],
			["last_ending == win_few", false, true], ["last_ending != win_few", false, false], ["ending_seen cooked", false, true],
			["not ending_seen dominant", true, true], ["beat_tamamo_before", false, true], ["last_wins >= 3 or runs_completed >= 2", false, true]]:
		_check(Gate.check(c[0], fresh) == c[1] and Gate.check(c[0], vet) == c[2], "gate '%s'" % c[0])
	m.save = fresh
	m._shown = []
	_check(m.interlude_before("scene:r2_pre") == "", "no interlude on a first run")
	m.save = vet
	_check(m.interlude_before("scene:r2_pre") == "tam_1", "tam_1 before r2_pre after a finished run")
	_check(m.interlude_before("scene:r2_pre") == "", "tam_1 only once per run")
	_check(m.interlude_before("scene:r5_pre") == "tam_4", "tam_4 before r5_pre")
	var bad := 0
	for i in 200:
		var ev: Array = m.pick_events(2)
		if ev.size() > 1 and int(ev[1].get("after_race", 0)) > 3 or ev.size() > 0 and int(ev[0].get("after_race", 0)) > 1:
			bad += 1
	_check(bad == 0, "events respect after_race (story events in the pool)")
	m.save = SaveData.blank()
	m.results = {}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.PATH))
	m.record_race("first_race_tamamo", true)
	_check(SaveData.load_save().get("flags", {}).get("beat_tamamo", false), "winning race 3 sets flags.beat_tamamo in the save")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/mainichi_okan.json"))
	RaceExtras.apply(data, "mainichi_okan")
	_check(data.choices.has("inside") and data.beats[0].options[0][0] == "inside", "beats.json choices merged into Mainichi Okan")
	_check(str(data.intro[0][1]).begins_with("Mainichi Okan."), "intro card line added")
	_check(RaceExtras.panels("first_race_tamamo", "fires").size() >= 2, "cutscene panels load")
	var tut := RaceTutorial.new("gold_junior_march", 0)
	var sim := RaceSim.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/races/gold_junior_march.json")), 1)
	sim.step(1.0 / 60.0)
	var p := tut.update(sim)
	_check(p.get("pause", false) and str(p.line).contains("SPACE"), "first tutorial prompt pauses for STRIDE")
	_check(RaceTutorial.new("gold_junior_march", 1).update(sim).get("pause", true) == false, "veterans get recap lines, no pause")
	var tenno: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races/first_race_tamamo.json"))
	var modded := RaceMods.apply(tenno, {"stamina": 6, "burst_secs": 0.6, "tamamo_reach": -5}, true)
	var zs := RaceSim.new(modded, 3)
	_check(zs.stamina == 106.0 and is_equal_approx(float(zs.cfg.max_hold), 7.6) and float(zs.cfg.tamamo.reach) == 40.0, "upgrades change stamina, spurt length and reach")
	_check(float(tenno.tuning.max_hold) == 7.0, "upgrades don't stack on Race again")
	zs.phase = 2
	zs.stride.combo = 8
	zs.step(1.0 / 60.0)
	_check(zs.zone.active(zs) and zs.events.any(func(e: Dictionary) -> bool: return e.k == "zone"), "the Zone opens on an 8-stride combo in the final stretch")
	var closed := RaceSim.new(RaceMods.apply(tenno, {}, false), 3)
	closed.phase = 2
	closed.stride.combo = 8
	closed.step(1.0 / 60.0)
	_check(not closed.zone.active(closed), "no Zone without the upgrade")
	var ann := RaceAnnouncer.new(tenno, "first_race_tamamo")
	_check(not ann.own.is_empty() and ann.line("start", zs) != "" and ann.line("photo", zs) != "", "announcer bank: race lines and shared lines")
	_check(not RaceExtras.post_race("japan_cup", "missed_beats", 1).is_empty() and RaceExtras.post_race("gold_junior_march", "good", 0).is_empty(), "post-race bank for races 2-5")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.PATH))
	if backup != "":
		FileAccess.open(SaveData.PATH, FileAccess.WRITE).store_string(backup)
	print("%d problems" % _fails)
	quit(1 if _fails > 0 else 0)

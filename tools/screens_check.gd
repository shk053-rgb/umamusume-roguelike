extends SceneTree
## Headless check of the title, gallery, end and event screens plus checkpoint/resume.
## Run: timeout 60 godot --headless --path . --script tools/screens_check.gd
## Uses a temporary save file: it backs up and restores user://meta_save.json.

var _fails: Array[String] = []


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails.append(what)


func _count(n: Node, cls: String) -> int:
	var c := 1 if n.get_class() == cls or n.is_class(cls) else 0
	for ch in n.get_children():
		c += _count(ch, cls)
	return c


func _go() -> void:
	var gs: Node = root.get_node("GameState")
	var m: Node = root.get_node("Meta")
	var backup := ""
	if FileAccess.file_exists(SaveData.PATH):
		backup = FileAccess.get_file_as_string(SaveData.PATH)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.PATH))
	m._ready()
	gs.test_mode = true
	m.begin_run()
	# title: Continue is disabled with no checkpoint, then enabled after one
	var t: Control = load("res://scenes/meta/title_screen.tscn").instantiate()
	root.add_child(t)
	await process_frame
	_check(t.continue_button.disabled, "title: Continue disabled with no checkpoint")
	t.diff_button.pressed.emit()
	_check(gs.difficulty == "often" and is_equal_approx(gs.react_chance(), 0.5), "title: difficulty cycles to 'often' (0.5)")
	_check(SaveData.load_save()["difficulty"] == "often", "difficulty is saved")
	t.queue_free()
	gs.test_mode = false # let checkpoint run for real, without changing scenes
	m.checkpoint("scene:r3_pre")
	gs.test_mode = true
	gs.stats = {"mood": 2, "trust_tamamo": 1}
	m.record_race("gold_junior_march", true, false)
	m.checkpoint("scene:r3_pre")
	gs.stats = {}
	m.results = {}
	m.save = SaveData.load_save()
	m.resume()
	_check(gs.last_target == "scene:r3_pre" and gs.stat("mood") == 2 and m.won(1), "resume restores target, stats and race results")
	# gallery: 1 seen ending -> 1 open card, 4 silhouettes
	m.save["endings_seen"] = ["ending_win_most"]
	var g: Control = load("res://scenes/meta/gallery_screen.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var cards: Array = []
	_collect(g, cards)
	_check(cards.size() == 5, "gallery: 5 endings shown (got %d)" % cards.size())
	_check(cards.filter(func(c: Control) -> bool: return c.open).size() == 1, "gallery: 1 unlocked, rest silhouettes")
	var texts: Array[String] = []
	_texts(g, texts)
	_check(texts.any(func(t: String) -> bool: return t.begins_with("Win it all")), "gallery: locked ending shows its hint")
	_check(not texts.any(func(t: String) -> bool: return t.begins_with("Take most of the season")), "gallery: seen ending hides its hint")
	g.queue_free()
	# end screen and event screen build without errors
	m.results = {}
	for n in 5:
		m.record_race(m.endings["race_order"][n], n % 2 == 0, false)
	var e: Control = load("res://scenes/meta/end_screen.tscn").instantiate()
	root.add_child(e)
	await process_frame
	_check(_count(e, "Button") >= 1, "end screen shows upgrade buttons")
	e.queue_free()
	m.begin_run()
	var ev: Control = load("res://scenes/meta/event_screen.tscn").instantiate()
	root.add_child(ev)
	await process_frame
	_check(_count(ev, "Button") >= 2, "event screen shows options")
	ev.queue_free()
	# restore the real save
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.PATH))
	if backup != "":
		FileAccess.open(SaveData.PATH, FileAccess.WRITE).store_string(backup)
	print("%d problems" % _fails.size())
	quit(1 if _fails.size() > 0 else 0)


func _texts(n: Node, out: Array[String]) -> void:
	if n is Label:
		out.append((n as Label).text)
	for c in n.get_children():
		_texts(c, out)


func _collect(n: Node, out: Array) -> void:
	if "open" in n and n is Control:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)

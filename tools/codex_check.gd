extends SceneTree
## Headless check of data/codex.json and the codex screen.
## Run: timeout 60 godot --headless --path . --script res://tools/codex_check.gd
## Uses a temporary save: it backs up and restores user://meta_save.json.
var _fails := 0


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var path := "user://meta_save.json"
	var backup := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var meta: Node = root.get_node("Meta")
	var codex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/codex.json"))
	var chars: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
	var ids := {}
	for e: Dictionary in codex.characters:
		_check(e.has("name") and e.has("bio") and e.has("fun_fact") and e.has("unlock"), "character %s has the needed fields" % e.id)
		ids[e.id] = true
	_check(ids.size() == codex.characters.size(), "character ids are unique")
	var missing: Array = codex.characters.filter(func(e: Dictionary) -> bool: return not chars.has(e.id))
	print("     characters without a look in characters.json (they use a generic portrait): ", missing.map(func(e: Dictionary) -> String: return e.id))
	for e: Dictionary in codex.races:
		_check(FileAccess.file_exists("res://data/races/%s.json" % e.id), "race %s has a race file" % e.id)
	# unlock rules
	var S := load("res://scripts/meta/codex_screen.gd")
	meta.save = SaveData.blank()
	meta.results = {}
	_check(S.is_unlocked({"unlock": {"always": true}}), "always-unlocked entry is open")
	_check(not S.is_unlocked({"unlock": {"scene": "r3_pre"}}), "fresh save: scene entry locked")
	_check(not S.is_unlocked({"unlock": {"ending_seen_any": true}}), "fresh save: ending entry locked")
	meta.save["runs"] = 1
	meta.save["endings_seen"] = ["ending_cooked"]
	_check(S.is_unlocked({"unlock": {"scene": "r3_pre"}}), "after a finished run: scene entry open")
	_check(S.is_unlocked({"unlock": {"ending_seen_any": true}}), "after an ending: ending entry open")
	_check(S.is_unlocked({"unlock": {"ending_seen": "cooked"}}), "ending_seen by short id")
	_check(not S.is_unlocked({"unlock": {"ending_seen": "dominant"}}), "an unseen ending stays locked")
	# scenes_seen and race-result gates
	meta.save["scenes_seen"] = ["r2_pre"]
	_check(S.scene_seen("r2_pre"), "scene in scenes_seen counts as seen")
	_check(not S.scene_seen("r3_pre"), "scene not in scenes_seen is not seen once the list is in use")
	meta.mark_scene_seen("r3_pre")
	_check(S.scene_seen("r3_pre"), "mark_scene_seen adds a scene")
	meta.results = {}
	_check(not Gate.check("race4_won", meta.save), "gate: race4_won false before the race")
	meta.record_race("japan_cup", true, false, 1)
	_check(Gate.check("race4_won", meta.save), "gate: race4_won true after a win")
	_check(Gate.check("race4_place <= 2", meta.save), "gate: race4_place <= 2 after a win")
	meta.record_race("japan_cup", false, false, 2)
	_check(Gate.check("race4_place <= 2 and not race4_won", meta.save), "gate: second place")
	meta.record_race("japan_cup", false)
	_check(not Gate.check("race4_place <= 2", meta.save), "gate: unknown place is false")
	_check(Gate.check("not race4_won", meta.save), "gate: not race4_won after a loss")
	meta.record_race("first_race_tamamo", true, true, 1)
	_check(Gate.check("race3_dominant", meta.save), "gate: race3_dominant")
	meta.results = {}
	# the screen itself
	var screen: Control = load("res://scenes/meta/codex_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	_check(screen.grid.get_child_count() == codex.characters.size(), "screen shows a card per character")
	var with_art := 0
	for c in screen.grid.get_children():
		with_art += 1 if c.tex != null else 0
	print("     character cards with real art: ", with_art, " of ", screen.grid.get_child_count())
	_check(screen.grid.get_child(0).tex != null, "Oguri's card uses her real art")
	screen._show(true)
	await process_frame
	await process_frame
	_check(screen.grid.get_child_count() == codex.races.size(), "races tab shows a card per race")
	_check(screen.grid.get_child(0).tex != null, "race card uses a background picture")
	_check(screen.describe(codex.races[0]).contains("Kasamatsu"), "race text includes the track")
	screen.queue_free()
	# title screen has the button
	var title: Control = load("res://scenes/meta/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	var found := false
	for b in title.find_children("*", "Button", true, false):
		if b.text == "Codex":
			found = true
	_check(found, "title screen has a Codex button")
	title.queue_free()
	if backup != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(backup)
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	print("%d problems" % _fails)
	quit(1 if _fails > 0 else 0)

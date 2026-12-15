extends SceneTree
## Headless check of the Audio layer and settings. Run: timeout 60 godot --headless --path . --script tools/audio_check.gd
## Backs up and restores user://meta_save.json.

var _fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _go() -> void:
	var a: Node = root.get_node("Audio")
	var m: Node = root.get_node("Meta")
	var backup := FileAccess.get_file_as_string(SaveData.PATH) if FileAccess.file_exists(SaveData.PATH) else ""
	if backup != "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.PATH))
	m._ready()
	_check(AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("SFX") >= 0, "Music and SFX buses exist")
	for s in ["start_gun", "burst", "white_lightning", "finish", "blip"]:
		a.play(s)
		var st: AudioStream = a._stream("sfx", s)
		_check(st != null and st.get_length() > 0.0, "placeholder sound for '%s' (%.2fs)" % [s, st.get_length() if st else 0.0])
	a.play_music("race")
	_check(a.played.size() == 6, "play and play_music record calls")
	var s: Control = load("res://scenes/meta/settings_screen.tscn").instantiate()
	root.add_child(s)
	await process_frame
	s.music_slider.value = 0.3
	s.speed_pick.item_selected.emit(2)
	_check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), 0.3), "music slider sets bus volume")
	_check(a.text_cps() == 140.0, "text speed Fast = 140 chars/s")
	var disk := SaveData.load_save()
	_check(is_equal_approx(float(disk["settings"]["music"]), 0.3) and int(disk["settings"]["text_speed"]) == 2, "settings saved to disk")
	# a dialogue line blips while typing
	a.played.clear()
	var d: PanelContainer = load("res://scripts/race/dialogue_box.gd").new()
	root.add_child(d)
	d.say(["Oguri", "A long enough line to type out slowly for the test."], true)
	d.chars_per_sec = 70.0
	for i in 20:
		await process_frame
	_check(a.played.has("blip"), "dialogue typing plays blips")
	d.queue_free()
	s.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.PATH))
	if backup != "":
		FileAccess.open(SaveData.PATH, FileAccess.WRITE).store_string(backup)
	print("%d problems" % _fails)
	quit(1 if _fails > 0 else 0)

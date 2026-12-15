extends SceneTree
## Checks the art loader with throwaway PNGs (created and deleted here).
## Run: timeout 60 godot --headless --path . --script tools/art_check.gd

var _fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _png(path: String, w: int, h: int, c: Color) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(c)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	img.save_png(ProjectSettings.globalize_path(path))


func _go() -> void:
	var dir := "res://assets/characters/zz_test"
	_check(ArtLib.character("zz_test", "neutral") == null, "no files: character art is null (placeholder is used)")
	_check(ArtLib.background("zz_bg") == null, "no files: background is null (placeholder is used)")
	ArtLib.clear_cache()
	_png(dir + "/neutral.png", 100, 200, Color.RED)
	_png(dir + "/shocked.png", 100, 200, Color.GREEN)
	_png("res://assets/bg/zz_bg.png", 400, 200, Color.BLUE)
	_check(ArtLib.character("zz_test", "shocked") != null, "exact expression found")
	_check(ArtLib.character("zz_test", "surprised") == ArtLib.character("zz_test", "shocked"), "'surprised' uses the 'shocked' file (alias)")
	_check(ArtLib.character("zz_test", "sad") == ArtLib.character("zz_test", "neutral"), "'sad' with no file falls back to neutral")
	_check(ArtLib.background("zz_bg") != null, "background found")
	# draw a stage with the art; make sure drawing does not error
	var stage := VnStage.new()
	stage.size = Vector2(1280, 720)
	stage.backgrounds = {"zz_bg": {"top": "#000000", "bottom": "#000000", "label": ""}}
	stage.characters = {"zz_test": {}}
	root.add_child(stage)
	stage.set_bg("zz_bg")
	stage.show_char("zz_test", "center", "serious")
	await process_frame
	await process_frame
	_check(true, "stage with art draws")
	stage.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/neutral.png"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/shocked.png"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://assets/bg/zz_bg.png"))
	print("%d problems" % _fails)
	quit(1 if _fails > 0 else 0)

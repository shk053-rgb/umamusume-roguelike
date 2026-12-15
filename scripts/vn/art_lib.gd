class_name ArtLib
extends RefCounted
## Finds final art if it exists: assets/characters/<id>/<expr>.png and assets/bg/<bg id>.png.
## Returns null when there is no file, and the caller draws the placeholder instead.

static var _cache: Dictionary = {}
static var _cfg: Dictionary = {}


static func config() -> Dictionary:
	if _cfg.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))
		_cfg = parsed if parsed is Dictionary else {"aliases": {}}
	return _cfg


## Expression to file: the exact name, then its aliases, then "neutral".
static func character(id: String, expr: String) -> Texture2D:
	var tries: Array = [expr]
	tries.append_array(config().get("aliases", {}).get(expr, []))
	tries.append("neutral")
	for e: String in tries:
		var t := _load("res://assets/characters/%s/%s.png" % [id, e])
		if t != null:
			return t
	return null


static func background(id: String) -> Texture2D:
	return _load("res://assets/bg/%s.png" % id)


static func _load(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path): ## normal case: Godot imported the PNG
		tex = load(path)
	elif FileAccess.file_exists(path): ## dropped in but not imported yet (editor not reopened)
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			tex = ImageTexture.create_from_image(img)
	_cache[path] = tex
	return tex


static func clear_cache() -> void:
	_cache.clear()

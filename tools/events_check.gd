extends SceneTree
## Checks the event pool: repeat-player events stay locked on a first run and unlock from the save,
## and every event option only uses known effect keys.
## Run: timeout 60 godot --headless --path . --script tools/events_check.gd
const KEYS := ["stamina", "mood", "resolve", "trust_tamamo", "trust_belno", "trust_kitahara", "trust_march", "trust_musaka", "trust_norn"]
var _fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _drawn(meta: Node, n: int) -> Dictionary:
	var c := {}
	for i in n:
		for e: Dictionary in meta.pick_events(2):
			c[e.id] = int(c.get(e.id, 0)) + 1
	return c


func _go() -> void:
	var meta := root.get_node("Meta")
	meta._ready()
	meta.save = SaveData.blank()
	var first := _drawn(meta, 600)
	_check(not first.has("rematch_note") and not first.has("replay_of_last_time") and not first.has("veteran_warmup"), "first run: repeat events locked")
	meta.save["runs"] = 3
	meta.save["flags"] = {"beat_tamamo": true}
	meta.save["memory"] = [{"ending": "ending_cooked", "line": "", "wins": 0}]
	var later := _drawn(meta, 600)
	_check(later.has("rematch_note") and later.has("replay_of_last_time") and later.has("veteran_warmup"), "repeat run: all three repeat events can appear")
	var total := 0
	for k: String in later:
		total += int(later[k])
	var rep := int(later.get("rematch_note", 0)) + int(later.get("replay_of_last_time", 0)) + int(later.get("veteran_warmup", 0))
	_check(rep * 100 / total >= 20 and rep * 100 / total <= 60, "repeat events are %d%% of draws" % (rep * 100 / total))
	var bad := 0
	var no_rt := 0
	for f: String in meta.EVENT_FILES:
		for e: Dictionary in root.get_node("GameState").load_json("res://data/events/%s.json" % f).get("events", []):
			var touches := false
			for o: Dictionary in e.options:
				for k: String in o.effects:
					if not KEYS.has(k):
						bad += 1
				if o.effects.has("resolve") or o.effects.has("trust_tamamo"):
					touches = true
			if f in ["mood", "stamina"] and not touches:
				no_rt += 1
	_check(bad == 0, "no unknown effect keys")
	_check(no_rt == 0, "every mood/stamina event now touches resolve or trust")
	print("%d problems" % _fails)
	quit(_fails)

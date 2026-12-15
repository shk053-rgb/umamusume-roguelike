class_name RaceAnnouncer
extends RefCounted
## Live race calls for the top strip. Lines come from data/race_text/announcer.json:
## this race's own bank first ("races" -> start, midpoint, rival_move, oguri_up, final_stretch,
## finish_win, finish_lose), then the shared buckets (start, drafting, overtake, white_lightning,
## head_on_clash, shes_coming, final_200m, photo_finish, win, loss...), then the race file's
## "announcer" block as a last resort. A random line is picked each time.

## Our moment names -> [race bank key, shared bank key, race file "announcer" key].
const MOMENTS := {
	"start": ["start", "start", "start"],
	"midpoint": ["midpoint", "", ""],
	"final_stretch": ["final_stretch", "", ""],
	"burst": ["", "", "burst"],
	"cue": ["", "tamamo_breathing", "cue"],
	"fade": ["rival_move", "", "fade"],
	"kick": ["rival_move", "", "kick"],
	"notice": ["", "shes_coming", "notice"],
	"fire": ["rival_move", "white_lightning", "fire"],
	"headon": ["", "head_on_clash", ""],
	"draft": ["", "drafting", ""],
	"overtake": ["", "overtake", ""],
	"up": ["oguri_up", "", "up"],
	"down": ["", "", "down"],
	"f400": ["", "", "f400"],
	"f200": ["", "final_200m", "f200_behind"],
	"status": ["", "", "status"],
	"photo": ["", "photo_finish", ""],
	"win": ["finish_win", "win", "win"],
	"lose": ["finish_lose", "loss", "lose"],
}

var lines: Dictionary
var shared: Dictionary
var own: Dictionary
var _last_place: int = 0
var _said: Dictionary = {}
var _next_call: float = 9.0


func _init(data: Dictionary, race_id: String) -> void:
	lines = data.get("announcer", {})
	shared = RaceExtras._json("res://data/race_text/announcer.json")
	own = shared.get("races", {}).get(_bank_key(race_id), {})


## A line for a moment, filled in ({rival}, {place}...), or "" if there is none.
func line(moment: String, sim: RaceSim, rival_name: String = "") -> String:
	var keys: Array = MOMENTS.get(moment, ["", "", moment])
	var pool: Array = own.get(keys[0], []) if keys[0] != "" else []
	if pool.is_empty() and keys[1] != "":
		pool = shared.get(keys[1], [])
	if pool.is_empty() and lines.has(keys[2]):
		pool = [lines[keys[2]]]
	if pool.is_empty():
		return ""
	return _fill(str(pool.pick_random()), sim, rival_name)


## Called every step; returns a new call to show, or "".
func update(sim: RaceSim) -> String:
	var rank := sim.ranking()
	var place := rank.find(sim.me) + 1
	var to_go := float(sim.cfg.length) - sim.me.pos
	var out := ""
	if _last_place > 0 and place < _last_place and sim.t > 3.0:
		out = line("up", sim)
	elif _last_place > 0 and place > _last_place + 1:
		out = line("down", sim)
	_last_place = place
	var phases: Array = sim.cfg.phases
	if not phases.is_empty() and sim.me.pos >= float(phases[0]) + 40.0 and _once("mid"):
		out = line("midpoint", sim)
	if to_go < 400.0 and _once("f400"):
		out = line("final_stretch", sim) if not own.is_empty() else line("f400", sim)
	if to_go < 200.0 and _once("f200"):
		out = line("f200", sim)
	if to_go < 30.0 and absf(sim.me.pos - sim.tam.pos) < 1.5 and _once("photo"):
		out = line("photo", sim)
	if out == "" and sim.t > _next_call and sim.ai.state == "stalk":
		_next_call = sim.t + 9.0
		out = line("status", sim)
	return out


func _once(key: String) -> bool:
	if _said.has(key):
		return false
	_said[key] = true
	return true


func _fill(text: String, sim: RaceSim, rival_name: String) -> String:
	var rank := sim.ranking()
	return text.format({"place": RaceHud._ordinal(rank.find(sim.me) + 1), "where": _where(sim.me.lane),
		"leader": rank[0].display_name, "tam_place": RaceHud._ordinal(rank.find(sim.tam) + 1),
		"rival": rival_name if rival_name != "" else sim.tam.display_name,
		"m": str(int(maxf(0.0, float(sim.cfg.length) - sim.me.pos)))})


## announcer.json names races by event (fall_tenno_sho); intros.json maps those to race files.
static func _bank_key(race_id: String) -> String:
	var intros: Dictionary = RaceExtras._json("res://data/races/intros.json").get("races", {})
	for key: String in intros:
		if intros[key].get("file", key) == race_id:
			return key
	return race_id


static func _where(lane: float) -> String:
	if lane <= 1.2:
		return "along the rail"
	return "on the outside" if lane >= 5.8 else "through the middle"

extends Node
## Autoload "Meta": the layer around the races. Rolls events, adds up unlocked upgrades,
## counts race results, picks the ending and saves. The race only READS `mods` and
## `tamamo_mood()`; it never has to know how they were made.

const UPGRADES := "res://data/progression/upgrades.json"
const ENDINGS := "res://data/progression/endings.json"
const EVENT_FILES := ["stamina", "trust", "mood"]

var save: Dictionary = {}
var upgrades: Array = [] ## from upgrades.json
var endings: Dictionary = {}
var results: Array = [] ## one entry per finished race: {"won": bool, "dominant": bool}
var events: Array = [] ## the 1-2 events picked for this run
var event_index: int = 0 ## which of `events` the event screen shows next
var next_after_event: String = "" ## where to go when an event is done
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	upgrades = GameState.load_json(UPGRADES).get("upgrades", [])
	endings = GameState.load_json(ENDINGS)
	rng.randomize()
	save = SaveData.load_save()


## Call at the start of a run (GameState.start_run does).
func begin_run() -> void:
	save = SaveData.load_save()
	results = []
	events = pick_events(rng.randi_range(1, 2))
	event_index = 0
	GameState.add({"mood": int(mods().get("mood", 0)), "trust_tamamo": int(mods().get("trust_tamamo", 0))})


## Everything the race can read. Missing keys mean 0. The race should use:
## stamina (+start stamina), burst_secs (+), tired_secs (- seconds off the tired phase),
## zone (1 = Zone window allowed) and zone_from_race, tamamo_reach (metres, added to her reach).
func mods() -> Dictionary:
	var out := {"zone_from_race": 5, "stamina": GameState.stat("stamina")}
	for id: String in save.get("unlocked", []):
		var up := _upgrade(id)
		for k: String in up.get("mods", {}):
			out[k] = float(out.get(k, 0)) + float(up["mods"][k])
	out["zone_from_race"] = clampi(int(out["zone_from_race"]), 1, 5)
	return out


## -1..1 for the race's Tamamo mood slider (+1 = fired up, strikes earlier).
## Own mood and Tamamo's trust both nudge it a little: a rival who respects you takes you seriously.
func tamamo_mood() -> float:
	return clampf((GameState.stat("trust_tamamo") + GameState.stat("mood")) * 0.2, -1.0, 1.0)


func zone_open(race_number: int) -> bool:
	var m := mods()
	return int(m.get("zone", 0)) > 0 and race_number >= int(m["zone_from_race"])


func current_event() -> Dictionary:
	return events[event_index] if event_index < events.size() else {}


func pick_events(count: int) -> Array:
	var pool: Array = []
	for f: String in EVENT_FILES:
		pool.append_array(GameState.load_json("res://data/events/%s.json" % f).get("events", []))
	pool.shuffle()
	return pool.slice(0, count)


## Apply the option the player picked for an event. Returns its result line.
func choose(event: Dictionary, option: int) -> String:
	var opt: Dictionary = event["options"][option]
	GameState.add(opt.get("effects", {}))
	return opt.get("result", "")


## Call after each race. `dominant` = won by a wide margin.
func record_race(won: bool, dominant: bool = false) -> void:
	results.append({"won": won, "dominant": won and dominant})


func wins() -> int:
	return results.filter(func(r: Dictionary) -> bool: return r["won"]).size()


func ending() -> Dictionary:
	var w := wins()
	var dom := results.filter(func(r: Dictionary) -> bool: return r["dominant"]).size()
	for e: Dictionary in endings.get("endings", []):
		if w >= int(e["min_wins"]) and dom >= int(e.get("min_dominant", 0)):
			return e
	return {}


## Upgrades the player does not own yet and may take (the `needs` one is owned).
func offers(count: int = 3) -> Array:
	var open: Array = upgrades.filter(func(u: Dictionary) -> bool:
		return not save["unlocked"].has(u["id"]) and (not u.has("needs") or save["unlocked"].has(u["needs"])))
	open.shuffle()
	return open.slice(0, count)


func unlock(id: String) -> void:
	if not save["unlocked"].has(id):
		save["unlocked"].append(id)


## Save the run's result (call after the player has picked upgrades with unlock()).
func finish_run() -> void:
	var e := ending()
	save["runs"] = int(save["runs"]) + 1
	save["best_wins"] = maxi(int(save["best_wins"]), wins())
	if not save["endings_seen"].has(e.get("id", "")):
		save["endings_seen"].append(e.get("id", ""))
	save["memory"].append({"ending": e.get("id", ""), "line": e.get("memory", ""), "wins": wins()})
	save["memory"] = save["memory"].slice(-3) ## keep only the last 3 runs
	SaveData.write(save)


func last_memory() -> String:
	var m: Array = save.get("memory", [])
	return "" if m.is_empty() else str(m[-1].get("line", ""))


func _upgrade(id: String) -> Dictionary:
	for u: Dictionary in upgrades:
		if u["id"] == id:
			return u
	return {}

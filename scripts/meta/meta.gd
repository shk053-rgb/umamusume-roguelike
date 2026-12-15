extends Node
## Autoload "Meta": the layer around the races. Rolls events, adds up unlocked upgrades,
## counts race results, picks the ending and saves. The race only READS `mods` and
## `tamamo_mood()`; it never has to know how they were made.

const UPGRADES := "res://data/progression/upgrades.json"
const ENDINGS := "res://data/endings.json"
## Events show up before these scenes (slot 0 first, slot 1 only if the run rolled two).
const EVENT_SLOTS := {"r2_pre": 0, "r4_pre": 1}
const EVENT_FILES := ["stamina", "trust", "mood", "story", "returning"]
## Tamamo-side interludes, unlocked after a finished run. Each plays before the scene in its "next".
const INTERLUDES := ["tam_1", "tam_2", "tam_3", "tam_4"]

var save: Dictionary = {}
var upgrades: Array = [] ## from upgrades.json
var endings: Dictionary = {}
var results: Dictionary = {} ## race number (1-5) -> {"won": bool, "dominant": bool}
var ending_scene: String = "" ## ending picked after race 5
var _shown: Array = []
var events: Array = [] ## the 1-2 events picked for this run
var event_index: int = 0 ## which of `events` the event screen shows next
var next_after_event: String = "" ## where to go when an event is done
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	upgrades = GameState.load_json(UPGRADES).get("upgrades", [])
	endings = GameState.load_json(ENDINGS)
	rng.randomize()
	save = SaveData.load_save()
	GameState.difficulty = save.get("difficulty", "sometimes")


## Call at the start of a run (GameState.start_run does).
func begin_run() -> void:
	save = SaveData.load_save()
	results = {}
	_shown = []
	events = pick_events(rng.randi_range(1, 2))
	event_index = 0
	GameState.add({"mood": int(mods().get("mood", 0)), "trust_tamamo": int(mods().get("trust_tamamo", 0))})


## Everything the race can read. Missing keys mean 0. The race should use:
## stamina (+start stamina), burst_secs (+), tired_secs (- seconds off the tired phase),
## zone (1 = Zone window allowed) and zone_from_race, tamamo_reach (metres, added to her reach).
func mods() -> Dictionary:
	var out := {"stamina": GameState.stat("stamina")}
	for id: String in save.get("unlocked", []):
		var up := _upgrade(id)
		for k: String in up.get("mods", {}):
			out[k] = float(out.get(k, 0)) + float(up["mods"][k])
	## Zone window: from race 4, or race 3 with zone_early. 6 = never.
	out["zone_from_race"] = (4 - int(out.get("zone_early", 0))) if int(out.get("zone", 0)) > 0 else 6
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


## Events for this run, one per slot. Slot n shows before EVENT_SLOTS' scenes, after that many
## races are done (r2_pre: 1, r4_pre: 3); an event with "after_race" N needs N races done.
func pick_events(count: int) -> Array:
	var pool: Array = []
	for f: String in EVENT_FILES:
		pool.append_array(GameState.load_json("res://data/events/%s.json" % f).get("events", []))
	pool = pool.filter(func(e: Dictionary) -> bool: return not e.has("unlock") or Gate.check(str(e["unlock"]), save))
	var weighted: Array = [] ## "weight" N puts an event in N times, so unlocked repeat events come up more
	for e: Dictionary in pool:
		for i in int(e.get("weight", 1)):
			weighted.append(e)
	pool = weighted
	pool.shuffle()
	var picked: Array = []
	for races_done: int in [1, 3].slice(0, count):
		for e: Dictionary in pool:
			if not picked.has(e) and int(e.get("after_race", 0)) <= races_done:
				picked.append(e)
				break
	return picked


## The Tamamo interlude to play before `target` ("scene:r2_pre"), or "" if none is due.
func interlude_before(target: String) -> String:
	for id: String in INTERLUDES:
		if _shown.has(id):
			continue
		var d := GameState.load_json("res://data/scenes/%s.json" % id)
		if str(d.get("next", "")) == target and Gate.check(str(d.get("unlock", "")), save):
			_shown.append(id)
			return id
	return ""


## Apply the option the player picked for an event. Returns its result line.
func choose(event: Dictionary, option: int) -> String:
	var opt: Dictionary = event["options"][option]
	GameState.add(opt.get("effects", {}))
	return opt.get("result", "")


## Race number (1-5) for a race id, from endings.json "race_order". 0 if unknown.
func race_number(race_id: String) -> int:
	return endings.get("race_order", []).find(race_id) + 1


## Call after each race. `dominant` = won by a wide margin.
func record_race(race_id: String, won: bool, dominant: bool = false, place: int = -1) -> void:
	if race_number(race_id) == 0:
		return ## side races (Dicta's night race) do not count toward the season
	results[race_number(race_id)] = {"won": won, "dominant": won and dominant}
	if place > 0: ## finishing place (1 = win), for gates like "race4_place <= 2"
		results[race_number(race_id)]["place"] = place
	if won and race_number(race_id) == 3: ## remembered across runs, for "beat_tamamo_before" gates
		save["flags"] = save.get("flags", {})
		save["flags"]["beat_tamamo"] = true
		SaveData.write(save)


## Remembers that a story scene was shown (for the codex). Saved across runs.
func mark_scene_seen(id: String) -> void:
	var seen: Array = save.get("scenes_seen", [])
	if id != "" and not seen.has(id):
		seen.append(id)
		save["scenes_seen"] = seen
		SaveData.write(save)


func won(n: int) -> bool:
	return results.has(n) and results[n]["won"]


func wins() -> int:
	return results.values().filter(func(r: Dictionary) -> bool: return r["won"]).size()


## Which scene is shown before `scene_id`: returns true (and sets up the event screen) once per slot.
func take_event_for(scene_id: String) -> bool:
	var slot: int = EVENT_SLOTS.get(scene_id, -1)
	if slot < 0 or slot >= events.size() or _shown.has(slot):
		return false
	_shown.append(slot)
	event_index = slot
	return true


## The first rule in data/endings.json that fits the run. Sets and returns the rule.
func ending() -> Dictionary:
	var w := wins()
	for e: Dictionary in endings.get("rules", []):
		if w < int(e.get("min_wins", 0)) or w > int(e.get("max_wins", 5)):
			continue
		if GameState.stat("resolve") < int(e.get("min_resolve", -99)) or GameState.stat("trust_tamamo") < int(e.get("min_trust_tamamo", -99)):
			continue
		if e.get("won", []).any(func(n: int) -> bool: return not won(n)):
			continue
		if e.get("lost", []).any(func(n: int) -> bool: return won(n)):
			continue
		if e.get("dominant", []).any(func(n: int) -> bool: return not (results.has(n) and results[n].get("dominant", false))):
			continue
		ending_scene = e["scene"]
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
	if not save["endings_seen"].has(e.get("scene", "")):
		save["endings_seen"].append(e.get("scene", ""))
		save["ending_first_run"][e.get("scene", "")] = int(save["runs"]) ## which run first got it, for the gallery
	save["memory"].append({"ending": e.get("scene", ""), "line": e.get("memory", ""), "wins": wins()})
	save["memory"] = save["memory"].slice(-3) ## keep only the last 3 runs
	save["checkpoint"] = {} ## the run is over
	SaveData.write(save)


## Remember where the run is, so "Continue" on the title screen can pick it up.
func checkpoint(target: String) -> void:
	save["checkpoint"] = {"target": target, "stats": GameState.stats, "results": results,
		"events": events, "shown": _shown}
	SaveData.write(save)


func has_checkpoint() -> bool:
	return not save.get("checkpoint", {}).is_empty()


func resume() -> void:
	var c: Dictionary = save["checkpoint"]
	GameState.stats = c["stats"]
	events = c["events"]
	_shown = c["shown"]
	results = {}
	for k: String in c["results"]: ## JSON turns the race numbers into text, turn them back
		results[int(k)] = c["results"][k]
	GameState.go_to(c["target"])


## Lines the player has read before (for Skip). Keyed by scene id and a hash of the text.
func is_seen(scene_id: String, text: String) -> bool:
	return (save.get("seen", {}).get(scene_id, []) as Array).has(text.hash())


func mark_seen(scene_id: String, text: String) -> void:
	if is_seen(scene_id, text):
		return
	if not save.has("seen"):
		save["seen"] = {}
	if not save["seen"].has(scene_id):
		save["seen"][scene_id] = []
	save["seen"][scene_id].append(text.hash())
	if not GameState.test_mode: ## tests must not touch the real save file
		SaveData.write(save)


func last_memory() -> String:
	var m: Array = save.get("memory", [])
	return "" if m.is_empty() else str(m[-1].get("line", ""))


func _upgrade(id: String) -> Dictionary:
	for u: Dictionary in upgrades:
		if u["id"] == id:
			return u
	return {}

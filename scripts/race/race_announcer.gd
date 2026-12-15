class_name RaceAnnouncer
extends RefCounted
## Live race calls for the top strip: position changes, 400m and 200m to go, and a status
## call every few seconds while Tamamo waits. Wording is in the race JSON under "announcer".

var lines: Dictionary
var _last_place: int = 0
var _said: Dictionary = {}
var _next_call: float = 9.0


func _init(data: Dictionary) -> void:
	lines = data.announcer


## Returns a new line to show, or "" if nothing to say this step.
func update(sim: RaceSim) -> String:
	var rank := sim.ranking()
	var place := rank.find(sim.me) + 1
	var to_go := float(sim.cfg.length) - sim.me.pos
	var vars := {"place": RaceHud._ordinal(place), "where": _where(sim.me.lane), "leader": rank[0].display_name,
		"tam_place": RaceHud._ordinal(rank.find(sim.tam) + 1), "rival": sim.tam.display_name}
	var out := ""
	if _last_place > 0 and place < _last_place and sim.t > 3.0:
		out = lines.up
	elif _last_place > 0 and place > _last_place + 1:
		out = lines.down
	_last_place = place
	if to_go < 400.0 and not _said.has("f400"):
		_said.f400 = true
		out = lines.f400
	if to_go < 200.0 and not _said.has("f200"):
		_said.f200 = true
		out = lines.f200_ahead if sim.me.pos > sim.tam.pos else lines.f200_behind
	if out == "" and sim.t > _next_call and sim.ai.state == "stalk":
		_next_call = sim.t + 9.0
		out = lines.status
	return out.format(vars)


## Fill in a fixed line ({rival}, {place}) for the screen.
static func fill(line: String, sim: RaceSim) -> String:
	return line.format({"rival": sim.tam.display_name, "place": RaceHud._ordinal(sim.place_of_me())})


static func _where(lane: float) -> String:
	if lane <= 1.2:
		return "along the rail"
	return "on the outside" if lane >= 5.8 else "through the middle"

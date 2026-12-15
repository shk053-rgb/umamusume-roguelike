class_name RaceZone
extends RefCounted
## The Zone (unlocked by an upgrade, from race 4 or 3): in the final stretch, a run of
## perfect-or-good strides ("combo" in a row) tips Oguri into the Zone once per race.
## For "secs" seconds everything goes quiet, she runs "speed" m/s faster and burns no stamina.
## Numbers: tuning.zone in the race JSON (open is set by RaceMods). "from" (metres, optional):
## the Zone can only open from there on, e.g. the Arima Kinen's hill.

var used: bool = false
var until: float = -1.0


func update(sim: RaceSim) -> void:
	var z: Dictionary = sim.cfg.get("zone", {})
	if used or not z.get("open", false) or sim.phase < 2 or sim.tired or sim.me.pos < float(z.get("from", 0.0)):
		return
	if sim.stride.combo >= int(z.combo):
		used = true
		until = sim.t + float(z.secs)
		sim.events.append({"k": "zone"})


func active(sim: RaceSim) -> bool:
	return sim.t < until


func bonus(sim: RaceSim) -> float:
	return float(sim.cfg.zone.speed) if active(sim) else 0.0

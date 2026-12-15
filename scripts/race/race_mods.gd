class_name RaceMods
extends RefCounted
## Applies the run's permanent upgrades (Meta.mods(), data/progression/upgrades.json) to a copy
## of the race data, so "Race again" never stacks them:
## - stamina: more starting (and maximum) stamina.
## - burst_secs: the spurt can be held longer (the gold release window moves later too).
## - tired_secs: the spurt's stamina cost (paid back after letting go) is smaller,
##   20% less per second of tired_secs.
## - tamamo_reach: metres added to the rival's White Lightning reach (negative = shorter).
## - zone: whether the Zone can open in this race (see RaceZone).


static func apply(data: Dictionary, mods: Dictionary, zone_open: bool) -> Dictionary:
	var d := data.duplicate(true)
	var t: Dictionary = d.tuning
	t.start_stamina = 100.0 + float(mods.get("stamina", 0.0))
	t.max_hold = float(t.max_hold) + float(mods.get("burst_secs", 0.0))
	var sweet: Array = t.get("sweet", [4.5, 6.0])
	t.sweet = [float(sweet[0]) + float(mods.get("burst_secs", 0.0)), float(sweet[1]) + float(mods.get("burst_secs", 0.0))]
	t.debt_rate = float(t.debt_rate) * maxf(0.4, 1.0 - 0.2 * float(mods.get("tired_secs", 0.0)))
	t.tamamo.reach = float(t.tamamo.reach) + float(mods.get("tamamo_reach", 0.0))
	var z: Dictionary = t.get("zone", {"combo": 8, "secs": 4.0, "speed": 1.2})
	z.open = zone_open
	t.zone = z
	return d

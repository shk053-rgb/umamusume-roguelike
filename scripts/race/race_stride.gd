class_name RaceStride
extends RefCounted
## Rhythm strides. Notes scroll toward a hit ring: one on every beat, and from the final
## stretch an extra off-beat note between every other pair. Tap STRIDE as a note reaches
## the ring: PERFECT and GOOD build momentum (speed) and the spurt gauge; a note you let
## slip past is a MISS. Momentum burns stamina and fades if you stop hitting notes.

var mom: float = 0.3 ## 0..1
var combo: int = 0
var max_combo: int = 0
var gauge: float = 30.0 ## 0..100, spurt power (see RaceSim.spurt_power)
var notes: Array[Dictionary] = [] ## {"t": time, "off": bool, "hit": "" | grade, "tapped": bool}
var note_until: float = 0.0
var stats := {"perfect": 0, "good": 0, "miss": 0, "drafted": 0.0, "blocked": 0.0, "overtakes": 0, "release": 0}


static func gauge_cfg(cfg: Dictionary) -> Dictionary:
	return cfg.get("gauge", {"perfect": 5.0, "good": 2.5, "miss": 4.0, "start": 30.0, "min_power": 0.7})


func setup(cfg: Dictionary) -> void:
	gauge = float(gauge_cfg(cfg).start)


## Keep about 4 seconds of notes queued ahead of time t.
func add_notes(cfg: Dictionary, t: float, phase: int) -> void:
	var beat: float = cfg.beat
	while note_until < t + 4.0:
		note_until += beat
		notes.append({"t": note_until, "off": false, "hit": "", "tapped": false})
		if phase >= int(cfg.get("off_beat_from", 2)) and roundi(note_until / beat) % 2 == 0:
			notes.append({"t": note_until + beat / 2.0, "off": true, "hit": "", "tapped": false})


## Drop notes due before time t (used after a story pause so nobody gets a free MISS).
func clear_until(t: float) -> void:
	notes = notes.filter(func(n: Dictionary) -> bool: return n.t > t)


## Grade a tap at race time t. Returns "perfect", "good", "miss", or "" if ignored
## (a tap with no note anywhere near it, so mashing between notes does nothing).
func tap(cfg: Dictionary, t: float) -> String:
	var best: Dictionary = {}
	for n: Dictionary in notes:
		if n.hit == "" and absf(n.t - t) <= float(cfg.good) and (best.is_empty() or absf(n.t - t) < absf(best.t - t)):
			best = n
	if best.is_empty():
		for n: Dictionary in notes:
			if n.hit == "" and absf(n.t - t) <= float(cfg.good) * 1.8:
				return judge(cfg, "miss", {})
		return ""
	best.tapped = true
	return judge(cfg, "perfect" if absf(best.t - t) <= float(cfg.perfect) else "good", best)


## Notes nobody hit become a MISS once they pass. Returns how many.
func expire(cfg: Dictionary, t: float, tired: bool) -> int:
	var missed := 0
	for n: Dictionary in notes:
		if n.hit == "" and t > float(n.t) + float(cfg.good):
			if tired:
				n.hit = "miss"
			else:
				judge(cfg, "miss", n)
				missed += 1
	while not notes.is_empty() and float(notes[0].t) < t - 2.0:
		notes.pop_front()
	return missed


func judge(cfg: Dictionary, grade: String, note: Dictionary) -> String:
	var g := gauge_cfg(cfg)
	if not note.is_empty():
		note.hit = grade
	if grade == "perfect":
		mom += float(cfg.gain_perfect)
		combo += 1
		gauge += float(g.perfect)
	elif grade == "good":
		mom += float(cfg.gain_good)
		combo += 1
		gauge += float(g.good)
	else:
		var tapped: bool = note.is_empty() or note.get("tapped", false)
		mom -= float(cfg.miss_loss) if tapped else float(cfg.get("auto_miss_loss", 0.035))
		combo = 0
		gauge -= float(g.miss)
	mom = clampf(mom, float(cfg.get("mom_floor", 0.0)), 1.0)
	gauge = clampf(gauge, 0.0, 100.0)
	max_combo = maxi(max_combo, combo)
	stats[grade] += 1
	return grade


func decay(cfg: Dictionary, dt: float) -> void:
	mom = maxf(float(cfg.get("mom_floor", 0.0)), mom - float(cfg.mom_decay) * dt) ## mom_floor: beginner safety net


func taps() -> int:
	return stats.perfect + stats.good + stats.miss


## Share of notes hit (0..1).
func hit_rate() -> float:
	return float(stats.perfect + stats.good) / maxf(1.0, float(taps()))

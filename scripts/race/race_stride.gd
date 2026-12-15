class_name RaceStride
extends RefCounted
## Tap STRIDE on the beat (a click every "beat" seconds) to build momentum.
## Momentum adds speed but also burns stamina, and it fades if you stop tapping.

var mom: float = 0.3 ## 0..1
var combo: int = 0
var last_tap: float = -9.0
var stats := {"perfect": 0, "good": 0, "miss": 0, "drafted": 0.0, "blocked": 0.0, "overtakes": 0}


## Grade a tap at race time t. Returns "perfect", "good", "miss", or "" if ignored (mashing).
func tap(cfg: Dictionary, t: float) -> String:
	var beat: float = cfg.beat
	if t - last_tap < beat * 0.45:
		return ""
	last_tap = t
	var phase := t / beat
	var err := absf(phase - roundf(phase)) * beat
	var grade := "miss"
	if err <= float(cfg.perfect):
		grade = "perfect"
		mom += float(cfg.gain_perfect)
		combo += 1
	elif err <= float(cfg.good):
		grade = "good"
		mom += float(cfg.gain_good)
		combo += 1
	else:
		mom -= float(cfg.miss_loss)
		combo = 0
	mom = clampf(mom, 0.0, 1.0)
	stats[grade] += 1
	return grade


func decay(cfg: Dictionary, dt: float) -> void:
	mom = maxf(0.0, mom - float(cfg.mom_decay) * dt)


func taps() -> int:
	return stats.perfect + stats.good + stats.miss

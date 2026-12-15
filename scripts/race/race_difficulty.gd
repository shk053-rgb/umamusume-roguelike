class_name RaceDifficulty
extends RefCounted
## Easy / Normal from data/difficulty.json, chosen in Settings (saved as "race_mode").
## apply() changes a copy of a race's data (after the upgrades), so nothing stacks.


static func modes() -> Dictionary:
	return RaceExtras._json("res://data/difficulty.json").get("modes", {})


static func current() -> String:
	var d := RaceExtras._json("res://data/difficulty.json")
	return str(Audio.settings.get("race_mode", d.get("default", "normal")))


static func apply(data: Dictionary) -> Dictionary:
	var m: Dictionary = modes().get(current(), {})
	var t: Dictionary = data.tuning
	if m.has("good_window"):
		t.good = maxf(float(t.get("good", 0.15)), float(m.good_window))
	if m.has("perfect_window"):
		t.perfect = maxf(float(t.get("perfect", 0.075)), float(m.perfect_window))
	if m.has("miss_loss_mult"):
		t.miss_loss = float(t.get("miss_loss", 0.05)) * float(m.miss_loss_mult)
		t.auto_miss_loss = float(t.get("auto_miss_loss", 0.035)) * float(m.miss_loss_mult)
	if m.has("sweet_widen"):
		var s: Array = t.get("sweet", [4.5, 6.0])
		var w := float(m.sweet_widen)
		t.sweet = [float(s[0]) - w, minf(float(s[1]) + w, float(t.max_hold) - 0.1)]
	if m.has("rival_slower"):
		for k: String in ["early", "after"]:
			if t.tamamo.has(k):
				t.tamamo[k] = float(t.tamamo[k]) - float(m.rival_slower)
	if m.has("react"):
		t.react = float(m.react)
	if m.has("stamina"):
		t.start_stamina = float(t.get("start_stamina", 100.0)) + float(m.stamina)
	return data

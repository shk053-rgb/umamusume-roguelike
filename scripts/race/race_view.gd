class_name RaceView
extends Control
## Draws the track, runners, the beat ring under Oguri, tags (DRAFTING, BLOCKED, GAP),
## stride popups, speed lines, zoom and shake, the announcer strip and the cutscene.
## Big centre text (overlay) and the popups are set by race_screen.gd.

const TURF := Color("#2f7a3c")
const TURF_B := Color("#358544")
const STRIP_H := 56.0
const GOLD := Color("#ffd23f")
const GREEN := Color("#7be07b")

var sim: RaceSim
var cam: float = 0.0
var zoom: float = 1.0
var shake: float = 0.0 ## Pixels; fades out by itself.
var frozen: bool = false ## True during the cutscene: only Tamamo moves.
var racing: bool = false ## Show the beat ring and gap arrow.
var overlay: String = ""
var sub_lines: PackedStringArray = []
var glance: bool = false ## "!" over Tamamo when she changes plan.
var head_on_t: float = 0.0
var flash: float = 0.0 ## White flash strength (cutscene).
var call_text: String = "" ## Announcer line in the top strip.
var call_t: float = 0.0
var pops: Array[Dictionary] = [] ## {txt, col, size, t}
var _off := Vector2.ZERO ## Shake offset for this frame.
var punch: float = 0.0 ## Camera punch: a quick extra zoom that snaps back (release, White Lightning).
var flash_col := Color.WHITE ## Flash tint (blue-white for White Lightning).
var sparks: Array[Dictionary] = [] ## {p, v, life, t, col}; p is relative to Oguri's feet
var rings: Array[Dictionary] = [] ## Shockwave rings at Oguri: {t, col, life}
var bolt_t: float = 9.0 ## Time since White Lightning (draws the bolt for a moment)
var _me_at := Vector2.ZERO ## Where Oguri was drawn last frame (screen)
var _tam_at := Vector2.ZERO


## Effects strength: Settings > "Reduce screen shake and flashes" turns them down.
func fx() -> float:
	return 0.35 if GameState.reduce_motion else 1.0


## Screen shake in pixels, capped so the runners stay readable.
func kick_shake(px: float) -> void:
	shake = clampf(maxf(shake, px * fx()), 0.0, 14.0)


func kick_flash(a: float, col: Color = Color.WHITE) -> void:
	flash = maxf(flash, a * (0.5 if GameState.reduce_motion else 1.0))
	flash_col = col


## Little sparks off Oguri's feet for a good tap (bigger and gold for PERFECT).
func spark(grade: String) -> void:
	var n := 6 if grade == "perfect" else 3
	var col := GOLD if grade == "perfect" else Color(1, 1, 1, 0.9)
	for i in n:
		var ang := randf_range(PI * 0.85, PI * 1.45) ## up and back, like kicked-up turf
		sparks.append({"p": Vector2.ZERO, "v": Vector2.from_angle(ang) * randf_range(90.0, 170.0), "life": 0.35, "t": 0.0, "col": col})


## PERFECT RELEASE: camera punch, a gold shockwave and a burst of sparks.
func release_burst() -> void:
	punch = maxf(punch, 0.14 * fx())
	kick_shake(8.0)
	kick_flash(0.35, Color("#fff3c4"))
	rings.append({"t": 0.0, "col": GOLD, "life": 0.5})
	for i in 14:
		var ang := TAU * i / 14.0 + randf_range(-0.1, 0.1)
		sparks.append({"p": Vector2(0, -20), "v": Vector2.from_angle(ang) * randf_range(180.0, 280.0), "life": 0.45, "t": 0.0, "col": GOLD})


## SPURT pressed: a blue ring and a small punch (the big one waits for the release).
func spurt_start() -> void:
	punch = maxf(punch, 0.06 * fx())
	kick_shake(10.0)
	kick_flash(0.45)
	rings.append({"t": 0.0, "col": Color("#5fd0ff"), "life": 0.4})


## Tamamo's White Lightning: blue-white flash, hard punch, a bolt onto her.
func lightning() -> void:
	punch = maxf(punch, 0.12 * fx())
	kick_shake(14.0)
	kick_flash(0.7, Color("#d8ecff"))
	bolt_t = 0.0


func pop(txt: String, col: Color, fs: int = 18) -> void:
	pops.append({"txt": txt, "col": col, "size": fs, "t": 0.0})


func announce(txt: String) -> void:
	call_text = txt
	call_t = 0.0


func _process(dt: float) -> void:
	if sim == null:
		return
	head_on_t = maxf(0.0, head_on_t - dt)
	call_t += dt
	shake *= pow(0.88, dt * 60.0)
	punch *= pow(0.82, dt * 60.0)
	bolt_t += dt
	for sp in sparks:
		sp.t += dt
		sp.p += sp.v * dt
		sp.v *= pow(0.9, dt * 60.0)
	sparks = sparks.filter(func(sp: Dictionary) -> bool: return sp.t < sp.life)
	for r in rings:
		r.t += dt
	rings = rings.filter(func(r: Dictionary) -> bool: return r.t < r.life)
	if not frozen:
		flash = maxf(0.0, flash - dt * 3.0)
	zoom += ((1.15 if sim.holding else 1.0) - zoom) * minf(1.0, dt * 3.6)
	for p in pops:
		p.t += dt
	pops = pops.filter(func(p: Dictionary) -> bool: return p.t < 0.7)
	var target := sim.tam.pos + 8.0 if frozen else sim.me.pos + 6.0
	cam += (target - cam) * (0.18 if frozen else 0.3)
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var w := size.x
	var h := size.y - RaceHighway.HEIGHT ## the note lane (RaceHighway) sits under the track
	var length: float = sim.cfg.length
	var ppm := maxf(6.5, w / 80.0) * zoom * (1.0 + punch)
	var font := MangaTheme.body()
	var now := Time.get_ticks_msec() / 1000.0
	_off = Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)) * shake
	draw_set_transform(_off)
	var to_x := func(m: float) -> float: return (m - cam) * ppm + w * 0.4
	var n_lanes: float = sim.cfg.lanes
	var lane_h := (h - STRIP_H - 32.0) / n_lanes
	var lane_y := func(l: float) -> float: return STRIP_H + 18.0 + lane_h * (l + 0.5)
	draw_rect(Rect2(-20, -20, w + 40, h + 40), TURF)
	var m := floorf((cam - w / ppm) / 10.0) * 10.0
	while m < cam + w / ppm:
		if int(m / 10.0) % 2 == 0:
			draw_rect(Rect2(to_x.call(m), STRIP_H, 10.0 * ppm, h), TURF_B)
		if int(m) % 100 == 0 and m > 0.0 and m <= length:
			var x: float = to_x.call(m)
			if m == length:
				for yy in range(int(STRIP_H + 8), int(h - 6), 10):
					draw_rect(Rect2(x - 4, yy, 8, 10), Color("#111") if (yy / 10) % 2 else Color.WHITE)
			else:
				draw_rect(Rect2(x - 1, STRIP_H + 8, 2, h), Color(1, 1, 1, 0.5))
		m += 10.0
	for l in range(1, int(n_lanes)):
		var y: float = STRIP_H + 18.0 + lane_h * l
		draw_line(Vector2(0, y), Vector2(w, y), Color(1, 1, 1, 0.07))
	draw_rect(Rect2(-20, STRIP_H + 4, w + 40, 4), Color("#f4f4ee"))
	draw_rect(Rect2(-20, h - 6, w + 40, 4), Color("#f4f4ee"))
	_speed_lines(w, h, now)
	draw_set_transform(Vector2.ZERO) # runners get the shake through their position
	var s := maxf(2.4, lane_h * 0.16)
	var order := sim.runners.duplicate()
	order.sort_custom(func(a: RaceRunner, b: RaceRunner) -> bool: return a.lane < b.lane)
	for u: RaceRunner in order:
		var x: float = to_x.call(u.pos)
		var at := Vector2(x, lane_y.call(u.lane)) + _off
		if u == sim.me:
			_me_at = at
		elif u == sim.tam:
			_tam_at = at
		if x > -80.0 and x < w + 80.0:
			_runner(u, at, s, lane_h, now, font)
	draw_set_transform(Vector2.ZERO)
	_draw_fx(s)
	if frozen:
		draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.08, 0.16, 0.4))
	if flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(flash_col, flash))
	_draw_strip(w, length, font)
	if overlay != "":
		var big := MangaTheme.display()
		var fs := minf(76.0, w / 8.0)
		fs = minf(fs, fs * w * 0.9 / maxf(1.0, big.get_string_size(overlay, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x))
		draw_string_outline(big, Vector2(0, h * 0.42), overlay, HORIZONTAL_ALIGNMENT_CENTER, w, int(fs), 12, Color(0, 0, 0, 0.85))
		draw_string(big, Vector2(0, h * 0.42), overlay, HORIZONTAL_ALIGNMENT_CENTER, w, int(fs), Color("#ffe57a"))
		for i in sub_lines.size():
			draw_string_outline(font, Vector2(0, h * 0.42 + 36 + i * 26), sub_lines[i], HORIZONTAL_ALIGNMENT_CENTER, w, 20, 6, Color(0, 0, 0, 0.7))
			draw_string(font, Vector2(0, h * 0.42 + 36 + i * 26), sub_lines[i], HORIZONTAL_ALIGNMENT_CENTER, w, 20)


func _runner(u: RaceRunner, at: Vector2, s: float, lane_h: float, now: float, font: Font) -> void:
	var is_me := u == sim.me
	var is_tam := u == sim.tam
	var ring := at + Vector2(0, 5.4 * s)
	if is_me and racing:
		var ph := fmod(sim.t / float(sim.cfg.beat), 1.0)
		_ellipse(ring, 3.4 * s * (1.0 + (1.0 - ph) * 0.9), Color(1, 0.82, 0.25, 0.3 + 0.7 * ph), 2.0)
		_ellipse(ring, 3.4 * s, GOLD, 3.0)
		if sim.holding:
			_spurt_aura(at, s, now)
		if sim.lanes.drafting:
			for i in 3:
				var xx := at.x + 2.0 * s + fmod(now * 160.0 + i * 20.0, 40.0)
				var yy := at.y - 3.0 * s + i * 3.0 * s
				draw_line(Vector2(xx, yy), Vector2(xx + 18, yy), Color(0.48, 0.88, 0.48, 0.7), 2.0)
	elif is_tam:
		_ellipse(ring, 3.4 * s, Color("#5fb4ff"), 2.5)
	var struck := is_tam and sim.ai.state == "fired" and (frozen or sim.t - sim.ai.fired_t < 3.0)
	if struck:
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(at + Vector2(-i * 16.0 - 10.0, -2.0 * s + (-7.0 if i % 2 else 7.0)))
		draw_polyline(pts, Color(0.78, 0.92, 1.0, 0.9), 3.0)
	var speed := 9.0 + sim.me.v * 0.35 if is_me else 13.0
	var ph2 := 1.0 if frozen and not is_tam else now * speed + u.lane * 1.7
	if is_me and racing and not frozen:
		ph2 = sim.t / float(sim.cfg.beat) * PI ## Oguri's feet land on the beat
	var length: float = sim.cfg.length
	var lunge := 0.35 if is_me and u.pos > length - 25.0 and u.pos < length + 5.0 else 0.0
	RunnerArt.draw(self, u, at, s, ph2, struck, lunge)
	var col := GOLD if is_me else (Color("#bfe2ff") if is_tam else Color(1, 1, 1, 0.8))
	var top := at.y - 8.2 * s
	draw_string(font, Vector2(at.x - 70, top), u.short_name, HORIZONTAL_ALIGNMENT_CENTER, 140, 13 if is_me or is_tam else 11, col)
	if is_me and sim.lanes.blocked:
		draw_string(font, Vector2(at.x - 70, top - 15), "BLOCKED", HORIZONTAL_ALIGNMENT_CENTER, 140, 13, Color("#ff8a80"))
	elif is_me and sim.lanes.drafting:
		draw_string(font, Vector2(at.x - 70, top - 15), "DRAFTING", HORIZONTAL_ALIGNMENT_CENTER, 140, 13, GREEN)
	if is_tam and head_on_t > 0.0:
		draw_string(font, Vector2(at.x - 70, top - 15), "HEAD-ON!", HORIZONTAL_ALIGNMENT_CENTER, 140, 14, Color("#5fb4ff"))
	if is_tam and glance:
		draw_string(font, Vector2(at.x - 20, top - 18), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 26, GOLD)
	if is_me and racing and sim.t < sim.lanes.gap_until:
		var blink := int(now / 0.15) % 2 == 0
		var arrow := "UP GAP" if sim.lanes.gap_dir < 0 else "DOWN GAP"
		draw_string(font, Vector2(at.x + 6.0 * s, at.y + sim.lanes.gap_dir * lane_h), arrow, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GREEN if blink else Color("#c8ffc8"))
	if is_me:
		for p in pops:
			var a: float = 1.0 - p.t / 0.7
			draw_string_outline(font, Vector2(at.x - 100, top - 34 - (1.0 - a) * 24), p.txt, HORIZONTAL_ALIGNMENT_CENTER, 200, p.size, 4, Color(0, 0, 0, 0.5 * a))
			draw_string(font, Vector2(at.x - 100, top - 34 - (1.0 - a) * 24), p.txt, HORIZONTAL_ALIGNMENT_CENTER, 200, p.size, Color(p.col, a))


## Spurt: blue streaks behind Oguri and a ring that fills while SPURT is held.
## The gold arc is the release window (let go there for a PERFECT RELEASE).
func _spurt_aura(at: Vector2, s: float, now: float) -> void:
	for i in 5:
		var yy := at.y - 6.0 * s + i * 2.6 * s
		var xx := at.x - 4.0 * s - fmod(now * 330.0 + i * 37.0, 60.0)
		draw_line(Vector2(xx, yy), Vector2(xx - 30.0, yy), Color(0.37, 0.82, 1.0, 0.55), 3.0)
	var c := at + Vector2(0, -2.5 * s)
	var r := 8.2 * s
	var mx: float = sim.cfg.max_hold
	var sweet: Array = sim.cfg.get("sweet", [4.5, 6.0])
	var ang := func(sec: float) -> float: return -PI / 2.0 + sec / mx * TAU
	draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.15), 4.0)
	draw_arc(c, r, ang.call(float(sweet[0])), ang.call(float(sweet[1])), 16, Color(1, 0.82, 0.25, 0.85), 5.0)
	draw_arc(c, r - 4.0, -PI / 2.0, ang.call(sim.held), 48, Color("#5fd0ff"), 2.5)


func _ellipse(c: Vector2, r: float, col: Color, width: float) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, 0.28))
	draw_arc(Vector2.ZERO, r, 0, TAU, 32, col, width)
	draw_set_transform(Vector2.ZERO)


## Streaks that get thicker the faster Oguri runs: white, blue while SPURT is held,
## gold during the kick after a PERFECT RELEASE. Kept faint so runners stay readable.
func _speed_lines(w: float, h: float, now: float) -> void:
	var fast := maxf(0.0, sim.me.v - 16.0) / 5.0
	if frozen or not racing or fast < 0.05:
		return
	var col := Color.WHITE
	if sim.t < sim.kick_until:
		col = GOLD
	elif sim.holding:
		col = Color("#9fe0ff")
	for i in int(14.0 * fast + 3.0):
		var y := STRIP_H + 12.0 + fmod(i * 97.0, h - STRIP_H - 20.0)
		var x := (w + 200.0) - fmod(now * 1000.0 * (0.8 + fast) + i * 173.0, w + 400.0)
		draw_line(Vector2(x, y), Vector2(x + 40.0 + 120.0 * fast, y), Color(col, minf(0.45, fast * 0.6)), 2.0)


## Sparks, shockwave rings and the White Lightning bolt (screen space, over the runners).
func _draw_fx(s: float) -> void:
	var feet := _me_at + Vector2(0, 5.0 * s)
	for sp in sparks:
		var a: float = 1.0 - sp.t / sp.life
		var p: Vector2 = feet + sp.p
		var tail: Vector2 = sp.v * 0.03
		draw_line(p - tail, p, Color(sp.col, a), 2.5 if sp.col == GOLD else 2.0)
	for r in rings:
		var q: float = r.t / r.life
		var c := _me_at + Vector2(0, -2.5 * s)
		draw_arc(c, 10.0 * s * (0.6 + q * 1.6), 0.0, TAU, 40, Color(r.col, (1.0 - q) * 0.9), 5.0 * (1.0 - q) + 1.0)
	if bolt_t < 0.35 and _tam_at != Vector2.ZERO:
		var a := 1.0 - bolt_t / 0.35
		var pts := PackedVector2Array()
		var top := Vector2(_tam_at.x + 40.0, STRIP_H)
		for i in 8:
			var q := i / 7.0
			var p := top.lerp(_tam_at + Vector2(0, -4.0 * s), q)
			pts.append(p + Vector2((18.0 if i % 2 else -18.0) * (1.0 - q), 0))
		draw_polyline(pts, Color(0.85, 0.95, 1.0, a), 6.0)
		draw_polyline(pts, Color(1, 1, 1, a), 2.0)


## Top strip: everyone's progress, plus the announcer's latest call.
func _draw_strip(w: float, length: float, font: Font) -> void:
	draw_rect(Rect2(0, 0, w, STRIP_H - 4), Color("#0f2a19"))
	var y := STRIP_H * 0.72
	draw_rect(Rect2(16, y - 1, w - 32, 2), Color(1, 1, 1, 0.25))
	for u in sim.runners:
		var x := 16.0 + (w - 32.0) * clampf(u.pos / length, 0.0, 1.0)
		var big := u == sim.me or u == sim.tam
		draw_circle(Vector2(x, y), 6.0 if big else 4.0, GOLD if u == sim.me else (Color("#5fb4ff") if u == sim.tam else Color(1, 1, 1, 0.5)))
	var a := minf(1.0, 1.4 - call_t / 4.0)
	if call_text != "" and a > 0.0:
		draw_string(font, Vector2(0, y - 14), call_text, HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color(1, 1, 1, a))

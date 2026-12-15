class_name RaceCut
extends RefCounted
## The White Lightning freeze-frame: everything stops, the screen flashes, and Tamamo
## slides past everyone in her reach, naming them one by one.

signal finished(safe: bool)

var _view: RaceView
var _sim: RaceSim
var _e: Dictionary = {}
var _t: float = 0.0
var _dur: float = 1.0


func setup(screen: Control) -> void:
	_view = screen.view
	_sim = screen.sim


func begin(e: Dictionary) -> void:
	_e = e
	_t = 0.0
	_dur = 2.6 + 0.25 * e.passed.size()
	_sim.tam.pos = e.from
	_view.frozen = true
	_view.overlay = "WHITE LIGHTNING"


func update(dt: float) -> void:
	_t += dt
	var k := _t / _dur
	_view.flash = (1.0 - (k - 0.22) / 0.08 if k > 0.22 and k < 0.3 else 0.0) * (0.5 if GameState.reduce_motion else 1.0)
	var ease := clampf((k - 0.25) / 0.55, 0.0, 1.0)
	_sim.tam.pos = lerpf(_e.from, _e.to, 1.0 - pow(1.0 - ease, 3.0))
	var names: Array = _e.passed
	var shown := clampi(int((k - 0.3) / 0.5 * names.size()) + 1, 0, names.size()) if k > 0.3 else 0
	_view.sub_lines = []
	if shown > 0:
		_view.sub_lines.append("Passes " + ", ".join(names.slice(0, shown)))
	if k > 0.8:
		_view.sub_lines.append("Oguri is out of her reach!" if _e.safe else "She flashed past Oguri. Spurt at half power.")
	if k >= 1.0:
		_sim.tam.pos = _e.to
		_view.frozen = false
		_view.flash = 0.0
		_view.overlay = ""
		_view.sub_lines = []
		finished.emit(_e.safe)

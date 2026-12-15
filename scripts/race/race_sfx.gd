class_name RaceSfx
extends AudioStreamPlayer
## Placeholder race sounds made from simple tones and noise, so no audio files are needed.
## play_sfx("perfect") etc. If an "Audio" autoload with play_sfx() exists, it is used
## instead, so real sound files can replace these later without touching the race code.

const RATE := 22050.0
const SOUNDS := {
	"beat": [[1400.0, 0.03, 0.05, "square"]],
	"perfect": [[880.0, 0.09, 0.12, "tri"], [1320.0, 0.12, 0.06, "tri"]],
	"good": [[660.0, 0.08, 0.1, "tri"]],
	"miss": [[140.0, 0.12, 0.15, "sine"]],
	"spurt": [[0.0, 0.7, 0.3, "noise"]],
	"lightning": [[0.0, 1.2, 0.5, "noise"], [55.0, 0.9, 0.4, "sine"]],
	"gap": [[990.0, 0.08, 0.07, "square"]],
	"overtake": [[660.0, 0.07, 0.1, "tri"], [990.0, 0.1, 0.1, "tri", 0.07]],
	"win": [[523.0, 0.2, 0.15, "tri"], [659.0, 0.2, 0.15, "tri", 0.15], [784.0, 0.4, 0.15, "tri", 0.3]],
}

var crowd: float = 0.0 ## Crowd noise volume, 0..1. The race screen raises it near the finish.
var muted: bool = false
var _voices: Array[Dictionary] = []
var _noise_lp: float = 0.0
var _crowd_lp: float = 0.0
var _playback: AudioStreamGeneratorPlayback


func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.1
	stream = gen
	play()
	_playback = get_stream_playback()


func play_sfx(id: String) -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx(id)
		return
	for v: Array in SOUNDS.get(id, []):
		var delay: float = v[4] if v.size() > 4 else 0.0
		_voices.append({"f": v[0], "dur": v[1], "vol": v[2], "type": v[3], "t": -delay})


func _process(_dt: float) -> void:
	if _playback == null:
		return
	var dt := 1.0 / RATE
	for i in _playback.get_frames_available():
		var s := 0.0
		for v in _voices:
			v.t += dt
			if v.t < 0.0 or v.t > v.dur:
				continue
			var env: float = v.vol * pow(1.0 - v.t / v.dur, 2.0)
			s += _wave(v.type, v.f * v.t) * env
		_crowd_lp += (randf_range(-1.0, 1.0) - _crowd_lp) * 0.08
		s += _crowd_lp * crowd * 0.5
		s = 0.0 if muted else clampf(s, -1.0, 1.0)
		_playback.push_frame(Vector2(s, s))
	_voices = _voices.filter(func(v: Dictionary) -> bool: return v.t <= v.dur)


func _wave(type: String, cycles: float) -> float:
	var p := fmod(cycles, 1.0)
	match type:
		"square":
			return 1.0 if p < 0.5 else -1.0
		"tri":
			return 4.0 * absf(p - 0.5) - 1.0
		"noise":
			_noise_lp += (randf_range(-1.0, 1.0) - _noise_lp) * 0.5
			return _noise_lp
	return sin(TAU * p)

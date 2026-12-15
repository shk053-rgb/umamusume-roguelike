class_name RaceSfx
extends AudioStreamPlayer
## Crowd noise for the race, generated on the fly (no audio file needed). It gets louder
## towards the finish. One-shot sounds (strides, spurt, White Lightning...) go through
## the Audio autoload instead: Audio.play("perfect") etc.

const RATE := 22050.0

var crowd: float = 0.0 ## Crowd noise volume, 0..1. The race screen raises it near the finish.
var _lp: float = 0.0
var _playback: AudioStreamGeneratorPlayback


func _ready() -> void:
	bus = "SFX"
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.1
	stream = gen
	play()
	_playback = get_stream_playback()


func _process(_dt: float) -> void:
	if _playback == null:
		return
	for i in _playback.get_frames_available():
		_lp += (randf_range(-1.0, 1.0) - _lp) * 0.08
		var s := _lp * crowd * 0.5
		_playback.push_frame(Vector2(s, s))

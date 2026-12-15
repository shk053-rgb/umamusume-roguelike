extends Node
## Autoload "Audio": Music and SFX buses, saved volume settings, and sound hooks.
## Audio.play("burst") looks for assets/audio/sfx/burst.ogg (or .wav); if there is no file it plays a
## quiet generated placeholder beep. Audio.play_music("race") does the same from assets/audio/music/
## but stays silent when no file exists. See assets/audio/README.md for the list of sounds we need.

const SPEEDS := [["Slow", 35.0], ["Normal", 70.0], ["Fast", 140.0], ["Instant", 9999.0]]
## placeholder look: [start Hz, end Hz, seconds, noise 0-1, volume]
const PLACEHOLDERS := {
	"start_gun": [180.0, 90.0, 0.25, 0.7, 0.4],
	"burst": [220.0, 880.0, 0.5, 0.0, 0.3],
	"white_lightning": [1200.0, 200.0, 0.6, 0.6, 0.35],
	"finish": [660.0, 880.0, 0.4, 0.0, 0.3],
	"blip": [900.0, 900.0, 0.03, 0.0, 0.12],
	"beat": [1400.0, 1400.0, 0.03, 0.0, 0.06],
	"perfect": [1320.0, 1500.0, 0.1, 0.0, 0.14],
	"good": [660.0, 700.0, 0.08, 0.0, 0.12],
	"miss": [150.0, 110.0, 0.12, 0.2, 0.18],
	"gap": [990.0, 990.0, 0.08, 0.0, 0.08],
	"overtake": [660.0, 1100.0, 0.18, 0.0, 0.14],
	"win": [523.0, 1046.0, 0.6, 0.0, 0.18],
	"kick": [150.0, 45.0, 0.16, 0.0, 0.4],
	"hat": [8000.0, 8000.0, 0.03, 1.0, 0.04],
	"snare": [260.0, 180.0, 0.12, 0.8, 0.14],
	"spurt_note": [988.0, 1175.0, 0.1, 0.0, 0.06],
	"release": [784.0, 1568.0, 0.4, 0.0, 0.2],
	"overrun": [120.0, 80.0, 0.4, 0.3, 0.2],
	"click": [800.0, 600.0, 0.04, 0.0, 0.1],
}
const VOICES := 10 ## sounds that can overlap (a stride tick on top of the spurt whoosh)

const NOTE_SPEEDS := [["Slow", 0.75], ["Normal", 1.0], ["Fast", 1.35]]
## Saved player settings. timing_offset_ms / note_speed / high_contrast are read through GameState.
var settings: Dictionary = {"music": 0.8, "sfx": 0.8, "text_speed": 1,
		"timing_offset_ms": 0.0, "note_speed": 1, "high_contrast": false}
var played: Array[String] = [] ## names played, for tests
var _cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _music_player := AudioStreamPlayer.new()
var _crowd_player := AudioStreamPlayer.new()
var current_music: String = ""
const STINGS := ["victory", "defeat"] ## music tracks that play once and do not loop
const CROWD_DB := -14.0


func _ready() -> void:
	for b in ["Music", "SFX"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM ## generated sounds cannot use the web "sample" mode
		add_child(p)
		_sfx_players.append(p)
	_music_player.bus = "Music"
	_music_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_music_player)
	_crowd_player.bus = "SFX"
	_crowd_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_crowd_player.volume_db = CROWD_DB
	add_child(_crowd_player)
	get_tree().node_added.connect(_on_node_added)
	settings.merge(Meta.save.get("settings", {}), true)
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(float(settings["music"]), 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(float(settings["sfx"]), 0.0001)))


func save_settings() -> void:
	Meta.save["settings"] = settings
	SaveData.write(Meta.save)


func text_cps() -> float:
	return float(SPEEDS[clampi(int(settings["text_speed"]), 0, SPEEDS.size() - 1)][1])


func play(sound: String) -> void:
	played.append(sound)
	var s := _stream("sfx", sound)
	if s != null:
		var p := _sfx_players[_next_voice]
		_next_voice = (_next_voice + 1) % VOICES
		p.stream = s
		p.play()


func play_music(track: String) -> void:
	played.append("music:" + track)
	if track == current_music and _music_player.playing:
		return ## already on, do not restart it on every scene change
	current_music = track
	var s := _stream("music", track)
	if s != null:
		_set_loop(s, not (track in STINGS))
		_music_player.stream = s
		_music_player.play()
	else:
		_music_player.stop()


## Play a looping track from a given time, so the race music's beat lines up with the
## note lane (race.ogg is 120 BPM = a beat every 0.5 s, beat 1 at 0.0 s).
func sync_music(track: String, t: float) -> void:
	play_music(track)
	var s := _music_player.stream
	if s != null and s.get_length() > 0.0:
		_music_player.seek(fmod(maxf(0.0, t), s.get_length()))


func has_music(track: String) -> bool:
	return _stream("music", track) != null


func stop_music() -> void:
	current_music = ""
	_music_player.stop()


## Crowd noise bed under a race. start_crowd() at the gun, stop_crowd() at the finish.
func start_crowd() -> void:
	played.append("crowd:start")
	var s := _stream("sfx", "crowd_loop")
	if s != null:
		_set_loop(s, true)
		_crowd_player.stream = s
		_crowd_player.play()


func stop_crowd() -> void:
	played.append("crowd:stop")
	_crowd_player.stop()


func _set_loop(s: AudioStream, on: bool) -> void:
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = on
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = on
	elif s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if on else AudioStreamWAV.LOOP_DISABLED


func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.pressed.is_connected(_on_button_pressed):
		n.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	play("click")


func _stream(folder: String, sound: String) -> AudioStream:
	var key := folder + "/" + sound
	if _cache.has(key):
		return _cache[key]
	var found: AudioStream = null
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://assets/audio/%s/%s.%s" % [folder, sound, ext]
		if ResourceLoader.exists(path):
			found = load(path)
			break
	if found == null and folder == "sfx" and PLACEHOLDERS.has(sound):
		found = _beep(PLACEHOLDERS[sound])
	_cache[key] = found
	return found


## Generate a short tone (sweep plus optional noise) as a 16-bit mono WAV in memory.
func _beep(p: Array) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * float(p[2]))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var t := float(i) / n
		phase += TAU * lerpf(float(p[0]), float(p[1]), t) / rate
		var v := lerpf(sin(phase), rng.randf_range(-1.0, 1.0), float(p[3]))
		v *= float(p[4]) * (1.0 - t) * minf(1.0, t * 40.0) ## fade out, tiny fade in
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

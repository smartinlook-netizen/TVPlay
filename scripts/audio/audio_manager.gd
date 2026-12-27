extends Node
## Plays sounds by name from res://assets/audio/{sfx,music}. Missing files are ignored.

const SFX_VOICES := 12

var _cache := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_name := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	SettingsManager.changed.connect(apply_volumes)
	apply_volumes()

func apply_volumes() -> void:
	_set_bus("Music", SettingsManager.get_value("music_volume"))
	_set_bus("SFX", SettingsManager.get_value("sfx_volume"))

func _set_bus(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))

func _stream(kind: String, snd: String) -> AudioStream:
	var key := kind + "/" + snd
	if not _cache.has(key):
		var found: AudioStream = null
		for ext in ["ogg", "wav"]:
			var p := "res://assets/audio/%s.%s" % [key, ext]
			if ResourceLoader.exists(p):
				found = load(p)
				break
		_cache[key] = found
	return _cache[key]

func play(snd: String, pitch := 1.0, volume_db := 0.0) -> void:
	var s := _stream("sfx", snd)
	if s == null:
		return
	var p := _voices[_next]
	_next = (_next + 1) % SFX_VOICES
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()

## Positional sound that frees itself.
func play_at(snd: String, parent: Node, pos: Vector3, pitch := 1.0) -> void:
	var s := _stream("sfx", snd)
	if s == null or parent == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = "SFX"
	p.pitch_scale = pitch
	p.unit_size = 12.0
	p.max_distance = 45.0
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()

func music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	music_speed(1.0)
	_music.stop()
	var s := _stream("music", track)
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		s.loop = true
	_music.stream = s
	_music.play()

## Speeds the music up, or holds it for a moment (0).
func music_speed(k: float) -> void:
	_music.stream_paused = k <= 0.0
	_music.pitch_scale = maxf(k, 0.01)

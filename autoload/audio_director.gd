extends Node
## Music + SFX playback. Autoloaded as `AudioDirector`.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const SFX_POOL_SIZE := 12
const MUSIC_BASE_DB := -4.5
const SFX_BASE_DB := -2.0
const LIMITER_CEILING_DB := -0.8
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

var _music: AudioStreamPlayer
var _music_out: AudioStreamPlayer
var _music_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var current_music: String = ""
var _music_tween: Tween
var _music_out_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Music and sound each sit on their own bus, so the Settings volume sliders
	# scale them independently (100% = 0 dB, the original mix level).
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.bus = MUSIC_BUS
	_music.volume_db = MUSIC_BASE_DB
	add_child(_music)
	# Holds the previous track while it fades out under the new one.
	_music_out = AudioStreamPlayer.new()
	_music_out.name = "MusicOutgoing"
	_music_out.bus = MUSIC_BUS
	_music_out.volume_db = -80.0
	add_child(_music_out)
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "SFX%d" % i
		p.bus = SFX_BUS
		p.volume_db = SFX_BASE_DB
		add_child(p)
		_sfx_pool.append(p)
	# Safety limiter on the Master bus: stacked hits can briefly sum above full scale.
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = LIMITER_CEILING_DB
	limiter.pre_gain_db = 0.0
	limiter.release = 0.12
	AudioServer.add_bus_effect(0, limiter)
	apply_volume_settings()


func _ensure_bus(bus_name: String) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		return idx
	idx = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
	return idx


func apply_volume_settings() -> void:
	_set_bus_level(MUSIC_BUS, float(GameState.music_volume))
	_set_bus_level(SFX_BUS, float(GameState.sfx_volume))


func _set_bus_level(bus_name: String, volume: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v := clampf(volume, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, v <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


func play_music(track: String, loop: bool = true, fade: float = 0.35) -> float:
	if track == current_music and _music.playing:
		return _music.get_playback_position()
	if current_music != track:
		_handoff_music(fade)
	current_music = track
	var stream: AudioStream = _get_music(track)
	if stream == null:
		return 0.0
	if stream is AudioStreamOggVorbis:
		stream.loop = loop
	_music.stream = stream
	var fade_in := fade > 0.0 and is_inside_tree()
	_music.volume_db = MUSIC_BASE_DB - (8.0 if fade_in else 0.0)
	_music.play()
	if fade_in:
		_cancel_tween(_music_tween)
		_music_tween = create_tween()
		_music_tween.tween_property(_music, "volume_db", MUSIC_BASE_DB, fade)
	return 0.0


func _handoff_music(fade: float) -> void:
	_cancel_tween(_music_tween)
	_cancel_tween(_music_out_tween)
	_music_out.stop()
	if _music.playing and fade > 0.0:
		_music_out.stream = _music.stream
		_music_out.volume_db = _music.volume_db
		_music_out.play(_music.get_playback_position())
		_music_out_tween = _fade_out(_music_out, fade)
	_music.stop()


func _cancel_tween(tween: Tween) -> void:
	if tween and tween.is_valid():
		tween.kill()


func _fade_out(player: AudioStreamPlayer, fade: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(player, "volume_db", -50.0, fade)
	tween.tween_callback(player.stop)
	return tween


func stop_music(fade: float = 0.3) -> void:
	current_music = ""
	_cancel_tween(_music_tween)
	if fade <= 0.0 or not _music.playing:
		_music.stop()
		return
	_music_tween = _fade_out(_music, fade)


func play_sting(track: String) -> void:
	# Short non-looping track (victory / defeat), replacing the loop.
	play_music(track, false, 0.05)


func sfx(name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _get_sfx(name)
	if stream == null:
		return
	var player := _sfx_pool[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx_pool.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	player.volume_db = SFX_BASE_DB + volume_db
	player.play()


func _get_music(track: String) -> AudioStream:
	if not _music_cache.has(track):
		var path := MUSIC_DIR + track + ".ogg"
		if ResourceLoader.exists(path):
			_music_cache[track] = load(path)
		else:
			_music_cache[track] = null
	return _music_cache[track]


func _get_sfx(name: String) -> AudioStream:
	if not _sfx_cache.has(name):
		var path := SFX_DIR + name + ".wav"
		if ResourceLoader.exists(path):
			_sfx_cache[name] = load(path)
		else:
			_sfx_cache[name] = null
	return _sfx_cache[name]

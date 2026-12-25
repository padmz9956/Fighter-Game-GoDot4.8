extends Node
## Music + SFX playback. Autoloaded as `AudioDirector`.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const SFX_POOL_SIZE := 12
const MUSIC_BASE_DB := -4.5
const SFX_BASE_DB := -2.0
const LIMITER_CEILING_DB := -0.8

var _music: AudioStreamPlayer
var _music_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var current_music: String = ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.volume_db = MUSIC_BASE_DB
	add_child(_music)
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "SFX%d" % i
		p.volume_db = SFX_BASE_DB
		add_child(p)
		_sfx_pool.append(p)
	# Safety limiter on the Master bus: stacked hits can briefly sum above full scale.
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = LIMITER_CEILING_DB
	limiter.pre_gain_db = 0.0
	limiter.release = 0.12
	AudioServer.add_bus_effect(0, limiter)


func play_music(track: String, loop: bool = true, fade: float = 0.35) -> float:
	if track == current_music and _music.playing:
		return _music.get_playback_position()
	if current_music != track:
		_stop_music_immediate()
	current_music = track
	var stream: AudioStream = _get_music(track)
	if stream == null:
		return 0.0
	if stream is AudioStreamOggVorbis:
		stream.loop = loop
	_music.stream = stream
	_music.volume_db = MUSIC_BASE_DB - 8.0
	_music.play()
	if fade > 0.0 and is_inside_tree():
		if _music_tween and _music_tween.is_valid():
			_music_tween.kill()
		_music_tween = create_tween()
		_music_tween.tween_property(_music, "volume_db", MUSIC_BASE_DB, fade)
	return 0.0


func _stop_music_immediate() -> void:
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	if _music.playing:
		_music.stop()
	current_music = ""


func stop_music(fade: float = 0.3) -> void:
	current_music = ""
	if fade <= 0.0 or not _music.playing:
		_music.stop()
		return
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", -50.0, fade)
	_music_tween.tween_callback(_music.stop)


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

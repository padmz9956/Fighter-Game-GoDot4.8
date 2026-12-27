extends Node
## Verifies audio content and checks for clipping using AudioEffectCapture on Master.


func _ready() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _capture_stats(cap: AudioEffectCapture) -> Dictionary:
	var frames := cap.get_frames_available()
	var buf := cap.get_buffer(frames)
	var n := 0
	var peak := 0.0
	var energy := 0.0
	var nonzero := 0
	for v in buf:
		var a := absf(v.x)
		var b := absf(v.y)
		peak = maxf(peak, maxf(a, b))
		energy += v.x * v.x + v.y * v.y
		if a > 0.0001 or b > 0.0001:
			nonzero += 1
		n += 2
	return {"frames": frames, "peak": peak, "rms": sqrt(energy / float(maxi(1, n))), "nonzero": nonzero}


func _run() -> void:
	await _frames(3)
	print("[AUDIO] driver=", AudioServer.get_driver_name(), " mix_rate=", AudioServer.get_mix_rate(), " out=", AudioServer.get_output_device(), " latency=", AudioServer.get_output_latency())
	print("[AUDIO] output devices=", AudioServer.get_output_device_list())
	# Streams load and have real lengths.
	var tracks := ["intro", "menu", "select", "harbor", "temple", "colosseum", "victory", "defeat"]
	for t in tracks:
		var st = load("res://assets/audio/music/%s.ogg" % t)
		print("[AUDIO] music %s -> %s len=%.2fs" % [t, str(st != null), (st.get_length() if st != null else 0.0)])
	var sfx := ["block", "clash", "dp", "fight", "fireball", "hit_h", "hit_l", "jump", "ko", "land", "pause", "perfect", "round_start", "select_tick", "super", "timer_tick", "ui_back", "ui_confirm", "ui_move", "whoosh_h", "whoosh_l", "whoosh_long"]
	var silent: Array = []
	for s in sfx:
		var st2 = load("res://assets/audio/sfx/%s.wav" % s)
		if st2 == null or st2.get_length() < 0.02:
			silent.append(s)
	print("[AUDIO] sfx count=", sfx.size(), " missing/too short=", silent)

	var cap := AudioEffectCapture.new()
	cap.buffer_length = 4.0
	AudioServer.add_bus_effect(0, cap)
	await _frames(2)
	cap.clear_buffer()
	# 1) Music only.
	AudioDirector.play_music("harbor", true, 0.05)
	await get_tree().create_timer(1.2).timeout
	var m := _capture_stats(cap)
	print("[AUDIO] music-only  ", m)
	# 2) One typical hit sound on top of the music.
	cap.clear_buffer()
	AudioDirector.sfx("hit_h", 1.0, -1.0)
	await get_tree().create_timer(0.5).timeout
	var h := _capture_stats(cap)
	print("[AUDIO] music+hit_h  ", h)
	# 3) Worst-case stack: busy fight (music + several overlapping SFX).
	cap.clear_buffer()
	for n in ["hit_h", "hit_l", "block", "fireball", "whoosh_h", "super", "dp", "clash", "ko", "fight", "ui_confirm", "perfect"]:
		AudioDirector.sfx(n, 1.0, -1.0)
	await get_tree().create_timer(0.5).timeout
	var s3 := _capture_stats(cap)
	print("[AUDIO] stacked x12  ", s3)
	# 4) Main-menu track level.
	AudioDirector.stop_music(0.0)
	AudioDirector.play_music("menu", true, 0.05)
	await get_tree().create_timer(0.9).timeout
	cap.clear_buffer()
	await get_tree().create_timer(0.8).timeout
	var m2 := _capture_stats(cap)
	print("[AUDIO] menu music   ", m2)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	get_tree().quit()

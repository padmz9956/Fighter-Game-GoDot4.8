extends Node
## Live-battle check for Titan's super at real gameplay speed.
## Battle._process keeps running (no manual stepping) and a real H key press
## starts the move. Captures each of the four sprite frames on its first
## rendered frame. Output: tests/titan_super_live_0..3.png and
## .tools/titan_super_live.json (frame times and projectile state; the folder is created if missing).

const OUT_DIR := "res://tests/"
const LOG_PATH := "res://.tools/titan_super_live.json"

var b: Node = null


func _ready() -> void:
	call_deferred("_run")


func _key(kc: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = down
	Input.parse_input_event(ev)


func _wait_until(cond: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_usec() + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < until:
		await RenderingServer.frame_post_draw
		if cond.call():
			return true
	return false


func _proj_summary() -> Array:
	var out: Array = []
	for p in b.projectiles:
		if p != null and is_instance_valid(p):
			out.append({"x": snappedf(float(p.position.x), 0.1), "age": snappedf(float(p.age), 0.001)})
	return out


func _fail(msg: String) -> void:
	push_error("[LIVE] " + msg)
	get_tree().quit(2)


func _run() -> void:
	await get_tree().process_frame
	GameState.mode = "versus"
	GameState.start_versus("titan", "volt", 0)
	b = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	b.ai = null
	if not await _wait_until(func() -> bool: return str(b.phase) == "fight", 8.0):
		_fail("battle never reached fight phase")
		return
	# Let the FIGHT! banner fade so the captured frames show the cast cleanly.
	await get_tree().create_timer(0.95).timeout
	b._clear_all_press()
	b.p1.reset_round(430.0, 1)
	b.p2.reset_round(850.0, -1)
	b.p1.meter = 100.0
	b.p2.meter = 0.0
	var p2_max := float(b.p2.health)
	await get_tree().process_frame
	await get_tree().process_frame
	if str(b.p1.state) != "idle":
		_fail("p1 not idle before super: " + str(b.p1.state))
		return

	# Real key press through the normal input path.
	_key(KEY_H, true)
	var started = await _wait_until(func() -> bool: return str(b.p1.state) == "super", 2.0)
	_key(KEY_H, false)
	if not started:
		_fail("super did not start from H key press")
		return

	var sp: AnimatedSprite2D = b.p1.visual._sprite
	var frames: Array = []
	var images: Dictionary = {}
	var freeze_end_us := -1
	var end_state := ""
	var end_us := Time.get_ticks_usec() + 6000000
	while Time.get_ticks_usec() < end_us:
		await RenderingServer.frame_post_draw
		if str(b.p1.state) != "super":
			end_state = str(b.p1.state)
			break
		if float(b.super_freeze) > 0.0:
			continue
		if freeze_end_us < 0:
			freeze_end_us = Time.get_ticks_usec()
		var fi := int(sp.frame)
		if images.has(fi):
			continue
		var rec := {
			"elapsed_from_freeze_end": snappedf(float(Time.get_ticks_usec() - freeze_end_us) / 1000000.0, 0.001),
			"state_time": snappedf(float(b.p1.state_time), 0.001),
			"projectiles": _proj_summary(),
		}
		frames.append(rec)
		images[fi] = get_viewport().get_texture().get_image()
		print("[LIVE] captured frame ", fi, " elapsed=", rec.elapsed_from_freeze_end, " state_time=", rec.state_time, " proj=", rec.projectiles)
	if end_state == "":
		_fail("super did not finish in time")
		return

	# The live quake must hit the idle opponent.
	var hit_seen = await _wait_until(func() -> bool: return float(b.p2.health) < p2_max - 0.01 or int(b.combo_hits[0]) > 0, 3.5)

	# The quake must not exist during the charge poses and must appear on the blast pose.
	var align_ok := frames.size() == 4
	for i in [0, 1, 2]:
		if align_ok and not (frames[i].projectiles as Array).is_empty():
			align_ok = false
	if align_ok:
		var p3: Array = frames[3].projectiles
		if p3.is_empty() or float(p3[0].age) > 0.09:
			align_ok = false

	for fi in range(4):
		if not images.has(fi):
			continue
		var img: Image = images[fi]
		var path := OUT_DIR + "titan_super_live_%d.png" % fi
		img.save_png(ProjectSettings.globalize_path(path))
		print("[LIVE] saved ", path, " size=", img.get_size())

	var ok: bool = frames.size() == 4 and align_ok and hit_seen and end_state == "idle"
	print("[LIVE] frames=", frames.size(), " align_ok=", align_ok, " hit_seen=", hit_seen, " end_state=", end_state, " p2_health=", b.p2.health, " p2_max=", p2_max, " combo=", b.combo_hits[0])
	var log_abs := ProjectSettings.globalize_path(LOG_PATH)
	DirAccess.make_dir_recursive_absolute(log_abs.get_base_dir())
	var f := FileAccess.open(log_abs, FileAccess.WRITE)
	if f == null:
		_fail("cannot write " + LOG_PATH)
		return
	f.store_string(JSON.stringify({"frames": frames}, "  "))
	f.close()
	if not ok:
		_fail("check failed: frames=%d align=%s hit=%s end=%s" % [frames.size(), str(align_ok), str(hit_seen), end_state])
		return
	print("[LIVE] DONE")
	get_tree().quit(0)

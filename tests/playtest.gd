extends Node
## Windowed playtest driver: real key events, live CPU, live audio capture and screenshots.
## Flow: menu -> HOW TO PLAY -> TRAINING (real-key specials + combo) -> pause/controls overlay
## -> ARCADE ladder played with a scripted keyboard bot against the real CPU AI -> overlays
## -> PLAY AGAIN -> pause -> main menu.

const DIR_KEYS := [KEY_A, KEY_D, KEY_S, KEY_W]
const ATTACK_KEYS := [KEY_F, KEY_G, KEY_C, KEY_V, KEY_H]

var quick := false
var keys_down: Dictionary = {}
var cap: AudioEffectCapture = null
var audio_peak := 0.0
var audio_energy := 0.0
var audio_samps := 0
var audio_frames_total := 0
var audio_buckets: Dictionary = {}
var cur_audio_label := "boot"
var fps_min := 999.0
var fps_sum := 0.0
var fps_n := 0
var fps_log_at := 0
var t_start_ms := 0
var deadline_ms := 0
var finishing := false
var fail_msgs: Array = []
var shots: Array = []
var rng := RandomNumberGenerator.new()

var metrics: Dictionary = {
	"p1_normals": 0, "p1_specials": 0, "p1_dps": 0, "p1_supers": 0,
	"cpu_normals": 0, "cpu_specials": 0, "cpu_dps": 0, "cpu_supers": 0,
	"p1_blocks": 0, "cpu_blocks": 0, "p1_hit_events": 0, "cpu_hit_events": 0,
	"p1_dmg_dealt": 0.0, "cpu_dmg_dealt": 0.0, "p1_rounds": 0, "cpu_rounds": 0,
	"matches_won": 0, "matches_lost": 0, "retries": 0, "bouts_reached": 0,
	"p1_combos_2plus": 0, "super_cines": 0, "ko_seen": 0, "time_up_seen": 0,
}

# Per-battle tracking state.
var track_id: int = 0
var prev_p1_state: String = ""
var prev_p2_state: String = ""
var prev_combo: int = 0
var prev_hp1: float = 0.0
var prev_hp2: float = 0.0
var prev_w0: int = 0
var prev_w1: int = 0
var prev_sc: bool = false
var prev_ann: String = ""


func _ready() -> void:
	quick = OS.get_cmdline_user_args().has("quick")
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	cap = AudioEffectCapture.new()
	cap.buffer_length = 4.0
	AudioServer.add_bus_effect(0, cap)
	t_start_ms = Time.get_ticks_msec()
	deadline_ms = t_start_ms + (110000 if quick else 620000)
	fps_log_at = t_start_ms
	call_deferred("_run")


# ---------------------------------------------------------------------------- diagnostics
func _process(_delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	if fps > 0.0:
		fps_min = minf(fps_min, fps)
		fps_sum += fps
		fps_n += 1
	if cap != null:
		var n := cap.get_frames_available()
		if n > 0:
			var buf := cap.get_buffer(n)
			var bpeak := 0.0
			for v in buf:
				var a := maxf(absf(v.x), absf(v.y))
				if a > bpeak:
					bpeak = a
				audio_energy += v.x * v.x + v.y * v.y
				audio_samps += 2
			audio_frames_total += n
			audio_peak = maxf(audio_peak, bpeak)
			if not audio_buckets.has(cur_audio_label):
				audio_buckets[cur_audio_label] = {"peak": 0.0, "frames": 0}
			var bkt: Dictionary = audio_buckets[cur_audio_label]
			bkt["frames"] = int(bkt["frames"]) + n
			bkt["peak"] = maxf(float(bkt["peak"]), bpeak)
	var cs := get_tree().current_scene
	if cs != null and is_instance_valid(cs) and str(cs.name) == "Battle" and cs.get("p1") != null:
		_track(cs)
	else:
		track_id = 0
	var now := Time.get_ticks_msec()
	if now - fps_log_at >= 5000:
		fps_log_at = now
		var sc := "null"
		if get_tree().current_scene != null:
			sc = str(get_tree().current_scene.name)
		say("t=%.0fs fps=%.1f min=%.1f scene=%s audio_peak=%.2f" % [float(now - t_start_ms) / 1000.0, fps, fps_min, sc, audio_peak])
	if not finishing and now > deadline_ms + 15000:
		finishing = true
		print("[PLAY] WATCHDOG: playtest exceeded its time budget, stopping.")
		await _finish()
		get_tree().quit(2)


func _track(b) -> void:
	var bid: int = b.get_instance_id()
	if bid != track_id:
		track_id = bid
		prev_p1_state = ""
		prev_p2_state = ""
		prev_combo = 0
		prev_hp1 = float(b.p1.health)
		prev_hp2 = float(b.p2.health)
		prev_w0 = 0
		prev_w1 = 0
		prev_sc = false
		prev_ann = ""
	var p1 = b.p1
	var p2 = b.p2
	# P1 state transitions.
	var s1: String = p1.state
	if s1 != prev_p1_state:
		if s1 == "attack":
			if p1.attack_key == "special":
				metrics.p1_specials = int(metrics.p1_specials) + 1
			else:
				metrics.p1_normals = int(metrics.p1_normals) + 1
		elif s1 == "dp":
			metrics.p1_dps = int(metrics.p1_dps) + 1
		elif s1 == "super":
			metrics.p1_supers = int(metrics.p1_supers) + 1
		if s1 in ["block", "block_crouch"] and not (prev_p1_state in ["block", "block_crouch"]):
			metrics.p1_blocks = int(metrics.p1_blocks) + 1
		prev_p1_state = s1
	# CPU state transitions.
	var s2: String = p2.state
	if s2 != prev_p2_state:
		if s2 == "attack":
			if p2.attack_key == "special":
				metrics.cpu_specials = int(metrics.cpu_specials) + 1
			else:
				metrics.cpu_normals = int(metrics.cpu_normals) + 1
		elif s2 == "dp":
			metrics.cpu_dps = int(metrics.cpu_dps) + 1
		elif s2 == "super":
			metrics.cpu_supers = int(metrics.cpu_supers) + 1
		if s2 in ["block", "block_crouch"] and not (prev_p2_state in ["block", "block_crouch"]):
			metrics.cpu_blocks = int(metrics.cpu_blocks) + 1
		prev_p2_state = s2
	# Combos.
	var ch: int = int(b.combo_hits[0])
	if ch >= 2 and prev_combo < 2:
		metrics.p1_combos_2plus = int(metrics.p1_combos_2plus) + 1
	prev_combo = ch
	# Health drops (damage events) during actual fighting.
	if b.phase == "fight":
		var h1: float = float(p1.health)
		var h2: float = float(p2.health)
		if h2 < prev_hp2 - 0.005:
			metrics.p1_hit_events = int(metrics.p1_hit_events) + 1
			metrics.p1_dmg_dealt = float(metrics.p1_dmg_dealt) + (prev_hp2 - h2)
		if h1 < prev_hp1 - 0.005:
			metrics.cpu_hit_events = int(metrics.cpu_hit_events) + 1
			metrics.cpu_dmg_dealt = float(metrics.cpu_dmg_dealt) + (prev_hp1 - h1)
	prev_hp1 = float(p1.health)
	prev_hp2 = float(p2.health)
	# Round wins.
	var w0: int = int(b.round_wins[0])
	var w1: int = int(b.round_wins[1])
	if w0 > prev_w0:
		metrics.p1_rounds = int(metrics.p1_rounds) + (w0 - prev_w0)
	if w1 > prev_w1:
		metrics.cpu_rounds = int(metrics.cpu_rounds) + (w1 - prev_w1)
	prev_w0 = w0
	prev_w1 = w1
	# Super cinematic rising edge.
	var sc: bool = bool(b.hud.super_cine_active)
	if sc and not prev_sc:
		metrics.super_cines = int(metrics.super_cines) + 1
	prev_sc = sc
	# Announcements.
	var atxt := ""
	if bool(b.hud.announce.get("active", false)):
		atxt = str(b.hud.announce.get("text", ""))
	if atxt != prev_ann:
		if atxt == "K.O.":
			metrics.ko_seen = int(metrics.ko_seen) + 1
		elif atxt == "TIME UP":
			metrics.time_up_seen = int(metrics.time_up_seen) + 1
		prev_ann = atxt


# ---------------------------------------------------------------------------- helpers
func say(s: String) -> void:
	print("[PLAY] ", s)


func check(cond: bool, msg: String) -> void:
	if cond:
		say("ok   - " + msg)
	else:
		fail_msgs.append(msg)
		say("FAIL - " + msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _wait_until(cond: Callable, timeout: float = 8.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not bool(cond.call()):
		if Time.get_ticks_msec() - t0 > int(timeout * 1000.0):
			return false
		await get_tree().process_frame
	return true


func _wait_scene(sname: String, timeout: float = 10.0) -> Node:
	var ok: bool = await _wait_until(func() -> bool:
		var cs := get_tree().current_scene
		return cs != null and not cs.is_queued_for_deletion() and str(cs.name) == sname, timeout)
	if not ok:
		return null
	await _frames(2)
	return get_tree().current_scene


func _await_scene(prev, sname: String, timeout: float = 12.0) -> Node:
	var prev_id: int = prev.get_instance_id() if prev != null else 0
	var ok: bool = await _wait_until(func() -> bool:
		var cs := get_tree().current_scene
		return cs != null and cs.get_instance_id() != prev_id and not cs.is_queued_for_deletion() and str(cs.name) == sname, timeout)
	if not ok:
		return null
	await _frames(2)
	return get_tree().current_scene


func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://tests/" + name))
	shots.append(name)
	say("shot " + name)


func _log_state(b, tag: String) -> void:
	if b == null or not is_instance_valid(b):
		say("%s: battle gone" % tag)
		return
	say("%s: phase=%s round=%d wins=%s timer=%.1f | p1=%s x=%.0f face=%d hp=%.0f meter=%.0f state=%s key=%s | p2=%s x=%.0f hp=%.0f meter=%.0f state=%s | proj=%d freeze=%.2f overlay=%s combo=%d/%s" % [
		tag, str(b.phase), int(b.round_number), str(b.round_wins), float(b.timer_left),
		str(b.p1.char_id), float(b.p1.x), int(b.p1.facing), float(b.p1.health), float(b.p1.meter), str(b.p1.state), str(b.p1.attack_key),
		str(b.p2.char_id), float(b.p2.x), float(b.p2.health), float(b.p2.meter), str(b.p2.state),
		b.projectiles.size(), float(b.super_freeze), str(b.overlay_mode), int(b.combo_hits[0]), str(b.combo_dmg[0])])


# ---------------------------------------------------------------------------- keys
func _send_key(kc: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = down
	Input.parse_input_event(ev)
	# Apply the key at once so the next battle frame reads it (parse_input_event
	# alone is buffered and can land one frame late on busy software GL).
	Input.flush_buffered_events()
	if down:
		keys_down[kc] = true
	else:
		keys_down.erase(kc)


func _tap(kc: int, hold_frames: int = 2) -> void:
	_send_key(kc, true)
	await _frames(hold_frames)
	_send_key(kc, false)
	await _frames(2)


func _release_all() -> void:
	var ks: Array = keys_down.keys()
	for kc in ks:
		_send_key(int(kc), false)


func _release_dirs() -> void:
	for kc in DIR_KEYS:
		if keys_down.has(kc):
			_send_key(kc, false)


func _press_dirs(keys: Array) -> void:
	for kc in DIR_KEYS:
		if kc in keys:
			if not keys_down.has(kc):
				_send_key(kc, true)
		elif keys_down.has(kc):
			_send_key(kc, false)


func _last_dir() -> int:
	var cs := get_tree().current_scene
	var f = cs.get("p1") if cs != null else null
	if f == null or f.dir_hist.is_empty():
		return -1
	return int(f.dir_hist.back().get("dir", -1))


func _hold_dir(keys: Array, want: int, timeout: float = 0.5) -> void:
	# Hold a direction until the battle has recorded it. A fixed frame count can
	# drop a step when software GL frames run slow; the motion window is 0.5 s.
	_press_dirs(keys)
	var t0 := Time.get_ticks_msec()
	while _last_dir() != want and Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		await _frames(1)


func _motion_qcf(toward_right: bool, button: int = KEY_G) -> void:
	# Down -> down-forward -> forward, then attack.
	var fwd: int = KEY_D if toward_right else KEY_A
	_release_dirs()
	await _hold_dir([], 5, 0.3)
	await _hold_dir([KEY_S], 2)
	await _hold_dir([KEY_S, fwd], 3)
	await _hold_dir([fwd], 6)
	_send_key(button, true)
	await _frames(2)
	_send_key(button, false)
	await _frames(1)
	_release_dirs()


func _motion_dp(toward_right: bool, button: int = KEY_G) -> void:
	# Forward -> down -> down-forward, then attack.
	var fwd: int = KEY_D if toward_right else KEY_A
	_release_dirs()
	await _hold_dir([], 5, 0.3)
	await _hold_dir([fwd], 6)
	await _hold_dir([KEY_S], 2)
	await _hold_dir([KEY_S, fwd], 3)
	_send_key(button, true)
	await _frames(2)
	_send_key(button, false)
	await _frames(1)
	_release_dirs()


func _wait_attack_cycle(b, timeout: float = 1.4) -> void:
	# Wait for the pressed attack to actually start (leave idle) and then finish.
	var t0 := Time.get_ticks_msec()
	var free_states := ["idle", "walk_f", "walk_b", "crouch"]
	while Time.get_ticks_msec() - t0 < 600:
		if not is_instance_valid(b) or b.phase != "fight" or b.overlay_mode != "":
			return
		if not (b.p1.state in free_states):
			break
		await _frames(1)
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if not is_instance_valid(b) or b.phase != "fight" or b.overlay_mode != "":
			return
		if b.p1.state in free_states and b.p1.state_time > 0.05:
			return
		await _frames(1)


# ---------------------------------------------------------------------------- flow
func _run() -> void:
	await _frames(3)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	var menu = await _wait_scene("MainMenu", 10.0)
	check(menu != null, "main menu loads in the window")
	if menu == null:
		await _finish()
		return
	cur_audio_label = "menu"
	await _wait(1.0)
	await _shot("play_menu.png")

	# HOW TO PLAY overlay (menu option 6: ARCADE, VERSUS, TRAINING, SURVIVAL, TIME ATTACK, HOW TO PLAY).
	for i in 5:
		await _tap(KEY_S)
	await _tap(KEY_F)
	await _wait(0.55)
	check(str(menu.showing_help) == "true" or bool(menu.showing_help), "HOW TO PLAY overlay opens from the menu")
	await _shot("play_help.png")
	await _tap(KEY_ESCAPE)
	await _wait(0.35)
	check(not bool(menu.showing_help), "ESC closes HOW TO PLAY")
	# Back up to TRAINING (option 3).
	for i in 3:
		await _tap(KEY_W)
	await _tap(KEY_F)
	var sel = await _await_scene(menu, "CharacterSelect", 10.0)
	check(sel != null and str(GameState.mode) == "training", "TRAINING opens character select")
	if sel == null:
		await _finish()
		return
	cur_audio_label = "select"
	await _wait(0.7)
	await _shot("play_train_select.png")
	await _tap(KEY_F)
	await _wait(0.45)
	await _shot("play_train_stage_select.png")
	await _tap(KEY_F)
	var tb = await _await_scene(sel, "Battle", 12.0)
	check(tb != null, "training battle loads")
	if tb == null:
		await _finish()
		return
	cur_audio_label = "training"
	check(await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.phase == "fight", 12.0), "training reaches the fight phase")
	await _wait(0.7)
	_log_state(tb, "training start")

	# --- Real-key specials against the passive dummy.
	var p1 = tb.p1
	# QCF + heavy punch = SUNFIRE.
	await _motion_qcf(true, KEY_G)
	await _frames(2)
	_log_state(tb, "after QCF+G")
	check(p1.attack_key == "special", "real keys QCF + HP start SUNFIRE (got %s/%s)" % [str(p1.attack_key), str(p1.state)])
	await _wait(0.22)
	await _shot("play_training_fireball.png")
	await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.p1.state == "idle" or tb.projectiles.is_empty() == false, 1.0)
	await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.p1.state == "idle" and tb.projectiles.is_empty(), 2.5)
	# QCF + light kick = faster, lighter fireball.
	await _motion_qcf(true, KEY_C)
	await _frames(1)
	check(p1.attack_key == "special" and float(p1.attack.get("dmg", 0.0)) < 10.0, "real keys QCF + LK start the light special")
	await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.p1.state == "idle" and tb.projectiles.is_empty(), 2.5)
	# DP + attack = RISING FANG.
	await _motion_dp(true, KEY_G)
	await _frames(1)
	_log_state(tb, "after DP+G")
	check(p1.attack_key == "dp" or p1.state == "dp", "real keys DP + HP start RISING FANG (got %s/%s)" % [str(p1.attack_key), str(p1.state)])
	await _wait(0.12)
	await _shot("play_training_dp.png")
	await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.p1.state == "idle", 3.0)
	# SUPER with H.
	await _tap(KEY_H, 2)
	await _wait(0.10)
	check(bool(tb.hud.super_cine_active) or p1.state == "super" or p1.attack_key == "super", "H with full meter starts SOLAR FLARE (state=%s cine=%s)" % [str(p1.state), str(tb.hud.super_cine_active)])
	await _wait(0.16)
	await _shot("play_training_super_cine.png")
	await _wait(0.6)
	await _shot("play_training_super_hits.png")
	await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.p1.state in ["idle", "walk_f", "walk_b"] and tb.projectiles.is_empty(), 12.0)
	_log_state(tb, "after super")
	check(is_instance_valid(tb) and tb.phase == "fight" and float(tb.p2.health) >= 1.0, "dummy survives the super in training")
	# Wait for the dummy to recover and stand back up before walking in.
	await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.p2.state in ["idle", "crouch", "land", "walk_f", "walk_b"], 8.0)

	# --- Real-key combo: walk in, LP -> LP -> HP.
	# Both fighters must be standing still first (pushboxes are off during knockdown/getup).
	await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.p1.state == "idle" and tb.p2.state == "idle", 12.0)
	var tw := Time.get_ticks_msec()
	while is_instance_valid(tb) and tb.phase == "fight" and tb.overlay_mode == "" and Time.get_ticks_msec() - tw < 6000:
		var dxw: float = float(tb.p2.x) - float(tb.p1.x)
		if absf(dxw) <= 96.0:
			break
		_press_dirs([KEY_D if dxw > 0.0 else KEY_A])
		await _frames(1)
	_release_dirs()
	await _frames(2)
	_log_state(tb, "combo start")
	check(absf(float(tb.p2.x) - float(tb.p1.x)) <= 100.0, "walked into combo range (gap=%.0f)" % absf(float(tb.p2.x) - float(tb.p1.x)))
	# Press the chain like a player would: LP, LP, HP in quick rhythm. The press buffer
	# carries each button through the previous attack's recovery.
	await _tap(KEY_F, 2)
	await _tap(KEY_F, 2)
	await _tap(KEY_G, 2)
	await _wait_until(func() -> bool: return is_instance_valid(tb) and (int(tb.combo_hits[0]) >= 3 or (tb.p1.attack_key == "hp" and tb.p1.state in ["idle", "walk_f", "walk_b", "crouch"] and tb.p1.state_time > 0.12)), 5.0)
	_log_state(tb, "after LP-LP-HP")
	check(int(tb.combo_hits[0]) >= 3, "real keys land the LP-LP-HP combo (hits=%d dmg=%.1f)" % [int(tb.combo_hits[0]), float(tb.combo_dmg[0])])
	await _shot("play_training_combo.png")
	await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.p1.state in ["idle", "walk_f", "walk_b"], 3.0)

	# --- Pause -> resume, controls overlay, quit to menu.
	await _tap(KEY_ESCAPE)
	check(await _wait_until(func() -> bool: return tb.overlay_mode == "pause" and tb.overlay_delay <= 0.0, 2.5), "ESC pauses training")
	await _shot("play_pause.png")
	await _tap(KEY_ENTER)
	check(await _wait_until(func() -> bool: return tb.overlay_mode == "" and tb.phase == "fight", 2.0), "RESUME returns to the fight")
	await _tap(KEY_ESCAPE)
	await _wait_until(func() -> bool: return tb.overlay_mode == "pause" and tb.overlay_delay <= 0.0, 2.5)
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _tap(KEY_F)
	check(await _wait_until(func() -> bool: return tb.overlay_mode == "controls" and tb.overlay_delay <= 0.0, 2.5), "CONTROLS opens from the pause menu")
	await _wait(0.35)
	await _shot("play_controls.png")
	await _tap(KEY_ESCAPE)
	check(await _wait_until(func() -> bool: return tb.overlay_mode == "pause" and tb.overlay_delay <= 0.0, 2.5), "BACK from CONTROLS returns to the pause menu")
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _tap(KEY_F)
	var menu2 = await _await_scene(tb, "MainMenu", 10.0)
	check(menu2 != null, "QUIT TO MENU returns to the main menu")
	if menu2 == null:
		await _finish()
		return
	cur_audio_label = "menu"
	await _wait(0.5)

	# --- ARCADE with live CPU.
	await _tap(KEY_F)  # ARCADE is the first option: opens the difficulty select
	await _wait(0.3)
	check(is_instance_valid(menu2) and str(menu2.submenu) == "arcade_diff", "ARCADE opens the difficulty select")
	await _tap(KEY_F)  # keep NORMAL difficulty
	var sel2 = await _await_scene(menu2, "CharacterSelect", 10.0)
	check(sel2 != null and str(GameState.mode) == "arcade", "ARCADE opens character select")
	if sel2 == null:
		await _finish()
		return
	cur_audio_label = "select"
	await _wait(0.5)
	await _tap(KEY_F)  # lock in KAITO
	await _wait(0.35)
	await _shot("play_roulette.png")
	var b = await _await_scene(sel2, "Battle", 12.0)
	check(b != null and bool(b.p2_is_cpu) and b.ai != null, "arcade battle loads with the live CPU AI")
	if b == null:
		await _finish()
		return
	await _wait_until(func() -> bool: return is_instance_valid(b) and b.phase == "fight", 12.0)
	await _wait(0.4)

	if quick:
		cur_audio_label = "arcade_b1"
		_log_state(b, "quick arcade start")
		await _play_until_overlay(b, 20.0, "play_quick_b1")
		_log_state(b, "quick arcade end")
		await _finish()
		return

	var attempt := 0
	while b != null and Time.get_ticks_msec() < deadline_ms:
		var bout_idx: int = int(GameState.arcade_index)
		metrics.bouts_reached = maxi(int(metrics.bouts_reached), bout_idx + 1)
		cur_audio_label = "arcade_b%d" % (bout_idx + 1)
		attempt += 1
		_log_state(b, "bout %d attempt %d start" % [bout_idx + 1, attempt])
		var prefix := "play_b%d_a%d" % [bout_idx + 1, attempt]
		await _play_until_overlay(b, 200.0, prefix)
		if not is_instance_valid(b):
			check(false, "battle scene vanished unexpectedly")
			break
		if b.overlay_mode != "match_over":
			_log_state(b, "bout timeout")
			check(false, "bout %d finished before the play deadline (phase=%s)" % [bout_idx + 1, str(b.phase)])
			# Try to leave via pause -> quit so the run can still end cleanly.
			_release_all()
			await _tap(KEY_ESCAPE)
			if await _wait_until(func() -> bool: return is_instance_valid(b) and b.overlay_mode == "pause" and b.overlay_delay <= 0.0, 2.0):
				await _tap(KEY_S)
				await _tap(KEY_S)
				await _tap(KEY_F)
			break
		# Wait for the result overlay fade-in to finish so input is accepted and the shot is clean.
		await _wait_until(func() -> bool: return is_instance_valid(b) and b.overlay_delay <= 0.0, 3.0)
		await _frames(2)
		var ids: Array = b.menu_options_ids.duplicate()
		var title: String = str(b.hud.overlay_title)
		var score: Array = b.round_wins.duplicate()
		var tag: String = str(b.match_overlay_args.get("tag", ""))
		say("overlay: title='%s' tag='%s' score=%s ids=%s" % [title, tag, str(score), str(ids)])
		await _shot(prefix + "_overlay.png")
		cur_audio_label = "arcade_overlay"
		if ids.has("retry"):
			metrics.matches_lost = int(metrics.matches_lost) + 1
			metrics.retries = int(metrics.retries) + 1
			check(ids == ["retry", "main_menu"], "loss overlay offers RETRY FIGHT / MAIN MENU")
			_release_all()
			await _tap(KEY_ENTER)
			var nb = await _await_scene(b, "Battle", 12.0)
			check(nb != null and int(GameState.arcade_index) == bout_idx, "RETRY FIGHT reloads the same bout")
			if nb == null:
				break
			b = nb
			await _wait_until(func() -> bool: return is_instance_valid(b) and b.phase == "fight", 12.0)
			await _wait(0.3)
			if attempt >= 8:
				check(false, "bot could not win bout %d within 8 tries" % [bout_idx + 1])
				break
			continue
		if ids.has("next"):
			metrics.matches_won = int(metrics.matches_won) + 1
			check(ids == ["next", "main_menu"], "win overlay offers NEXT FIGHT / MAIN MENU")
			check(score[0] == 2, "bout %d won 2-%d" % [bout_idx + 1, int(score[1])])
			_release_all()
			await _tap(KEY_ENTER)
			var nb2 = await _await_scene(b, "Battle", 12.0)
			check(nb2 != null and int(GameState.arcade_index) == bout_idx + 1, "NEXT FIGHT loads bout %d" % [bout_idx + 2])
			if nb2 == null:
				break
			b = nb2
			await _wait_until(func() -> bool: return is_instance_valid(b) and b.phase == "fight", 12.0)
			await _wait(0.3)
			continue
		if ids.has("play_again"):
			metrics.matches_won = int(metrics.matches_won) + 1
			check(title == "ARCADE CHAMPION!", "final overlay title is ARCADE CHAMPION! (got '%s')" % title)
			check(ids == ["play_again", "main_menu"], "champion overlay offers PLAY AGAIN / MAIN MENU")
			await _shot("play_champion.png")
			_release_all()
			await _tap(KEY_ENTER)
			var nb3 = await _await_scene(b, "Battle", 12.0)
			check(nb3 != null and int(GameState.arcade_index) == 0 and str(GameState.p2_char) == "reina", "PLAY AGAIN restarts the arcade ladder at bout 1")
			if nb3 != null:
				cur_audio_label = "arcade_new_run"
				b = nb3
				check(await _wait_until(func() -> bool: return is_instance_valid(b) and b.phase == "fight", 12.0), "new arcade run reaches the fight phase")
				await _frames(3)
				await _tap(KEY_ESCAPE)
				if await _wait_until(func() -> bool: return is_instance_valid(b) and b.overlay_mode == "pause" and b.overlay_delay <= 0.0, 2.5):
					await _tap(KEY_S)
					await _tap(KEY_S)
					await _tap(KEY_F)
					var menu3 = await _await_scene(b, "MainMenu", 10.0)
					check(menu3 != null, "pause -> QUIT TO MENU returns to the main menu")
			b = null
			break

	# Extra overlays check in arcade mode: loss overlay is only seen if the CPU wins; report.
	_log_state(b, "arcade loop end")
	await _finish()


# ---------------------------------------------------------------------------- bot
func _maybe_play_shots(b, prefix: String, flags: Dictionary) -> void:
	if prefix == "":
		return
	if not bool(flags.get("action", false)) and float(b.hitstop) > 0.0 and str(b.phase) == "fight" and int(b.combo_hits[0]) >= 1:
		flags["action"] = true
		_release_dirs()
		await _shot(prefix + "_action.png")
	elif not bool(flags.get("super", false)) and bool(b.hud.super_cine_active):
		flags["super"] = true
		_release_dirs()
		await _shot(prefix + "_super.png")
	elif not bool(flags.get("ko", false)) and str(b.phase) == "round_end" and str(b.round_end_reason) == "ko":
		flags["ko"] = true
		_release_dirs()
		await _shot(prefix + "_ko.png")
	elif not bool(flags.get("cpu_block", false)) and int(metrics.cpu_blocks) > 0 and str(b.phase) == "fight" and str(b.p2.state) in ["block", "block_crouch"]:
		flags["cpu_block"] = true
		_release_dirs()
		await _shot(prefix + "_cpu_block.png")


func _play_until_overlay(b, max_seconds: float, shot_prefix: String = "") -> void:
	# Scripted keyboard player. All durations are counted in game frames, not wall-clock
	# milliseconds, so the bot plays the same way at any frame rate.
	var deadline := Time.get_ticks_msec() + int(max_seconds * 1000.0)
	var flags: Dictionary = {}
	var wait_frames := 0
	var guard_frames := 0
	var guard_crouch := false
	_release_dirs()
	while is_instance_valid(b) and get_tree().current_scene == b and Time.get_ticks_msec() < deadline and Time.get_ticks_msec() < deadline_ms:
		if b.overlay_mode != "":
			_release_dirs()
			await _frames(2)
			return
		await _maybe_play_shots(b, shot_prefix, flags)
		if not is_instance_valid(b) or b.overlay_mode != "":
			_release_dirs()
			await _frames(2)
			return
		if b.phase != "fight" or float(b.super_freeze) > 0.0:
			_release_dirs()
			wait_frames = 0
			guard_frames = 0
			await _frames(1)
			continue
		var p1 = b.p1
		var p2 = b.p2
		if guard_frames > 0:
			# Keep guarding only while the CPU move can still hit, then drop the guard so
			# the CPU's recovery frames can be punished.
			var keep_guard: bool = false
			if p2.state == "attack":
				var gst: float = float(p2.attack.get("startup", 0.1))
				var gac: float = float(p2.attack.get("active", 0.06))
				if float(p2.state_time) <= gst + gac + 0.03:
					keep_guard = true
			elif p2.state in ["dp", "jump"]:
				keep_guard = true
			if keep_guard:
				guard_frames = 6
			else:
				guard_frames -= 1
			if guard_frames > 0:
				var back: int = KEY_A if float(p2.x) > float(p1.x) else KEY_D
				if guard_crouch:
					_press_dirs([back, KEY_S])
				else:
					_press_dirs([back])
				await _frames(1)
				continue
			_release_dirs()
		if wait_frames > 0:
			wait_frames -= 1
			await _frames(1)
			continue
		if not (p1.state in ["idle", "walk_f", "walk_b", "crouch"]):
			_release_dirs()
			await _frames(1)
			continue
		var dx: float = float(p2.x) - float(p1.x)
		var dist: float = absf(dx)
		var toward: int = KEY_D if dx > 0.0 else KEY_A
		var away: int = KEY_A if dx > 0.0 else KEY_D
		# React to the CPU's attacks, jump-ins and projectiles by guarding while the
		# attack can hit; once it is in recovery, punish instead.
		var threatened: bool = false
		var punish_now: bool = false
		var crouch_guard: bool = false
		if p2.state == "attack":
			var st: float = float(p2.attack.get("startup", 0.1))
			var ac: float = float(p2.attack.get("active", 0.06))
			if p2.attack_key == "special":
				if dist <= 460.0 and float(p2.state_time) <= st + ac + 0.04:
					threatened = true
			else:
				var reach: float = 235.0 * float(p2.data.get("reach", 1.0))
				if dist <= reach:
					if float(p2.state_time) <= st + ac + 0.02:
						threatened = true
						if not p2.attack.is_empty():
							var lvl: String = str(p2.attack.get("hit_level", "mid"))
							if lvl == "low":
								crouch_guard = true
							elif lvl == "overhead":
								crouch_guard = false
							else:
								crouch_guard = rng.randf() < 0.30
					else:
						punish_now = true
		elif p2.state == "dp":
			if dist <= 220.0:
				threatened = true
		elif p2.state == "jump" and dist < 280.0:
			threatened = true
			crouch_guard = false
		if not threatened and not punish_now:
			for proj in b.projectiles:
				if proj != null and is_instance_valid(proj) and proj.alive and proj.owner_fighter == p2:
					var pdx: float = float(proj.position.x) - float(p1.x)
					if pdx * float(proj.dir) < 0.0 and absf(pdx) < 330.0:
						threatened = true
						break
		if threatened and rng.randf() < 0.86:
			guard_crouch = crouch_guard
			guard_frames = 6
			if crouch_guard:
				_press_dirs([away, KEY_S])
			else:
				_press_dirs([away])
			await _frames(1)
			continue
		# Punish the CPU's recovery with a heavy or the jab chain.
		if punish_now and dist < 190.0:
			_release_dirs()
			if dist < 130.0:
				await _tap(KEY_F, 2)
				await _tap(KEY_F, 2)
				await _tap(KEY_G, 2)
			elif dist < 178.0:
				await _tap(KEY_V, 2)
			else:
				await _tap(KEY_G, 2)
			await _frames(1)
			continue
		# CPU knocked down: close the distance, but do not swing at a downed body.
		if p2.state in ["knockdown", "getup", "ko"]:
			if p2.state == "knockdown" and dist > 104.0:
				_press_dirs([toward])
			else:
				_release_dirs()
			await _frames(1)
			continue
		# Combo follow-up while the CPU is in hit-stun.
		if p2.state in ["hit", "hit_crouch"] and dist < 134.0:
			_release_dirs()
			await _tap(KEY_F, 2)
			await _frames(2)
			await _tap(KEY_F, 2)
			await _frames(2)
			await _tap(KEY_G, 2)
			continue
		# Super when the meter is full and the CPU is in front.
		if float(p1.meter) >= GameData.METER_MAX - 0.01 and dist < 540.0 and p2.state != "getup":
			_release_dirs()
			await _tap(KEY_H, 2)
			continue
		# Fireball at range.
		if dist > 350.0 or (dist > 235.0 and rng.randf() < 0.35):
			await _motion_qcf(dx > 0.0, KEY_G)
			continue
		# Walk closer.
		if dist > 124.0:
			_press_dirs([toward])
			wait_frames = 1
			await _frames(1)
			continue
		# Close range mix-ups.
		_release_dirs()
		var r := rng.randf()
		if r < 0.12 and dist < 112.0:
			await _motion_dp(dx > 0.0, KEY_G)
		elif r < 0.56:
			# Buffered three-hit chain: LP, LP, HP.
			await _tap(KEY_F, 2)
			await _tap(KEY_F, 2)
			await _tap(KEY_G, 2)
		elif r < 0.72:
			await _tap(KEY_V, 2)
		elif r < 0.86:
			await _tap(KEY_G, 2)
		elif r < 0.95:
			await _tap(KEY_C, 2)
		else:
			_press_dirs([away])
			wait_frames = 3
		await _frames(1)
	_release_dirs()


# ---------------------------------------------------------------------------- finish
func _finish() -> void:
	if finishing:
		return
	finishing = true
	_release_all()
	var elapsed := float(Time.get_ticks_msec() - t_start_ms) / 1000.0
	print("[PLAY] ---- SUMMARY ----")
	print("[PLAY] elapsed=%.1fs fps_avg=%.1f fps_min=%.1f" % [elapsed, fps_sum / float(maxi(1, fps_n)), fps_min])
	print("[PLAY] metrics: ", JSON.stringify(metrics))
	print("[PLAY] audio: frames=%d peak=%.3f rms=%.3f" % [audio_frames_total, audio_peak, sqrt(audio_energy / float(maxi(1, audio_samps)))])
	for k in audio_buckets.keys():
		var bk: Dictionary = audio_buckets[k]
		print("[PLAY] audio bucket %-16s frames=%-7d peak=%.3f" % [str(k), int(bk["frames"]), float(bk["peak"])])
	print("[PLAY] shots: ", shots.size())
	if fail_msgs.is_empty():
		print("[PLAY] RESULT: all checks passed")
	else:
		print("[PLAY] RESULT: %d failed -> %s" % [fail_msgs.size(), str(fail_msgs)])
	print("[PLAY] DONE")
	await _frames(3)
	get_tree().quit(0 if fail_msgs.is_empty() else 1)

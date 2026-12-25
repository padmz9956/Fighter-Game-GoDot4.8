extends Node
## Kaito sprite proof-of-concept screenshots at real gameplay scale (960x540 window).
## Manual battle stepping + a short live (real _process) sequence to prove the
## AnimatedSprite2D animations run in engine.

const DT := 1.0 / 60.0
var out_dir := "res://tests/"


func _ready() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(out_dir + name))
	print("[KAITO] shot ", name, " ", img.get_size())


func _step(b, seconds: float) -> void:
	var steps := int(round(seconds / DT))
	for i in steps:
		b._process(DT)


func _step_until(b, cond: Callable, max_seconds: float = 4.0) -> bool:
	var steps := int(round(max_seconds / DT))
	for i in steps:
		b._process(DT)
		if cond.call():
			return true
	return false


func _new_battle() -> Node:
	GameState.mode = "versus"
	GameState.start_versus("kaito", "reina", 0)
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	b.set_process(false)
	b.ai = null
	return b


func _stage(b, x1: float = 430.0, x2: float = 850.0) -> void:
	b.p1.air_height = 0.0
	b.p1.reset_round(x1, 1)
	b.p2.air_height = 0.0
	b.p2.reset_round(x2, -1)
	b._clear_all_press()
	b.p1.input = {}
	b.p2.input = {}
	_step(b, 0.03)


func _pose(f, anim_name: String, frame_idx: int, state: String = "attack") -> void:
	f._go(state, anim_name, 999.0)
	var v = f.visual
	if v != null and v.sprite_mode:
		var sp: AnimatedSprite2D = v._sprite
		var sn: String = anim_name if sp.sprite_frames.has_animation(anim_name) else "idle"
		sp.play(sn)
		sp.pause()
		var n: int = sp.sprite_frames.get_frame_count(sn)
		sp.set_frame_and_progress(clampi(frame_idx, 0, n - 1), 0.0)


func _sprite_info(f) -> String:
	var v = f.visual
	if v == null or not v.sprite_mode:
		return "vector"
	var sp: AnimatedSprite2D = v._sprite
	return "anim=%s frame=%d/%d playing=%s speed=%.2f" % [sp.animation, sp.frame, sp.sprite_frames.get_frame_count(sp.animation), str(sp.is_playing()), sp.speed_scale]


func _run() -> void:
	await _frames(3)
	var b = _new_battle()
	_step(b, 1.3)
	print("[KAITO] after intro phase=", b.phase, " p1: ", _sprite_info(b.p1), " | p2: ", _sprite_info(b.p2))
	await _shot("kaito_00_intro.png")

	_stage(b)
	_pose(b.p1, "idle", 1, "idle")
	await _shot("kaito_01_idle.png")

	_stage(b)
	_pose(b.p1, "walk_f", 1, "walk_f")
	await _shot("kaito_02_walk.png")

	_stage(b)
	_pose(b.p1, "crouch", 0, "crouch")
	await _shot("kaito_03_crouch.png")

	_stage(b)
	_pose(b.p1, "block", 0, "block")
	await _shot("kaito_04_block.png")

	_stage(b)
	b.p1.air_height = 175.0
	_pose(b.p1, "jump", 0, "jump")
	b.p1.sync_transform()
	await _shot("kaito_05_jump.png")

	_stage(b)
	_pose(b.p1, "jab", 1)
	await _shot("kaito_06_jab.png")

	_stage(b)
	_pose(b.p1, "straight", 1)
	await _shot("kaito_07_straight.png")

	_stage(b)
	_pose(b.p1, "lk", 1)
	await _shot("kaito_07b_lk.png")

	_stage(b)
	_pose(b.p1, "hk", 1)
	await _shot("kaito_08_hk.png")

	_stage(b)
	_pose(b.p1, "chk", 1)
	await _shot("kaito_09_chk.png")

	_stage(b)
	_pose(b.p1, "chp", 1)
	await _shot("kaito_10_chp.png")

	# Sunfire projectile in flight (real projectile object, sprite pose frozen).
	_stage(b)
	b.p1.meter = 40.0
	b._clear_all_press()
	b.p1._start_projectile(false)
	_step(b, 0.40)
	_pose(b.p1, "fireball", 2)
	await _shot("kaito_11_fireball.png")
	_step(b, 1.0)

	# Rising Fang.
	_stage(b)
	b.p1.meter = 60.0
	b._clear_all_press()
	b.p1._start_dp(false)
	_step(b, 0.16)
	print("[KAITO] dp state=", b.p1.state, " air=%.0f" % b.p1.air_height)
	b.p1.sync_transform()
	_pose(b.p1, "dp", 1, "dp")
	b.p1.sync_transform()
	await _shot("kaito_12_dp.png")
	_step(b, 1.2)

	# Super: freeze cinematic and cast follow-through.
	_stage(b)
	b.p1.meter = 100.0
	b._clear_all_press()
	b.p1.start_super()
	var okc := _step_until(b, func() -> bool: return float(b.hud.super_cine_t) >= 0.27, 1.0)
	print("[KAITO] super cine ok=", okc, " active=", b.hud.super_cine_active)
	_pose(b.p1, "super", 1, "super")
	await _shot("kaito_13_super_cine.png")
	_step_until(b, func() -> bool: return not b.hud.super_cine_active, 1.5)
	_step(b, 0.5)
	print("[KAITO] super cast state=", b.p1.state, " anim=", b.p1.anim_name)
	_pose(b.p1, "super", 3, "super")
	await _shot("kaito_14_super_cast.png")
	_step(b, 1.0)

	_stage(b)
	_pose(b.p1, "hit", 0, "hit")
	await _shot("kaito_15_hit.png")

	_stage(b)
	_pose(b.p1, "hit_crouch", 0, "hit_crouch")
	await _shot("kaito_15b_hit_crouch.png")

	_stage(b)
	b.p1._go("knockdown", "knockdown", 999.0)
	b.p1.air_height = 110.0
	b.p1.sync_transform()
	_pose(b.p1, "knockdown", 1, "knockdown")
	await _shot("kaito_16_knockdown.png")

	_stage(b)
	_pose(b.p1, "knockdown", 2, "ko")
	await _shot("kaito_17_ko.png")

	_stage(b)
	_pose(b.p1, "getup", 0, "getup")
	await _shot("kaito_18_getup.png")

	_stage(b)
	b.p1.meter = 42.0
	b.p2.meter = 68.0
	_pose(b.p1, "win", 1, "win")
	await _shot("kaito_19_win.png")

	# Live sequence: battle + AnimatedSprite2D both processing in real time.
	_stage(b, 380.0, 900.0)
	b.set_process(true)
	b.ai = null
	b.p2.input = {}
	b._clear_all_press()
	await _wait(0.35)
	print("[KAITO] live idle state=", b.p1.state, " anim=", b.p1.anim_name, " ", _sprite_info(b.p1))
	await _shot("kaito_20_live_idle.png")
	b._clear_all_press()
	b.p1.start_attack("hk")
	await _wait(0.20)
	print("[KAITO] live hk t1 state=", b.p1.state, " anim=", b.p1.anim_name, " ", _sprite_info(b.p1))
	await _shot("kaito_21_live_hk_a.png")
	await _wait(0.10)
	print("[KAITO] live hk t2 state=", b.p1.state, " anim=", b.p1.anim_name, " ", _sprite_info(b.p1))
	await _shot("kaito_22_live_hk_b.png")
	await _wait(0.7)
	print("[KAITO] live after hk state=", b.p1.state, " anim=", b.p1.anim_name, " ", _sprite_info(b.p1))
	await _shot("kaito_23_live_after.png")
	print("[KAITO] DONE")
	get_tree().quit()

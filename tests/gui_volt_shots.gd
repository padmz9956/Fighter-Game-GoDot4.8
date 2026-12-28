extends Node
## Volt full 31-clip in-game proof at real gameplay scale (960x540 window).
## Checks the compiled SpriteFrames resource, captures all 31 clips (16
## movement/reaction poses set directly, 12 normals through real start_attack,
## and fireball/dp/super through their real state entry), checks the select
## preview and mirror tint, and runs live (real _process) idle/hk/super checks.
## Run: xvfb-run -a "$GODOT" --path . --rendering-method gl_compatibility --audio-driver Dummy --resolution 960x540 res://tests/gui_volt_shots.tscn

const DT := 1.0 / 60.0
const PLAN_CLIPS := [
	"idle", "intro", "walk_f", "walk_b", "crouch", "jump", "fall", "land",
	"block", "block_crouch", "hit", "hit_crouch", "knockdown", "getup", "ko", "win",
	"jab", "straight", "lk", "hk", "clp", "chp", "clk", "chk",
	"alp", "ahp", "alk", "ahk", "fireball", "dp", "super",
]
const NORMAL_KEYS := ["lp", "hp", "lk", "hk", "clp", "chp", "clk", "chk", "alp", "ahp", "alk", "ahk"]

var out_dir := "res://tests/"
var failed := 0
var checks := 0


func _ready() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _ok(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("[VOLT] FAIL: ", label)
		push_error("[VOLT] FAIL: " + label)


func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(out_dir + name))
	print("[VOLT] shot ", name, " ", img.get_size())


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


func _new_battle(p1c: String, p2c: String) -> Node:
	GameState.mode = "versus"
	GameState.start_versus(p1c, p2c, 0)
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	b.set_process(false)
	b.ai = null
	b.p2.input = {}
	b.p1.input = {}
	return b


func _stage(b, x1: float = 430.0, x2: float = 850.0) -> void:
	b._clear_projectiles()
	b.p1.air_height = 0.0
	b.p1.reset_round(x1, 1)
	b.p2.air_height = 0.0
	b.p2.reset_round(x2, -1)
	b._clear_all_press()
	b.p1.input = {}
	b.p2.input = {}
	# Let round callouts fade so the sprite is not covered by the FIGHT banner.
	if b.hud != null:
		b.hud._process(2.0)
	_step(b, 0.03)


func _pose(f, anim_name: String, frame_idx: int, state: String = "attack") -> AnimatedSprite2D:
	f._go(state, anim_name, 999.0)
	var v = f.visual
	_ok(v != null and v.sprite_mode, "sprite mode for %s" % anim_name)
	if v == null or not v.sprite_mode:
		return null
	var sp: AnimatedSprite2D = v._sprite
	_ok(sp != null and sp.sprite_frames.has_animation(anim_name), "clip present: %s" % anim_name)
	if sp == null or not sp.sprite_frames.has_animation(anim_name):
		return sp
	sp.play(anim_name)
	sp.pause()
	var n: int = sp.sprite_frames.get_frame_count(anim_name)
	var idx: int = clampi(frame_idx, 0, n - 1)
	sp.set_frame_and_progress(idx, 0.0)
	_ok(sp.animation == anim_name and sp.frame == idx, "posed %s at frame %d/%d" % [anim_name, idx, n])
	return sp


func _visual_info(v) -> String:
	if v == null or not v.sprite_mode:
		return "vector"
	var sp: AnimatedSprite2D = v._sprite
	return "anim=%s frame=%d/%d playing=%s speed=%.2f" % [sp.animation, sp.frame, sp.sprite_frames.get_frame_count(sp.animation), str(sp.is_playing()), sp.speed_scale]


func _sprite_info(f) -> String:
	return _visual_info(f.visual)


func _check_resource() -> void:
	var frames: SpriteFrames = load("res://assets/fighters/volt/volt_frames.tres") as SpriteFrames
	_ok(frames != null, "volt_frames.tres loads as SpriteFrames")
	if frames == null:
		return
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/fighters/volt/volt_manifest.json"))
	var names: PackedStringArray = frames.get_animation_names()
	_ok(names.size() == 31, "31 animations (got %d)" % names.size())
	var all_present := names.size() == PLAN_CLIPS.size()
	for clip in PLAN_CLIPS:
		if not frames.has_animation(clip):
			all_present = false
	_ok(all_present, "exactly the 31 plan clip names are present")
	var anims: Dictionary = manifest["animations"]
	var cells_manifest: Dictionary = manifest["frames"]
	var expected := {}
	for ref in cells_manifest.keys():
		var c: Array = cells_manifest[ref]
		expected["%d,%d" % [int(float(c[0]) * 480.0), int(float(c[1]) * 400.0)]] = str(ref)
	_ok(expected.size() == 70, "manifest has 70 frame cells (got %d)" % expected.size())
	var seen := {}
	var atlas_size := Vector2.ZERO
	for clip in PLAN_CLIPS:
		_ok(anims.has(clip), "manifest clip %s" % clip)
		_ok(frames.has_animation(clip), "frames has animation %s" % clip)
		if not anims.has(clip) or not frames.has_animation(clip):
			continue
		var a: Dictionary = anims[clip]
		_ok(is_equal_approx(frames.get_animation_speed(clip), float(a["fps"])), "%s fps" % clip)
		_ok(frames.get_animation_loop(clip) == bool(a["loop"]), "%s loop flag" % clip)
		var refs: Array = a["frames"]
		var count: int = frames.get_frame_count(clip)
		_ok(count == refs.size(), "%s frame count %d vs %d" % [clip, count, refs.size()])
		for fi in mini(count, refs.size()):
			var at := frames.get_frame_texture(clip, fi) as AtlasTexture
			_ok(at != null, "%s frame %d is AtlasTexture" % [clip, fi])
			if at == null:
				continue
			var exp_region := Rect2()
			if cells_manifest.has(refs[fi]):
				var c: Array = cells_manifest[refs[fi]]
				exp_region = Rect2(float(c[0]) * 480.0, float(c[1]) * 400.0, 480.0, 400.0)
			_ok(at.region == exp_region, "%s frame %d region matches manifest %s" % [clip, fi, str(refs[fi])])
			var asize: Vector2 = at.atlas.get_size() if at.atlas != null else Vector2.ZERO
			atlas_size = asize
			_ok(asize == Vector2(3840.0, 3600.0), "%s frame %d atlas 3840x3600" % [clip, fi])
			var key := "%d,%d" % [int(at.region.position.x), int(at.region.position.y)]
			seen[key] = int(seen.get(key, 0)) + 1
	_ok(seen.size() == 70, "70 unique atlas cells referenced (got %d)" % seen.size())
	var same_cells := seen.size() == expected.size()
	for key in seen.keys():
		if not expected.has(key):
			same_cells = false
	_ok(same_cells, "atlas regions match the 70 manifest cells")
	print("[VOLT] frames resource: 31 animations, 70 unique atlas frames, atlas ", atlas_size)


func _run_select() -> void:
	var win := get_window()
	var old_size := win.size
	win.size = Vector2i(1280, 720)
	await _frames(4)
	GameState.mode = "versus"
	GameState.p1_char = "volt"
	GameState.p2_char = "kaito"
	GameState.stage_index = 0
	var cs: Node = load("res://scenes/character_select.tscn").instantiate()
	add_child(cs)
	cs.set_process(false)
	await _frames(4)
	await _wait(0.35)
	var prev = cs.preview
	_ok(prev != null and prev.sprite_mode and prev.char_id == "volt", "select preview uses the Volt sprite")
	if prev != null and prev.sprite_mode:
		var sp: AnimatedSprite2D = prev._sprite
		_ok(sp != null and sp.animation == "idle" and sp.is_playing(), "select preview plays idle")
		_ok(prev._sprite_frames != null and prev._sprite_frames.get_animation_names().size() == 31, "select preview frames has 31 clips")
		print("[VOLT] select preview: ", prev.char_id, " ", _visual_info(prev))
	else:
		print("[VOLT] select preview: NOT SPRITE")
	await _shot("volt_select.png")
	cs.queue_free()
	await _frames(2)
	win.size = old_size
	await _frames(3)


func _run_clip_shots(b) -> void:
	var table := [
		["idle", 1, "idle", 0.0],
		["intro", 1, "idle", 0.0],
		["walk_f", 1, "walk_f", 0.0],
		["walk_b", 1, "walk_b", 0.0],
		["crouch", 0, "crouch", 0.0],
		["jump", 0, "jump", 175.0],
		["fall", 0, "jump", 175.0],
		["land", 1, "land", 0.0],
		["block", 0, "block", 0.0],
		["block_crouch", 0, "block_crouch", 0.0],
		["hit", 0, "hit", 0.0],
		["hit_crouch", 0, "hit_crouch", 0.0],
		["knockdown", 1, "knockdown", 110.0],
		["getup", 0, "getup", 0.0],
		["ko", 2, "ko", 0.0],
		["win", 1, "win", 0.0],
	]
	var num := 1
	for row in table:
		_stage(b)
		var clip: String = row[0]
		var frame_idx: int = row[1]
		var state: String = row[2]
		var air: float = row[3]
		if air > 0.0:
			if clip == "knockdown":
				b.p1._go("knockdown", "knockdown", 999.0)
			b.p1.air_height = air
			b.p1.sync_transform()
		if clip == "win":
			b.p1.meter = 42.0
			b.p2.meter = 68.0
		var sp := _pose(b.p1, clip, frame_idx, state)
		if sp != null:
			print("[VOLT] clip %02d %s state=%s frame=%d/%d" % [num, clip, state, sp.frame, sp.sprite_frames.get_frame_count(clip)])
		await _shot("volt_%02d_%s.png" % [num, clip])
		num += 1


func _run_normal_shots(b) -> void:
	var num := 17
	for key in NORMAL_KEYS:
		_stage(b)
		var base: Dictionary = GameData.ATTACKS[key]
		var is_air := bool(base.get("air", false))
		if is_air:
			b.p1.grounded = false
			b.p1.air_height = 245.0
			b.p1.vy = 0.0
			b.p1.vx = 0.0
			b.p1._go("jump", "jump", 999.0)
			b.p1.sync_transform()
		var started: bool = b.p1.start_attack(key)
		_ok(started, "start_attack %s" % key)
		var atk: Dictionary = b.p1.attack
		var mid: float = float(atk.get("startup", 0.1)) + float(atk.get("active", 0.06)) * 0.5
		_step(b, mid)
		if is_air:
			b.p1.sync_transform()
		var v = b.p1.visual
		var sp: AnimatedSprite2D = v._sprite
		var clip := str(base.get("anim", "jab"))
		_ok(b.p1.state == "attack", "%s stays in attack at mid-active" % key)
		_ok(b.p1.anim_name == clip, "%s uses clip %s" % [key, clip])
		_ok(v.sprite_mode and sp != null and sp.animation == clip, "%s sprite clip active" % key)
		if sp != null:
			_ok(sp.frame == 1, "%s mid-active on pose 2 (frame 1), got %d at t=%.3f" % [key, sp.frame, b.p1.state_time])
			print("[VOLT] attack %s clip=%s mid=%.3f frame=%d/%d t=%.3f air=%.0f" % [key, clip, mid, sp.frame, sp.sprite_frames.get_frame_count(clip), b.p1.state_time, b.p1.air_height])
		await _shot("volt_%02d_%s.png" % [num, clip])
		num += 1


func _run_fireball(b) -> void:
	_stage(b)
	var started: bool = b.p1._start_projectile(false)
	_ok(started, "start ARC BOLT (light)")
	_step(b, 0.22)
	var v = b.p1.visual
	var sp: AnimatedSprite2D = v._sprite
	_ok(b.p1.state == "attack" and b.p1.anim_name == "fireball", "fireball state active")
	_ok(sp != null and sp.animation == "fireball" and sp.frame == 1, "fireball active pose 2 (frame 1), got %s %d" % [str(sp.animation) if sp != null else "null", int(sp.frame) if sp != null else -1])
	_ok(b.projectiles.size() == 1, "fireball spawned one projectile (got %d)" % b.projectiles.size())
	if b.projectiles.size() == 1:
		var proj = b.projectiles[0]
		_ok(proj.style == "bolt" and proj.dir == 1 and proj.owner_fighter == b.p1, "fireball projectile is a forward bolt")
		_ok(is_equal_approx(proj.position.y, 422.0), "fireball spawn height 198 px above feet (y=%.1f, want 422)" % proj.position.y)
		print("[VOLT] fireball: t=%.3f frame=%d/%d projectile style=%s x=%.1f y=%.1f age=%.3f" % [b.p1.state_time, sp.frame, sp.sprite_frames.get_frame_count("fireball"), proj.style, proj.position.x, proj.position.y, proj.age])
	await _shot("volt_29_fireball.png")


func _run_dp(b) -> void:
	_stage(b)
	var started: bool = b.p1._start_dp(false)
	_ok(started, "start THUNDER UPPERCUT")
	_step(b, 0.32)
	b.p1.sync_transform()
	var v = b.p1.visual
	var sp: AnimatedSprite2D = v._sprite
	var hb: Rect2 = b.p1.get_active_hitbox()
	_ok(b.p1.state == "dp" and b.p1.anim_name == "dp", "dp state active")
	_ok(sp != null and sp.animation == "dp" and sp.frame == 1, "dp active pose 2 (frame 1), got %s %d" % [str(sp.animation) if sp != null else "null", int(sp.frame) if sp != null else -1])
	_ok(b.p1.air_height > 100.0 and not b.p1.grounded, "dp is airborne (air=%.0f)" % b.p1.air_height)
	_ok(hb.size.x > 100.0 and hb.size.y > 200.0, "dp hitbox live at mid-active (%s)" % str(hb))
	print("[VOLT] dp: t=%.3f frame=%d/%d air=%.1f hitbox=%s" % [b.p1.state_time, sp.frame, sp.sprite_frames.get_frame_count("dp"), b.p1.air_height, str(hb)])
	await _shot("volt_30_dp.png")


func _run_super(b) -> void:
	_stage(b, 430.0, 650.0)
	b.p1.meter = 100.0
	var p2_max: float = float(b.p2.health)
	var started: bool = b.p1.start_super()
	_ok(started, "start THUNDER CHAIN")
	_ok(b.p1.state == "super" and b.p1.anim_name == "super", "super state active")
	var sp: AnimatedSprite2D = b.p1.visual._sprite
	_ok(sp != null and sp.animation == "super" and sp.frame == 0, "super startup pose 0 during freeze")
	var okc := _step_until(b, func() -> bool: return float(b.hud.super_cine_t) >= 0.27, 1.0)
	_ok(okc and b.hud.super_cine_active and b.super_freeze > 0.0, "super freeze is active at 0.27 s")
	_ok(b.projectiles.is_empty() and int(sp.frame) == 0, "no storm during the free-frame windup (frame %d)" % int(sp.frame))
	print("[VOLT] super windup: t=%.3f frame=%d/%d freeze=%.2f cine=%s" % [b.p1.state_time, sp.frame, sp.sprite_frames.get_frame_count("super"), b.super_freeze, str(b.hud.super_cine_active)])
	await _shot("volt_31_super_cine.png")

	var freeze_ok := _step_until(b, func() -> bool: return not b.hud.super_cine_active, 1.5)
	_ok(freeze_ok, "super freeze ends")
	var spawn_ok := false
	for i in 120:
		if not b.projectiles.is_empty():
			spawn_ok = true
			break
		b._process(DT)
	_ok(spawn_ok, "THUNDER CHAIN storm spawns")
	var spawn_time: float = float(b.p1.state_time)
	var spawn_frame: int = int(sp.frame)
	_ok(sp.animation == "super" and spawn_frame == 1, "storm spawns on pose 2 (frame 1), got frame %d at t=%.3f" % [spawn_frame, spawn_time])
	_ok(spawn_time >= 0.25 and spawn_time <= 0.285, "storm spawns at the live startup time (t=%.3f, want ~0.264)" % spawn_time)
	if spawn_ok:
		var proj = b.projectiles[0]
		_ok(proj.style == "super_storm" and proj.is_super and proj.hits_left == 6, "storm projectile super_storm with 6 hits")
		_ok(is_equal_approx(proj.position.y, 438.0), "super spawn height 182 px above feet (y=%.1f, want 438)" % proj.position.y)
		print("[VOLT] super spawn: t=%.3f frame=%d/%d projectile style=%s x=%.1f y=%.1f hits=%d" % [spawn_time, spawn_frame, sp.sprite_frames.get_frame_count("super"), proj.style, proj.position.x, proj.position.y, proj.hits_left])
	await _shot("volt_32_super_spawn.png")

	var hit_shot := false
	var max_hits := 0
	for i in 200:
		b._process(DT)
		max_hits = maxi(max_hits, int(b.combo_hits[0]))
		if not hit_shot and int(b.combo_hits[0]) >= 2:
			hit_shot = true
			print("[VOLT] super hit: t=%.3f frame=%d/%d combo=%d p2_hp=%.2f" % [b.p1.state_time, sp.frame, sp.sprite_frames.get_frame_count("super"), b.combo_hits[0], b.p2.health])
			await _shot("volt_33_super_storm.png")
		if b.projectiles.is_empty() and int(b.combo_hits[0]) >= 1:
			break
	_ok(hit_shot, "storm hit capture at 2+ hits")
	_ok(max_hits == 6, "THUNDER CHAIN hits 6 times (got %d)" % max_hits)
	var expected_health: float = p2_max - 5.2 * 6.0 * 0.94
	_ok(absf(float(b.p2.health) - expected_health) < 0.05, "super damage 6 x 5.2 x 0.94 (p2 hp %.2f, want %.2f)" % [b.p2.health, expected_health])
	print("[VOLT] super storm: hits=%d combo=%d p2_hp=%.2f want=%.2f projectiles=%d" % [max_hits, b.combo_hits[0], b.p2.health, expected_health, b.projectiles.size()])


func _run_live() -> void:
	var b = _new_battle("volt", "reina")
	_step(b, 1.3)
	_stage(b, 380.0, 900.0)
	b.set_process(true)
	b.ai = null
	b.p2.input = {}
	b._clear_all_press()
	await _wait(0.35)
	var sp: AnimatedSprite2D = b.p1.visual._sprite
	_ok(b.p1.visual.sprite_mode and sp != null and sp.animation == "idle" and sp.is_playing(), "live idle plays through _process")
	print("[VOLT] live idle state=", b.p1.state, " ", _sprite_info(b.p1))
	await _shot("volt_34_live_idle.png")

	b._clear_all_press()
	var started: bool = b.p1.start_attack("hk")
	_ok(started, "live start_attack hk")
	await _wait(0.20)
	var frame_a: int = int(sp.frame)
	_ok(b.p1.state == "attack" and b.p1.anim_name == "hk", "live hk state active")
	_ok(sp.animation == "hk" and sp.is_playing(), "live hk sprite playing")
	print("[VOLT] live hk a state=", b.p1.state, " ", _sprite_info(b.p1))
	await _shot("volt_35_live_hk_a.png")

	await _wait(0.25)
	var frame_b: int = int(sp.frame)
	_ok(b.p1.state == "attack" and b.p1.anim_name == "hk", "live hk still active at +0.45 s")
	_ok(frame_a != frame_b, "live hk advances frames (%d -> %d)" % [frame_a, frame_b])
	print("[VOLT] live hk b state=", b.p1.state, " ", _sprite_info(b.p1))
	await _shot("volt_36_live_hk_b.png")

	await _wait(0.55)
	_ok(b.p1.state == "idle" and sp.animation == "idle", "live hk returns to idle")
	print("[VOLT] live after hk state=", b.p1.state, " ", _sprite_info(b.p1))
	await _shot("volt_37_live_after.png")

	# Live super: real _process, no manual stepping. The storm must appear on pose 2.
	b.set_process(false)
	_stage(b, 430.0, 650.0)
	b.p1.meter = 100.0
	b.set_process(true)
	await _frames(2)
	_ok(b.p1.state == "idle" and b.phase == "fight", "live super setup idle in fight")
	var super_started: bool = b.p1.start_super()
	_ok(super_started, "live start_super")
	var t0 := Time.get_ticks_usec()
	var spawn_ok := false
	while Time.get_ticks_usec() - t0 < 4000000:
		await RenderingServer.frame_post_draw
		if not b.projectiles.is_empty():
			spawn_ok = true
			break
	b.set_process(false)
	_ok(spawn_ok, "live storm spawns")
	if spawn_ok:
		var proj = b.projectiles[0]
		var live_frame: int = int(sp.frame)
		_ok(b.p1.state == "super" and sp.animation == "super", "live super still active at spawn")
		_ok(live_frame == 1, "live storm spawns on pose 2 (frame 1), got frame %d at t=%.3f" % [live_frame, b.p1.state_time])
		_ok(proj.style == "super_storm" and proj.is_super, "live storm style super_storm")
		print("[VOLT] live super spawn: t=%.3f frame=%d/%d style=%s x=%.1f y=%.1f" % [b.p1.state_time, live_frame, sp.sprite_frames.get_frame_count("super"), proj.style, proj.position.x, proj.position.y])
		await _shot("volt_38_live_super_spawn.png")
		b.set_process(true)
		var t1 := Time.get_ticks_usec()
		var hit_ok := false
		while Time.get_ticks_usec() - t1 < 2500000:
			await RenderingServer.frame_post_draw
			if int(b.combo_hits[0]) >= 1:
				hit_ok = true
				break
		b.set_process(false)
		_ok(hit_ok, "live storm hits the idle target")
		print("[VOLT] live super hit: combo=%d p2_hp=%.2f frame=%d/%d" % [b.combo_hits[0], b.p2.health, sp.frame, sp.sprite_frames.get_frame_count("super")])
		await _shot("volt_39_live_super_hit.png")
	b.queue_free()
	await _frames(2)


func _run_mirror() -> void:
	var b = _new_battle("volt", "volt")
	_step(b, 1.3)
	_stage(b, 400.0, 800.0)
	_pose(b.p1, "idle", 1, "idle")
	_pose(b.p2, "idle", 1, "idle")
	var p1s: AnimatedSprite2D = b.p1.visual._sprite if b.p1.visual.sprite_mode else null
	var p2s: AnimatedSprite2D = b.p2.visual._sprite if b.p2.visual.sprite_mode else null
	_ok(b.p1.visual.sprite_mode and b.p2.visual.sprite_mode, "mirror battle uses sprites on both sides")
	_ok(not b.p1.visual.alt_palette and b.p2.visual.alt_palette, "mirror p2 has the alt palette flag")
	if p1s != null and p2s != null:
		_ok(p1s.modulate.is_equal_approx(Color.WHITE), "mirror p1 keeps white modulate")
		_ok(p2s.modulate.is_equal_approx(Color(0.84, 0.93, 1.12)), "mirror p2 has the cooler tint %s" % str(p2s.modulate))
		print("[VOLT] mirror: p1 modulate=", p1s.modulate, " p2 modulate=", p2s.modulate, " p1 ", _sprite_info(b.p1), " | p2 ", _sprite_info(b.p2))
	await _shot("volt_mirror.png")
	b.queue_free()
	await _frames(2)


func _run() -> void:
	await _frames(3)
	print("[VOLT] start: 31-clip in-game proof")
	_check_resource()
	await _run_select()

	var b = _new_battle("volt", "reina")
	_step(b, 1.3)
	print("[VOLT] after intro phase=", b.phase, " p1: ", _sprite_info(b.p1), " | p2: ", _sprite_info(b.p2))
	_ok(str(b.phase) == "fight", "battle reaches fight phase")
	_ok(b.p1.visual.sprite_mode, "p1 Volt uses the sprite path")
	_ok(not b.p2.visual.sprite_mode, "p2 Reina still uses the vector fallback")
	await _shot("volt_00_battle_intro.png")
	await _run_clip_shots(b)
	await _run_normal_shots(b)
	await _run_fireball(b)
	await _run_dp(b)
	await _run_super(b)
	b.queue_free()
	await _frames(2)

	await _run_live()
	await _run_mirror()

	print("[VOLT] checks=%d failed=%d" % [checks, failed])
	if failed > 0:
		push_error("[VOLT] FAILED (%d)" % failed)
		get_tree().quit(1)
		return
	print("[VOLT] DONE")
	get_tree().quit(0)

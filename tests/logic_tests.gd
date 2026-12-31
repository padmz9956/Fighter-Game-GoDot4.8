extends Node
## Headless logic verification for Fighter and Battle. Drives updates manually for speed.

const IntroScript := preload("res://scripts/intro_cutscene.gd")
const MainMenuScript := preload("res://scripts/main_menu.gd")

class FoeStub:
	extends RefCounted
	var x: float = 800.0


class BattleStub:
	extends RefCounted
	var projectiles: Array = []


class ProjectileStub:
	extends RefCounted
	var alive: bool = true
	var owner_fighter = null
	var position := Vector2.ZERO
	var dir: int = 1
	var is_super: bool = false

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	call_deferred("_run")


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", msg)


func _sim(f: Fighter, seconds: float, inp: Dictionary = {}) -> void:
	var steps := int(round(seconds * 60.0))
	for i in steps:
		f.update(1.0 / 60.0, inp.duplicate())


func _frame(f: Fighter, inp: Dictionary = {}) -> void:
	f.update(1.0 / 60.0, inp.duplicate())


func _make_fighter(idx: int, id: String, x: float, facing: int, foe_x: float = 800.0) -> Fighter:
	var f := Fighter.new()
	f.setup(idx, id, false, null)
	add_child(f)
	var stub := FoeStub.new()
	stub.x = foe_x
	f.opponent = stub
	f.reset_match(x, facing)
	return f


func _step_battle(b, seconds: float) -> void:
	var steps := int(round(seconds * 60.0))
	for i in steps:
		b._process(1.0 / 60.0)


func _step_until(b, cond: Callable, max_seconds: float = 3.0) -> float:
	var steps := int(round(max_seconds * 60.0))
	for i in steps:
		b._process(1.0 / 60.0)
		if cond.call():
			return float(i + 1) / 60.0
	return -1.0


func _battle(mode: String, p1c: String, p2c: String, stage: int) -> Node:
	GameState.mode = mode
	if mode == "arcade":
		GameState.start_arcade(p1c)
	elif mode == "training":
		GameState.start_training(p1c, stage)
	elif mode == "survival":
		GameState.start_survival(p1c)
	elif mode == "time_attack":
		GameState.start_time_attack(p1c)
	elif mode == "versus_cpu":
		GameState.start_versus_cpu(p1c, p2c, stage)
	else:
		GameState.start_versus(p1c, p2c, stage)
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	b.set_process(false)
	return b


func _disable_cpu(b) -> void:
	# Keep p2_is_cpu for mode-specific menus; removing the AI leaves P2 idle.
	b.ai = null
	b.p2.input = {}


func _free_battle(b) -> void:
	if b != null and is_instance_valid(b):
		b.queue_free()


func _key_event(kc: int, physical: int, pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = physical
	ev.pressed = pressed
	return ev


func _ai_dash_watch(ai: AIController, me: Fighter, foe: Fighter, skill: float, seed_base: int, seeds: int, ticks: int, pin_ai: Dictionary = {}) -> Dictionary:
	# Runs the AI at fixed positions and counts the dashes it asks for, relative to the foe.
	# A dash keeps the AI busy for 13 ticks, like a real ground dash, so the decisions keep
	# the timing they have in a fight. min_gap is the shortest gap in ticks between two
	# dashes within one run.
	var out := {"toward": 0, "away": 0, "other": 0, "mixed": 0, "min_gap": 99999}
	var toward := 1 if foe.x >= me.x else -1
	for s in seeds:
		ai.setup(me, foe, skill, seed_base + s)
		var dash_hold := 0
		var last_dash := -99999
		for i in ticks:
			for key in pin_ai:
				ai.set(key, pin_ai[key])
			if dash_hold > 0:
				me.state = "dash"
				dash_hold -= 1
			else:
				me.state = "idle"
			me.attack = {}
			foe.state = "idle"
			foe.attack = {}
			var inp: Dictionary = ai.update(1.0 / 60.0)
			var d := int(inp.get("dash", 0))
			if d == 0:
				continue
			if d == toward:
				out.toward += 1
			elif d == -toward:
				out.away += 1
			else:
				out.other += 1
			if bool(inp.get("left", false)) or bool(inp.get("right", false)) or bool(inp.get("down", false)) or bool(inp.get("jump", false)) or bool(inp.get("super", false)) or int(inp.get("special", 0)) != 0 or bool(inp.get("lp", false)) or bool(inp.get("hp", false)) or bool(inp.get("lk", false)) or bool(inp.get("hk", false)):
				out.mixed += 1
			if last_dash > -9999:
				out.min_gap = mini(int(out.min_gap), i - last_dash)
			last_dash = i
			dash_hold = 13
	return out


func _hold_key(kc: int, down: bool) -> void:
	# Drive the real key state that Battle._read_held() reads, like a player holding a key.
	Input.parse_input_event(_key_event(kc, kc, down))
	Input.flush_buffered_events()


func _run() -> void:
	# Keep test settings away from the real user file and start from the defaults.
	var real_settings_path: String = GameState.settings_path
	GameState.settings_path = "user://test_settings.cfg"
	GameState.reset_settings(true)
	AudioDirector.apply_volume_settings()
	GameState.apply_fullscreen()
	_test_fighter_basics()
	_test_fighter_motion()
	_test_fighter_hits()
	_test_battle_arcade_win()
	_test_battle_arcade_loss_time_and_versus()
	_test_special_scaling_and_ai()
	_test_titan_super_alignment()
	_test_training_mode()
	await _test_training_practice_room()
	_test_press_buffer_chain()
	_test_qcf_after_walk_forward()
	_test_super_vs_airborne_target()
	_test_super_cancelled_on_round_end()
	await _test_pause_freezes_hud_stage_fx()
	await _test_pause_menu_highlight()
	_test_air_normal_buffer()
	_test_dash_motion()
	_test_simultaneous_supers_cutin()
	_test_game_state_ladder()
	_test_extra_modes()
	_test_p1_physical_keys()
	_test_dash_input()
	_test_ai_wall_safety()
	_test_ai_corner_detection()
	_test_ai_dash()
	_test_menu_physical_keys()
	await _test_settings()
	_test_intro_cutscene()
	_test_full_meter_aura()
	_test_ai_aura_super_policy()
	_test_stages()
	# Remove the test settings file and restore the real user settings.
	GameState.reset_settings(true)
	GameState.settings_path = real_settings_path
	GameState.load_settings()
	AudioDirector.apply_volume_settings()
	GameState.apply_fullscreen()
	print("LOGIC TESTS: passed=%d failed=%d" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)


# ----------------------------------------------------------------------------
# Fighter unit checks
# ----------------------------------------------------------------------------
func _test_fighter_basics() -> void:
	print("-- fighter basics")
	var f := _make_fighter(0, "kaito", 500.0, 1, 800.0)
	check(is_equal_approx(float(f.data.health), 100.0), "kaito max health 100")
	check(f.visual != null, "fighter has visual child")
	# Walk forward.
	_sim(f, 0.5, {"right": true})
	check(f.x > 600.0, "walk forward moves to the right")
	check(f.state == "walk_f" or f.state == "idle", "walk forward state")
	# Auto-facing.
	f.reset_match(500.0, 1)
	f.opponent.x = 200.0
	_frame(f, {})
	check(f.facing == -1, "auto-face opponent on the left")
	check(f.visual.scale.x < 0.0, "visual mirrored when facing left")
	f.opponent.x = 800.0
	# Walk backward.
	f.reset_match(500.0, 1)
	_sim(f, 0.5, {"left": true})
	check(f.x < 420.0, "walk back moves away from the opponent")
	check(f._back_held(), "holding away from opponent counts as back")
	# Crouch hurtbox.
	f.reset_match(500.0, 1)
	_frame(f, {"down": true})
	check(f.state == "crouch", "holding down crouches")
	check(absf(f.get_hurtbox().size.y - 262.0) < 0.1, "crouch hurtbox is shorter (262)")
	_frame(f, {})
	check(absf(f.get_hurtbox().size.y - 322.0) < 0.1, "standing hurtbox restored (322)")
	# Jump.
	f.reset_match(500.0, 1)
	_frame(f, {"jump": true, "right": true})
	check(f.state == "jump" and not f.grounded, "jump starts airborne state")
	var peak := 0.0
	for i in 90:
		_frame(f, {"right": true})
		peak = maxf(peak, f.air_height)
	check(peak > 120.0, "jump reaches a real height (%.1f)" % peak)
	check(f.grounded and f.state in ["idle", "land", "walk_f", "walk_b"], "jump returns to the ground")
	# Attack timeline + hitbox.
	f.reset_match(500.0, 1)
	check(f.start_attack("hp"), "heavy punch starts")
	check(f.state == "attack" and f.attack_key == "hp", "attack state and key")
	check(absf(float(f.attack.dmg) - 11.0) < 0.01, "kaito hp damage 11")
	_sim(f, 0.05)
	check(f.get_active_hitbox().size.x <= 0.0, "no hitbox during startup")
	_sim(f, 0.13)
	var hb: Rect2 = f.get_active_hitbox()
	check(hb.size.x > 100.0 and hb.size.y > 40.0, "hitbox active during active frames")
	check(hb.position.x > f.x, "hitbox projects forward with facing right")
	f.mark_attack_connected()
	check(f.get_active_hitbox().size.x <= 0.0, "connected attack stops hitting")
	_sim(f, 0.4)
	check(f.state == "idle", "attack recovers to idle")
	# Crouching attack variant from down + button.
	f.reset_match(500.0, 1)
	_frame(f, {"down": true, "lk": true})
	check(f.attack_key == "clk", "down + light kick selects crouch light kick")
	# Titan stats.
	var t := _make_fighter(1, "titan", 500.0, 1, 800.0)
	check(absf(t.max_health - 112.0) < 0.01, "titan max health 112")
	t.start_attack("hp")
	check(absf(float(t.attack.dmg) - 11.0 * 1.16) < 0.01, "titan power scales damage")
	# Air attack.
	t.reset_match(500.0, 1)
	_frame(t, {"jump": true})
	_sim(t, 0.2, {})
	_frame(t, {"lk": true})
	check(t.attack_key == "alk", "air light kick starts in jump state")
	_sim(t, 1.0, {})
	check(t.grounded, "air attack lands")
	f.queue_free()
	t.queue_free()


func _test_fighter_motion() -> void:
	print("-- fighter motion inputs")
	var f := _make_fighter(0, "kaito", 500.0, 1, 800.0)
	# QCF + LP -> projectile special.
	for i in 5:
		_frame(f, {"down": true})
	for i in 5:
		_frame(f, {"down": true, "right": true})
	for i in 6:
		_frame(f, {"right": true})
	_frame(f, {"right": true, "lp": true})
	check(f.attack_key == "special" and f.state == "attack", "QCF + attack starts special projectile (got %s)" % f.attack_key)
	check(f.attack.has("style") and str(f.attack.style) == "sunfire", "kaito special has sunfire style")
	check(not f.attack.get("spawned", false), "projectile not spawned during startup")
	_sim(f, 0.3, {})
	check(bool(f.attack.get("spawned", false)), "projectile marks spawned without battle")
	_sim(f, 0.6, {})
	check(f.state == "idle", "special recovers to idle")
	# DP motion: forward -> down -> down-forward + attack.
	f.reset_match(500.0, 1)
	for i in 5:
		_frame(f, {"right": true})
	for i in 5:
		_frame(f, {"down": true})
	for i in 3:
		_frame(f, {"right": true, "down": true})
	_frame(f, {"right": true, "down": true, "hp": true})
	check(f.attack_key == "dp" and f.state == "dp", "DP motion starts rising attack (got %s/%s)" % [f.attack_key, f.state])
	check(not f.grounded, "DP leaves the ground")
	check(f.invuln > 0.05 and not f.can_be_hit(), "DP has startup invulnerability")
	_sim(f, 0.2, {})
	var dpbox: Rect2 = f.get_active_hitbox()
	check(dpbox.size.y > 180.0 and dpbox.position.y < GameData.GROUND_Y - 250.0, "DP hitbox reaches upward")
	_sim(f, 1.2, {})
	check(f.grounded and f.state == "idle", "DP lands and recovers")
	# Super.
	f.reset_match(500.0, 1)
	f.meter = GameData.METER_MAX
	_frame(f, {"super": true})
	check(f.state == "super" and f.attack_key == "super", "super starts with full meter")
	check(f.meter <= 0.01, "super consumes the full meter")
	_sim(f, 0.5, {})
	check(bool(f.attack.get("spawned", false)), "super projectile spawns during the move")
	check(int(f.attack.hits) == 6, "kaito super has six hits")
	_sim(f, 0.5, {})
	check(f.state == "idle", "super recovers to idle")
	# Super with an empty meter does nothing.
	f.reset_match(500.0, 1)
	_frame(f, {"super": true})
	check(f.state != "super", "super does not start without meter")
	# Motion false-positive guards: walking forward then crouching forward must stay a normal.
	f.reset_match(500.0, 1)
	for i in 5:
		_frame(f, {"right": true})
	for i in 4:
		_frame(f, {"right": true, "down": true})
	_frame(f, {"right": true, "down": true, "lk": true})
	check(f.attack_key == "clk" and f.state == "attack", "walk forward + down-forward kick stays a crouch normal (got %s/%s)" % [f.attack_key, f.state])
	_sim(f, 0.6, {})
	# Crouch-block, then roll forward+down and attack: must not become a projectile.
	f.reset_match(500.0, 1)
	for i in 5:
		_frame(f, {"left": true, "down": true})
	for i in 4:
		_frame(f, {"right": true, "down": true})
	_frame(f, {"right": true, "down": true, "lp": true})
	check(f.attack_key == "clp" and f.state == "attack", "crouch-block roll into down-forward stays a crouch normal (got %s/%s)" % [f.attack_key, f.state])
	_sim(f, 0.6, {})
	# Walk forward, pause in neutral, then down-forward + punch: no DP, no special.
	f.reset_match(500.0, 1)
	for i in 5:
		_frame(f, {"right": true})
	_frame(f, {})
	for i in 4:
		_frame(f, {"right": true, "down": true})
	_frame(f, {"right": true, "down": true, "hp": true})
	check(f.attack_key == "chp" and f.state == "attack", "walk, pause, down-forward punch stays a crouch normal (got %s/%s)" % [f.attack_key, f.state])
	_sim(f, 0.6, {})
	# A plain down -> down-forward (no forward) is not a quarter circle.
	f.reset_match(500.0, 1)
	for i in 5:
		_frame(f, {"down": true})
	for i in 4:
		_frame(f, {"right": true, "down": true})
	_frame(f, {"right": true, "down": true, "lp": true})
	check(f.attack_key == "clp" and f.state == "attack", "down then down-forward stays a crouch normal (got %s/%s)" % [f.attack_key, f.state])
	f.queue_free()


func _test_fighter_hits() -> void:
	print("-- fighter hits, blocks, knockdowns")
	var f := _make_fighter(0, "kaito", 500.0, 1, 800.0)
	var hp_atk: Dictionary = GameData.get_attack("hp").duplicate(true)
	var low_atk: Dictionary = GameData.get_attack("clk").duplicate(true)
	var high_atk: Dictionary = GameData.get_attack("hk").duplicate(true)
	var air_atk: Dictionary = GameData.get_attack("alp").duplicate(true)
	# Standing block vs mid.
	f.reset_match(600.0, 1)
	_frame(f, {"left": true})
	var res: Dictionary = f.take_hit(hp_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "block", "holding back blocks a mid attack")
	check(absf(f.health - f.max_health) < 0.01, "blocked normal deals no damage")
	check(f.state == "block", "block state after guarding")
	check(f.blockstun > 0.0, "blockstun applied")
	# Standing block vs low fails.
	f.reset_match(600.0, 1)
	_frame(f, {"left": true})
	res = f.take_hit(low_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "hit", "standing block fails against low attack")
	check(f.health < f.max_health, "low hit deals damage")
	# Crouch block vs low and vs high.
	f.reset_match(600.0, 1)
	_frame(f, {"left": true, "down": true})
	res = f.take_hit(low_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "block", "crouch-back blocks low attack")
	f.reset_match(600.0, 1)
	_frame(f, {"left": true, "down": true})
	res = f.take_hit(high_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "block", "crouch-back blocks high attack")
	# No block without back.
	f.reset_match(600.0, 1)
	res = f.take_hit(hp_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "hit", "neutral gets hit")
	# Overhead vs standing and crouch block.
	f.reset_match(600.0, 1)
	_frame(f, {"left": true})
	res = f.take_hit(air_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "block", "standing back blocks air overhead")
	f.reset_match(600.0, 1)
	_frame(f, {"left": true, "down": true})
	res = f.take_hit(air_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "hit", "crouch-back fails against air overhead")
	# Hitstun timing.
	f.reset_match(600.0, 1)
	res = f.take_hit(hp_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "hit" and f.state == "hit", "clean hit enters hitstun")
	_sim(f, 0.15, {})
	check(f.state == "hit" and not f.is_free_state(), "still in hitstun mid-way")
	_sim(f, 0.5, {})
	check(f.is_free_state(), "hitstun ends back in a free state")
	# Knockdown and getup.
	f.reset_match(600.0, 1)
	res = f.take_hit(high_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "hit" and bool(res.knockdown), "heavy kick knocks down")
	check(f.state == "knockdown" and not f.can_be_hit(), "knocked down fighter is invulnerable")
	_sim(f, 2.0, {})
	check(f.state == "idle" and f.grounded and f.can_be_hit(), "fighter gets up and can be hit again")
	# KO.
	f.reset_match(600.0, 1)
	f.health = 5.0
	res = f.take_hit(hp_atk.duplicate(true), null, f.x + 300.0)
	check(str(res.result) == "ko" and f.ko and f.health <= 0.0, "low health hit causes KO")
	_sim(f, 1.2, {})
	check(f.grounded and f.state == "ko" and not f.can_be_hit(), "KO fighter stays down")
	# Mirror match alt palette setup does not error.
	var f2 := Fighter.new()
	f2.setup(1, "kaito", true, null)
	add_child(f2)
	f2.opponent = f
	f2.reset_match(500.0, -1)
	check(f2.facing == -1 and f2.visual.scale.x < 0.0, "alt-palette fighter faces left")
	f.queue_free()
	f2.queue_free()


# ----------------------------------------------------------------------------
# Battle integration checks
# ----------------------------------------------------------------------------
func _test_battle_arcade_win() -> void:
	print("-- battle: arcade win flow, melee, projectile, super, pause")
	var b = _battle("arcade", "kaito", "volt", 0)
	check(b.phase == "intro", "battle starts in intro")
	check(b.p1.char_id == "kaito" and b.p2.char_id == "reina", "arcade ladder starts with kaito vs reina")
	check(b.stage.stage_index == 0, "arcade bout 1 is on harbor")
	check(b.p2_is_cpu and b.ai != null, "arcade bout 2 is CPU controlled")
	check(b.timer_left >= 98.9, "timer starts at 99")
	_step_battle(b, 0.6)
	check(b.phase == "intro", "still in intro before 0.95s")
	_step_battle(b, 0.45)
	check(b.phase == "fight", "fight starts after intro")
	check(b.timer_left < 99.0, "timer counts down in fight")
	check(b.intro_step == 1, "fight callout shown")
	_disable_cpu(b)

	# Pause menu freezes the battle.
	_step_battle(b, 0.2)
	var timer_before: float = b.timer_left
	b._open_pause()
	check(b.overlay_mode == "pause" and b.menu_options_ids == ["resume", "controls", "quit"], "pause opens with three options")
	_step_battle(b, 0.6)
	check(absf(b.timer_left - timer_before) < 0.001, "battle timer is frozen while paused")
	b._do_menu_action("controls")
	check(b.overlay_mode == "controls", "controls overlay opens from pause")
	_step_battle(b, 0.2)
	b._controls_back()
	check(b.overlay_mode == "pause", "back from controls returns to pause")
	_step_battle(b, 0.2)
	b._do_menu_action("resume")
	check(b.overlay_mode == "", "resume closes the pause overlay")
	_step_battle(b, 0.1)
	check(b.timer_left < timer_before, "timer resumes after pause")

	# Melee hit: P1 heavy punch on idle P2.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	var p2_hp0: float = b.p2.health
	b._press(0, "hp")
	_step_battle(b, 0.45)
	check(absf((p2_hp0 - b.p2.health) - 11.0) < 0.01, "P1 heavy punch deals 11 damage (dealt %.2f)" % (p2_hp0 - b.p2.health))
	check(int(b.combo_hits[0]) >= 1, "hit registers a combo count")
	check(b.p1.total_damage_dealt >= 11.0, "attacker damage stat updated")
	check(b.p1.meter > 0.0 and b.p2.meter > 0.0, "both fighters gain meter")
	check(b.phase == "fight", "round still running after one hit")
	# Real input event path: press buffer for hp gets consumed on the next step.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.meter = 0.0
	b.p2.meter = 0.0
	_step_battle(b, 0.05)
	# Two light punches in a row should chain as a 2-hit combo.
	var p2_hp1: float = b.p2.health
	b._press(0, "lp")
	var t1 := _step_until(b, func() -> bool: return b.p1.state == "idle", 1.0)
	check(t1 > 0.0, "light punch recovers quickly")
	b._press(0, "lp")
	var t2 := _step_until(b, func() -> bool: return b.p1.state == "idle", 1.0)
	check(t2 > 0.0, "second light punch recovers quickly")
	check(absf((p2_hp1 - b.p2.health) - 10.0) < 0.01, "two light punches deal 10 total (dealt %.2f)" % (p2_hp1 - b.p2.health))
	check(int(b.combo_hits[0]) == 2, "double jab counts as a 2-hit combo (hits=%d)" % int(b.combo_hits[0]))
	check(float(b.combo_dmg[0]) >= 9.9, "combo damage accumulates")
	_step_battle(b, 0.9)
	check(int(b.combo_hits[0]) == 0, "combo resets after the defender recovers")

	# Projectile: P1 sunfire vs idle P2.
	b.p1.reset_round(500.0, 1)
	b.p2.reset_round(830.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	var p2_hp2: float = b.p2.health
	check(b.p1._start_projectile(false), "special projectile starts")
	_step_battle(b, 0.25)
	check(b.projectiles.size() == 1, "one projectile is on screen")
	var proj = b.projectiles[0]
	check(proj.style == "sunfire" and proj.owner_fighter == b.p1, "projectile belongs to P1 with sunfire style")
	_step_battle(b, 0.9)
	check(absf((p2_hp2 - b.p2.health) - 9.0) < 0.01, "sunfire deals 9 damage (dealt %.2f)" % (p2_hp2 - b.p2.health))
	check(b.projectiles.is_empty(), "single-hit projectile disappears after hitting")

	# Super: cinematic freeze then six hits.
	b.p1.reset_round(520.0, 1)
	b.p2.reset_round(800.0, -1)
	b.p1.meter = 100.0
	b._clear_all_press()
	_step_battle(b, 0.05)
	var p2_hp3: float = b.p2.health
	check(b.p1.start_super(), "super starts")
	check(absf(b.p1.meter) < 0.01, "super consumed meter")
	check(b.super_freeze > 0.5 and b.hud.super_cine_active, "super freeze and cinematic start")
	check(b.hud.super_cine_name == "SOLAR FLARE" and b.hud.super_cine_owner == 0, "super cinematic shows the right move")
	var super_ok := false
	var max_combo_seen := 0
	var cine_frames := 0
	for i in 420:
		b._process(1.0 / 60.0)
		if b.hud.super_cine_active:
			cine_frames += 1
		if b.projectiles.size() == 1 and bool(b.projectiles[0].is_super):
			super_ok = true
		max_combo_seen = maxi(max_combo_seen, int(b.combo_hits[0]))
	check(super_ok, "super projectile spawned after cinematic")
	check(cine_frames >= 30, "super cinematic holds a real freeze (%d frames)" % cine_frames)
	check(b.hud.super_cine_active == false, "super cinematic ends after freeze")
	var dmg3: float = p2_hp3 - b.p2.health
	check(absf(dmg3 - 33.0) < 0.05, "six-hit super deals 33 damage (dealt %.2f)" % dmg3)
	check(max_combo_seen == 6, "super counts as a six-hit combo (max=%d)" % max_combo_seen)
	check(b.p2.state in ["knockdown", "getup", "idle", "land"], "super leaves defender knocked down/recovering")
	check(b.p1.state == "idle", "P1 recovers after the super")

	# Round 1 KO via a single heavy kick.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.meter = 0.0
	b.p2.health = 5.0
	b.p2.meter = 0.0
	b._clear_all_press()
	_step_battle(b, 0.05)
	b._press(0, "hk")
	_step_battle(b, 0.3)
	check(b.p2.health <= 0.0 and b.p2.ko, "heavy kick KOs low-health P2")
	check(b.phase == "round_end" and b.round_winner == 0 and b.round_end_reason == "ko", "KO ends the round for P1")
	check(b.hud.announce.get("text", "") == "K.O.", "K.O. announcement shown")
	_step_battle(b, 1.15)
	check(b.p1.state == "win", "winner strikes a win pose")
	check(b.round_wins[0] == 0, "round point not awarded before the KO sequence ends")
	_step_battle(b, 1.8)
	check(b.round_wins[0] == 1, "P1 gets round 1 (wins=%s)" % str(b.round_wins))
	check(b.round_number == 2 and b.phase == "intro", "round 2 intro begins")
	check(absf(b.p2.health - b.p2.max_health) < 0.01 and absf(b.p1.health - b.p1.max_health) < 0.01, "both fighters are healed for round 2")
	_step_battle(b, 1.0)
	check(b.phase == "fight", "round 2 fight starts")
	_disable_cpu(b)
	# Round 2 KO -> match end overlay.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p2.health = 5.0
	b._clear_all_press()
	_step_battle(b, 0.05)
	b._press(0, "hp")
	_step_battle(b, 0.3)
	check(b.phase == "round_end" and b.round_winner == 0, "round 2 KO registered")
	_step_battle(b, 3.6)
	check(b.round_wins[0] == 2, "P1 reaches two round wins")
	check(b.phase == "match_end", "match end phase after final KO")
	check(b.match_overlay_opened and b.overlay_mode == "match_over", "match over overlay opens")
	check(b.match_winner_idx == 0 and GameState.last_match_winner == 1, "match winner recorded")
	check(b.menu_options_ids == ["next", "main_menu"], "arcade win offers NEXT FIGHT / MAIN MENU (got %s)" % str(b.menu_options_ids))
	check(str(b.hud.overlay_title).begins_with("KAITO WINS"), "title names the winner (%s)" % str(b.hud.overlay_title))
	check(b.hud.overlay_options == ["NEXT FIGHT", "MAIN MENU"], "overlay labels match")
	check(str(b.hud.overlay_score).contains("2") and str(b.hud.overlay_score).contains("0"), "overlay score shows 2 - 0")
	check(GameState.next_bout(), "next_bout advances the arcade ladder")
	check(GameState.p2_char == "titan" and GameState.stage_index == 1 and GameState.arcade_index == 1, "bout 2 uses titan at temple")
	_free_battle(b)


func _test_battle_arcade_loss_time_and_versus() -> void:
	print("-- battle: arcade loss, time-up, draw replay, versus result")
	# --- Arcade loss ---
	var b = _battle("arcade", "kaito", "volt", 0)
	_step_battle(b, 1.05)
	_disable_cpu(b)
	for round_i in 2:
		if round_i == 1:
			_step_battle(b, 1.0)
			_disable_cpu(b)
		check(b.phase == "fight", "arcade loss: round %d fight running" % (round_i + 1))
		b.p1.reset_round(630.0, 1)
		b.p2.reset_round(560.0, -1)
		b.p1.health = 5.0
		b._clear_all_press()
		_step_battle(b, 0.05)
		check(b.p2.start_attack("hp"), "P2 starts heavy punch")
		_step_battle(b, 0.35)
		check(b.p1.health <= 0.0 and b.phase == "round_end" and b.round_winner == 1, "P2 KOs P1 in round %d" % (round_i + 1))
		_step_battle(b, 3.4)
	check(b.round_wins == [0, 2], "CPU wins two rounds (wins=%s)" % str(b.round_wins))
	check(b.overlay_mode == "match_over" and b.match_winner_idx == 1, "arcade loss overlay opens")
	check(b.menu_options_ids == ["retry", "main_menu"], "arcade loss offers RETRY FIGHT / MAIN MENU (got %s)" % str(b.menu_options_ids))
	check(str(b.hud.overlay_title).contains("WINS"), "loss title names CPU winner (%s)" % str(b.hud.overlay_title))
	check(GameState.last_match_winner == 2, "last_match_winner marks P2")
	_free_battle(b)

	# --- Versus: time-up, draw replay, match win ---
	var v = _battle("versus", "reina", "volt", 1)
	check(not v.p2_is_cpu and v.ai == null, "versus is not CPU controlled")
	check(v.stage.stage_index == 1, "versus uses chosen temple stage")
	check(v.p1.char_id == "reina" and v.p2.char_id == "volt", "versus uses chosen fighters")
	check(v.mode == "versus", "versus mode stored in battle")
	_step_battle(v, 1.05)
	check(v.phase == "fight", "versus fight begins")
	# Time-up: P1 has higher health percent.
	v.p1.health = 60.0
	v.p2.health = 40.0
	v.timer_left = 0.01
	_step_battle(v, 0.1)
	check(v.phase == "round_end" and v.round_end_reason == "time" and v.round_winner == 0, "time-up awards the round to the healthier fighter")
	check(v.hud.announce.get("text", "") == "TIME UP", "TIME UP announcement shown")
	_step_battle(v, 1.9)
	check(v.round_wins == [1, 0] and v.round_number == 2 and v.phase == "intro", "time-up win advances to round 2 (wins=%s)" % str(v.round_wins))
	_step_battle(v, 1.05)
	check(v.phase == "fight", "round 2 fight begins")
	# Time-up draw: equal health percentage (max health differs by fighter).
	v.p1.health = v.p1.max_health * 0.5
	v.p2.health = v.p2.max_health * 0.5
	v.timer_left = 0.01
	_step_battle(v, 0.1)
	check(v.phase == "round_end" and v.round_winner == -1 and v.round_end_reason == "time", "equal health at time-up is a draw")
	_step_battle(v, 1.3)
	check(v.hud.announce.get("text", "") == "DRAW", "DRAW announcement shown")
	_step_battle(v, 1.2)
	check(v.round_number == 2 and v.phase == "intro" and v.round_wins == [1, 0], "draw replays the same round with no point")
	check(absf(v.p1.health - v.p1.max_health) < 0.01 and absf(v.p2.health - v.p2.max_health) < 0.01, "replayed round heals both fighters")
	_step_battle(v, 1.05)
	check(v.phase == "fight", "replayed round is fighting")
	# P2 wins a round by KO.
	v.p1.reset_round(630.0, 1)
	v.p2.reset_round(560.0, -1)
	v.p1.health = 4.0
	v._clear_all_press()
	_step_battle(v, 0.05)
	v.p2.start_attack("hp")
	_step_battle(v, 0.35)
	check(v.round_winner == 1 and v.round_end_reason == "ko", "P2 wins round 2 by KO")
	_step_battle(v, 2.5)
	check(v.round_wins == [1, 1], "P2 ties the round score (wins=%s)" % str(v.round_wins))
	check(v.round_number == 3 and v.phase == "intro", "tied score goes to round 3")
	_step_battle(v, 1.05)
	check(v.phase == "fight", "round 3 fight begins")
	# Round 3: P1 KOs P2 -> versus match overlay.
	v.p1.reset_round(560.0, 1)
	v.p2.reset_round(630.0, -1)
	v.p2.health = 4.0
	v._clear_all_press()
	_step_battle(v, 0.05)
	v._press(0, "hp")
	_step_battle(v, 0.3)
	check(v.round_winner == 0, "P1 wins round 3")
	_step_battle(v, 3.6)
	check(v.phase == "match_end" and v.overlay_mode == "match_over", "versus match over overlay opens")
	check(v.menu_options_ids == ["rematch", "character_select", "main_menu"], "versus offers REMATCH / CHARACTER SELECT / MAIN MENU (got %s)" % str(v.menu_options_ids))
	check(str(v.hud.overlay_title).begins_with("REINA WINS"), "versus title names the winner (%s)" % str(v.hud.overlay_title))
	check(v.round_wins == [2, 1], "versus final score 2 - 1")
	_free_battle(v)

	# --- Double KO draw ---
	var d = _battle("versus", "kaito", "volt", 0)
	_step_battle(d, 1.05)
	check(d.phase == "fight", "double KO test: fight begins")
	d.p1.reset_round(560.0, 1)
	d.p2.reset_round(630.0, -1)
	d.p1.health = 3.0
	d.p2.health = 3.0
	d._clear_all_press()
	_step_battle(d, 0.05)
	# Both throw heavy punches on the same frame; both hitboxes start at the same time.
	d._press(0, "hp")
	d._press(1, "hp")
	_step_battle(d, 0.25)
	check(d.p1.health <= 0.0 and d.p2.health <= 0.0, "both fighters can be KO'd in a trade")
	check(d.phase == "round_end" and d.round_end_reason == "double_ko" and d.round_winner == -1, "double KO is a draw")
	_step_battle(d, 2.6)
	check(d.round_number == 1 and d.round_wins == [0, 0] and d.phase == "intro", "double KO replays round 1 with no points")
	_free_battle(d)


func _test_special_scaling_and_ai() -> void:
	print("-- special/super scaling + arcade AI")
	for cid in ["titan", "reina", "volt"]:
		var b = _battle("arcade", cid, "volt", 0)
		_step_battle(b, 1.05)
		_disable_cpu(b)
		var cdata: Dictionary = GameData.get_char(cid)
		var pw: float = float(cdata.get("power", 1.0))
		# Heavy projectile special: damage scaled by power exactly once.
		b.p1.reset_round(460.0, 1)
		b.p2.reset_round(820.0, -1)
		b._clear_all_press()
		_step_battle(b, 0.05)
		var hp0: float = b.p2.health
		check(b.p1._start_projectile(true), "%s heavy special starts" % cid)
		_step_battle(b, 1.6)
		var exp_special: float = float(GameData.SPECIALS[cid]["dmg_h"]) * pw
		var got_special: float = hp0 - b.p2.health
		check(absf(got_special - exp_special) < 0.02, "%s heavy special deals %.2f once-scaled damage (got %.2f)" % [cid, exp_special, got_special])
		# Super: total damage scaled by power exactly once, full hit count.
		b.p1.reset_round(460.0, 1)
		b.p2.reset_round(820.0, -1)
		b.p1.meter = 100.0
		b._clear_all_press()
		_step_battle(b, 0.05)
		var hs0: float = b.p2.health
		check(b.p1.start_super(), "%s super starts" % cid)
		var max_c := 0
		for i in 480:
			b._process(1.0 / 60.0)
			max_c = maxi(max_c, int(b.combo_hits[0]))
		var sup: Dictionary = GameData.SUPERS[cid]
		var hits_n: int = int(sup["hits"])
		var exp_super: float = float(sup["dmg"]) * pw * float(hits_n)
		var got_super: float = hs0 - b.p2.health
		check(absf(got_super - exp_super) < 0.05, "%s super deals %.2f once-scaled damage (got %.2f)" % [cid, exp_super, got_super])
		check(max_c == hits_n, "%s super counts %d hits (max=%d)" % [cid, hits_n, max_c])
		_free_battle(b)

	# AI smoke test: real CPU controller against an idle player.
	var ai_b = _battle("arcade", "kaito", "volt", 0)
	_step_battle(ai_b, 1.05)
	check(ai_b.phase == "fight" and ai_b.ai != null and ai_b.p2_is_cpu, "CPU battle starts with the AI controller")
	var cpu_attacked := false
	var cpu_damaged := false
	var frames := 0
	while frames < 2400 and not (cpu_attacked and cpu_damaged):
		ai_b._process(1.0 / 60.0)
		frames += 1
		if ai_b.p2.state in ["attack", "dp", "super"]:
			cpu_attacked = true
		if ai_b.p1.health < ai_b.p1.max_health - 0.01 or ai_b.p1.ko:
			cpu_damaged = true
	check(cpu_attacked, "arcade CPU starts attacks on its own (after %.1fs)" % (float(frames) / 60.0))
	check(cpu_damaged, "arcade CPU damages an idle player (after %.1fs)" % (float(frames) / 60.0))
	_free_battle(ai_b)


func _test_titan_super_alignment() -> void:
	print("-- titan super startup aligns with blast pose")
	var b = _battle("versus", "titan", "volt", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	b.p1.reset_round(430.0, 1)
	b.p2.reset_round(850.0, -1)
	b._clear_all_press()
	b.p1.meter = 100.0
	_step_battle(b, 0.05)
	check(b.p1.start_super(), "titan super starts")
	var atk: Dictionary = b.p1.attack
	var total: float = float(atk.total)
	var startup: float = float(atk.startup)
	check(absf(startup - total * 0.75) < 0.01, "titan super startup matches blast-frame start (startup %.3f, 75%% %.3f)" % [startup, total * 0.75])
	var sprite: AnimatedSprite2D = b.p1.visual._sprite
	var frame_at_spawn := -1
	var t_spawn := -1.0
	var armor_before_spawn := false
	var armor_checked := false
	var saw_idle := false
	for i in 240:
		b._process(1.0 / 60.0)
		if b.p1.state == "super" and b.projectiles.is_empty() and b.super_freeze <= 0.0 and float(b.p1.state_time) > 0.50 and float(b.p1.state_time) < startup:
			armor_before_spawn = not b.p1.can_be_hit()
			armor_checked = true
		if b.projectiles.size() == 1 and frame_at_spawn < 0:
			frame_at_spawn = sprite.frame
			t_spawn = float(b.p1.state_time)
		if b.p1.state == "idle":
			saw_idle = true
			break
	check(frame_at_spawn == 3, "titan quake spawns on blast frame super#3 (got %d)" % frame_at_spawn)
	check(absf(t_spawn - total * 0.75) < 0.02, "titan quake spawns at blast-frame start (%.3f vs %.3f)" % [t_spawn, total * 0.75])
	check(armor_checked and armor_before_spawn, "titan super armor holds just before the quake spawns")
	check(saw_idle, "titan recovers to idle after the super")
	_free_battle(b)


func _test_training_mode() -> void:
	print("-- training mode")
	check(GameState.training_dummy_for("kaito") == "titan" and GameState.training_dummy_for("volt") == "kaito" and GameState.training_dummy_for("titan") == "reina", "training dummy is the next fighter in the roster")
	var b = _battle("training", "kaito", "volt", 0)
	check(str(GameState.mode) == "training" and str(GameState.p1_char) == "kaito" and str(GameState.p2_char) == "titan" and int(GameState.stage_index) == 0, "start_training sets player, dummy and stage")
	var b_stage = _battle("training", "reina", "volt", 2)
	check(str(GameState.p2_char) == "volt" and int(GameState.stage_index) == 2 and int(b_stage.stage.stage_index) == 2, "start_training accepts the chosen arena (Colosseum)")
	b_stage.queue_free()
	check(b.mode == "training" and not b.p2_is_cpu and b.ai == null and str(b.bout_label) == "TRAINING  ·  DUMMY: STAND", "training battle has no CPU or AI")
	_step_battle(b, 1.05)
	check(b.phase == "fight", "training reaches the fight phase")
	check(b.hud.mode == "training" and str(b.hud.bout_label) == "TRAINING  ·  DUMMY: STAND", "HUD is in training mode")
	check(absf(b.p1.meter - 100.0) < 0.01, "training starts with a full super meter (%.1f)" % b.p1.meter)
	# Timer stays frozen and can never end the round.
	b.timer_left = 0.02
	_step_battle(b, 1.5)
	check(absf(b.timer_left - 99.0) < 0.01 and b.phase == "fight", "training timer never counts down (%.2f)" % b.timer_left)
	# P2 inputs are ignored: no attacks, no damage to P1.
	b._clear_all_press()
	b._press(1, "hp")
	b._press(1, "hk")
	_step_battle(b, 0.45)
	check(b.p2.state == "idle" and absf(b.p1.health - b.p1.max_health) < 0.01, "dummy ignores P2 attack inputs and stays idle (state=%s)" % b.p2.state)
	b._clear_all_press()
	# Meter refills for the player.
	b.p1.meter = 0.0
	_step_battle(b, 1.0)
	check(b.p1.meter > 20.0, "training refills the player's super meter (%.1f)" % b.p1.meter)
	# Dummy cannot be KO'd and the round never ends.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.facing = 1
	b.p2.facing = -1
	b.p2.health = 1.0
	b._clear_all_press()
	_step_battle(b, 0.05)
	var wins_before: Array = b.round_wins.duplicate()
	b._press(0, "hk")
	_step_battle(b, 0.35)
	check(absf(b.p2.health - 1.0) < 0.01, "dummy health stops at 1 HP instead of a K.O. (hp=%.2f)" % b.p2.health)
	check(not b.p2.ko and b.phase == "fight" and b.round_end_reason == "" and b.round_wins == wins_before, "training KO attempt does not end the round or award points")
	_step_battle(b, 5.0)
	check(b.phase == "fight" and not b.p2.ko and b.p2.health > 20.0, "dummy gets up and heals between combos (hp=%.1f state=%s)" % [b.p2.health, b.p2.state])
	_step_battle(b, 4.0)
	check(absf(b.p2.health - b.p2.max_health) < 0.2, "dummy heals back to full health (hp=%.1f)" % b.p2.health)
	# Super can be practiced and still cannot K.O. the dummy.
	b.p1.reset_round(520.0, 1)
	b.p2.reset_round(800.0, -1)
	b.p1.meter = 100.0
	b._clear_all_press()
	_step_battle(b, 0.05)
	check(b.p1.start_super(), "super starts in training")
	var cine := 0
	for i in 360:
		b._process(1.0 / 60.0)
		if b.hud.super_cine_active:
			cine += 1
		if b.phase != "fight":
			break
	check(cine >= 30, "super cinematic plays in training (%d frames)" % cine)
	check(b.phase == "fight" and not b.p2.ko and b.p2.health >= 1.0, "super leaves the dummy alive in training (hp=%.2f)" % b.p2.health)
	check(b.round_wins == wins_before, "training score stays 0 - 0 after a super")
	_free_battle(b)


func _test_training_practice_room() -> void:
	print("-- training practice room")
	var b = _battle("training", "kaito", "volt", 0)
	_step_battle(b, 1.05)
	check(b.phase == "fight", "practice: fight begins")
	check(b.training_dummy == "stand" and not b.training_hitboxes and b.training_input_history, "practice: defaults are STAND, hitboxes off, input history on")
	check(str(b.bout_label) == "TRAINING  ·  DUMMY: STAND" and str(b.hud.bout_label) == "TRAINING  ·  DUMMY: STAND", "practice: the bout label shows the dummy mode (got '%s')" % str(b.bout_label))
	check(b.training_overlay != null and not b.training_overlay.visible and b.training_overlay.boxes().is_empty(), "practice: the box overlay exists and is hidden while the toggle is off")
	# --- Combo damage readout: LP, LP, HP in training.
	b.reset_training_positions()
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.facing = 1
	b.p2.facing = -1
	b._clear_all_press()
	b.p1.meter = 0.0
	_step_battle(b, 0.05)
	var hp0: float = b.p2.health
	b._press(0, "lp")
	_step_battle(b, 2.0 / 60.0)
	b._press(0, "lp")
	_step_battle(b, 2.0 / 60.0)
	b._press(0, "hp")
	var max_hits := 0
	var saw_hp := false
	var min_hp: float = hp0
	for i in 180:
		b._process(1.0 / 60.0)
		max_hits = maxi(max_hits, int(b.combo_hits[0]))
		min_hp = minf(min_hp, float(b.p2.health))
		if b.p1.state == "attack" and b.p1.attack_key == "hp":
			saw_hp = true
		if saw_hp and b.p1.state == "idle":
			break
	check(saw_hp and max_hits >= 3, "practice: LP, LP, HP lands a 3-hit combo on the dummy (hits=%d)" % max_hits)
	check(int(b.training_last_hits) == 3 and absf(float(b.training_last_dmg) - 21.0) < 0.01, "practice: the combo readout shows 3 hits and 21 damage (got %d hits, %.2f)" % [int(b.training_last_hits), float(b.training_last_dmg)])
	check(int(b.training_best_hits) == 3 and absf(float(b.training_best_dmg) - 21.0) < 0.01, "practice: the best combo records the same 3 hits and 21 damage")
	check(absf((hp0 - min_hp) - 21.0) < 0.02, "practice: the dummy took the 21 combo damage (%.2f)" % (hp0 - min_hp))
	_step_battle(b, 2.0)
	check(int(b.combo_hits[0]) == 0 and int(b.training_last_hits) == 3 and absf(float(b.training_last_dmg) - 21.0) < 0.01, "practice: the last combo readout stays after the live counter clears")
	# --- Hitbox overlay shows hurtboxes, pushboxes, active hitboxes and projectiles.
	b._log_training_dir(2)
	b._log_training_dir(3)
	b._log_training_dir(6)
	b._push_training_input("LP", "button")
	b.set_training_hitboxes(true)
	check(b.training_hitboxes and b.training_overlay.visible, "practice: the hitbox toggle shows the box overlay")
	var boxes: Array = b.training_overlay.boxes()
	var hurt_count := 0
	var push_count := 0
	for e in boxes:
		if str(e["kind"]) == "hurt":
			hurt_count += 1
		elif str(e["kind"]) == "push":
			push_count += 1
	check(hurt_count == 2 and push_count == 2, "practice: the box overlay lists both hurtboxes and pushboxes (hurt=%d push=%d)" % [hurt_count, push_count])
	var odraws := [0]
	b.training_overlay.draw.connect(func() -> void: odraws[0] += 1)
	var hdraws := [0]
	b.hud.draw.connect(func() -> void: hdraws[0] += 1)
	await get_tree().process_frame
	await get_tree().process_frame
	check(odraws[0] >= 1, "practice: the box overlay draws with hitboxes on (draws=%d)" % odraws[0])
	check(hdraws[0] >= 1, "practice: the HUD draws the training panels (draws=%d)" % hdraws[0])
	b.reset_training_positions()
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(800.0, -1)
	b._clear_all_press()
	_step_battle(b, 1.0 / 60.0)
	b.p1.start_attack("lp")
	var saw_hit_box := false
	for i in 16:
		b._process(1.0 / 60.0)
		var live: Rect2 = b.p1.get_active_hitbox()
		if live.size.x > 0.1:
			for e in b.training_overlay.boxes():
				if str(e["kind"]) == "hit" and (e["rect"] as Rect2).is_equal_approx(live):
					saw_hit_box = true
			if saw_hit_box:
				break
	check(saw_hit_box, "practice: an active attack shows its hitbox in the overlay")
	b.reset_training_positions()
	_step_battle(b, 1.0 / 60.0)
	b.spawn_projectile(b.p1, GameData.make_projectile_attack("kaito", false))
	var saw_proj_box := false
	for e in b.training_overlay.boxes():
		if str(e["kind"]) == "proj":
			saw_proj_box = true
	check(saw_proj_box, "practice: a projectile shows its hitbox in the overlay")
	b.reset_training_positions()
	b.set_training_hitboxes(false)
	check(not b.training_hitboxes and not b.training_overlay.visible and b.training_overlay.boxes().is_empty(), "practice: turning hitboxes off hides the overlay")
	# --- Input history records buttons and relative directions, dedupes holds and caps.
	b._clear_all_press()
	b.set_training_input_history(true)
	b.training_input_log.clear()
	b.training_last_dir = "NEUTRAL"
	b._unhandled_input(_key_event(KEY_F, KEY_F, true))
	b._unhandled_input(_key_event(KEY_G, KEY_G, true))
	b._log_training_dir(2)
	b._log_training_dir(2)
	b._log_training_dir(3)
	b._log_training_dir(5)
	b._log_training_dir(6)
	var texts: Array = []
	for e in b.training_input_log:
		texts.append(str(e["text"]))
	check(texts == ["LP", "HP", "DOWN", "DOWN-FWD", "FWD"], "practice: input history records buttons and relative directions in order (got %s)" % str(texts))
	b._clear_all_press()
	b.set_training_input_history(false)
	check(not b.training_input_history, "practice: the input history toggle turns the list off")
	b.set_training_input_history(true)
	for i in 15:
		b._push_training_input("LP", "button")
	check(b.training_input_log.size() == 10 and str(b.training_input_log[9]["text"]) == "LP", "practice: input history keeps only the newest 10 entries (%d)" % b.training_input_log.size())
	# --- Dummy behavior: BLOCK LOW crouch-blocks lows and mids, but loses to overheads.
	b.set_training_dummy_mode("block_low")
	check(b.training_dummy == "block_low" and str(b.bout_label) == "TRAINING  ·  DUMMY: BLOCK LOW" and str(b.hud.bout_label) == "TRAINING  ·  DUMMY: BLOCK LOW" and b.ai == null, "practice: BLOCK LOW updates the dummy and the labels")
	b.reset_training_positions()
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.facing = 1
	b.p2.facing = -1
	b._clear_all_press()
	_step_battle(b, 1.0 / 60.0)
	var hp_low0: float = b.p2.health
	b.p1.start_attack("clk")
	var saw_crouch_block := false
	for i in 45:
		b._process(1.0 / 60.0)
		if b.p2.state == "block_crouch":
			saw_crouch_block = true
	check(saw_crouch_block and absf(float(b.p2.health) - hp_low0) < 0.01 and int(b.combo_hits[0]) == 0, "practice: BLOCK LOW crouch-blocks the low kick with no damage (state=%s hp=%.1f)" % [str(b.p2.state), float(b.p2.health)])
	b.reset_training_positions()
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.facing = 1
	b.p2.facing = -1
	b._clear_all_press()
	_step_battle(b, 1.0 / 60.0)
	b.p1.state = "jump"
	b.p1.grounded = false
	b.p1.air_height = 110.0
	b.p1.vy = 30.0
	b.p1.vx = 0.0
	b.p1.air_attack_used = false
	b.p1.sync_transform()
	check(b.p1.start_attack("alp"), "practice: air jab starts for the overhead check")
	var hp_ov0: float = b.p2.health
	var overhead_hit := false
	for i in 30:
		b._process(1.0 / 60.0)
		if float(b.p2.health) < hp_ov0 - 0.5:
			overhead_hit = true
			break
	check(overhead_hit and int(b.combo_hits[0]) >= 1, "practice: BLOCK LOW loses to an overhead jump attack (hp=%.1f)" % float(b.p2.health))
	# --- Dummy behavior: BLOCK HIGH standing-blocks mids and overheads, but loses to lows.
	b.set_training_dummy_mode("block_high")
	check(b.training_dummy == "block_high" and str(b.bout_label) == "TRAINING  ·  DUMMY: BLOCK HIGH", "practice: BLOCK HIGH updates the dummy and the label")
	b.reset_training_positions()
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.facing = 1
	b.p2.facing = -1
	b._clear_all_press()
	_step_battle(b, 1.0 / 60.0)
	var hp_mid0: float = b.p2.health
	b.p1.start_attack("hp")
	var saw_stand_block := false
	for i in 45:
		b._process(1.0 / 60.0)
		if b.p2.state == "block":
			saw_stand_block = true
	check(saw_stand_block and absf(float(b.p2.health) - hp_mid0) < 0.01, "practice: BLOCK HIGH standing-blocks a mid attack with no damage (state=%s hp=%.1f)" % [str(b.p2.state), float(b.p2.health)])
	# An overhead jump attack is blocked by the standing blocker too.
	b.reset_training_positions()
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.facing = 1
	b.p2.facing = -1
	b._clear_all_press()
	_step_battle(b, 1.0 / 60.0)
	b.p1.state = "jump"
	b.p1.grounded = false
	b.p1.air_height = 110.0
	b.p1.vy = 30.0
	b.p1.vx = 0.0
	b.p1.air_attack_used = false
	b.p1.sync_transform()
	b.p1.start_attack("alp")
	var hp_ovh0: float = b.p2.health
	var saw_high_block := false
	for i in 30:
		b._process(1.0 / 60.0)
		if b.p2.state == "block":
			saw_high_block = true
	check(saw_high_block and absf(float(b.p2.health) - hp_ovh0) < 0.01, "practice: BLOCK HIGH standing-blocks an overhead jump attack with no damage (state=%s hp=%.1f)" % [str(b.p2.state), float(b.p2.health)])
	b.reset_training_positions()
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.facing = 1
	b.p2.facing = -1
	b._clear_all_press()
	_step_battle(b, 1.0 / 60.0)
	var hp_low2: float = b.p2.health
	b.p1.start_attack("clk")
	var low_hit := false
	for i in 45:
		b._process(1.0 / 60.0)
		if float(b.p2.health) < hp_low2 - 0.5:
			low_hit = true
			break
	check(low_hit and int(b.combo_hits[0]) >= 1, "practice: BLOCK HIGH loses to a low attack (hp=%.1f)" % float(b.p2.health))
	# BLOCK HIGH also blocks a projectile, taking only chip damage (and the dummy heals on block).
	b.reset_training_positions()
	b.p1.reset_round(450.0, 1)
	b.p2.reset_round(800.0, -1)
	b.p1.facing = 1
	b.p2.facing = -1
	b._clear_all_press()
	b.p1.meter = 0.0
	_step_battle(b, 1.0 / 60.0)
	var hp_proj0: float = b.p2.health
	b.spawn_projectile(b.p1, GameData.make_projectile_attack("kaito", false))
	var saw_proj_block := false
	for i in 90:
		b._process(1.0 / 60.0)
		if b.p2.state == "block":
			saw_proj_block = true
		if b.projectiles.is_empty():
			break
	check(saw_proj_block and int(b.combo_hits[0]) == 0 and float(b.p2.health) > hp_proj0 - 2.5, "practice: BLOCK HIGH blocks the fireball for chip damage only (state=%s hp=%.2f)" % [str(b.p2.state), float(b.p2.health)])
	# --- LIGHT CPU: an active low-skill AI that fights back, without KOs on either side.
	b.reset_training_positions()
	b.p2.meter = GameData.METER_MAX
	b.set_training_dummy_mode("cpu")
	check(b.training_dummy == "cpu" and b.ai != null and str(b.bout_label) == "TRAINING  ·  DUMMY: LIGHT CPU", "practice: LIGHT CPU adds a CPU brain to the training dummy")
	check(absf(float(b.p2.meter)) < 0.01 and not b.p2.has_aura(), "practice: entering LIGHT CPU clears the dummy's meter and aura")
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(640.0, -1)
	b._clear_all_press()
	b.p1.meter = 0.0
	var saw_cpu_action := false
	var p1_damaged := false
	var p1_hp0: float = b.p1.health
	for i in 300:
		b._process(1.0 / 60.0)
		if b.p2.state in ["attack", "dp", "super"]:
			saw_cpu_action = true
		if float(b.p1.health) < p1_hp0 - 0.5:
			p1_damaged = true
		if saw_cpu_action and p1_damaged:
			break
	check(saw_cpu_action, "practice: the LIGHT CPU dummy attacks on its own (state=%s)" % str(b.p2.state))
	check(p1_damaged, "practice: the LIGHT CPU dummy can hit the player (p1 hp=%.1f)" % float(b.p1.health))
	# A clean hit on a low-health player stops at 1 HP instead of a K.O.
	b.reset_training_positions()
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(640.0, -1)
	b._clear_all_press()
	b.p2.meter = 0.0
	b.p1.health = 2.0
	var ko_atk := {"dmg": 17.0, "chip": 0.0, "hitstun": 0.5, "blockstun": 0.2, "push_hit": 100.0, "push_block": 60.0, "hit_level": "mid", "sfx": "hit_h", "heavy": true}
	b._apply_hit(b.p2, b.p1, ko_atk, float(b.p2.x), null, Vector2(600.0, 420.0))
	check(absf(float(b.p1.health) - 1.0) < 0.01 and not b.p1.ko and b.phase == "fight", "practice: a clean CPU hit stops at 1 HP and never KOs the player (hp=%.2f state=%s)" % [float(b.p1.health), str(b.p1.state)])
	b.p1.health = 2.0
	var floor_kept := true
	for i in 300:
		b._process(1.0 / 60.0)
		if float(b.p1.health) < 0.999 or b.p1.ko or b.phase != "fight":
			floor_kept = false
			break
	check(floor_kept, "practice: the LIGHT CPU cannot KO the player or end training (hp=%.2f state=%s phase=%s)" % [float(b.p1.health), str(b.p1.state), str(b.phase)])
	b.reset_training_positions()
	b.set_training_dummy_mode("stand")
	check(b.training_dummy == "stand" and b.ai == null and str(b.bout_label) == "TRAINING  ·  DUMMY: STAND", "practice: switching back to STAND removes the CPU brain")
	_step_battle(b, 0.6)
	check(b.p2.state == "idle" and absf(float(b.p2.x) - (GameData.VIEW_W * 0.5 + GameData.START_X_OFFSET)) < 0.5, "practice: the STAND dummy stays idle on its mark (state=%s x=%.1f)" % [str(b.p2.state), float(b.p2.x)])
	# --- Reset positions: R key and gamepad Back restore both fighters and clear readouts.
	b.reset_training_positions()
	b.p1.reset_round(320.0, 1)
	b.p2.reset_round(980.0, -1)
	b.p1.health = 40.0
	b.p2.health = 55.0
	b.p2.meter = 60.0
	b.combo_hits[0] = 2
	b.combo_dmg[0] = 12.0
	b.training_last_hits = 2
	b.training_last_dmg = 12.0
	b._push_training_input("LP", "button")
	b.spawn_projectile(b.p1, GameData.make_projectile_attack("kaito", false))
	check(b.projectiles.size() == 1, "practice: a projectile is on screen before the reset")
	var p1_meter_before: float = b.p1.meter
	var wins_before: Array = b.round_wins.duplicate()
	b._unhandled_input(_key_event(KEY_R, KEY_R, true))
	check(absf(float(b.p1.x) - (GameData.VIEW_W * 0.5 - GameData.START_X_OFFSET)) < 0.01 and absf(float(b.p2.x) - (GameData.VIEW_W * 0.5 + GameData.START_X_OFFSET)) < 0.01, "practice: R puts both fighters back on their start marks (p1=%.1f p2=%.1f)" % [float(b.p1.x), float(b.p2.x)])
	check(absf(float(b.p1.health) - float(b.p1.max_health)) < 0.01 and absf(float(b.p2.health) - float(b.p2.max_health)) < 0.01, "practice: R restores both health bars")
	check(b.projectiles.is_empty() and int(b.combo_hits[0]) == 0 and absf(float(b.training_last_dmg)) < 0.01 and b.training_input_log.is_empty() and absf(float(b.p2.meter)) < 0.01, "practice: R clears projectiles, the live combo, the last combo readout, the input history and the dummy's meter")
	check(absf(float(b.p1.meter) - p1_meter_before) < 0.01 and b.round_wins == wins_before and b.phase == "fight", "practice: R keeps the player's meter, the score and the fight running")
	check(int(b.training_best_hits) == 3 and absf(float(b.training_best_dmg) - 21.0) < 0.01, "practice: R keeps the best combo record (%d hits, %.1f)" % [int(b.training_best_hits), float(b.training_best_dmg)])
	b.p1.reset_round(320.0, 1)
	b.p2.reset_round(980.0, -1)
	b.p1_pad = 0
	b._unhandled_input(_joy_button(JOY_BUTTON_BACK, true))
	check(absf(float(b.p1.x) - (GameData.VIEW_W * 0.5 - GameData.START_X_OFFSET)) < 0.01 and absf(float(b.p2.x) - (GameData.VIEW_W * 0.5 + GameData.START_X_OFFSET)) < 0.01, "practice: gamepad Back also resets positions")
	b.p1_pad = -1
	# --- The shared CONTROLS page draws in training too (it lists the practice keys).
	b._open_pause()
	b.overlay_delay = 0.0
	b._do_menu_action("controls")
	check(b.overlay_mode == "controls" and bool(b.is_paused()), "practice: CONTROLS opens from the training pause menu")
	var cdraws := [0]
	b.hud.draw.connect(func() -> void: cdraws[0] += 1)
	await get_tree().process_frame
	await get_tree().process_frame
	check(cdraws[0] >= 1, "practice: the CONTROLS page draws with the training keys strip (draws=%d)" % cdraws[0])
	b._controls_back()
	check(b.overlay_mode == "pause" and bool(b.is_paused()), "practice: back from CONTROLS returns to the training pause menu")
	b.overlay_delay = 0.0
	b._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(b.overlay_mode == "" and not bool(b.is_paused()), "practice: closing the pause menu after CONTROLS resumes training")
	# --- Pause menu -> TRAINING OPTIONS page drives the same settings.
	b.reset_training_positions()
	b._open_pause()
	b.overlay_delay = 0.0
	check(b.menu_options_ids == ["resume", "training_options", "controls", "quit"], "practice: the training pause menu adds TRAINING OPTIONS (ids %s)" % str(b.menu_options_ids))
	check(b.hud.get_option_rects().size() == 4, "practice: the training pause menu has four clickable rows")
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(b.menu_index == 1, "practice: S selects TRAINING OPTIONS in the pause menu")
	b._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	check(b.overlay_mode == "training_opts" and bool(b.is_paused()) and b.hud.overlay_mode == "training_opts", "practice: confirming TRAINING OPTIONS opens the options page and stays paused")
	check(b.menu_options_ids == ["dummy", "hitboxes", "inputs", "reset", "back"] and b.hud.get_option_rects().size() == 5, "practice: the options page lists five rows")
	b.overlay_delay = 0.0
	b._unhandled_input(_key_event(KEY_D, KEY_D, true))
	check(b.training_dummy == "block_low" and b.hud.menu_index == 0, "practice: D (right) cycles the dummy from STAND to BLOCK LOW (got %s)" % b.training_dummy)
	b._unhandled_input(_key_event(KEY_A, KEY_A, true))
	check(b.training_dummy == "stand", "practice: A (left) cycles the dummy back to STAND (got %s)" % b.training_dummy)
	b._unhandled_input(_key_event(KEY_A, KEY_A, true))
	check(b.training_dummy == "cpu" and b.ai != null, "practice: left from STAND wraps to LIGHT CPU (got %s)" % b.training_dummy)
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(b.menu_index == 1, "practice: S moves to HITBOXES")
	var hb_before: bool = b.training_hitboxes
	b._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	check(b.training_hitboxes != hb_before and b.training_overlay.visible == b.training_hitboxes, "practice: Enter toggles HITBOXES and the overlay follows")
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	var ih_before: bool = b.training_input_history
	b._unhandled_input(_key_event(KEY_SPACE, KEY_SPACE, true))
	check(b.training_input_history != ih_before, "practice: Space toggles INPUT HISTORY")
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	b.p1.x = 320.0
	b._unhandled_input(_key_event(KEY_D, KEY_D, true))
	b._unhandled_input(_key_event(KEY_A, KEY_A, true))
	check(b.menu_index == 3 and absf(float(b.p1.x) - 320.0) < 0.01, "practice: left/right on the RESET POSITIONS row does nothing (index=%d x=%.1f)" % [b.menu_index, float(b.p1.x)])
	var row_rects: Array = b.hud.get_option_rects()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = (row_rects[3] as Rect2).get_center()
	b._unhandled_input(click)
	check(absf(float(b.p1.x) - (GameData.VIEW_W * 0.5 - GameData.START_X_OFFSET)) < 0.01, "practice: clicking RESET POSITIONS in the options page resets the fighters")
	# Gamepad: D-pad moves and adjusts rows, A confirms, B goes back.
	b._unhandled_input(_joy_button(JOY_BUTTON_DPAD_UP, true))
	b._unhandled_input(_joy_button(JOY_BUTTON_DPAD_UP, true))
	b._unhandled_input(_joy_button(JOY_BUTTON_DPAD_UP, true))
	check(b.menu_index == 0, "practice: gamepad D-pad up moves the options cursor to the dummy row (index=%d)" % b.menu_index)
	b._unhandled_input(_joy_button(JOY_BUTTON_DPAD_RIGHT, true))
	check(b.training_dummy == "stand" and b.ai == null, "practice: gamepad D-pad right cycles LIGHT CPU back to STAND (got %s)" % b.training_dummy)
	b._unhandled_input(_joy_button(JOY_BUTTON_DPAD_DOWN, true))
	var hb_pad0: bool = b.training_hitboxes
	b._unhandled_input(_joy_button(JOY_BUTTON_A, true))
	check(b.training_hitboxes != hb_pad0, "practice: gamepad A toggles the HITBOXES row")
	b._unhandled_input(_joy_button(JOY_BUTTON_B, true))
	check(b.overlay_mode == "pause" and bool(b.is_paused()), "practice: gamepad B returns from the options page to the pause menu")
	b.overlay_delay = 0.0
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	b._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	check(b.overlay_mode == "training_opts" and bool(b.is_paused()), "practice: the options page opens again from pause")
	b.overlay_delay = 0.0
	# Hovering a row selects it and redraws the paused HUD; right-click cancels the page.
	var hov := InputEventMouseMotion.new()
	hov.position = (row_rects[1] as Rect2).get_center()
	b._unhandled_input(hov)
	check(b.menu_index == 1 and b.hud.menu_index == 1, "practice: hovering a row on the options page moves the selection (b=%d hud=%d)" % [b.menu_index, b.hud.menu_index])
	var hover_draws: int = cdraws[0]
	await get_tree().process_frame
	await get_tree().process_frame
	check(cdraws[0] > hover_draws, "practice: hover redraws the paused options page (draws %d -> %d)" % [hover_draws, cdraws[0]])
	b._unhandled_input(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	check(b.overlay_mode == "pause" and bool(b.is_paused()), "practice: right-click cancels the options page back to pause")
	b.overlay_delay = 0.0
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	b._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	b.overlay_delay = 0.0
	b._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(b.overlay_mode == "pause" and bool(b.is_paused()), "practice: ESC on the options page returns to the pause menu")
	b.overlay_delay = 0.0
	# Clicking the BACK row from the options page also returns to pause.
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	b._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	b.overlay_delay = 0.0
	var rects_back: Array = b.hud.get_option_rects()
	var click_back := InputEventMouseButton.new()
	click_back.button_index = MOUSE_BUTTON_LEFT
	click_back.pressed = true
	click_back.position = (rects_back[4] as Rect2).get_center()
	b._unhandled_input(click_back)
	check(b.overlay_mode == "pause" and bool(b.is_paused()), "practice: clicking BACK on the options page returns to the pause menu")
	b.overlay_delay = 0.0
	b._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(b.overlay_mode == "" and not bool(b.is_paused()) and b.hud.overlay_mode == "", "practice: ESC from the pause menu resumes training")
	# --- Keyboard hotkeys while the fight runs.
	b._unhandled_input(_key_event(KEY_1, KEY_1, true))
	check(b.training_dummy == "stand" and b.ai == null, "practice: key 1 selects STAND")
	b._unhandled_input(_key_event(KEY_2, KEY_2, true))
	check(b.training_dummy == "block_low", "practice: key 2 selects BLOCK LOW")
	b._unhandled_input(_key_event(KEY_3, KEY_3, true))
	check(b.training_dummy == "block_high", "practice: key 3 selects BLOCK HIGH")
	b._unhandled_input(_key_event(KEY_4, KEY_4, true))
	check(b.training_dummy == "cpu" and b.ai != null, "practice: key 4 selects LIGHT CPU")
	var hb_hot0: bool = b.training_hitboxes
	b._unhandled_input(_key_event(KEY_5, KEY_5, true))
	check(b.training_hitboxes != hb_hot0 and b.training_overlay.visible == b.training_hitboxes, "practice: key 5 toggles hitboxes")
	var ih_hot0: bool = b.training_input_history
	b._unhandled_input(_key_event(KEY_6, KEY_6, true))
	check(b.training_input_history != ih_hot0, "practice: key 6 toggles input history")
	_free_battle(b)
	# Hotkeys do nothing outside training.
	var v = _battle("versus", "kaito", "reina", 0)
	_disable_cpu(v)
	_step_battle(v, 1.05)
	v.p1.x = 320.0
	v._unhandled_input(_key_event(KEY_R, KEY_R, true))
	v._unhandled_input(_key_event(KEY_2, KEY_2, true))
	check(absf(float(v.p1.x) - 320.0) < 0.01 and v.mode == "versus" and v.overlay_mode == "", "practice: the training hotkeys do nothing in a versus fight")
	_free_battle(v)


func _test_press_buffer_chain() -> void:
	print("-- press buffer chain")
	var b = _battle("versus", "kaito", "reina", 0)
	_disable_cpu(b)
	_step_until(b, func() -> bool: return b.phase == "fight", 5.0)
	check(b.phase == "fight", "versus reaches fight for the buffer test")
	# Fast real-key rhythm: LP, LP, HP pressed within a few frames while the first LP is
	# still playing. The heavy press must survive the two light punches and land as hit 3.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(620.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	var hp0: float = b.p2.health
	b._press(0, "lp")
	_step_battle(b, 2.0 / 60.0)
	b._press(0, "lp")
	_step_battle(b, 2.0 / 60.0)
	b._press(0, "hp")
	var max_hits := 0
	var max_dmg := 0.0
	var saw_hp := false
	for i in 180:
		b._process(1.0 / 60.0)
		max_hits = maxi(max_hits, int(b.combo_hits[0]))
		max_dmg = maxf(max_dmg, float(b.combo_dmg[0]))
		if b.p1.state == "attack" and b.p1.attack_key == "hp":
			saw_hp = true
		if saw_hp and b.p1.state == "idle":
			break
	check(saw_hp, "LP, LP, HP pressed quickly still starts the heavy punch")
	check(max_hits >= 3, "fast LP, LP, HP chain lands all three hits (hits=%d)" % max_hits)
	check(absf((hp0 - b.p2.health) - 21.0) < 0.01, "fast LP, LP, HP chain deals 21 damage (dealt %.2f dmg=%.1f)" % [hp0 - b.p2.health, max_dmg])
	# An attack pressed during the projectile special keeps the plain short window and expires
	# before the special recovers (a special is not a chainable normal attack).
	b.p1.reset_round(520.0, 1)
	b.p2.reset_round(760.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	check(b.p1._start_projectile(false), "projectile special starts for the buffer test")
	b._process(1.0 / 60.0)
	b._press(0, "hp")
	var followed := false
	for i in 90:
		b._process(1.0 / 60.0)
		if b.p1.state == "attack" and b.p1.attack_key == "hp":
			followed = true
	check(not followed, "an attack pressed during a projectile special expires instead of auto-firing")
	_free_battle(b)


func _test_qcf_after_walk_forward() -> void:
	print("-- review fix: QCF after walking forward")
	var f := _make_fighter(0, "kaito", 420.0, 1, 800.0)
	# Walk forward, then roll down -> down-forward -> forward + LP without a neutral gap.
	for i in 6:
		_frame(f, {"right": true})
	for i in 5:
		_frame(f, {"down": true})
	for i in 4:
		_frame(f, {"down": true, "right": true})
	for i in 3:
		_frame(f, {"right": true})
	_frame(f, {"right": true, "lp": true})
	check(f.attack_key == "special" and f.state == "attack", "walk forward then QCF + LP gives the projectile special, not a DP (got %s/%s)" % [f.attack_key, f.state])
	check(str(f.attack.get("style", "")) == "sunfire" and f.grounded, "the QCF after walking forward stays grounded and keeps the sunfire style")
	_sim(f, 0.5, {})
	# A slightly longer walk forward must give the same result.
	f.reset_match(420.0, 1)
	for i in 10:
		_frame(f, {"right": true})
	for i in 5:
		_frame(f, {"down": true})
	for i in 4:
		_frame(f, {"down": true, "right": true})
	for i in 3:
		_frame(f, {"right": true})
	_frame(f, {"right": true, "hp": true})
	check(f.attack_key == "special" and f.state == "attack", "a longer walk forward then QCF + HP also gives the projectile special (got %s/%s)" % [f.attack_key, f.state])
	_sim(f, 0.5, {})
	# A real DP after walking forward ends on down-forward and must still fire.
	f.reset_match(420.0, 1)
	for i in 6:
		_frame(f, {"right": true})
	for i in 5:
		_frame(f, {"down": true})
	for i in 4:
		_frame(f, {"down": true, "right": true})
	_frame(f, {"down": true, "right": true, "hp": true})
	check(f.attack_key == "dp" and f.state == "dp", "walk forward then a true DP still fires (got %s/%s)" % [f.attack_key, f.state])
	f.queue_free()


func _test_super_vs_airborne_target() -> void:
	print("-- review fix: multi-hit super against an airborne target")
	# A normal hit on an airborne target still knocks down.
	var jf := _make_fighter(0, "kaito", 500.0, 1, 800.0)
	_frame(jf, {"jump": true})
	_sim(jf, 0.15, {})
	var air_res: Dictionary = jf.take_hit(GameData.get_attack("hp").duplicate(true), null, jf.x + 300.0)
	check(str(air_res.get("result", "")) == "hit" and bool(air_res.get("knockdown", false)) and jf.state == "knockdown", "a normal hit on an airborne fighter still knocks down")
	jf.queue_free()

	var b = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	check(b.phase == "fight", "super vs airborne: fight begins")
	b.p1.reset_round(480.0, 1)
	b.p2.reset_round(760.0, -1)
	b.p1.health = b.p1.max_health
	b.p2.health = b.p2.max_health
	b.p1.meter = 100.0
	b.p2.meter = 0.0
	b._clear_all_press()
	_step_battle(b, 0.05)
	var hp0: float = b.p2.health
	check(b.p1.start_super(), "kaito super starts for the airborne test")
	var saw_proj := false
	for i in 240:
		b._process(1.0 / 60.0)
		if b.projectiles.size() == 1 and bool(b.projectiles[0].is_super):
			saw_proj = true
			break
	check(saw_proj and b.super_freeze <= 0.0, "super projectile spawned after the freeze")
	# Jump P2 into the incoming projectile so the first hit lands in the air.
	b._press(1, "jump")
	var first_hit := -1
	var last_hit := -1
	var max_combo := 0
	var first_hit_airborne := false
	var recovered_early := false
	var proj_seen_after_first := false
	var prev_hp: float = b.p2.health
	for i in 360:
		b._process(1.0 / 60.0)
		if b.p2.health < prev_hp - 0.001:
			if first_hit < 0:
				first_hit = i
				first_hit_airborne = not b.p2.grounded and float(b.p2.air_height) > 1.0
			last_hit = i
			prev_hp = b.p2.health
		max_combo = maxi(max_combo, int(b.combo_hits[0]))
		if first_hit >= 0 and not b.projectiles.is_empty():
			proj_seen_after_first = true
			if b.p2.state in ["getup", "idle", "land", "walk_f", "walk_b", "crouch", "block", "block_crouch"]:
				recovered_early = true
		if first_hit >= 0 and b.p2.state == "idle" and b.p2.can_be_hit():
			break
	check(first_hit >= 0 and first_hit_airborne, "the super's first hit lands on an airborne target (frame %d)" % first_hit)
	check(max_combo == 6, "the airborne super lands all six hits in one combo (max=%d)" % max_combo)
	check(absf((hp0 - b.p2.health) - 33.0) < 0.05, "the airborne super deals 33 damage (dealt %.2f)" % (hp0 - b.p2.health))
	check(not recovered_early, "the target stays held in hitstun until the final hit (no knockdown or getup between hits)")
	check(last_hit - first_hit <= 75, "all six hits land back-to-back without waiting for a wake-up (%d frames)" % (last_hit - first_hit))
	check(proj_seen_after_first, "the super projectile is still alive after the first hit")
	var t_up := _step_until(b, func() -> bool: return b.p2.grounded and b.p2.state == "idle" and b.p2.can_be_hit(), 4.0)
	check(t_up > 0.0, "the airborne target lands after the final hit, gets up and can be hit again")
	_free_battle(b)


func _test_super_cancelled_on_round_end() -> void:
	print("-- review fix: super startup is cancelled when the round ends")
	# (a) Super pressed on the frame the clock hits zero: no cut-in, no meter spent.
	var b = _battle("versus", "kaito", "reina", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	b.p1.reset_round(480.0, 1)
	b.p2.reset_round(760.0, -1)
	b.p1.health = 80.0
	b.p2.health = 40.0
	b.p1.meter = 100.0
	b.p2.meter = 0.0
	b._clear_all_press()
	_step_battle(b, 0.05)
	b.timer_left = 0.01
	b._press(0, "super")
	var saw_cine_a := false
	var saw_proj_a := false
	var saw_super_a := false
	var announce_a := ""
	for i in 160:
		b._process(1.0 / 60.0)
		if b.hud.super_cine_active:
			saw_cine_a = true
		if not b.projectiles.is_empty():
			saw_proj_a = true
		if b.phase != "fight" and b.p1.state == "super":
			saw_super_a = true
		if b.phase == "round_end" and announce_a == "":
			announce_a = str(b.hud.announce.get("text", ""))
		if b.phase == "intro":
			break
	check(announce_a == "TIME UP", "time-up on the super frame shows TIME UP (got '%s')" % announce_a)
	check(not saw_cine_a, "no super cut-in when the clock hits zero on the super frame")
	check(not saw_proj_a, "no projectile spawns during round end (same-frame time-up)")
	check(not saw_super_a, "the fighter does not stay in super startup during round end")
	check(absf(b.p1.meter - 100.0) < 0.01, "the super meter is kept when the super is refused (meter=%.1f)" % b.p1.meter)
	_free_battle(b)

	# (b) Time runs out during super startup after the freeze: the super is cancelled and refunded.
	var b2 = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b2)
	_step_battle(b2, 1.05)
	b2.p1.reset_round(480.0, 1)
	b2.p2.reset_round(760.0, -1)
	b2.p1.health = 40.0
	b2.p2.health = 80.0
	b2.p1.meter = 100.0
	b2.p2.meter = 0.0
	b2._clear_all_press()
	_step_battle(b2, 0.05)
	b2.timer_left = 0.03
	b2._press(0, "super")
	var saw_freeze_b := false
	var saw_proj_b := false
	var saw_super_b := false
	var cine_on_timeup_b := false
	var announce_b := ""
	for i in 200:
		b2._process(1.0 / 60.0)
		if b2.super_freeze > 0.0 and b2.phase == "fight":
			saw_freeze_b = true
		if b2.phase != "fight" and b2.p1.state == "super":
			saw_super_b = true
		if not b2.projectiles.is_empty():
			saw_proj_b = true
		if b2.phase == "round_end" and announce_b == "":
			announce_b = str(b2.hud.announce.get("text", ""))
			cine_on_timeup_b = b2.hud.super_cine_active
		if b2.phase == "intro":
			break
	check(saw_freeze_b, "time-up during super startup: the super cinematic played during the fight")
	check(announce_b == "TIME UP" and not cine_on_timeup_b, "no cut-in is drawn over TIME UP (announce='%s')" % announce_b)
	check(not saw_proj_b, "the cancelled super never spawns its projectile during round end")
	check(not saw_super_b, "super startup is cancelled when time runs out during it")
	check(absf(b2.p1.meter - 100.0) < 0.01, "the meter is refunded when time runs out during super startup (meter=%.1f)" % b2.p1.meter)
	_free_battle(b2)

	# (c) A projectile K.O. on the same frame the super starts cancels the cut-in and the super.
	var b3 = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b3)
	_step_battle(b3, 1.05)
	b3.p1.reset_round(420.0, 1)
	b3.p2.reset_round(820.0, -1)
	b3.p1.health = b3.p1.max_health
	b3.p2.health = 5.0
	b3.p1.meter = 100.0
	b3.p2.meter = 0.0
	b3._clear_all_press()
	_step_battle(b3, 0.05)
	check(b3.p1._start_projectile(false), "special starts to set up the projectile K.O.")
	var saw_setup_proj := false
	for i in 60:
		b3._process(1.0 / 60.0)
		if b3.projectiles.size() == 1:
			saw_setup_proj = true
			break
	check(saw_setup_proj, "the set-up projectile is in flight")
	var armed := false
	for i in 120:
		if b3.phase != "fight":
			break
		b3._process(1.0 / 60.0)
		if b3.phase != "fight":
			break
		if b3.projectiles.size() == 1 and b3.p1.state == "idle" and float(b3.projectiles[0].position.x) >= b3.p2.x - 64.0:
			armed = true
			break
	check(armed and b3.phase == "fight" and b3.p2.health > 0.0, "the set-up projectile is one frame away from the K.O.")
	# Press super so the next frame starts the super and lands the projectile K.O. together.
	b3._press(0, "super")
	var saw_cine_c := false
	var saw_super_c := false
	var saw_proj_c := false
	var announce_c := ""
	var reason_c := ""
	for i in 220:
		if b3.phase == "round_end" and announce_c == "":
			announce_c = str(b3.hud.announce.get("text", ""))
			reason_c = b3.round_end_reason
		if b3.phase != "fight":
			if b3.hud.super_cine_active:
				saw_cine_c = true
			if b3.p1.state == "super":
				saw_super_c = true
			if not b3.projectiles.is_empty():
				saw_proj_c = true
		if b3.phase == "intro":
			break
		b3._process(1.0 / 60.0)
	check(reason_c == "ko" and announce_c == "K.O.", "the projectile K.O. ends the round (reason=%s announce='%s')" % [reason_c, announce_c])
	check(not saw_cine_c, "the super cut-in does not play over K.O.")
	check(not saw_super_c, "the super is cancelled when the K.O. lands on its start frame")
	check(not saw_proj_c, "no new projectile appears during the K.O. sequence")
	check(absf(b3.p1.meter - 100.0) < 0.01, "the super meter is refunded after the K.O. cancels the super (meter=%.1f)" % b3.p1.meter)
	_free_battle(b3)

	# (d) A regular special still in startup when the clock runs out does not spawn in round end.
	var b4 = _battle("versus", "kaito", "reina", 0)
	_disable_cpu(b4)
	_step_battle(b4, 1.05)
	b4.p1.reset_round(480.0, 1)
	b4.p2.reset_round(760.0, -1)
	b4.p1.health = 80.0
	b4.p2.health = 40.0
	b4.p1.meter = 0.0
	b4.p2.meter = 0.0
	b4._clear_all_press()
	_step_battle(b4, 0.05)
	b4.timer_left = 0.01
	check(b4.p1._start_projectile(false), "special starts on the last frame of the round")
	var saw_proj_d := false
	var announce_d := ""
	for i in 160:
		b4._process(1.0 / 60.0)
		if not b4.projectiles.is_empty():
			saw_proj_d = true
		if b4.phase == "round_end" and announce_d == "":
			announce_d = str(b4.hud.announce.get("text", ""))
		if b4.phase == "intro":
			break
	check(announce_d == "TIME UP", "special at time-up: TIME UP is shown (got '%s')" % announce_d)
	check(not saw_proj_d, "a special in startup does not spawn its projectile during round end")
	_free_battle(b4)


func _test_pause_freezes_hud_stage_fx() -> void:
	print("-- review fix: pause freezes HUD timers, stage particles and FX")
	var b = _battle("versus", "kaito", "reina", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	check(b.phase == "fight", "pause freeze: fight begins")
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	# Two quick light punches build a real 2-hit combo, ghost damage and a hit flash.
	b._press(0, "lp")
	_step_battle(b, 2.0 / 60.0)
	b._press(0, "lp")
	for i in 60:
		b._process(1.0 / 60.0)
		if int(b.hud.combo_hits[0]) >= 2:
			break
	check(int(b.hud.combo_hits[0]) == 2, "pause freeze: combo of 2 is on the HUD (hits=%d)" % int(b.hud.combo_hits[0]))
	b.hud.flash(Color(1, 1, 1, 1), 0.4)
	var hud_t0: float = b.hud.t
	var combo_t0: float = float(b.hud.combo_timer[0])
	var pop_t0: float = float(b.hud.combo_pop[0])
	var ghost_t0: float = float(b.hud.ghost_delay[1])
	var ghost2_t0: float = float(b.hud.ghost2)
	var announce_age0: float = float(b.hud.announce.get("age", 0.0))
	var flash_t0: float = b.hud.flash_alpha
	var fx0: FX = b.spawn_fx("hit", Vector2(640.0, 420.0), Color.WHITE, Color.WHITE, 2.0, 1.0, 0.0)
	check(fx0 != null and fx0.can_process(), "pause freeze: a fresh FX processes before pause")
	# Open pause: the fight, stage, FX and HUD timers must all freeze.
	b._open_pause()
	check(b.overlay_mode == "pause" and b.has_method("is_paused") and bool(b.is_paused()), "pause opens and reports the paused state")
	check(not b.stage.can_process(), "paused: the stage stops processing (particles freeze)")
	check(not b.fx_layer.can_process(), "paused: the FX layer stops processing (effects freeze)")
	check(not fx0.can_process(), "paused: the live FX stops processing")
	for i in 3:
		b.hud._process(0.5)
	check(is_equal_approx(b.hud.t, hud_t0), "paused: HUD clock does not advance (%.3f vs %.3f)" % [b.hud.t, hud_t0])
	check(is_equal_approx(float(b.hud.combo_timer[0]), combo_t0), "paused 1.5s: combo timer does not drain (%.3f vs %.3f)" % [float(b.hud.combo_timer[0]), combo_t0])
	check(int(b.hud.combo_hits[0]) == 2 and float(b.hud.combo_timer[0]) > 0.0, "paused 1.5s mid-combo: the combo counter is still visible")
	check(is_equal_approx(float(b.hud.combo_pop[0]), pop_t0), "paused: combo pop animation does not advance")
	check(is_equal_approx(float(b.hud.ghost_delay[1]), ghost_t0) and is_equal_approx(float(b.hud.ghost2), ghost2_t0), "paused: health ghost bar does not drain")
	check(bool(b.hud.announce.get("active", false)) and is_equal_approx(float(b.hud.announce.get("age", 0.0)), announce_age0), "paused: announcement timer does not advance")
	check(is_equal_approx(b.hud.flash_alpha, flash_t0), "paused: screen flash does not fade")
	# The controls page opened from pause keeps everything frozen.
	b._do_menu_action("controls")
	check(b.overlay_mode == "controls" and b.has_method("is_paused") and bool(b.is_paused()), "controls opened from pause stays paused")
	b.hud._process(0.5)
	check(is_equal_approx(float(b.hud.combo_timer[0]), combo_t0) and not b.stage.can_process(), "paused controls page: HUD timers and stage stay frozen")
	b._controls_back()
	check(b.overlay_mode == "pause" and b.has_method("is_paused") and bool(b.is_paused()), "back from controls returns to the still-paused menu")
	# Real engine frames: stage, FX and HUD must not advance while paused.
	var stage_engine_t0: float = b.stage.t
	var fx_age0: float = fx0.age
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	check(is_equal_approx(b.stage.t, stage_engine_t0), "paused engine frames: stage particle time stays still")
	check(is_equal_approx(fx0.age, fx_age0), "paused engine frames: FX age stays still")
	check(is_equal_approx(b.hud.t, hud_t0), "paused engine frames: HUD clock stays still")
	# Resume: HUD timers continue, stage and FX process again.
	b._close_overlay()
	check(b.overlay_mode == "" and b.has_method("is_paused") and not bool(b.is_paused()), "resume clears the paused state")
	check(b.stage.can_process() and b.fx_layer.can_process() and fx0.can_process(), "resumed: stage and FX process again")
	b.hud._process(0.1)
	check(absf((b.hud.t - hud_t0) - 0.1) < 0.001, "resumed: HUD clock advances again (delta %.3f)" % (b.hud.t - hud_t0))
	check(absf((combo_t0 - float(b.hud.combo_timer[0])) - 0.1) < 0.001, "resumed: combo timer drains again (%.3f -> %.3f)" % [combo_t0, float(b.hud.combo_timer[0])])
	check(float(b.hud.combo_pop[0]) > pop_t0, "resumed: combo pop animation advances")
	check(float(b.hud.ghost_delay[1]) < ghost_t0, "resumed: health ghost delay counts down")
	check(float(b.hud.announce.get("age", 0.0)) > announce_age0, "resumed: announcement timer advances")
	check(b.hud.flash_alpha < flash_t0, "resumed: screen flash fades again")
	await get_tree().process_frame
	await get_tree().process_frame
	check(b.stage.t > stage_engine_t0, "resumed engine frames: stage particles move again")
	check(fx0.age > fx_age0, "resumed engine frames: FX age advances again")
	_free_battle(b)


func _test_pause_menu_highlight() -> void:
	print("-- pause menu highlight refreshes while paused")
	var b = _battle("versus", "kaito", "reina", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	check(b.phase == "fight", "pause highlight: fight begins")
	b._open_pause()
	b.overlay_delay = 0.0
	var hud = b.hud
	check(b.overlay_mode == "pause" and b.menu_index == 0 and hud.menu_index == 0, "pause highlight: the menu opens on RESUME")
	var rects: Array = hud.get_option_rects()
	check(rects.size() == 3, "pause highlight: the pause menu has three option rects")
	# Flush the first overlay draw, then count HUD draws while the HUD clock is frozen.
	await get_tree().process_frame
	await get_tree().process_frame
	var draws := [0]
	hud.draw.connect(func() -> void: draws[0] += 1)
	var hud_t0: float = hud.t
	# Keyboard down: CONTROLS becomes the selected yellow row.
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(b.menu_index == 1 and hud.menu_index == 1, "pause highlight: S selects CONTROLS on the battle and the HUD (b=%d hud=%d)" % [b.menu_index, hud.menu_index])
	await get_tree().process_frame
	await get_tree().process_frame
	check(draws[0] >= 1, "pause highlight: selecting CONTROLS with the keyboard redraws the paused HUD (draws=%d)" % draws[0])
	# Mouse hover: QUIT TO MENU, then back to CONTROLS.
	var before: int = draws[0]
	var motion := InputEventMouseMotion.new()
	motion.position = (rects[2] as Rect2).get_center()
	b._unhandled_input(motion)
	check(b.menu_index == 2 and hud.menu_index == 2, "pause highlight: hovering QUIT TO MENU selects row 3 (b=%d hud=%d)" % [b.menu_index, hud.menu_index])
	await get_tree().process_frame
	await get_tree().process_frame
	check(draws[0] > before, "pause highlight: hovering QUIT TO MENU redraws the paused HUD (draws %d -> %d)" % [before, draws[0]])
	before = draws[0]
	var motion2 := InputEventMouseMotion.new()
	motion2.position = (rects[1] as Rect2).get_center()
	b._unhandled_input(motion2)
	check(b.menu_index == 1 and hud.menu_index == 1, "pause highlight: hovering CONTROLS selects row 2 again (b=%d hud=%d)" % [b.menu_index, hud.menu_index])
	await get_tree().process_frame
	await get_tree().process_frame
	check(draws[0] > before, "pause highlight: hovering CONTROLS redraws the paused HUD (draws %d -> %d)" % [before, draws[0]])
	check(is_equal_approx(hud.t, hud_t0), "pause highlight: selection redraws keep the HUD clock frozen (%.3f vs %.3f)" % [hud.t, hud_t0])
	# Click CONTROLS, then ESC back: opening a fresh pause menu must reset the highlight.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = (rects[1] as Rect2).get_center()
	b._unhandled_input(click)
	check(b.overlay_mode == "controls" and hud.menu_index == 0, "pause highlight: clicking CONTROLS opens the controls page and resets the HUD cursor")
	b.overlay_delay = 0.0
	b._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(b.overlay_mode == "pause" and b.menu_index == 0 and hud.menu_index == 0, "pause highlight: back from controls resets the pause menu to RESUME")
	b.overlay_delay = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	before = draws[0]
	b._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(b.menu_index == 1 and hud.menu_index == 1, "pause highlight: S selects CONTROLS after returning from controls")
	await get_tree().process_frame
	await get_tree().process_frame
	check(draws[0] > before, "pause highlight: moving after returning from controls redraws the HUD (draws %d -> %d)" % [before, draws[0]])
	# Gamepad: D-pad down selects QUIT TO MENU and redraws.
	before = draws[0]
	b._unhandled_input(_joy_button(JOY_BUTTON_DPAD_DOWN, true))
	check(b.menu_index == 2 and hud.menu_index == 2, "pause highlight: gamepad D-pad down selects QUIT TO MENU")
	await get_tree().process_frame
	await get_tree().process_frame
	check(draws[0] > before, "pause highlight: gamepad navigation redraws the paused HUD (draws %d -> %d)" % [before, draws[0]])
	_free_battle(b)


func _test_air_normal_buffer() -> void:
	print("-- review fix: air normals do not refresh buffered attack presses")
	var b = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	check(b.phase == "fight", "air buffer: fight begins")
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(900.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	# Jump, start an air normal, then press HP while the air normal is still playing.
	b._press(0, "jump")
	_step_battle(b, 0.30)
	check(b.p1.state == "jump" and not b.p1.grounded, "air buffer: P1 is airborne")
	b._press(0, "lk")
	_step_battle(b, 2.0 / 60.0)
	check(b.p1.state == "attack" and b.p1.attack_key == "alk", "air buffer: air kick started (got %s/%s)" % [b.p1.attack_key, b.p1.state])
	b._press(0, "hp")
	var follow_up := ""
	var landed_at := -1
	for i in 150:
		b._process(1.0 / 60.0)
		if landed_at < 0 and b.p1.grounded and b.p1.state in ["land", "idle"]:
			landed_at = i
		if b.p1.state == "attack" and b.p1.attack_key != "alk":
			follow_up = b.p1.attack_key
			break
	check(landed_at >= 0, "air buffer: P1 landed after the air kick (frame %d)" % landed_at)
	check(follow_up == "", "an attack pressed during an air normal expires instead of firing on landing (got '%s')" % follow_up)
	# A press made just before landing still comes out through the plain short buffer.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(900.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	b._press(0, "jump")
	_step_battle(b, 0.30)
	b._press(0, "lk")
	_step_battle(b, 2.0 / 60.0)
	var late_press := false
	var late_follow := ""
	for i in 120:
		b._process(1.0 / 60.0)
		if not late_press and b.p1.state != "attack" and not b.p1.grounded and float(b.p1.air_height) < 80.0:
			b._press(0, "hp")
			late_press = true
		if b.p1.state == "attack" and b.p1.attack_key == "hp":
			late_follow = "hp"
			break
	check(late_press and late_follow == "hp", "an attack pressed just before landing still comes out as a ground normal (got '%s')" % late_follow)
	_free_battle(b)


func _test_dash_motion() -> void:
	print("-- dash: forward, back, air dash, limits")
	var f := _make_fighter(0, "kaito", 400.0, 1, 800.0)
	# Ground forward dash: a fast burst toward the opponent, then idle.
	f.reset_match(400.0, 1)
	_frame(f, {})
	var x0: float = f.x
	_frame(f, {"dash": 1})
	check(f.state == "dash" and f.dash_dir == 1 and not f.dash_air, "dash: a forward dash press starts a ground dash (state %s)" % f.state)
	_sim(f, Fighter.DASH_FWD_TIME - 0.03, {})
	var mid_x: float = f.x
	var burst_time: float = Fighter.DASH_FWD_TIME - 0.03
	check(f.state == "dash" and mid_x - x0 > 100.0, "dash: the forward dash covers ground fast (%.1f px)" % (mid_x - x0))
	var walk_speed: float = float(f.data.walk_f)
	check(mid_x - x0 > walk_speed * burst_time * 1.8, "dash: the forward dash is much faster than walking (%.1f px vs %.1f px)" % [mid_x - x0, walk_speed * burst_time])
	_sim(f, 0.1, {})
	check(f.state == "idle" and absf(f.vx) < 0.01, "dash: the forward dash ends in idle (state %s)" % f.state)
	var dash_dx: float = f.x - x0
	f.reset_match(400.0, 1)
	_sim(f, Fighter.DASH_FWD_TIME, {"right": true})
	var walk_dx: float = f.x - 400.0
	check(dash_dx > walk_dx * 1.8, "dash: the forward dash goes farther than walking the same time (%.1f px vs %.1f px)" % [dash_dx, walk_dx])
	# Ground back dash: away from the opponent.
	f.reset_match(600.0, 1)
	_frame(f, {"dash": -1})
	check(f.state == "dash" and f.dash_dir == -1, "dash: a back dash press starts a back dash (state %s)" % f.state)
	_sim(f, 0.3, {})
	check(f.state == "idle" and f.x < 600.0 - 60.0, "dash: the back dash moves away from the opponent (x %.1f)" % f.x)
	# Facing left: a right dash moves right (it is the back dash when the opponent is on the left).
	f.reset_match(600.0, -1)
	f.opponent.x = 200.0
	_frame(f, {"dash": 1})
	_frame(f, {})
	check(f.state == "dash" and f.dash_dir == 1 and f.facing == -1 and f.x > 600.0, "dash: facing left, a right dash moves right as a back dash")
	_sim(f, 0.3, {})
	f.opponent.x = 800.0
	# An attack is not cancelled by a dash press.
	f.reset_match(400.0, 1)
	f.start_attack("hp")
	_frame(f, {"dash": 1})
	check(f.state == "attack" and f.attack_key == "hp", "dash: a dash press does not cancel an attack")
	# A dashing fighter cannot block.
	f.reset_match(500.0, 1)
	_frame(f, {"dash": 1})
	_frame(f, {"dash": 1, "left": true})
	var res: Dictionary = f.take_hit(GameData.get_attack("lp").duplicate(true), null, f.x + 120.0)
	check(str(res.result) == "hit" and f.state == "hit", "dash: a dashing fighter cannot block (result %s, state %s)" % [str(res.result), f.state])
	# A dash stops at the arena wall.
	f.reset_match(GameData.ARENA_RIGHT - 50.0, 1)
	f.opponent.x = 400.0
	_frame(f, {"dash": 1})
	_sim(f, 0.3, {})
	var wall_x: float = GameData.ARENA_RIGHT - float(f.data.push_w)
	check(absf(f.x - wall_x) < 0.05, "dash: a dash stops at the arena wall (x %.1f, wall %.1f)" % [f.x, wall_x])
	# Air dash: one per jump, in the direction tapped.
	f.opponent.x = 800.0
	f.reset_match(400.0, 1)
	_frame(f, {"jump": true})
	check(f.state == "jump" and not f.grounded and not f.air_dash_used, "dash: a jump starts with its air dash available")
	_sim(f, 0.12, {})
	var ax0: float = f.x
	_frame(f, {"dash": 1})
	check(f.state == "dash" and f.dash_air and f.dash_dir == 1 and f.air_dash_used and not f.grounded, "dash: a dash press in the jump starts an air dash (state %s)" % f.state)
	_sim(f, Fighter.AIR_DASH_TIME - 0.03, {})
	check(f.state == "dash" and not f.grounded and f.x - ax0 > 50.0, "dash: the air dash bursts sideways in the air (%.1f px)" % (f.x - ax0))
	var burst_vx: float = absf(f.vx)
	_sim(f, 0.06, {})
	check(f.state == "jump" and not f.grounded and absf(f.vx) < 1.0 and burst_vx > 400.0, "dash: the air dash ends back in the jump and stops the burst (vx %.1f -> %.1f)" % [burst_vx, f.vx])
	var ax1: float = f.x
	_frame(f, {"dash": -1})
	check(f.state == "jump" and absf(f.x - ax1) < 0.01, "dash: a second dash press in the same jump is ignored (state %s)" % f.state)
	_sim(f, 1.0, {})
	check(f.grounded and f.state == "idle", "dash: the fighter lands after the air dash (state %s)" % f.state)
	# A new jump resets the air dash.
	_frame(f, {"jump": true})
	_sim(f, 0.1, {})
	var bx0: float = f.x
	_frame(f, {"dash": -1})
	check(f.state == "dash" and f.dash_air and f.dash_dir == -1, "dash: a new jump resets the air dash")
	_frame(f, {})
	check(f.x < bx0 - 5.0, "dash: the new air dash moves left (x %.1f -> %.1f)" % [bx0, f.x])
	_sim(f, 1.0, {})
	check(f.grounded, "dash: the fighter lands after the second air dash")
	# A jumping fighter keeps the drift the jump started with.
	f.reset_match(300.0, 1)
	_frame(f, {"jump": true, "right": true})
	var drift: float = f.vx
	_sim(f, 0.08, {"right": true})
	_frame(f, {"dash": 1, "right": true})
	check(f.state == "dash" and absf(f.vx) > drift * 1.8, "dash: an air dash bursts faster than the forward jump drift (vx %.1f, drift %.1f)" % [f.vx, drift])
	_sim(f, Fighter.AIR_DASH_TIME + 0.03, {"right": true})
	check(f.state == "jump" and absf(f.vx - drift) < 0.01, "dash: after the air dash the forward jump drifts again (vx %.1f, drift %.1f)" % [f.vx, drift])
	_sim(f, 1.2, {"right": true})
	check(f.grounded, "dash: the forward jump lands")
	# An air normal is not cancelled by a dash press.
	f.reset_match(400.0, 1)
	_frame(f, {"jump": true})
	_sim(f, 0.1, {})
	_frame(f, {"lk": true})
	_frame(f, {"dash": 1})
	check(f.state == "attack" and f.attack_key == "alk" and not f.air_dash_used, "dash: a dash press does not cancel an air normal")
	_sim(f, 1.2, {})
	f.queue_free()


func _test_simultaneous_supers_cutin() -> void:
	print("-- review fix: two simultaneous supers keep one cut-in")
	var b = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	check(b.phase == "fight", "double super: fight begins")
	b.p1.reset_round(480.0, 1)
	b.p2.reset_round(760.0, -1)
	b.p1.meter = 100.0
	b.p2.meter = 100.0
	b._clear_all_press()
	_step_battle(b, 0.05)
	b._press(0, "super")
	b._press(1, "super")
	b._process(1.0 / 60.0)
	check(b.p1.state == "super" and b.p2.state == "super", "double super: both fighters start their super on the same frame (p1=%s p2=%s)" % [b.p1.state, b.p2.state])
	check(b.p1.meter <= 0.01 and b.p2.meter <= 0.01, "double super: both supers spend their meter")
	check(b.super_freeze > 0.5 and b.hud.super_cine_active, "double super: the freeze and one cut-in start")
	var p1_name: String = str(b.p1.data.super.name)
	var p2_name: String = str(b.p2.data.super.name)
	check(p1_name != p2_name, "double super: the two supers have different names (%s / %s)" % [p1_name, p2_name])
	check(b.hud.super_cine_owner == 0 and b.hud.super_cine_name == p1_name, "double super: the first cut-in is kept, not overwritten (owner=%d name='%s')" % [int(b.hud.super_cine_owner), str(b.hud.super_cine_name)])
	var owner_changed := false
	var p1_spawned := false
	var p2_spawned := false
	for i in 200:
		b._process(1.0 / 60.0)
		if b.hud.super_cine_active and int(b.hud.super_cine_owner) != 0:
			owner_changed = true
		if b.p1.state == "super" and bool(b.p1.attack.get("spawned", false)):
			p1_spawned = true
		if b.p2.state == "super" and bool(b.p2.attack.get("spawned", false)):
			p2_spawned = true
		if b.super_freeze <= 0.0 and b.p1.state == "idle" and b.p2.state == "idle":
			break
	check(not owner_changed, "double super: the cut-in owner never switches during the freeze")
	check(p1_spawned and p2_spawned, "double super: both super projectiles still get cast (p1=%s p2=%s)" % [p1_spawned, p2_spawned])
	check(b.p1.state == "idle" and b.p2.state == "idle", "double super: both fighters recover to idle (p1=%s p2=%s)" % [b.p1.state, b.p2.state])
	check(not b.hud.super_cine_active and b.super_freeze <= 0.0, "double super: the freeze and cut-in end normally")
	check(b.phase == "fight", "double super: the round continues")
	_free_battle(b)


func _test_game_state_ladder() -> void:
	print("-- game state ladder")
	GameState.mode = "arcade"
	GameState.start_arcade("kaito")
	check(GameState.arcade_ladder == ["reina", "titan", "volt"], "kaito ladder order")
	check(GameState.p2_char == "reina" and GameState.stage_index == 0, "first bout pairing and stage")
	check(GameState.current_bout_number() == 1 and GameState.has_next_bout(), "bout numbering")
	check(absf(GameState.current_difficulty() - 0.46) < 0.001, "first bout difficulty")
	check(GameState.next_bout() and GameState.p2_char == "titan" and GameState.stage_index == 1, "second bout pairing and stage")
	check(absf(GameState.current_difficulty() - 0.6) < 0.001, "second bout difficulty")
	check(GameState.next_bout() and GameState.p2_char == "volt" and GameState.stage_index == 2 and str(GameState.current_bout_label()) == "FINAL BOUT · COLOSSEUM", "third bout pairs Volt with the colosseum final (stage %d, label '%s')" % [GameState.stage_index, str(GameState.current_bout_label())])
	check(not GameState.has_next_bout() and not GameState.next_bout(), "ladder ends after three bouts")
	check(absf(GameState.current_difficulty() - 0.74) < 0.001, "final bout difficulty")
	GameState.retry_bout()
	check(GameState.p2_char == "volt" and GameState.arcade_index == 2 and GameState.stage_index == 2, "retry keeps the current bout and its arena")
	GameState.start_arcade("reina")
	check(GameState.arcade_ladder == ["kaito", "volt", "titan"], "reina ladder never repeats herself")
	check(not GameState.arcade_ladder.has("reina"), "ladder excludes the player character")
	GameState.start_versus("titan", "titan", 4)
	check(GameState.mode == "versus" and GameState.stage_index == 1 and GameState.p1_char == "titan" and GameState.p2_char == "titan", "versus state and stage wrap")


func _test_extra_modes() -> void:
	print("-- extra modes: arcade difficulty, versus CPU, survival, time attack, records")
	# Keep test records away from the real user file.
	var real_records_path: String = GameState.records_path
	GameState.records_path = "user://test_records.cfg"
	GameState.reset_records(true)
	GameState.set_arcade_difficulty("normal")
	GameState.set_versus_cpu_difficulty("normal")

	# ---- Arcade difficulty tables.
	GameState.start_arcade("kaito")
	check(GameState.arcade_difficulty == "normal" and absf(GameState.current_difficulty() - 0.46) < 0.001, "difficulty: normal is the default and keeps bout 1 at 0.46")
	GameState.set_arcade_difficulty("easy")
	check(absf(GameState.current_difficulty() - 0.30) < 0.001, "difficulty: easy bout 1 skill is 0.30 (got %.2f)" % GameState.current_difficulty())
	GameState.next_bout()
	check(absf(GameState.current_difficulty() - 0.40) < 0.001, "difficulty: easy bout 2 skill is 0.40")
	GameState.next_bout()
	check(absf(GameState.current_difficulty() - 0.50) < 0.001, "difficulty: easy final bout skill is 0.50")
	GameState.retry_bout()
	check(GameState.arcade_difficulty == "easy" and absf(GameState.current_difficulty() - 0.50) < 0.001, "difficulty: retry keeps the selected difficulty")
	GameState.start_arcade("titan")
	check(GameState.arcade_difficulty == "easy" and GameState.arcade_index == 0 and absf(GameState.current_difficulty() - 0.30) < 0.001, "difficulty: a new run keeps the selected difficulty")
	GameState.set_arcade_difficulty("hard")
	check(absf(GameState.current_difficulty() - 0.62) < 0.001, "difficulty: hard bout 1 skill is 0.62")
	GameState.set_arcade_difficulty("bogus")
	check(GameState.arcade_difficulty == "hard", "difficulty: an unknown difficulty is ignored")
	GameState.set_arcade_difficulty("normal")
	check(GameState.difficulty_label("easy") == "EASY" and GameState.difficulty_label("normal") == "NORMAL" and GameState.difficulty_label("hard") == "HARD" and GameState.arcade_difficulty_index() == 1, "difficulty: labels and Normal index")

	# ---- Arcade battle uses the selected difficulty for the AI.
	GameState.set_arcade_difficulty("hard")
	var hb = _battle("arcade", "kaito", "volt", 0)
	check(hb.p2_is_cpu and hb.ai != null, "difficulty: hard arcade battle has the CPU AI")
	check(absf(float(hb.difficulty) - 0.62) < 0.001 and absf(float(hb.ai.skill) - 0.62) < 0.001, "difficulty: hard arcade battle uses skill 0.62 (battle %.2f, ai %.2f)" % [float(hb.difficulty), float(hb.ai.skill)])
	_free_battle(hb)
	GameState.set_arcade_difficulty("normal")

	# ---- Versus CPU: any matchup, best of three, difficulty skill.
	GameState.set_versus_cpu_difficulty("hard")
	check(absf(GameState.versus_cpu_skill() - 0.84) < 0.001, "versus cpu: hard skill is 0.84")
	GameState.set_versus_cpu_difficulty("easy")
	check(absf(GameState.versus_cpu_skill() - 0.30) < 0.001, "versus cpu: easy skill is 0.30")
	GameState.set_versus_cpu_difficulty("normal")
	check(absf(GameState.versus_cpu_skill() - 0.60) < 0.001, "versus cpu: normal skill is 0.60")
	GameState.set_versus_cpu_difficulty("hard")
	var vc = _battle("versus_cpu", "reina", "titan", 1)
	check(vc.mode == "versus_cpu" and vc.p2_is_cpu and vc.ai != null, "versus cpu: battle is CPU controlled")
	check(vc.p1.char_id == "reina" and vc.p2.char_id == "titan" and vc.stage.stage_index == 1, "versus cpu: uses the chosen fighters and stage")
	check(int(vc.rounds_to_win) == GameData.ROUNDS_TO_WIN, "versus cpu: best of three rounds")
	check(absf(float(vc.ai.skill) - 0.84) < 0.001, "versus cpu: AI uses the chosen difficulty (%.2f)" % float(vc.ai.skill))
	check(str(vc.bout_label) == "VERSUS  ·  VS CPU  ·  HARD" and str(vc.hud.bout_label) == "VERSUS  ·  VS CPU  ·  HARD", "versus cpu: bout label shows the difficulty (got '%s')" % str(vc.bout_label))
	check(str(vc.hud.announce.get("sub", "")) == "VS CPU  ·  HARD", "versus cpu: short intro subtitle shows the difficulty (got '%s')" % str(vc.hud.announce.get("sub", "")))
	_step_battle(vc, 1.05)
	_disable_cpu(vc)
	check(vc.phase == "fight", "versus cpu: fight begins")
	for round_i in 2:
		if round_i > 0:
			_step_battle(vc, 1.1)
			_disable_cpu(vc)
			check(vc.phase == "fight", "versus cpu: round %d fight running" % (round_i + 1))
		vc.p1.reset_round(560.0, 1)
		vc.p2.reset_round(630.0, -1)
		vc.p2.health = 4.0
		vc._clear_all_press()
		_step_battle(vc, 0.05)
		vc._press(0, "hk")
		_step_battle(vc, 0.35)
		check(vc.round_winner == 0 and vc.round_end_reason == "ko", "versus cpu: P1 KOs round %d" % (round_i + 1))
		_step_battle(vc, 2.8 if round_i == 0 else 3.8)
	check(vc.round_wins == [2, 0], "versus cpu: 2 - 0 final score (wins=%s)" % str(vc.round_wins))
	check(vc.phase == "match_end" and vc.overlay_mode == "match_over", "versus cpu: match over overlay opens")
	check(vc.menu_options_ids == ["rematch", "character_select", "main_menu"], "versus cpu: offers REMATCH / CHARACTER SELECT / MAIN MENU (got %s)" % str(vc.menu_options_ids))
	check(str(vc.hud.overlay_title).begins_with("REINA WINS"), "versus cpu: title names the winner (%s)" % str(vc.hud.overlay_title))
	check(str(vc.hud.overlay_tag).begins_with("VERSUS CPU") and str(vc.hud.overlay_tag).contains("HARD"), "versus cpu: tag shows the difficulty (%s)" % str(vc.hud.overlay_tag))
	_free_battle(vc)
	GameState.set_versus_cpu_difficulty("normal")

	# ---- Versus CPU character select: one player picks P1, then the CPU rival, then the stage.
	GameState.mode = "versus_cpu"
	GameState.p1_char = "kaito"
	GameState.p2_char = "volt"
	var sel: Node = load("res://scenes/character_select.tscn").instantiate()
	add_child(sel)
	check(sel.mode == "versus_cpu" and sel._cpu_versus() and sel.p2_pad == -1, "versus cpu select: mode and no second pad")
	check(sel.p1_cursor == 0 and sel.p2_cursor == 3 and sel.phase == "pick", "versus cpu select: starts on Kaito and Volt (p1=%d p2=%d)" % [sel.p1_cursor, sel.p2_cursor])
	sel._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(sel.p1_locked and not sel.p2_locked and sel.phase == "pick", "versus cpu select: F locks P1 first")
	check(sel._detail_cursor_index() == sel.p2_cursor and sel._detail_cursor_index() != sel.p1_cursor, "versus cpu select: detail panel follows the CPU rival cursor after P1 locks (detail=%d p2=%d)" % [sel._detail_cursor_index(), sel.p2_cursor])
	var p2_before: int = sel.p2_cursor
	sel._unhandled_input(_key_event(KEY_A, KEY_A, true))
	check(sel.p2_cursor != p2_before and sel.p1_cursor == 0 and sel.display_owner == 1, "versus cpu select: P1 input moves the CPU rival cursor (p2 %d -> %d)" % [p2_before, sel.p2_cursor])
	check(sel._detail_cursor_index() == sel.p2_cursor, "versus cpu select: detail panel follows the moved CPU rival cursor")
	sel._unhandled_input(_key_event(KEY_G, KEY_G, true))
	check(not sel.p1_locked and sel.p1_cursor == 0, "versus cpu select: G unlocks P1")
	check(sel._detail_cursor_index() == sel.p1_cursor, "versus cpu select: detail panel returns to P1 after unlock")
	sel._unhandled_input(_key_event(KEY_F, KEY_F, true))
	sel._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(sel.phase == "stage" and sel.p1_locked and sel.p2_locked, "versus cpu select: a second lock enters the stage pick")
	sel._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(sel.phase == "pick" and not sel.p1_locked and not sel.p2_locked, "versus cpu select: ESC returns from the stage pick")
	sel.queue_free()

	# ---- Mouse pick flow in Versus CPU and local Versus.
	GameState.mode = "versus_cpu"
	GameState.p1_char = "kaito"
	GameState.p2_char = "volt"
	var msel: Node = load("res://scenes/character_select.tscn").instantiate()
	add_child(msel)
	var hover := InputEventMouseMotion.new()
	hover.position = msel._card_rect(1).get_center()
	msel._unhandled_input(hover)
	check(msel.p1_cursor == 1 and not msel.p1_locked, "versus cpu select mouse: hover moves the P1 cursor (p1=%d)" % msel.p1_cursor)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = hover.position
	msel._unhandled_input(click)
	check(msel.p1_locked and not msel.p2_locked and msel.phase == "pick", "versus cpu select mouse: click locks P1")
	hover.position = msel._card_rect(0).get_center()
	msel._unhandled_input(hover)
	check(msel.p2_cursor == 0 and msel.p1_cursor == 1 and msel.display_owner == 1, "versus cpu select mouse: hover moves the CPU rival cursor (p2=%d)" % msel.p2_cursor)
	check(msel._detail_cursor_index() == msel.p2_cursor, "versus cpu select mouse: detail panel follows the rival cursor")
	click.position = hover.position
	msel._unhandled_input(click)
	check(msel.phase == "stage" and msel.p1_locked and msel.p2_locked, "versus cpu select mouse: click on the rival card locks the rival and opens the stage pick (phase=%s)" % str(msel.phase))
	msel.queue_free()

	GameState.start_versus("kaito", "volt", 0)
	var vsel: Node = load("res://scenes/character_select.tscn").instantiate()
	add_child(vsel)
	click.position = vsel._card_rect(0).get_center()
	vsel._unhandled_input(click)
	check(vsel.p1_locked and not vsel.p2_locked and vsel.phase == "pick", "local versus mouse: click locks P1 only")
	hover.position = vsel._card_rect(2).get_center()
	vsel._unhandled_input(hover)
	check(vsel.p1_cursor == 0 and vsel.p2_cursor == 3 and vsel.display_owner == 0, "local versus mouse: hover after the P1 lock leaves both cursors alone (p1=%d p2=%d)" % [vsel.p1_cursor, vsel.p2_cursor])
	click.position = hover.position
	vsel._unhandled_input(click)
	check(vsel.p1_cursor == 0 and vsel.p2_cursor == 3 and not vsel.p2_locked and vsel.phase == "pick", "local versus mouse: click after the P1 lock does not move or lock P2")
	vsel.queue_free()

	# ---- Survival state and scoring.
	check(GameState.survival_rival_for("kaito", 0) == "reina" and GameState.survival_rival_for("kaito", 1) == "titan" and GameState.survival_rival_for("kaito", 3) == "reina", "survival: rivals cycle through the roster without repeating the player")
	GameState.start_survival("kaito")
	check(GameState.mode == "survival" and GameState.p1_char == "kaito" and GameState.p2_char == "reina" and GameState.survival_wins == 0 and GameState.survival_score == 0 and GameState.survival_carry_health < 0.0, "survival: start state")
	check(absf(GameState.survival_skill() - 0.42) < 0.001 and GameState.stage_index == 0, "survival: first rival skill and stage")
	var gain1: int = GameState.advance_survival(80.0, 40.0)
	check(gain1 == 900 and GameState.survival_wins == 1 and GameState.survival_score == 900, "survival: first KO score is 500 + 80*5 = 900 (got %d, total %d)" % [gain1, GameState.survival_score])
	check(GameState.survival_carry_health == 80.0 and absf(GameState.survival_carry_meter - 40.0) < 0.001, "survival: health and meter carry over")
	check(GameState.p2_char == "titan" and GameState.stage_index == 1 and absf(GameState.survival_skill() - 0.465) < 0.001, "survival: next rival and skill rise")
	check(GameState.survival_record_beaten and GameState.best_survival_score == 900 and GameState.best_survival_rivals == 1, "survival: first score sets the best record")
	var gain2: int = GameState.advance_survival(100.0, 75.0)
	check(gain2 == 500 + 250 + 500 and GameState.survival_score == 2150 and GameState.p2_char == "volt" and GameState.stage_index == 2, "survival: second KO score adds the streak bonus and rival 3 moves to the colosseum (got %d, total %d, stage %d)" % [gain2, GameState.survival_score, GameState.stage_index])
	check(GameState.best_survival_score == 2150 and GameState.survival_record_beaten, "survival: best score follows the run")

	# ---- Survival battle: first rival, intro, loss overlay.
	GameState.start_survival("kaito")
	var sb = _battle("survival", "kaito", "reina", 0)
	check(sb.mode == "survival" and sb.p2_is_cpu and sb.ai != null and sb.p2.char_id == "reina" and sb.stage.stage_index == 0, "survival battle: loads the first rival with the CPU AI")
	check(int(sb.rounds_to_win) == 1 and absf(float(sb.ai.skill) - 0.42) < 0.001, "survival battle: one round per rival and base skill")
	check(str(sb.bout_label) == "SURVIVAL  ·  RIVAL 1" and str(sb.hud.bout_label) == "SURVIVAL  ·  RIVAL 1", "survival battle: bout label (got '%s')" % str(sb.bout_label))
	check(str(sb.hud.announce.get("text", "")) == "RIVAL 1" and str(sb.hud.announce.get("sub", "")) == "VS REINA", "survival battle: intro announces RIVAL 1 vs REINA (got '%s' / '%s')" % [str(sb.hud.announce.get("text", "")), str(sb.hud.announce.get("sub", ""))])
	_step_battle(sb, 1.05)
	_disable_cpu(sb)
	check(sb.phase == "fight", "survival battle: fight begins")
	sb.p1.reset_round(630.0, 1)
	sb.p2.reset_round(560.0, -1)
	sb.p1.health = 4.0
	sb._clear_all_press()
	_step_battle(sb, 0.05)
	sb.p2.start_attack("hp")
	_step_battle(sb, 0.35)
	check(sb.round_winner == 1 and sb.round_end_reason == "ko", "survival battle: CPU KO ends the run")
	_step_battle(sb, 3.8)
	check(sb.phase == "match_end" and sb.overlay_mode == "match_over", "survival battle: result overlay opens on a loss")
	check(sb.menu_options_ids == ["play_again", "main_menu"] and str(sb.hud.overlay_title) == "SURVIVAL OVER", "survival battle: SURVIVAL OVER offers PLAY AGAIN / MAIN MENU (title '%s')" % str(sb.hud.overlay_title))
	check(str(sb.hud.overlay_score).contains("SCORE") and str(sb.hud.overlay_tag).contains("SURVIVAL"), "survival battle: overlay shows the score")
	_free_battle(sb)

	# ---- Survival draw: the same rival is replayed and health/meter are kept.
	GameState.start_survival("kaito")
	var sd = _battle("survival", "kaito", "reina", 0)
	_step_battle(sd, 1.05)
	_disable_cpu(sd)
	check(sd.phase == "fight" and sd.round_number == 1, "survival draw: fight begins")
	sd.p1.reset_round(630.0, 1)
	sd.p2.reset_round(560.0, -1)
	sd.p1.health = 20.0
	sd.p1.meter = 40.0
	sd.p2.health = sd.p2.max_health * (sd.p1.health / sd.p1.max_health)
	sd.timer_left = 0.02
	_step_battle(sd, 0.1)
	check(sd.round_winner < 0 and sd.round_end_reason == "time", "survival draw: equal health at time-up is a draw (winner=%d reason=%s)" % [int(sd.round_winner), str(sd.round_end_reason)])
	_step_battle(sd, 2.3)
	check(sd.round_number == 1 and sd.round_wins == [0, 0] and sd.phase == "intro", "survival draw: the same rival is replayed (round=%d phase=%s)" % [int(sd.round_number), str(sd.phase)])
	check(absf(float(sd.p1.health) - 20.0) < 0.01 and absf(float(sd.p1.meter) - 40.0) < 0.01 and absf(float(sd.hud.ghost1) - 20.0) < 0.01, "survival draw: replay keeps health 20 and meter 40 (hp %.1f meter %.1f ghost %.1f)" % [float(sd.p1.health), float(sd.p1.meter), float(sd.hud.ghost1)])
	check(absf(float(sd.p2.health) - float(sd.p2.max_health)) < 0.01, "survival draw: rival health refills for the replay")
	_step_battle(sd, 1.05)
	_disable_cpu(sd)
	sd.p1.reset_round(630.0, 1)
	sd.p2.reset_round(560.0, -1)
	sd.p1.health = 0.0
	sd.p2.health = 0.0
	sd.p1.ko = true
	sd.p2.ko = true
	sd.p1.state = "ko"
	sd.p2.state = "ko"
	sd.p1.meter = 25.0
	sd._clear_all_press()
	sd._end_round(-1, "double_ko")
	_step_battle(sd, 2.6)
	check(sd.round_number == 1 and sd.phase == "intro" and not sd.p1.ko and not sd.p2.ko, "survival draw: double KO also replays the same rival (round=%d phase=%s p1ko=%s p2ko=%s reason=%s)" % [int(sd.round_number), str(sd.phase), str(sd.p1.ko), str(sd.p2.ko), str(sd.round_end_reason)])
	check(absf(float(sd.p1.health) - 1.0) < 0.01 and absf(float(sd.p1.meter) - 25.0) < 0.01, "survival draw: double KO replay leaves 1 HP and keeps meter 25 (hp %.1f meter %.1f)" % [float(sd.p1.health), float(sd.p1.meter)])
	_free_battle(sd)

	# ---- Time Attack draw: the replay is the same bout, so its fight time keeps counting.
	GameState.start_time_attack("kaito")
	var td = _battle("time_attack", "kaito", "reina", 0)
	_step_battle(td, 1.05)
	_disable_cpu(td)
	check(td.phase == "fight" and td.round_number == 1, "time attack draw: fight begins")
	var spent: float = float(td.round_time)
	td.p1.reset_round(630.0, 1)
	td.p2.reset_round(560.0, -1)
	td.p1.health = 30.0
	td.p2.health = td.p2.max_health * (td.p1.health / td.p1.max_health)
	td.timer_left = 0.5
	_step_battle(td, 0.65)
	check(td.round_winner < 0 and td.round_end_reason == "time", "time attack draw: equal health at time-up is a draw (winner=%d reason=%s)" % [int(td.round_winner), str(td.round_end_reason)])
	var time_at_draw: float = float(td.round_time)
	check(time_at_draw > spent + 0.3, "time attack draw: fight clock counts up to the draw (spent %.2f at draw %.2f)" % [spent, time_at_draw])
	_step_battle(td, 2.3)
	check(td.round_number == 1 and td.round_wins == [0, 0] and td.phase == "intro", "time attack draw: the same bout is replayed (round=%d phase=%s)" % [int(td.round_number), str(td.phase)])
	check(absf(float(td.round_time) - time_at_draw) < 0.01 and td.round_time > spent + 0.3, "time attack draw: replay keeps the drawn round's fight time (at draw %.2f after %.2f)" % [time_at_draw, float(td.round_time)])
	_free_battle(td)

	# ---- Survival carry into the next rival scene.
	GameState.start_survival("kaito")
	GameState.survival_wins = 2
	GameState.survival_score = 2150
	GameState.survival_carry_health = 70.0
	GameState.survival_carry_meter = 55.0
	GameState._apply_survival_rival()
	var sb2: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(sb2)
	sb2.set_process(false)
	check(str(sb2.p2.char_id) == "volt" and sb2.stage.stage_index == 2 and sb2.stage.ambient == "colosseum" and absf(float(sb2.ai.skill) - 0.51) < 0.001, "survival carry: rival 3 is Volt at the Colosseum with skill 0.51 (stage %d)" % int(sb2.stage.stage_index))
	check(absf(float(sb2.p1.health) - 95.0) < 0.01 and absf(float(sb2.p1.meter) - 55.0) < 0.01 and absf(float(sb2.hud.ghost1) - 95.0) < 0.01, "survival carry: health heals by 25 to 95 and meter stays 55 (hp %.1f meter %.1f ghost %.1f)" % [float(sb2.p1.health), float(sb2.p1.meter), float(sb2.hud.ghost1)])
	check(str(sb2.bout_label) == "SURVIVAL  ·  RIVAL 3" and str(sb2.hud.announce.get("text", "")) == "RIVAL 3" and str(sb2.hud.announce.get("sub", "")) == "VS VOLT", "survival carry: rival 3 labels (got '%s' / '%s')" % [str(sb2.hud.announce.get("text", "")), str(sb2.hud.announce.get("sub", ""))])
	_free_battle(sb2)

	# ---- Time Attack state, timing and records.
	GameState.start_time_attack("kaito")
	check(GameState.mode == "time_attack" and GameState.p1_char == "kaito" and GameState.p2_char == "reina" and GameState.stage_index == 0 and GameState.time_attack_index == 0 and absf(GameState.time_attack_total) < 0.001, "time attack: starts on bout 1 vs the first ladder rival")
	check(GameState.finish_time_attack_bout(12.5) and GameState.time_attack_index == 1 and GameState.p2_char == "titan" and GameState.stage_index == 1 and absf(GameState.time_attack_total - 12.5) < 0.001, "time attack: first bout adds time and sets up bout 2")
	check(GameState.finish_time_attack_bout(15.25) and GameState.time_attack_index == 2 and GameState.p2_char == "volt" and GameState.stage_index == 2, "time attack: second bout sets up bout 3 at the colosseum (stage %d)" % GameState.stage_index)
	check(not GameState.finish_time_attack_bout(9.75) and GameState.time_attack_index == 3 and absf(GameState.time_attack_total - 37.5) < 0.001, "time attack: third bout ends the run at 37.5s (total %.2f)" % GameState.time_attack_total)
	check(GameState.submit_time_attack_record() and absf(GameState.best_time_attack_time - 37.5) < 0.001, "time attack: first clear sets the best time")
	check(not GameState.submit_time_attack_record(), "time attack: the same time does not beat the record")
	GameState.start_time_attack("kaito")
	GameState.finish_time_attack_bout(10.0)
	GameState.finish_time_attack_bout(10.0)
	GameState.finish_time_attack_bout(10.0)
	check(GameState.submit_time_attack_record() and absf(GameState.best_time_attack_time - 30.0) < 0.001, "time attack: a faster run sets a new best time")
	GameState.start_time_attack("kaito")
	GameState.finish_time_attack_bout(20.0)
	GameState.finish_time_attack_bout(20.0)
	GameState.finish_time_attack_bout(20.0)
	check(not GameState.submit_time_attack_record() and absf(GameState.best_time_attack_time - 30.0) < 0.001, "time attack: a slower run keeps the best time")
	check(GameState.format_time(62.5) == "01:02.50" and GameState.format_time(0.0) == "00:00.00" and GameState.format_time(59.999) == "01:00.00", "time attack: time formatting")
	GameState.start_time_attack("kaito")
	GameState.abandon_time_attack_bout(3.25)
	check(absf(GameState.time_attack_total - 3.25) < 0.001 and GameState.time_attack_index == 0, "time attack: a failed bout adds its fight time and keeps the bout index (total %.2f)" % GameState.time_attack_total)

	# ---- Time Attack battle: first bout and failure overlay.
	GameState.start_time_attack("kaito")
	var tab = _battle("time_attack", "kaito", "reina", 0)
	check(tab.mode == "time_attack" and tab.p2_is_cpu and tab.ai != null and tab.p2.char_id == "reina" and int(tab.rounds_to_win) == 1, "time attack battle: first bout loads with the CPU AI and one round")
	check(absf(float(tab.ai.skill) - 0.55) < 0.001 and str(tab.bout_label) == "TIME ATTACK  ·  BOUT 1 / 3", "time attack battle: skill 0.55 and bout label (got '%s')" % str(tab.bout_label))
	check(str(tab.hud.announce.get("text", "")) == "BOUT 1" and str(tab.hud.announce.get("sub", "")) == "VS REINA  ·  ONE ROUND", "time attack battle: intro announces BOUT 1 vs REINA in one round (got '%s' / '%s')" % [str(tab.hud.announce.get("text", "")), str(tab.hud.announce.get("sub", ""))])
	_step_battle(tab, 1.05)
	_disable_cpu(tab)
	tab.p1.reset_round(630.0, 1)
	tab.p2.reset_round(560.0, -1)
	tab.p1.health = 4.0
	tab._clear_all_press()
	_step_battle(tab, 0.05)
	tab.p2.start_attack("hp")
	_step_battle(tab, 0.35)
	check(tab.round_winner == 1, "time attack battle: CPU KO ends the bout")
	_step_battle(tab, 3.8)
	check(tab.overlay_mode == "match_over" and str(tab.hud.overlay_title) == "TIME ATTACK FAILED", "time attack battle: failure overlay (title '%s')" % str(tab.hud.overlay_title))
	check(tab.menu_options_ids == ["play_again", "main_menu"] and str(tab.hud.overlay_options[0]) == "RETRY RUN", "time attack battle: RETRY RUN / MAIN MENU")
	check(str(tab.hud.overlay_score) == "TIME  " + GameState.format_time(GameState.time_attack_total) and float(GameState.time_attack_total) > 0.05, "time attack battle: failure score shows the real time including the lost bout (%s, total %.2f)" % [str(tab.hud.overlay_score), float(GameState.time_attack_total)])
	check(str(tab.hud.overlay_sub).contains("bout 1 of 3"), "time attack battle: overlay names the failed bout (%s)" % str(tab.hud.overlay_sub))
	_free_battle(tab)

	# ---- Records are saved and loaded from the records file.
	GameState.reset_records(true)
	GameState.best_survival_score = 4300
	GameState.best_survival_rivals = 5
	GameState.best_time_attack_time = 28.75
	GameState.save_records()
	check(FileAccess.file_exists("user://test_records.cfg"), "records: save writes the records file")
	GameState.reset_records(false)
	GameState.load_records()
	check(GameState.best_survival_score == 4300 and GameState.best_survival_rivals == 5 and absf(GameState.best_time_attack_time - 28.75) < 0.001, "records: load restores best scores and times")

	# Cleanup: remove the test file and restore the real records state.
	GameState.reset_records(true)
	GameState.records_path = real_records_path
	GameState.load_records()


func _test_p1_physical_keys() -> void:
	print("-- review fix: P1 movement keys use physical key positions")
	var b = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	check(b.phase == "fight", "physical keys: fight begins")
	b.p1.reset_round(520.0, 1)
	b.p2.reset_round(860.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	# AZERTY: the Q key sits at the US-A position, and the A key sits at the US-Q position.
	var az_q := InputEventKey.new()
	az_q.keycode = KEY_Q
	az_q.physical_keycode = KEY_A
	az_q.pressed = true
	var az_a := InputEventKey.new()
	az_a.keycode = KEY_A
	az_a.physical_keycode = KEY_Q
	az_a.pressed = true
	check(b._key_is(az_q, KEY_A), "_key_is matches the key at the physical A position (AZERTY Q)")
	check(not b._key_is(az_a, KEY_A), "_key_is does not also match the label A key when it sits at physical Q")
	check(not b._key_is(az_q, KEY_Q), "_key_is does not match the label Q of the physical A key")
	# AZERTY: the Z key sits at the US-W position, and the W key sits at the US-Z position.
	var az_z := InputEventKey.new()
	az_z.keycode = KEY_Z
	az_z.physical_keycode = KEY_W
	az_z.pressed = true
	var az_w := InputEventKey.new()
	az_w.keycode = KEY_W
	az_w.physical_keycode = KEY_Z
	az_w.pressed = true
	check(b._key_is(az_z, KEY_W), "_key_is matches the key at the physical W position (AZERTY Z)")
	check(not b._key_is(az_w, KEY_W), "_key_is does not also match the label W key when it sits at physical Z")
	# Jump press path: physical W buffers a jump, the key labelled W (at physical Z) does not.
	b._clear_all_press()
	b._unhandled_input(az_w)
	check(not b.press_buffers[0].has("jump"), "the key labelled W on AZERTY (physical Z) does not buffer a jump")
	b._unhandled_input(az_z)
	check(b.press_buffers[0].has("jump"), "the key at physical W on AZERTY (labelled Z) buffers a jump")
	b._clear_all_press()
	# Held keys: holding the physical A key (AZERTY Q) walks P1 back and counts as guard.
	var key_a_down := InputEventKey.new()
	key_a_down.keycode = KEY_Q
	key_a_down.physical_keycode = KEY_A
	key_a_down.pressed = true
	Input.parse_input_event(key_a_down)
	Input.flush_buffered_events()
	var held: Dictionary = b._read_held(0)
	check(bool(held.get("left", false)) and not bool(held.get("right", false)), "holding physical A is read as left")
	var x0: float = b.p1.x
	_step_battle(b, 0.3)
	check(b.p1.x < x0 - 20.0, "holding physical A walks P1 backward (x %.1f -> %.1f)" % [x0, b.p1.x])
	check(b.p1._back_held(), "holding physical A counts as holding back (guard direction)")
	var key_a_up := InputEventKey.new()
	key_a_up.keycode = KEY_Q
	key_a_up.physical_keycode = KEY_A
	key_a_up.pressed = false
	Input.parse_input_event(key_a_up)
	Input.flush_buffered_events()
	# The key labelled A on AZERTY (physical Q) must not be read as left.
	var label_a_down := InputEventKey.new()
	label_a_down.keycode = KEY_A
	label_a_down.physical_keycode = KEY_Q
	label_a_down.pressed = true
	Input.parse_input_event(label_a_down)
	Input.flush_buffered_events()
	held = b._read_held(0)
	check(not bool(held.get("left", false)), "the key labelled A on AZERTY (physical Q) is not read as left")
	var label_a_up := InputEventKey.new()
	label_a_up.keycode = KEY_A
	label_a_up.physical_keycode = KEY_Q
	label_a_up.pressed = false
	Input.parse_input_event(label_a_up)
	Input.flush_buffered_events()
	# A normal D key still walks P1 forward.
	var key_d_down := InputEventKey.new()
	key_d_down.keycode = KEY_D
	key_d_down.physical_keycode = KEY_D
	key_d_down.pressed = true
	Input.parse_input_event(key_d_down)
	Input.flush_buffered_events()
	var x1: float = b.p1.x
	_step_battle(b, 0.25)
	check(b.p1.x > x1 + 15.0, "holding D still walks P1 forward (x %.1f -> %.1f)" % [x1, b.p1.x])
	var key_d_up := InputEventKey.new()
	key_d_up.keycode = KEY_D
	key_d_up.physical_keycode = KEY_D
	key_d_up.pressed = false
	Input.parse_input_event(key_d_up)
	Input.flush_buffered_events()
	check(not Input.is_physical_key_pressed(KEY_A) and not Input.is_physical_key_pressed(KEY_D), "test keys are released after the physical key test")
	_free_battle(b)


func _test_dash_input() -> void:
	print("-- dash input: double-tap forward/back, air dash, buffer, no false dashes")
	_hold_key(KEY_D, false)
	_hold_key(KEY_A, false)
	_hold_key(KEY_S, false)
	_hold_key(KEY_W, false)
	_hold_key(KEY_LEFT, false)
	_hold_key(KEY_RIGHT, false)
	var b = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b)
	_step_until(b, func() -> bool: return b.phase == "fight", 5.0)
	check(b.phase == "fight", "dash input: the versus fight begins")
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(900.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	# Double-tap D: tap, release to neutral, tap again -> forward dash.
	var x0: float = b.p1.x
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, false)
	_step_battle(b, 2.0 / 60.0)
	check(b.p1.state != "dash", "dash input: one tap of D does not dash (state %s)" % b.p1.state)
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	check(b.p1.state == "dash" and b.p1.dash_dir == 1 and not b.p1.dash_air, "dash input: double-tapping D starts a forward dash (state %s)" % b.p1.state)
	_hold_key(KEY_D, false)
	_step_battle(b, 0.3)
	check(b.p1.state != "dash" and b.p1.grounded and b.p1.x > x0 + 80.0, "dash input: the forward dash moves P1 toward the opponent, then ends (x %.1f -> %.1f, state %s)" % [x0, b.p1.x, b.p1.state])
	# Holding D never dashes.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(900.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	var hold_dash := false
	_hold_key(KEY_D, true)
	for i in 40:
		b._process(1.0 / 60.0)
		if b.p1.state == "dash":
			hold_dash = true
	_hold_key(KEY_D, false)
	_step_battle(b, 0.05)
	check(not hold_dash and b.p1.state == "idle", "dash input: holding D for a long time never dashes (state %s)" % b.p1.state)
	# A slow second tap (longer than the window) does not dash.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(900.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, false)
	_step_battle(b, 0.4)
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, false)
	_step_battle(b, 0.05)
	check(b.p1.state == "idle" and b.p1.grounded, "dash input: a slow second tap does not dash (state %s)" % b.p1.state)
	# Walk forward then QCF + LP through the real key path: the special comes out, never a dash.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(900.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	_hold_key(KEY_D, true)
	_step_battle(b, 0.1)
	_hold_key(KEY_D, false)
	_hold_key(KEY_S, true)
	_step_battle(b, 5.0 / 60.0)
	_hold_key(KEY_D, true)
	_step_battle(b, 3.0 / 60.0)
	_hold_key(KEY_S, false)
	_step_battle(b, 3.0 / 60.0)
	b._press(0, "lp")
	b._process(1.0 / 60.0)
	var saw_dash: bool = b.p1.state == "dash"
	check(b.p1.state == "attack" and b.p1.attack_key == "special", "dash input: walk forward into QCF + LP gives the projectile special, not a dash (got %s/%s)" % [b.p1.attack_key, b.p1.state])
	for i in 8:
		b._process(1.0 / 60.0)
		if b.p1.state == "dash":
			saw_dash = true
	_hold_key(KEY_D, false)
	check(not saw_dash, "dash input: no dash comes out after the walk-forward special")
	_step_battle(b, 0.6)
	# The fireball may have hit the idle dummy and started a short hitstop; drop it so the
	# next key presses are read on the very next frames.
	b.hitstop = 0.0
	b.shake = 0.0
	b._clear_projectiles()
	# Double-tap A: back dash away from the opponent.
	b.p1.reset_round(520.0, 1)
	b.p2.reset_round(900.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	var bx0: float = b.p1.x
	_hold_key(KEY_A, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_A, false)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_A, true)
	_step_battle(b, 2.0 / 60.0)
	check(b.p1.state == "dash" and b.p1.dash_dir == -1 and not b.p1.dash_air, "dash input: double-tapping A starts a back dash (state %s)" % b.p1.state)
	_hold_key(KEY_A, false)
	_step_battle(b, 0.3)
	check(b.p1.x < bx0 - 50.0 and b.p1.state == "idle", "dash input: the back dash moves P1 away from the opponent, then ends (x %.1f -> %.1f)" % [bx0, b.p1.x])
	# A double tap during a grounded attack is buffered and dashes when the attack ends.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(1000.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	b.p1.start_attack("lp")
	_step_battle(b, 0.05)
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, false)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, false)
	check(b.p1.state == "attack" and b.p1.attack_key == "lp", "dash input: a double tap during an attack is held in the buffer (state %s)" % b.p1.state)
	var buffered_dash := false
	for i in 30:
		b._process(1.0 / 60.0)
		if b.p1.state == "dash":
			buffered_dash = true
			break
	check(buffered_dash, "dash input: the buffered dash comes out when the attack recovers")
	_step_battle(b, 0.3)
	# Air dash: double-tap D after a jump; a second double tap in the same jump does nothing.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(1000.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	b._press(0, "jump")
	_step_battle(b, 0.12)
	check(b.p1.state == "jump" and not b.p1.grounded and not b.p1.air_dash_used, "dash input: P1 is in a jump with its air dash available")
	var jx0: float = b.p1.x
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, false)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	check(b.p1.state == "dash" and b.p1.dash_air and b.p1.dash_dir == 1 and not b.p1.grounded, "dash input: double-tapping D in the air starts the air dash (state %s)" % b.p1.state)
	_hold_key(KEY_D, false)
	_step_battle(b, 0.15)
	check(b.p1.state == "jump" and not b.p1.grounded and b.p1.air_dash_used and b.p1.x > jx0 + 60.0, "dash input: the air dash moves P1 sideways, then the jump continues (state %s, x %.1f -> %.1f)" % [b.p1.state, jx0, b.p1.x])
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, false)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, true)
	var dashed_again := false
	var landed_at := -1
	for i in 80:
		b._process(1.0 / 60.0)
		if b.p1.state == "dash":
			dashed_again = true
		if landed_at < 0 and b.p1.grounded and b.p1.state in ["land", "idle", "walk_f", "walk_b"]:
			landed_at = i
			for k in 12:
				b._process(1.0 / 60.0)
				if b.p1.state == "dash":
					dashed_again = true
			break
	_hold_key(KEY_D, false)
	check(landed_at >= 0, "dash input: P1 lands after the air dash")
	check(not dashed_again, "dash input: a second double tap in the same jump does not dash again, and nothing dashes after landing")
	_step_battle(b, 0.1)
	check(b.p1.grounded and b.p1.state in ["idle", "walk_f", "walk_b", "crouch"], "dash input: P1 is back on the ground (state %s)" % b.p1.state)
	# A new jump resets the air dash: double-tapping A in it air dashes left.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(1000.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	b._press(0, "jump")
	_step_battle(b, 0.1)
	check(b.p1.state == "jump" and not b.p1.air_dash_used, "dash input: a new jump resets the air dash")
	_hold_key(KEY_A, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_A, false)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_A, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_A, false)
	check(b.p1.state == "dash" and b.p1.dash_air and b.p1.dash_dir == -1, "dash input: double-tapping A in the new jump air dashes left (state %s)" % b.p1.state)
	_step_battle(b, 1.0)
	check(b.p1.grounded, "dash input: P1 lands after the left air dash (state %s)" % b.p1.state)
	# The jump key may stay held through the air dash: it is not part of the neutral gap.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(1000.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	_hold_key(KEY_W, true)
	_step_battle(b, 4.0 / 60.0)
	check(b.p1.state == "jump" and not b.p1.grounded, "dash input: holding W jumps (state %s)" % b.p1.state)
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, false)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_D, true)
	_step_battle(b, 2.0 / 60.0)
	check(b.p1.state == "dash" and b.p1.dash_air and b.p1.dash_dir == 1, "dash input: an air dash works while the jump key is still held (state %s)" % b.p1.state)
	_hold_key(KEY_D, false)
	_hold_key(KEY_W, false)
	_step_battle(b, 0.9)
	check(b.p1.grounded, "dash input: P1 lands after the held-jump air dash (state %s)" % b.p1.state)
	# Player 2 (arrow keys) can dash too: double-tap RIGHT is a back dash to the right.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(900.0, -1)
	b._clear_all_press()
	_step_battle(b, 0.05)
	var p2x0: float = b.p2.x
	_hold_key(KEY_RIGHT, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_RIGHT, false)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_RIGHT, true)
	_step_battle(b, 2.0 / 60.0)
	_hold_key(KEY_RIGHT, false)
	check(b.p2.state == "dash" and b.p2.dash_dir == 1 and not b.p2.dash_air, "dash input: P2 double-tapping RIGHT starts a back dash (state %s)" % b.p2.state)
	_step_battle(b, 0.3)
	check(b.p2.x > p2x0 + 40.0, "dash input: P2's dash moves P2 to the right (x %.1f -> %.1f)" % [p2x0, b.p2.x])
	_hold_key(KEY_D, false)
	_hold_key(KEY_A, false)
	_hold_key(KEY_S, false)
	_hold_key(KEY_W, false)
	_hold_key(KEY_LEFT, false)
	_hold_key(KEY_RIGHT, false)
	b._clear_all_press()
	_free_battle(b)


func _test_ai_wall_safety() -> void:
	print("-- review fix: AI wall safety uses the fighter's push width")
	# Titan's push_w is 46, so the wall clamp holds it at x=196 on the left and x=1084 on the right.
	var titan := _make_fighter(0, "titan", 196.0, 1, 320.0)
	var foe := _make_fighter(1, "kaito", 320.0, -1, 196.0)
	var ai := AIController.new()
	ai.setup(titan, foe, 0.6, 7)
	ai.decision_cd = 100.0
	ai.move_dir = -1
	ai.move_timer = 1.0
	var left_inp: Dictionary = ai.update(1.0 / 60.0)
	check(not bool(left_inp.get("left", false)), "Titan at the left wall stops holding left into the wall")
	check(not bool(left_inp.get("right", false)), "Titan at the left wall does not walk right instead")
	titan.reset_match(640.0, 1)
	foe.reset_match(500.0, -1)
	ai.decision_cd = 100.0
	ai.move_dir = -1
	ai.move_timer = 1.0
	left_inp = ai.update(1.0 / 60.0)
	check(bool(left_inp.get("left", false)), "Titan in mid-stage still holds left when the AI wants to walk left")
	titan.reset_match(1084.0, -1)
	foe.reset_match(900.0, 1)
	ai.decision_cd = 100.0
	ai.move_dir = 1
	ai.move_timer = 1.0
	var right_inp: Dictionary = ai.update(1.0 / 60.0)
	check(not bool(right_inp.get("right", false)), "Titan at the right wall stops holding right into the wall")
	# Kaito's old threshold must keep working (push_w 34, clamped at x=184 on the left).
	var kaito := _make_fighter(0, "kaito", 184.0, 1, 320.0)
	var foe2 := _make_fighter(1, "volt", 320.0, -1, 184.0)
	var ai2 := AIController.new()
	ai2.setup(kaito, foe2, 0.6, 7)
	ai2.decision_cd = 100.0
	ai2.move_dir = -1
	ai2.move_timer = 1.0
	var k_inp: Dictionary = ai2.update(1.0 / 60.0)
	check(not bool(k_inp.get("left", false)), "Kaito at the left wall still stops holding left into the wall")
	titan.queue_free()
	foe.queue_free()
	kaito.queue_free()
	foe2.queue_free()


func _test_ai_corner_detection() -> void:
	print("-- review fix: AI corner detection")
	var me := _make_fighter(0, "kaito", 190.0, 1, 300.0)
	var foe := _make_fighter(1, "volt", 300.0, -1, 190.0)
	var ai := AIController.new()
	# Seeded behavior: pressed against the left wall, the AI jumps out toward the foe.
	ai.setup(me, foe, 1.0, 5)
	var left_jump := false
	var left_dir_ok := false
	for i in 900:
		me.x = 190.0
		foe.x = 300.0
		var inp: Dictionary = ai.update(1.0 / 60.0)
		if bool(inp.get("jump", false)):
			left_jump = true
			left_dir_ok = bool(inp.get("right", false)) and not bool(inp.get("left", false))
			break
	check(left_jump and left_dir_ok, "seeded AI jumps out of the left corner toward the foe (jump=%s dir=%s)" % [left_jump, left_dir_ok])
	# Seeded behavior: pressed against the right wall, the AI jumps out toward the foe.
	ai.setup(me, foe, 1.0, 6)
	var right_jump := false
	var right_dir_ok := false
	for i in 900:
		me.x = 1090.0
		foe.x = 980.0
		var inp_r: Dictionary = ai.update(1.0 / 60.0)
		if bool(inp_r.get("jump", false)):
			right_jump = true
			right_dir_ok = bool(inp_r.get("left", false)) and not bool(inp_r.get("right", false))
			break
	check(right_jump and right_dir_ok, "seeded AI jumps out of the right corner toward the foe (jump=%s dir=%s)" % [right_jump, right_dir_ok])
	# With the foe between the AI and the wall, the AI is not cornered and does not corner-jump.
	ai.setup(me, foe, 1.0, 9)
	var false_jump := false
	for i in 900:
		me.x = 200.0
		foe.x = 180.0
		var inp_f: Dictionary = ai.update(1.0 / 60.0)
		if bool(inp_f.get("jump", false)):
			false_jump = true
			break
	check(not false_jump, "AI with the foe between itself and the left wall does not corner-jump")
	# Direct corner checks for all four wall sides.
	me.x = 200.0
	foe.x = 400.0
	check(ai._is_cornered(), "AI near the left wall with the foe to its right is cornered")
	me.x = 200.0
	foe.x = 180.0
	check(not ai._is_cornered(), "AI near the left wall with the foe on the wall side is not cornered")
	me.x = 1080.0
	foe.x = 880.0
	check(ai._is_cornered(), "AI near the right wall with the foe to its left is cornered")
	me.x = 1080.0
	foe.x = 1100.0
	check(not ai._is_cornered(), "AI near the right wall with the foe on the wall side is not cornered")
	me.x = 640.0
	foe.x = 700.0
	check(not ai._is_cornered(), "AI in the middle of the stage is not cornered")
	me.queue_free()
	foe.queue_free()


func _test_ai_dash() -> void:
	print("-- ai: dash to close distance and retreat")
	# The fighter's dash distance helper matches the real grounded dashes.
	var k := _make_fighter(0, "kaito", 400.0, 1, 800.0)
	var guess_f: float = k.ground_dash_distance(1)
	var guess_b: float = k.ground_dash_distance(-1)
	_frame(k, {"dash": 1})
	_sim(k, 0.4, {})
	var real_f: float = k.x - 400.0
	var mid_x: float = k.x
	_frame(k, {"dash": -1})
	_sim(k, 0.4, {})
	var real_b: float = mid_x - k.x
	# A whole last tick can add up to one more frame of travel on top of the nominal distance.
	check(real_f >= guess_f and real_f < guess_f * 1.12, "ai dash: ground_dash_distance matches a real forward dash (%.1f vs %.1f)" % [guess_f, real_f])
	check(real_b >= guess_b and real_b < guess_b * 1.12, "ai dash: ground_dash_distance matches a real back dash (%.1f vs %.1f)" % [guess_b, real_b])
	k.queue_free()

	var me := _make_fighter(0, "kaito", 300.0, 1, 800.0)
	var foe := _make_fighter(1, "volt", 800.0, -1, 300.0)
	var ai := AIController.new()

	# Long range: the CPU sometimes forward-dashes toward the foe; low skill does it less.
	var hi := _ai_dash_watch(ai, me, foe, 0.9, 100, 16, 600)
	var lo := _ai_dash_watch(ai, me, foe, 0.1, 100, 16, 600)
	check(hi.toward > 0 and hi.away == 0 and hi.other == 0, "ai dash: at long range the CPU forward-dashes toward the foe only (toward=%d away=%d other=%d)" % [hi.toward, hi.away, hi.other])
	check(hi.mixed == 0, "ai dash: every dash input is sent alone, with no move, jump or attack buttons")
	check(hi.min_gap >= int(AIController.DASH_COOLDOWN * 60.0) - 1, "ai dash: two CPU dashes are at least DASH_COOLDOWN apart (%d ticks)" % hi.min_gap)
	check(lo.toward > 0 and lo.toward < hi.toward, "ai dash: a low-skill CPU forward-dashes less than a high-skill CPU (%d vs %d in the same time)" % [lo.toward, hi.toward])

	# Mid range: the CPU forward-dashes across a real gap, not from short range.
	me.x = 500.0
	foe.x = 800.0
	me.facing = 1
	var mid_gap := _ai_dash_watch(ai, me, foe, 0.9, 300, 16, 600)
	check(mid_gap.toward > 0 and mid_gap.other == 0, "ai dash: at mid range with a real gap the CPU forward-dashes toward the foe (toward=%d away=%d)" % [mid_gap.toward, mid_gap.away])
	check(mid_gap.away > 0, "ai dash: at mid range the CPU also back-dashes to retreat (away=%d)" % mid_gap.away)
	me.x = 700.0
	foe.x = 890.0
	me.facing = 1
	var mid_short := _ai_dash_watch(ai, me, foe, 0.9, 300, 16, 600)
	check(mid_short.toward == 0, "ai dash: the CPU does not forward-dash when the gap is already short (toward=%d)" % mid_short.toward)

	# Close range: the occasional back-off (the attack roll fails) can be a back dash away from the foe.
	me.x = 500.0
	foe.x = 620.0
	me.facing = 1
	var close_r := _ai_dash_watch(ai, me, foe, 0.3, 500, 40, 600, {"attack_cd": 0.0})
	check(close_r.away > 0 and close_r.toward == 0 and close_r.other == 0, "ai dash: at close range the CPU sometimes back-dashes away from the foe (away=%d toward=%d)" % [close_r.away, close_r.toward])
	check(close_r.mixed == 0, "ai dash: a back dash input is sent alone")
	me.x = 780.0
	foe.x = 660.0
	me.facing = -1
	var close_l := _ai_dash_watch(ai, me, foe, 0.3, 500, 40, 600, {"attack_cd": 0.0})
	check(close_l.away > 0 and close_l.toward == 0 and close_l.other == 0, "ai dash: with the foe on the left the CPU back-dashes to the right (away=%d toward=%d)" % [close_l.away, close_l.toward])

	# The wall behind stops the retreat: no back dash when the whole dash does not fit.
	me.x = 260.0
	foe.x = 380.0
	me.facing = 1
	check(not ai._has_back_room(1) and ai._has_back_room(-1), "ai dash: back room is false near the left wall and true toward the open stage")
	var wall_l := _ai_dash_watch(ai, me, foe, 0.3, 500, 40, 600, {"attack_cd": 0.0})
	check(wall_l.away == 0 and wall_l.toward == 0 and wall_l.other == 0, "ai dash: the CPU never back-dashes into the left wall (dashes=%d)" % (wall_l.away + wall_l.toward + wall_l.other))
	me.x = 1020.0
	foe.x = 900.0
	me.facing = -1
	check(not ai._has_back_room(-1) and ai._has_back_room(1), "ai dash: back room is false near the right wall and true toward the open stage")
	var wall_r := _ai_dash_watch(ai, me, foe, 0.3, 500, 40, 600, {"attack_cd": 0.0})
	check(wall_r.away == 0 and wall_r.toward == 0 and wall_r.other == 0, "ai dash: the CPU never back-dashes into the right wall (dashes=%d)" % (wall_r.away + wall_r.toward + wall_r.other))

	# No dash into a seen attack: it guards instead.
	me.x = 500.0
	foe.x = 610.0
	me.facing = 1
	var threat_dashes := 0
	var threat_guards := 0
	for s in 16:
		ai.setup(me, foe, 0.9, 700 + s)
		for i in 300:
			me.state = "idle"
			me.attack = {}
			foe.state = "attack"
			foe.attack = GameData.get_attack("lp").duplicate(true)
			foe.state_time = 0.0
			foe.attack_connected = false
			var tinp: Dictionary = ai.update(1.0 / 60.0)
			if int(tinp.get("dash", 0)) != 0:
				threat_dashes += 1
			if bool(tinp.get("left", false)):
				threat_guards += 1
	check(threat_dashes == 0, "ai dash: the CPU never dashes while an attack threatens it (dashes=%d)" % threat_dashes)
	check(threat_guards > 0, "ai dash: the threatened CPU still holds back to guard (guard ticks=%d)" % threat_guards)

	# An incoming projectile is a threat too: no dash while it is in range.
	me.x = 500.0
	foe.x = 800.0
	me.facing = 1
	var bat := BattleStub.new()
	var shot := ProjectileStub.new()
	shot.owner_fighter = foe
	shot.dir = -1
	shot.position = Vector2(650.0, 400.0)
	bat.projectiles.append(shot)
	var old_battle = me.battle
	me.battle = bat
	var shot_dashes := 0
	var shot_guards := 0
	for s in 16:
		ai.setup(me, foe, 0.9, 900 + s)
		for i in 300:
			me.state = "idle"
			me.attack = {}
			foe.state = "idle"
			foe.attack = {}
			shot.position.x = 650.0
			var pinp: Dictionary = ai.update(1.0 / 60.0)
			if int(pinp.get("dash", 0)) != 0:
				shot_dashes += 1
			if bool(pinp.get("left", false)):
				shot_guards += 1
	me.battle = old_battle
	check(shot_dashes == 0, "ai dash: the CPU never dashes while a projectile is incoming (dashes=%d)" % shot_dashes)
	check(shot_guards > 0, "ai dash: the CPU holds back to guard against an incoming projectile (guard ticks=%d)" % shot_guards)

	# No dash from a state that cannot dash (attack, air, landing, hit).
	foe.state = "idle"
	foe.attack = {}
	var non_free_dashes := 0
	for st in ["attack", "land", "hit", "block", "knockdown"]:
		ai.setup(me, foe, 1.0, 11)
		for i in 90:
			me.state = st
			me.grounded = true
			ai.decision_cd = 0.0
			ai.move_timer = 0.0
			if int(ai.update(1.0 / 60.0).get("dash", 0)) != 0:
				non_free_dashes += 1
	ai.setup(me, foe, 1.0, 11)
	for i in 90:
		me.state = "jump"
		me.grounded = false
		ai.decision_cd = 0.0
		ai.move_timer = 0.0
		if int(ai.update(1.0 / 60.0).get("dash", 0)) != 0:
			non_free_dashes += 1
	me.state = "idle"
	me.grounded = true
	check(non_free_dashes == 0, "ai dash: the CPU asks for no dash while attacking, in the air or in a recovery state (dashes=%d)" % non_free_dashes)

	# Live arcade round: the CPU forward-dashes to close the gap and back-dashes to retreat.
	GameState.set_arcade_difficulty("normal")
	var b = _battle("arcade", "kaito", "volt", 0)
	_step_battle(b, 1.05)
	check(b.phase == "fight" and b.ai != null, "ai dash: arcade battle reaches the fight with the CPU")
	var fwd_n := 0
	var back_n := 0
	var fwd_closed := 0
	var back_opened := 0
	var dash_wrong := 0
	var dash_air := 0
	var prev_state := ""
	var dash_from := 0.0
	var last_dash_toward := false
	for i in 4800:
		# Keep the idle player standing so the round lasts long enough to watch the CPU.
		b.p1.health = b.p1.max_health
		b._process(1.0 / 60.0)
		if b.phase != "fight":
			break
		if b.p2.state == "dash" and prev_state != "dash":
			var toward := 1 if b.p1.x >= b.p2.x else -1
			dash_from = absf(float(b.p1.x) - float(b.p2.x))
			last_dash_toward = int(b.p2.dash_dir) == toward
			if b.p2.dash_air:
				dash_air += 1
			elif last_dash_toward:
				fwd_n += 1
			elif int(b.p2.dash_dir) == -toward:
				back_n += 1
			else:
				dash_wrong += 1
		elif b.p2.state != "dash" and prev_state == "dash":
			var gap := absf(float(b.p1.x) - float(b.p2.x))
			if last_dash_toward and gap < dash_from - 40.0:
				fwd_closed += 1
			elif not last_dash_toward and gap > dash_from + 40.0:
				back_opened += 1
		prev_state = b.p2.state
	check(fwd_n > 0 and fwd_closed > 0, "ai dash: in a live arcade round the CPU forward-dashes and closes the gap (%d dashes, %d closed)" % [fwd_n, fwd_closed])
	check(back_n > 0 and back_opened > 0, "ai dash: in a live arcade round the CPU back-dashes and opens the gap (%d dashes, %d opened)" % [back_n, back_opened])
	check(dash_air == 0 and dash_wrong == 0, "ai dash: the CPU uses only toward/away ground dashes (air=%d wrong=%d)" % [dash_air, dash_wrong])
	_free_battle(b)
	me.queue_free()
	foe.queue_free()


func _test_menu_physical_keys() -> void:
	print("-- review fix: menu and character select keys use physical key positions")
	# Synthetic AZERTY keys: keycode is the printed label, physical_keycode is the US position.
	var az_q := _key_event(KEY_Q, KEY_A, true)  # key at the physical A position
	var az_a := _key_event(KEY_A, KEY_Q, true)  # key labelled A, at the physical Q position
	var az_z := _key_event(KEY_Z, KEY_W, true)  # key at the physical W position
	var az_w := _key_event(KEY_W, KEY_Z, true)  # key labelled W, at the physical Z position
	# ---- Main menu: W / S move the cursor, F confirms, ESC closes help.
	GameState.mode = "arcade"
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	check(menu._key_is(az_z, KEY_W), "menu: the key at the physical W position (AZERTY Z) matches W")
	check(not menu._key_is(az_w, KEY_W), "menu: the key labelled W on AZERTY (physical Z) does not match W")
	check(not menu._key_is(az_z, KEY_Z), "menu: the physical W key does not also match its Z label")
	check(menu.index == 0, "menu: cursor starts on ARCADE")
	menu._unhandled_input(az_w)
	check(menu.index == 0, "menu: the key labelled W on AZERTY does not move the cursor (index=%d)" % menu.index)
	menu._unhandled_input(az_z)
	check(menu.index == MainMenuScript.OPTIONS.size() - 1, "menu: the key at the physical W position moves up and wraps to QUIT (index=%d)" % menu.index)
	menu._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(menu.index == 0, "menu: S still moves down and wraps to ARCADE (index=%d)" % menu.index)
	check(MainMenuScript.OPTIONS.size() == 8 and str(MainMenuScript.OPTIONS[3]["id"]) == "survival" and str(MainMenuScript.OPTIONS[4]["id"]) == "time_attack" and str(MainMenuScript.OPTIONS[6]["id"]) == "settings" and str(MainMenuScript.OPTIONS[7]["id"]) == "quit", "menu: lists Survival and Time Attack before HOW TO PLAY, SETTINGS and QUIT")
	# Move to HOW TO PLAY (ARCADE, VERSUS, TRAINING, SURVIVAL, TIME ATTACK, HOW TO PLAY).
	menu.index = 0
	for i in 5:
		menu._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(menu.index == 5, "menu: five S presses reach HOW TO PLAY (index=%d)" % menu.index)
	# Pin the cursor on HOW TO PLAY so a failure above cannot confirm a mode and change scene.
	menu.index = 5
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(menu.showing_help and not menu.leaving, "menu: F opens the controls help without leaving the menu")
	menu.help_delay = 0.0
	menu._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(not menu.showing_help and not menu.leaving, "menu: ESC closes the controls help")
	# SETTINGS opens the options panel without starting a mode; ESC closes it.
	menu.index = 6
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(menu.showing_settings and menu.settings_index == 0 and not menu.leaving, "menu: F opens SETTINGS without leaving the menu")
	menu.settings_delay = 0.0
	menu._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(not menu.showing_settings and not menu.leaving, "menu: ESC closes SETTINGS")
	# Arcade difficulty select: ARCADE opens it on the current difficulty, BACK closes it.
	GameState.set_arcade_difficulty("normal")
	menu.index = 0
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(menu.submenu == "arcade_diff" and menu.sub_index == GameState.arcade_difficulty_index() and not menu.leaving, "menu: ARCADE opens the difficulty select on the current difficulty (submenu=%s index=%d)" % [str(menu.submenu), menu.sub_index])
	check(menu._choice_list().size() == 4 and str(menu._choice_list()[0]["label"]) == "EASY" and str(menu._choice_list()[2]["label"]) == "HARD" and str(menu._choice_list()[3]["id"]) == "back", "menu: difficulty select lists EASY, NORMAL, HARD and BACK")
	menu.sub_delay = 0.0
	var sub_start: int = menu.sub_index
	menu._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(menu.sub_index == posmod(sub_start + 1, 4), "menu: S moves down the difficulty select (%d -> %d)" % [sub_start, menu.sub_index])
	menu._unhandled_input(_key_event(KEY_W, KEY_W, true))
	check(menu.sub_index == sub_start, "menu: W moves back up the difficulty select")
	menu.sub_index = 3
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(menu.submenu == "" and not menu.leaving and menu.index == 0, "menu: BACK closes the difficulty select without leaving the menu")
	# Gamepad on the difficulty select.
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	menu.sub_delay = 0.0
	menu.sub_index = 0
	menu._unhandled_input(_joy_button(JOY_BUTTON_DPAD_DOWN, true))
	check(menu.sub_index == 1, "menu: gamepad D-pad down moves the difficulty select")
	menu._unhandled_input(_joy_button(JOY_BUTTON_B, true))
	check(menu.submenu == "" and not menu.leaving, "menu: gamepad B closes the difficulty select")
	# Versus select: 2 players local or VS CPU on any difficulty.
	GameState.set_versus_cpu_difficulty("normal")
	menu.index = 1
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(menu.submenu == "versus_type" and menu.sub_index == 0 and not menu.leaving, "menu: VERSUS opens the opponent select")
	check(menu._choice_list().size() == 5 and str(menu._choice_list()[0]["id"]) == "local" and str(menu._choice_list()[1]["id"]) == "cpu_easy" and str(menu._choice_list()[3]["id"]) == "cpu_hard" and str(menu._choice_list()[4]["id"]) == "back", "menu: versus select lists local, three VS CPU difficulties and BACK")
	menu.sub_delay = 0.0
	var move_hover := InputEventMouseMotion.new()
	move_hover.position = menu._choice_rect(2).get_center()
	menu._unhandled_input(move_hover)
	check(menu.sub_index == 2, "menu: mouse hover selects a versus choice (index=%d)" % menu.sub_index)
	menu._unhandled_input(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	check(menu.submenu == "" and not menu.leaving and menu.index == 1, "menu: right-click closes the versus select")
	# Analog stick moves the open submenu, not the hidden main list.
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	menu.sub_delay = 0.0
	menu.sub_index = 0
	menu.stick_dir = 0
	menu.p1_pad = 0
	var stick := InputEventJoypadMotion.new()
	stick.device = 0
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = 1.0
	Input.parse_input_event(stick)
	Input.flush_buffered_events()
	menu._poll_stick()
	check(menu.submenu == "versus_type" and menu.sub_index == 1 and menu.index == 1, "menu: gamepad stick down moves the open versus select and not the hidden main list (sub=%d main=%d)" % [menu.sub_index, menu.index])
	menu.stick_dir = 0
	stick.axis_value = -1.0
	Input.parse_input_event(stick)
	Input.flush_buffered_events()
	menu._poll_stick()
	check(menu.sub_index == 0, "menu: gamepad stick up moves the versus select back (sub=%d)" % menu.sub_index)
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	Input.flush_buffered_events()
	menu._poll_stick()
	menu.p1_pad = -1
	menu.stick_dir = 0
	menu._close_sub()
	menu.queue_free()
	# ---- Character select: P1 uses physical WASD, F lock, G unlock, versus P2 uses arrows + J/K.
	GameState.start_versus("kaito", "volt", 0)
	var sel: Node = load("res://scenes/character_select.tscn").instantiate()
	add_child(sel)
	check(sel.mode == "versus" and sel.phase == "pick" and sel.p1_cursor == 0 and sel.p2_cursor == 3, "select: versus pick phase starts on Kaito and Volt (p1=%d p2=%d)" % [sel.p1_cursor, sel.p2_cursor])
	check(sel._key_is(az_q, KEY_A), "select: the key at the physical A position (AZERTY Q) matches A")
	check(not sel._key_is(az_a, KEY_A), "select: the key labelled A on AZERTY (physical Q) does not match A")
	check(not sel._key_is(az_q, KEY_Q), "select: the physical A key does not also match its Q label")
	check(sel._key_is(az_z, KEY_W) and not sel._key_is(az_w, KEY_W), "select: W matches the physical W position only (AZERTY Z, not the label W key)")
	sel._unhandled_input(az_a)
	check(sel.p1_cursor == 0 and sel.p2_cursor == 3, "select: the key labelled A on AZERTY moves neither cursor (p1=%d p2=%d)" % [sel.p1_cursor, sel.p2_cursor])
	sel._unhandled_input(az_q)
	check(sel.p1_cursor == 1, "select: the key at the physical A position moves the P1 cursor left (p1=%d, want 1)" % sel.p1_cursor)
	sel._unhandled_input(az_w)
	check(sel.p1_cursor == 1, "select: the key labelled W on AZERTY does not move the P1 cursor (p1=%d)" % sel.p1_cursor)
	sel._unhandled_input(az_z)
	check(sel.p1_cursor == 3, "select: the key at the physical W position moves the P1 cursor up (p1=%d, want 3)" % sel.p1_cursor)
	sel._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(sel.p1_cursor == 1, "select: S still moves the P1 cursor down (p1=%d, want 1)" % sel.p1_cursor)
	sel._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(sel.p1_locked and sel.phase == "pick", "select: F locks P1 on the highlighted card")
	sel._unhandled_input(_key_event(KEY_G, KEY_G, true))
	check(not sel.p1_locked, "select: G unlocks P1 before the match starts")
	# A synthetic event without a physical key falls back to the key label.
	sel._unhandled_input(_key_event(KEY_F, 0, true))
	check(sel.p1_locked, "select: an event without a physical key falls back to its label (F locks P1)")
	sel._unhandled_input(_key_event(KEY_G, 0, true))
	check(not sel.p1_locked, "select: an event without a physical key falls back to its label (G unlocks P1)")
	# Lock both players to reach the stage pick.
	sel._unhandled_input(_key_event(KEY_F, KEY_F, true))
	sel._unhandled_input(_key_event(KEY_J, KEY_J, true))
	check(sel.phase == "stage" and sel.p1_locked and sel.p2_locked, "select: locking both players enters the stage pick (phase=%s)" % str(sel.phase))
	var s0: int = sel.stage_cursor
	sel._unhandled_input(az_a)
	check(sel.stage_cursor == s0, "select stage: the key labelled A on AZERTY does not change the stage (cursor=%d)" % sel.stage_cursor)
	sel._unhandled_input(az_q)
	check(sel.stage_cursor == posmod(s0 - 1, GameData.STAGES.size()), "select stage: the key at the physical A position moves the stage cursor left (%d -> %d)" % [s0, sel.stage_cursor])
	var s1: int = sel.stage_cursor
	sel._unhandled_input(_key_event(KEY_D, KEY_D, true))
	check(sel.stage_cursor == posmod(s1 + 1, GameData.STAGES.size()), "select stage: D still moves the stage cursor right (%d -> %d)" % [s1, sel.stage_cursor])
	check(not sel.leaving, "select: stage navigation does not leave the scene")
	sel.queue_free()


func _mouse_button(button: int, pressed: bool) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	return ev


func _joy_button(button: int, pressed: bool) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = pressed
	return ev


func _make_intro() -> Node:
	var n: Node = load("res://scenes/intro_cutscene.tscn").instantiate()
	add_child(n)
	n.set_process(false)
	n.navigate_on_finish = false
	return n


func _test_stages() -> void:
	print("-- stages: third arena data, assets, select layout and battle load")
	check(GameData.STAGES.size() == 3, "stages: three arenas are listed (got %d)" % GameData.STAGES.size())
	var ids: Array = []
	var ambients: Array = []
	var tracks: Array = []
	for st in GameData.STAGES:
		ids.append(str(st.get("id", "")))
		ambients.append(str(st.get("ambient", "")))
		var bg_path := str(st.get("background", ""))
		var mus := str(st.get("music", ""))
		tracks.append(mus)
		check(bg_path.begins_with("res://assets/backgrounds/") and ResourceLoader.exists(bg_path), "stages: %s background exists (%s)" % [str(st.get("id", "")), bg_path])
		check(mus != "" and ResourceLoader.exists("res://assets/audio/music/%s.ogg" % mus), "stages: %s music track exists (%s)" % [str(st.get("id", "")), mus])
	check(ids == ["harbor", "temple", "colosseum"], "stages: ids are harbor, temple and colosseum (got %s)" % str(ids))
	check(ambients == ["harbor", "temple", "colosseum"], "stages: each arena has its own ambient drawer (%s)" % str(ambients))
	check(tracks == ["harbor", "temple", "colosseum"], "stages: each arena has its own music track (%s)" % str(tracks))
	var col_track: AudioStream = load("res://assets/audio/music/colosseum.ogg")
	check(col_track is AudioStreamOggVorbis and col_track.get_length() >= 30.0, "stages: colosseum has its own full-length battle theme (%.1f s)" % (col_track.get_length() if col_track != null else 0.0))
	var col := GameData.get_stage(2)
	check(str(col.get("name", "")) == "ASTRAL COLOSSEUM" and str(col.get("ambient", "")) == "colosseum", "stages: third arena is the Astral Colosseum")
	check(str(GameData.get_stage(3).get("id", "")) == "harbor" and str(GameData.get_stage(-1).get("id", "")) == "colosseum", "stages: stage lookup wraps around")
	# The colosseum stage loads its artwork and its ambient particle set.
	var cstage := Stage.new()
	add_child(cstage)
	cstage.setup(2)
	check(cstage.bg != null and cstage.ambient == "colosseum", "stages: colosseum stage loads its artwork and ambient mode")
	check(cstage.motes.size() >= 36 and cstage.petals.is_empty(), "stages: colosseum uses rising motes and no petals (%d motes)" % cstage.motes.size())
	var y0: float = float((cstage.motes[0] as Dictionary).y)
	cstage.update_particles(0.5)
	check(float((cstage.motes[0] as Dictionary).y) < y0, "stages: colosseum motes drift upward (%.1f -> %.1f)" % [y0, float((cstage.motes[0] as Dictionary).y)])
	cstage.queue_free()
	# A real battle on the third arena.
	var b = _battle("versus", "kaito", "volt", 2)
	check(b.stage.stage_index == 2 and b.stage.bg != null and b.stage.ambient == "colosseum", "stages: versus battle loads the colosseum stage")
	check(AudioDirector.current_music == "colosseum", "stages: versus battle at the colosseum plays its own theme (playing %s)" % AudioDirector.current_music)
	_free_battle(b)
	# Arena select: three cards fit inside the panel, do not overlap and cycle through all arenas.
	GameState.start_versus("kaito", "volt", 0)
	var sel: Node = load("res://scenes/character_select.tscn").instantiate()
	add_child(sel)
	sel.set_process(false)
	sel.phase = "stage"
	sel.stage_cursor = 2
	check(sel._stage_at(sel._stage_rect(2).get_center()) == 2, "stages: clicking the third arena card selects the colosseum")
	for i in GameData.STAGES.size():
		var r: Rect2 = sel._stage_rect(i)
		check(r.position.x >= 140.0 and r.end.x <= 1140.0 and r.position.y >= 240.0 and r.end.y <= 646.0, "stages: arena card %d fits inside the arena panel (%s)" % [i + 1, str(r)])
		if i > 0:
			check(sel._stage_rect(i - 1).end.x < r.position.x, "stages: arena card %d does not overlap card %d" % [i + 1, i])
	sel._move_stage(1)
	check(sel.stage_cursor == 0, "stages: moving right from the third arena wraps to the first (got %d)" % sel.stage_cursor)
	sel._move_stage(-1)
	check(sel.stage_cursor == 2 and sel._stage_at(sel._stage_rect(2).get_center()) == 2, "stages: moving left from the first arena wraps back to the colosseum")
	sel.queue_free()
	# Arcade: the third and final bout is fought in the Colosseum.
	GameState.start_arcade("kaito")
	GameState.next_bout()
	GameState.next_bout()
	check(GameState.arcade_index == 2 and GameState.stage_index == 2 and str(GameState.current_bout_label()) == "FINAL BOUT · COLOSSEUM", "stages: arcade final bout is fought in the Colosseum (stage %d, label '%s')" % [GameState.stage_index, str(GameState.current_bout_label())])
	# Survival rival 3 fights in the third arena. Set the rival directly instead of calling
	# advance_survival(), so no score is submitted and nothing is written to the user records file.
	GameState.start_survival("kaito")
	GameState.survival_wins = 2
	GameState._apply_survival_rival()
	check(GameState.survival_wins == 2 and GameState.p2_char == "volt" and GameState.stage_index == 2, "stages: survival rival 3 fights in the colosseum (stage %d)" % GameState.stage_index)
	GameState.start_versus("kaito", "volt", 0)


func _test_settings() -> void:
	print("-- settings: saved options, audio buses, fullscreen, screen shake, intro skip")
	# The test settings file is isolated from the real user file at the top of _run.
	GameState.reset_settings(true)
	AudioDirector.apply_volume_settings()
	check(not FileAccess.file_exists("user://test_settings.cfg"), "settings: reset removes the test settings file")
	check(is_equal_approx(GameState.music_volume, 1.0) and is_equal_approx(GameState.sfx_volume, 1.0), "settings: music and sound volumes default to 100%%")
	check(not GameState.fullscreen and GameState.screen_shake and GameState.skip_intro_on_later and not GameState.intro_seen, "settings: fullscreen off, screen shake on, skip intro on, intro not seen by default")
	check(GameState.settings_path == "user://test_settings.cfg", "settings: settings live in the user folder (path %s)" % GameState.settings_path)
	# Audio buses: Music and SFX scale separately; 100% keeps 0 dB, 0% mutes.
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	check(mi >= 0 and si >= 0 and mi != si and AudioServer.get_bus_send(mi) == "Master" and AudioServer.get_bus_send(si) == "Master", "settings: Music and SFX buses exist and feed Master")
	check(AudioDirector._music.bus == "Music" and AudioDirector._music_out.bus == "Music" and AudioDirector._sfx_pool[0].bus == "SFX", "settings: music players use the Music bus and sound players use the SFX bus")
	check(is_zero_approx(AudioServer.get_bus_volume_db(mi)) and not AudioServer.is_bus_mute(mi), "settings: 100%% music volume is 0 dB and unmuted")
	GameState.set_music_volume(0.5)
	check(absf(AudioServer.get_bus_volume_db(mi) - linear_to_db(0.5)) < 0.01 and absf(GameState.music_volume - 0.5) < 0.001, "settings: 50%% music volume sets the Music bus to %.2f dB" % linear_to_db(0.5))
	check(is_zero_approx(AudioServer.get_bus_volume_db(si)), "settings: changing music volume leaves the sound bus alone")
	GameState.set_sfx_volume(0.25)
	check(absf(AudioServer.get_bus_volume_db(si) - linear_to_db(0.25)) < 0.01 and absf(GameState.sfx_volume - 0.25) < 0.001, "settings: 25%% sound volume sets the SFX bus to %.2f dB" % linear_to_db(0.25))
	GameState.set_sfx_volume(0.0)
	check(AudioServer.is_bus_mute(si) and not AudioServer.is_bus_mute(mi), "settings: 0%% sound volume mutes only the SFX bus")
	GameState.set_sfx_volume(1.0)
	check(not AudioServer.is_bus_mute(si) and is_zero_approx(AudioServer.get_bus_volume_db(si)), "settings: 100%% sound volume unmutes the SFX bus at 0 dB")
	GameState.set_music_volume(1.6)
	check(is_equal_approx(GameState.music_volume, 1.0), "settings: volume above 100%% is clamped")
	# Everything saves at once to the settings file and loads back.
	check(FileAccess.file_exists("user://test_settings.cfg"), "settings: changing a value writes the settings file")
	GameState.set_music_volume(0.4)
	GameState.set_sfx_volume(0.7)
	GameState.set_fullscreen(true)
	GameState.set_screen_shake(false)
	GameState.set_skip_intro_on_later(false)
	var cfg := ConfigFile.new()
	check(cfg.load("user://test_settings.cfg") == OK, "settings: the settings file is a readable config file")
	check(absf(float(cfg.get_value("settings", "music_volume", -1.0)) - 0.4) < 0.001 and absf(float(cfg.get_value("settings", "sfx_volume", -1.0)) - 0.7) < 0.001, "settings: music 40%% and sound 70%% are written to the file")
	check(bool(cfg.get_value("settings", "fullscreen", false)) and not bool(cfg.get_value("settings", "screen_shake", true)) and not bool(cfg.get_value("settings", "skip_intro_on_later", true)), "settings: fullscreen, screen shake and intro skip are written to the file")
	GameState.reset_settings(false)
	GameState.load_settings()
	check(absf(GameState.music_volume - 0.4) < 0.001 and absf(GameState.sfx_volume - 0.7) < 0.001, "settings: load restores both volumes")
	check(GameState.fullscreen and not GameState.screen_shake and not GameState.skip_intro_on_later and not GameState.intro_seen, "settings: load restores the switches")
	AudioDirector.apply_volume_settings()
	check(absf(AudioServer.get_bus_volume_db(mi) - linear_to_db(0.4)) < 0.01 and absf(AudioServer.get_bus_volume_db(si) - linear_to_db(0.7)) < 0.01, "settings: applying loaded volumes updates both buses")
	# Screen shake: the switch stops new shake and re-centres the arena at once.
	GameState.reset_settings(false)
	AudioDirector.apply_volume_settings()
	var b = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b)
	GameState.set_screen_shake(false)
	b.add_shake(12.0)
	check(is_zero_approx(float(b.shake)), "settings: screen shake off ignores new shake")
	b.shake = 8.0
	b.world.position = Vector2(6.0, -4.0)
	b._update_shake(1.0 / 60.0)
	check(is_zero_approx(float(b.shake)) and b.world.position == Vector2.ZERO, "settings: screen shake off clears any shake and re-centres the arena")
	GameState.set_screen_shake(true)
	b.add_shake(12.0)
	b._update_shake(1.0 / 60.0)
	check(float(b.shake) > 0.0 and b.world.position.length() > 0.0, "settings: screen shake on shakes the arena again (pos %s)" % str(b.world.position))
	_free_battle(b)
	# Intro skip: the story still plays the first time; later launches can skip it.
	GameState.reset_settings(false)
	GameState.skip_intro_on_later = true
	GameState.intro_seen = false
	check(not GameState.should_skip_intro(), "settings: the story intro still plays before it has been seen")
	var first := _make_intro()
	check(first.mode == "open" and not first.finished and first.page == 0, "settings: first launch plays the story intro")
	first.queue_free()
	GameState.skip_intro_on_later = false
	GameState.intro_seen = true
	check(not GameState.should_skip_intro(), "settings: with the skip option off the intro plays on every launch")
	GameState.skip_intro_on_later = true
	check(GameState.should_skip_intro(), "settings: with the skip option on a seen intro is skipped on later launches")
	AudioDirector.play_music("menu", true, 0.0)
	var test_scene: Node = get_tree().current_scene
	var skipped: Node = load("res://scenes/intro_cutscene.tscn").instantiate()
	add_child(skipped)
	skipped.navigate_on_finish = false
	check(skipped.finished and skipped.mode == "skipped", "settings: later launch skips the cutscene at once (mode=%s)" % str(skipped.mode))
	check(AudioDirector.current_music == "menu", "settings: a skipped intro does not start the intro theme")
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().current_scene == test_scene, "settings: a skipped intro preview does not change the current scene")
	skipped.queue_free()
	# Finishing the intro for real marks it as seen and saves the file.
	GameState.intro_seen = false
	GameState.save_settings()
	GameState.mark_intro_seen()
	check(GameState.intro_seen, "settings: finishing the intro marks it as seen")
	GameState.reset_settings(false)
	GameState.load_settings()
	check(GameState.intro_seen, "settings: intro seen is saved to the settings file")
	# A preview that does not navigate does not mark the intro seen.
	GameState.intro_seen = false
	GameState.save_settings()
	var solo := _make_intro()
	solo._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(solo.finished and not GameState.intro_seen, "settings: a preview cutscene that does not go to the menu leaves intro seen off")
	solo.queue_free()
	# Settings panel in the main menu.
	GameState.reset_settings(true)
	AudioDirector.apply_volume_settings()
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	menu.index = MainMenuScript.OPTIONS.size() - 2
	check(str(MainMenuScript.OPTIONS[menu.index]["id"]) == "settings", "settings ui: SETTINGS is the option before QUIT")
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(menu.showing_settings and menu.settings_index == 0 and not menu.leaving and menu.submenu == "", "settings ui: confirming SETTINGS opens the panel on MUSIC VOLUME")
	check(menu.SETTING_ROWS.size() == 6 and str(menu.SETTING_ROWS[0]["id"]) == "music_volume" and str(menu.SETTING_ROWS[1]["id"]) == "sfx_volume" and str(menu.SETTING_ROWS[2]["id"]) == "fullscreen" and str(menu.SETTING_ROWS[3]["id"]) == "screen_shake" and str(menu.SETTING_ROWS[4]["id"]) == "skip_intro_on_later" and str(menu.SETTING_ROWS[5]["id"]) == "back", "settings ui: lists music, sound, fullscreen, screen shake, intro skip and back")
	check(menu._setting_value("music_volume") == "100%" and menu._setting_value("sfx_volume") == "100%", "settings ui: both volume rows show 100%%")
	menu.settings_delay = 0.0
	menu._unhandled_input(_key_event(KEY_A, KEY_A, true))
	check(absf(GameState.music_volume - 0.9) < 0.001 and menu._setting_value("music_volume") == "90%", "settings ui: A steps music volume down to 90%% (got %.2f)" % GameState.music_volume)
	menu._unhandled_input(_key_event(KEY_A, KEY_A, true))
	check(absf(GameState.music_volume - 0.8) < 0.001 and menu._setting_value("music_volume") == "80%", "settings ui: A steps music volume down to 80%% (got %.2f)" % GameState.music_volume)
	menu._unhandled_input(_key_event(KEY_D, KEY_D, true))
	check(absf(GameState.music_volume - 0.9) < 0.001 and menu._setting_value("music_volume") == "90%", "settings ui: D steps music volume back up to 90%% (got %.2f)" % GameState.music_volume)
	check(absf(AudioServer.get_bus_volume_db(mi) - linear_to_db(0.9)) < 0.01, "settings ui: changing the slider updates the Music bus at once")
	menu._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(menu.settings_index == 1, "settings ui: S moves to SOUND VOLUME")
	menu._unhandled_input(_key_event(KEY_LEFT, KEY_LEFT, true))
	check(absf(GameState.sfx_volume - 0.9) < 0.001 and menu._setting_value("sfx_volume") == "90%", "settings ui: LEFT arrow steps sound volume to 90%%")
	menu._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(menu.settings_index == 2 and menu._setting_value("fullscreen") == "OFF", "settings ui: fullscreen starts OFF in the panel")
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(GameState.fullscreen and menu._setting_value("fullscreen") == "ON", "settings ui: confirming FULLSCREEN turns it ON")
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(not GameState.fullscreen and menu._setting_value("fullscreen") == "OFF", "settings ui: confirming again turns FULLSCREEN back OFF")
	menu._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(menu.settings_index == 3 and menu._setting_value("screen_shake") == "ON", "settings ui: SCREEN SHAKE starts ON")
	menu._unhandled_input(_key_event(KEY_A, KEY_A, true))
	check(not GameState.screen_shake and menu._setting_value("screen_shake") == "OFF", "settings ui: A turns SCREEN SHAKE OFF")
	menu._unhandled_input(_key_event(KEY_D, KEY_D, true))
	check(GameState.screen_shake and menu._setting_value("screen_shake") == "ON", "settings ui: D turns SCREEN SHAKE ON")
	menu._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(menu.settings_index == 4 and menu._setting_value("skip_intro_on_later") == "ON", "settings ui: SKIP INTRO ON LATER LAUNCHES starts ON")
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(not GameState.skip_intro_on_later and menu._setting_value("skip_intro_on_later") == "OFF", "settings ui: confirming turns SKIP INTRO OFF")
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(GameState.skip_intro_on_later, "settings ui: confirming again turns SKIP INTRO ON")
	var saved := ConfigFile.new()
	saved.load("user://test_settings.cfg")
	check(absf(float(saved.get_value("settings", "music_volume", -1.0)) - 0.9) < 0.001 and absf(float(saved.get_value("settings", "sfx_volume", -1.0)) - 0.9) < 0.001 and bool(saved.get_value("settings", "screen_shake", false)) and bool(saved.get_value("settings", "skip_intro_on_later", false)), "settings ui: panel changes are saved at once to the user settings file")
	# Mouse: hover selects, a click on the bar sets the volume, a click on a switch toggles it.
	var bar: Rect2 = menu._setting_bar_rect(menu._setting_rect(0))
	var hover := InputEventMouseMotion.new()
	hover.position = bar.position + Vector2(bar.size.x * 0.3, bar.size.y * 0.5)
	menu._unhandled_input(hover)
	check(menu.settings_index == 0, "settings ui: hovering the music row selects it")
	var mb := _mouse_button(MOUSE_BUTTON_LEFT, true)
	mb.position = bar.position + Vector2(bar.size.x * 0.3, bar.size.y * 0.5)
	menu._unhandled_input(mb)
	check(absf(GameState.music_volume - 0.3) < 0.001 and menu._setting_value("music_volume") == "30%", "settings ui: clicking the music bar at 30%% sets music volume to 30%% (got %.2f)" % GameState.music_volume)
	mb = _mouse_button(MOUSE_BUTTON_LEFT, true)
	mb.position = menu._setting_rect(4).get_center()
	menu._unhandled_input(mb)
	check(menu.settings_index == 4 and not GameState.skip_intro_on_later, "settings ui: clicking the skip intro row selects and toggles it")
	mb = _mouse_button(MOUSE_BUTTON_LEFT, true)
	mb.position = menu._setting_rect(4).get_center()
	menu._unhandled_input(mb)
	check(GameState.skip_intro_on_later, "settings ui: a second click toggles skip intro back on")
	# A click on the label side of a 100% volume row does not wrap it to 0%.
	GameState.set_music_volume(1.0)
	mb = _mouse_button(MOUSE_BUTTON_LEFT, true)
	mb.position = menu._setting_rect(0).position + Vector2(120.0, 21.0)
	menu._unhandled_input(mb)
	check(absf(GameState.music_volume - 1.0) < 0.001 and not AudioServer.is_bus_mute(mi), "settings ui: clicking the music label at 100%% keeps music at 100%%")
	# ENTER on a volume row steps up 10% and stops at 100% (no sudden mute).
	menu.settings_index = 0
	GameState.set_music_volume(0.9)
	menu._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	check(absf(GameState.music_volume - 1.0) < 0.001 and not AudioServer.is_bus_mute(mi), "settings ui: ENTER on a 90%% volume row raises music to 100%%")
	menu._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	check(absf(GameState.music_volume - 1.0) < 0.001 and not AudioServer.is_bus_mute(mi), "settings ui: ENTER at 100%% keeps music at 100%% instead of muting")
	# Gamepad: D-pad and the left stick change the value, D-pad moves, B closes.
	GameState.set_music_volume(0.0)
	menu._unhandled_input(_joy_button(JOY_BUTTON_DPAD_RIGHT, true))
	check(absf(GameState.music_volume - 0.1) < 0.001, "settings ui: gamepad D-pad right raises music volume to 10%%")
	menu.stick_x_dir = 0
	menu.p1_pad = 0
	var stick_x := InputEventJoypadMotion.new()
	stick_x.device = 0
	stick_x.axis = JOY_AXIS_LEFT_X
	stick_x.axis_value = 1.0
	Input.parse_input_event(stick_x)
	Input.flush_buffered_events()
	menu._poll_stick()
	check(absf(GameState.music_volume - 0.2) < 0.001, "settings ui: gamepad stick right raises music volume to 20%% (got %.2f)" % GameState.music_volume)
	stick_x.axis_value = 0.0
	Input.parse_input_event(stick_x)
	Input.flush_buffered_events()
	menu._poll_stick()
	menu.p1_pad = -1
	menu.stick_x_dir = 0
	menu.stick_dir = 0
	for i in 5:
		menu._unhandled_input(_joy_button(JOY_BUTTON_DPAD_DOWN, true))
	check(menu.settings_index == 5, "settings ui: gamepad D-pad down reaches BACK (index=%d)" % menu.settings_index)
	menu._unhandled_input(_joy_button(JOY_BUTTON_B, true))
	check(not menu.showing_settings and not menu.leaving, "settings ui: gamepad B closes the settings panel")
	# Reopen and close with the BACK row, ESC and right-click; the cursor stays on SETTINGS.
	var idx_before: int = menu.index
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	menu.settings_delay = 0.0
	for i in 5:
		menu._unhandled_input(_key_event(KEY_S, KEY_S, true))
	check(menu.settings_index == 5, "settings ui: five S presses reach BACK (index=%d)" % menu.settings_index)
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	check(not menu.showing_settings and menu.index == idx_before and not menu.leaving, "settings ui: confirming BACK closes the panel and keeps the cursor on SETTINGS")
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	menu.settings_delay = 0.0
	menu._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(not menu.showing_settings and not menu.leaving, "settings ui: ESC closes the settings panel")
	menu._unhandled_input(_key_event(KEY_F, KEY_F, true))
	menu.settings_delay = 0.0
	menu._unhandled_input(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	check(not menu.showing_settings and not menu.leaving, "settings ui: right-click closes the settings panel")
	menu.queue_free()
	# Leave the isolated test settings at the defaults for the tests that follow.
	GameState.reset_settings(true)
	AudioDirector.apply_volume_settings()


func _test_intro_cutscene() -> void:
	print("-- story intro cutscene")
	var intro_track_path := "res://assets/audio/music/%s.ogg" % IntroScript.MUSIC_TRACK
	var intro_track: AudioStream = load(intro_track_path) if ResourceLoader.exists(intro_track_path) else null
	check(IntroScript.MUSIC_TRACK == "intro" and intro_track is AudioStreamOggVorbis, "intro: the cutscene has its own intro.ogg theme")
	check(intro_track != null and intro_track.get_length() >= 30.5, "intro: the intro theme covers the full cutscene (%.1f s)" % (intro_track.get_length() if intro_track != null else 0.0))
	var intro := _make_intro()
	check(AudioDirector.current_music == IntroScript.MUSIC_TRACK, "intro: the cutscene plays its own theme (playing %s)" % AudioDirector.current_music)
	var intro_stream: AudioStream = AudioDirector._music.stream
	check(intro_stream is AudioStreamOggVorbis and intro_stream.resource_path == intro_track_path and not (intro_stream as AudioStreamOggVorbis).loop, "intro: the cutscene theme plays once, without looping")
	var menu_probe: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu_probe)
	check(AudioDirector.current_music == "menu" and AudioDirector._music_out.playing and AudioDirector._music_out.stream == intro_stream, "intro: the main menu fades the intro theme out while its own theme fades in")
	menu_probe.free()
	# Use a fresh cutscene so the intro song is the active track during its own outro.
	intro.queue_free()
	intro = _make_intro()
	var stages_use_other_music := true
	for st in GameData.STAGES:
		if str((st as Dictionary).get("music", "")) == IntroScript.MUSIC_TRACK:
			stages_use_other_music = false
	check(stages_use_other_music, "intro: gameplay stages use their own music, not the intro theme")
	var pages: Array = IntroScript.PAGES
	check(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/intro_cutscene.tscn", "intro: the project boots into the story cutscene")
	check(pages.size() == 5, "intro: the story has five pages")
	var pages_ok := true
	for pg in pages:
		if not (pg.get("image") is Texture2D) or str(pg.get("kicker", "")) == "" or str(pg.get("title", "")) == "" or str(pg.get("text", "")) == "":
			pages_ok = false
	check(pages_ok, "intro: every page has a still image, a kicker, a title and story text")
	var story := ""
	for pg in pages:
		story += str(pg["text"]) + " "
	var low := story.to_lower()
	check(low.contains("eons ago") and low.contains("gods") and low.contains("warlords") and low.contains("scroll"), "intro: the story tells how ancient gods and warlords forged the scroll eons ago")
	check(low.contains("tournament") and low.contains("world"), "intro: the scroll foretells a tournament that calls fighters from around the world")
	check(low.contains("timelines") and low.contains("dimensions"), "intro: fighters come from other timelines and dimensions")
	check(low.contains("challenge") and low.contains("join their ranks"), "intro: the gods seek a perfect fighter to challenge them and join their ranks")
	# The scroll rolls up into view, then pages advance by themselves.
	var dt := 1.0 / 60.0
	var elapsed := 0.0
	check(intro.mode == "open" and intro.page == 0, "intro: the cutscene opens with the scroll rising into view")
	for i in 21:
		intro._process(dt)
		elapsed += dt
	check(intro.mode == "open" and intro.page == 0, "intro: page 1 waits for the opening roll to finish (mode=%s)" % intro.mode)
	for i in 90:
		intro._process(dt)
		elapsed += dt
	check(intro.mode == "hold" and intro.page == 0, "intro: the first page holds after the scroll opens (mode=%s)" % intro.mode)
	var saw_roll := false
	for i in 600:
		intro._process(dt)
		elapsed += dt
		if intro.mode == "roll":
			saw_roll = true
		if intro.page == 1 and intro.mode == "hold":
			break
	check(saw_roll and intro.page == 1, "intro: page 1 rolls up to reveal page 2")
	var outro_started := false
	for i in 3600:
		intro._process(dt)
		elapsed += dt
		if intro.mode == "outro" and not outro_started:
			outro_started = true
			check(AudioDirector.current_music == "" and AudioDirector._music.stream == intro_stream, "intro: the intro music starts fading out before the main menu opens (playing %s)" % AudioDirector.current_music)
		if intro.finished:
			break
	check(outro_started and intro.finished and intro.page == pages.size() - 1, "intro: the cutscene fades out on its last page (page %d)" % intro.page)
	check(elapsed > 20.0 and elapsed < 45.0, "intro: the full cutscene is short, about half a minute (%.1f s)" % elapsed)
	intro.queue_free()
	# Per-page skip: ENTER, SPACE, a left click and gamepad A advance exactly one page.
	var page_skip := _make_intro()
	check(page_skip.mode == "open" and page_skip.page == 0 and not page_skip.finished, "intro: page 1 opens before the page-skip checks")
	check(page_skip._hint_text().contains("NEXT PAGE") and page_skip._hint_text().contains("SKIP ALL"), "intro: the hint shows both next-page and skip-all controls (%s)" % page_skip._hint_text())
	var page_controls := ["ENTER", "SPACE", "left click", "gamepad A"]
	for ci in page_controls.size():
		if ci == 0:
			page_skip._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
		elif ci == 1:
			page_skip._unhandled_input(_key_event(KEY_SPACE, KEY_SPACE, true))
		elif ci == 2:
			page_skip._unhandled_input(_mouse_button(MOUSE_BUTTON_LEFT, true))
		else:
			page_skip._unhandled_input(_joy_button(JOY_BUTTON_A, true))
		if ci == 0:
			check(page_skip.mode == "hold" and page_skip.page == 1 and not page_skip.finished, "intro: next-page input during the opening roll lands on page 2")
			check(AudioDirector.current_music == IntroScript.MUSIC_TRACK and AudioDirector._music.playing, "intro: skipping a page keeps the intro theme playing")
		check(page_skip.page == ci + 1 and page_skip.mode == "hold" and not page_skip.finished, "intro: %s skips only the current page (page=%d mode=%s)" % [page_controls[ci], page_skip.page, page_skip.mode])
		check(is_zero_approx(page_skip.phase_t) and page_skip.page_age >= IntroScript.TEXT_DELAY + IntroScript.TEXT_FADE - 0.0001, "intro: %s lands on a fully readable hold page (phase=%.2f age=%.2f)" % [page_controls[ci], page_skip.phase_t, page_skip.page_age])
	check(page_skip.page == pages.size() - 1 and page_skip.mode == "hold" and not page_skip.finished, "intro: page skips reach the last page without finishing early")
	check(page_skip._hint_text().contains("CONTINUE") and page_skip._hint_text().contains("SKIP ALL"), "intro: the last-page hint offers CONTINUE and SKIP ALL (%s)" % page_skip._hint_text())
	page_skip._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	check(page_skip.finished, "intro: ENTER on the last page continues to the main menu at once")
	page_skip.queue_free()
	# Next page during a roll settles on the incoming page instead of jumping two pages.
	var roll_skip := _make_intro()
	for i in 600:
		roll_skip._process(dt)
		if roll_skip.mode == "roll":
			break
	check(roll_skip.mode == "roll" and roll_skip.page == 0, "intro: page 1 starts rolling toward page 2")
	roll_skip._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	check(roll_skip.page == 1 and roll_skip.mode == "hold" and not roll_skip.finished, "intro: next-page during a roll settles on the incoming page (page=%d mode=%s)" % [roll_skip.page, roll_skip.mode])
	roll_skip.queue_free()
	# Next-page input during the outro finishes at once.
	var outro_skip := _make_intro()
	for k in 4:
		outro_skip._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, true))
	check(outro_skip.page == pages.size() - 1 and outro_skip.mode == "hold" and not outro_skip.finished, "intro: four next-page presses land on page 5")
	for i in 420:
		outro_skip._process(dt)
		if outro_skip.mode == "outro":
			break
	check(outro_skip.mode == "outro" and not outro_skip.finished, "intro: the last page reaches its outro after the hold timer")
	outro_skip._unhandled_input(_key_event(KEY_SPACE, KEY_SPACE, true))
	check(outro_skip.finished, "intro: next-page input during the outro finishes at once")
	outro_skip.queue_free()
	# Skip-all controls exit at once from the opening, any page and a roll.
	var escape_skip := _make_intro()
	escape_skip._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, true))
	check(escape_skip.finished and escape_skip.page == 0, "intro: ESC skips the whole cutscene at once from the opening page")
	escape_skip.queue_free()
	var right_skip := _make_intro()
	right_skip._unhandled_input(_mouse_button(MOUSE_BUTTON_LEFT, true))
	right_skip._unhandled_input(_mouse_button(MOUSE_BUTTON_LEFT, true))
	check(right_skip.page == 2 and right_skip.mode == "hold" and not right_skip.finished, "intro: two page skips move to page 3 before the skip-all check")
	right_skip._unhandled_input(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	check(right_skip.finished, "intro: a right-click skips the whole cutscene from any page")
	right_skip.queue_free()
	var pad_b_skip := _make_intro()
	pad_b_skip._unhandled_input(_joy_button(JOY_BUTTON_A, true))
	pad_b_skip._unhandled_input(_joy_button(JOY_BUTTON_A, true))
	pad_b_skip._unhandled_input(_joy_button(JOY_BUTTON_A, true))
	check(pad_b_skip.page == 3 and not pad_b_skip.finished, "intro: three gamepad A presses move to page 4 before the skip-all check")
	pad_b_skip._unhandled_input(_joy_button(JOY_BUTTON_B, true))
	check(pad_b_skip.finished, "intro: gamepad B skips the whole cutscene at once")
	pad_b_skip.queue_free()
	var pad_start_skip := _make_intro()
	pad_start_skip._unhandled_input(_joy_button(JOY_BUTTON_A, true))
	for i in 600:
		pad_start_skip._process(dt)
		if pad_start_skip.mode == "roll":
			break
	check(pad_start_skip.mode == "roll" and pad_start_skip.page == 1, "intro: page 2 starts rolling toward page 3 before the skip-all check")
	pad_start_skip._unhandled_input(_joy_button(JOY_BUTTON_START, true))
	check(pad_start_skip.finished, "intro: gamepad Start skips the whole cutscene even during a roll")
	pad_start_skip.queue_free()
	# Physical key positions only; releases, echo and other keys do nothing.
	var guard := _make_intro()
	guard._unhandled_input(_key_event(KEY_ENTER, KEY_A, true))
	guard._unhandled_input(_key_event(KEY_ESCAPE, KEY_A, true))
	guard._unhandled_input(_key_event(KEY_ENTER, KEY_ENTER, false))
	guard._unhandled_input(_key_event(KEY_SPACE, KEY_SPACE, false))
	guard._unhandled_input(_key_event(KEY_ESCAPE, KEY_ESCAPE, false))
	var echo_ev := _key_event(KEY_ENTER, KEY_ENTER, true)
	echo_ev.echo = true
	guard._unhandled_input(echo_ev)
	guard._unhandled_input(_key_event(KEY_A, KEY_A, true))
	guard._unhandled_input(_mouse_button(MOUSE_BUTTON_LEFT, false))
	guard._unhandled_input(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	guard._unhandled_input(_joy_button(JOY_BUTTON_A, false))
	guard._unhandled_input(_joy_button(JOY_BUTTON_B, false))
	guard._unhandled_input(_joy_button(JOY_BUTTON_START, false))
	check(not guard.finished and guard.page == 0 and guard.mode == "open", "intro: wrong key positions, releases, key echo and other inputs do not skip")
	guard._unhandled_input(_key_event(KEY_A, KEY_ENTER, true))
	check(not guard.finished and guard.page == 1 and guard.mode == "hold", "intro: the key at the physical ENTER position skips a page (label A on AZERTY)")
	guard._unhandled_input(_key_event(KEY_A, KEY_ESCAPE, true))
	check(guard.finished, "intro: the key at the physical ESC position skips the whole cutscene (label A on AZERTY)")
	guard.queue_free()
	# Outside of tests, finishing goes to the main menu.
	var nav_check: Node = load("res://scenes/intro_cutscene.tscn").instantiate()
	check(IntroScript.MENU_SCENE == "res://scenes/main_menu.tscn" and nav_check.navigate_on_finish, "intro: finishing the cutscene goes to the main menu")
	nav_check.free()


func _test_full_meter_aura() -> void:
	print("-- full-meter aura")
	var b = _battle("versus", "kaito", "volt", 0)
	_disable_cpu(b)
	_step_battle(b, 1.05)
	check(b.phase == "fight", "aura: fight begins")
	# Two layers: an additive rear flame crown behind the body and a front layer over it.
	check(b.p1.aura.z_index < b.p1.visual.z_index and b.p1.aura_front.z_index > b.p1.visual.z_index, "aura: rear layer draws behind the fighter and front layer draws over it")
	var back_mat = b.p1.aura.material
	var front_mat = b.p1.aura_front.material
	check(back_mat is CanvasItemMaterial and front_mat is CanvasItemMaterial and back_mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD and front_mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "aura: both layers use additive blending so the stage shows through")
	# Aura colours are data-driven: per-character keys with effect-colour fallback.
	var kc: Array = GameData.aura_colors(GameData.get_char("kaito"))
	var vc: Array = GameData.aura_colors(GameData.get_char("volt"))
	check(kc[0] == b.p1.aura.aura_color and kc[1] == b.p1.aura.aura_color2, "aura: Kaito's glow uses his aura colours from the character data")
	check(vc[0] == b.p2.aura.aura_color, "aura: Volt's glow uses his own aura colour")
	check(kc[0] != vc[0], "aura: each character has a distinct aura colour (kaito %s, volt %s)" % [str(kc[0]), str(vc[0])])
	var fb: Array = GameData.aura_colors({"effect": Color("112233"), "effect2": Color("445566")})
	check(fb[0] == Color("112233") and fb[1] == Color("445566"), "aura: a character without aura colours reuses the effect colours")
	var custom: Array = GameData.aura_colors({"effect": Color("112233"), "effect2": Color("445566"), "aura_color": Color("00ff00"), "aura_color2": Color("aabbcc")})
	check(custom[0] == Color("00ff00") and custom[1] == Color("aabbcc"), "aura: aura_color / aura_color2 keys override the effect colours")
	# Neither fighter has meter: no aura, base damage.
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.meter = 0.0
	b.p2.meter = 0.0
	b._clear_all_press()
	_step_battle(b, 0.3)
	check(not b.p1.has_aura() and not b.p2.has_aura(), "aura: no aura with an empty meter")
	check(not b.p1.aura.visible and not b.p2.aura.visible, "aura: the glow is hidden with an empty meter")
	check(not b.p1.aura_front.visible and not b.p2.aura_front.visible, "aura: the front layer is hidden too with an empty meter")
	check(is_equal_approx(b.p1.aura_attack_mult(), 1.0) and is_equal_approx(b.p1.aura_defense_mult(), 1.0), "aura: no boost with an empty meter")
	var hp0: float = b.p2.health
	b._press(0, "lp")
	var hit0 := _step_until(b, func() -> bool: return b.p2.health < hp0 - 0.001, 1.0)
	check(hit0 and absf((hp0 - b.p2.health) - 5.0) < 0.01, "aura: LP deals 5.0 with no aura (dealt %.3f)" % (hp0 - b.p2.health))
	# P1 keeps a full meter: aura on, attack boost, bar stays full.
	_step_battle(b, 1.0)
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.meter = 100.0
	b.p2.meter = 0.0
	b.p1.health = b.p1.max_health
	b.p2.health = b.p2.max_health
	b._clear_all_press()
	_step_battle(b, 0.35)
	check(b.p1.has_aura() and not b.p2.has_aura(), "aura: a full meter turns the aura on (p1=%s p2=%s)" % [str(b.p1.has_aura()), str(b.p2.has_aura())])
	check(b.p1.aura.visible and b.p1.aura.intensity > 0.99, "aura: the glow fades in when the meter is full (intensity %.2f)" % b.p1.aura.intensity)
	check(b.p1.aura_front.visible and b.p1.aura_front.intensity > 0.99, "aura: the front layer fades in over the body with the full meter (intensity %.2f)" % b.p1.aura_front.intensity)
	check(not b.p2.aura.visible, "aura: the fighter without a full meter does not glow")
	check(absf(b.p1.meter - 100.0) < 0.001, "aura: the full meter does not deplete (meter=%.1f)" % b.p1.meter)
	check(absf(b.p1.aura_attack_mult() - 1.08) < 0.001 and absf(b.p1.aura_defense_mult() - 1.08) < 0.001, "aura: attack +8%% and defense +8%% (atk %.2f def %.2f)" % [b.p1.aura_attack_mult(), b.p1.aura_defense_mult()])
	check(b.p1.aura_defense_mult() > 1.0, "aura: defense rises above 1.0 while the bar is full, never drops (def %.2f)" % b.p1.aura_defense_mult())
	var hp1: float = b.p2.health
	b._press(0, "lp")
	var hit1 := _step_until(b, func() -> bool: return b.p2.health < hp1 - 0.001, 1.0)
	check(hit1 and absf((hp1 - b.p2.health) - 5.4) < 0.01, "aura: a full meter boosts the hit by 8%% (dealt %.3f, want 5.4)" % (hp1 - b.p2.health))
	check(absf(b.p1.meter - 100.0) < 0.001 and b.p1.has_aura(), "aura: the bar stays full after the boosted hit (meter=%.1f)" % b.p1.meter)
	# P2 keeps a full meter: defense goes up by 8%, so incoming damage drops.
	_step_battle(b, 1.0)
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.meter = 0.0
	b.p2.meter = 100.0
	b.p1.health = b.p1.max_health
	b.p2.health = b.p2.max_health
	b._clear_all_press()
	_step_battle(b, 0.3)
	check(b.p2.has_aura() and not b.p1.has_aura(), "aura: P2 gets the aura at full meter")
	var hp2: float = b.p2.health
	b._press(0, "lp")
	var hit2 := _step_until(b, func() -> bool: return b.p2.health < hp2 - 0.001, 1.0)
	check(hit2 and absf((hp2 - b.p2.health) - 5.0 / 1.08) < 0.01, "aura: a full-meter defender takes less damage (dealt %.3f, want %.3f)" % [hp2 - b.p2.health, 5.0 / 1.08])
	check(absf(b.p2.meter - 100.0) < 0.001, "aura: the defender's bar stays full after the hit (meter=%.1f)" % b.p2.meter)
	# Both auras at once combine.
	_step_battle(b, 1.0)
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(630.0, -1)
	b.p1.meter = 100.0
	b.p2.meter = 100.0
	b.p1.health = b.p1.max_health
	b.p2.health = b.p2.max_health
	b._clear_all_press()
	_step_battle(b, 0.1)
	var hp3: float = b.p2.health
	b._press(0, "lp")
	var hit3 := _step_until(b, func() -> bool: return b.p2.health < hp3 - 0.001, 1.0)
	check(hit3 and absf((hp3 - b.p2.health) - 5.0) < 0.01, "aura: both auras combine (+8%% attack, +8%% defense => %.3f, want 5.0)" % (hp3 - b.p2.health))
	# Colours can be changed at runtime.
	b.p2.set_aura_colors(Color("00ff88"), Color("ffffff"))
	check(b.p2.aura.aura_color == Color("00ff88") and b.p2.aura.aura_color2 == Color("ffffff"), "aura: set_aura_colors changes the glow colour at runtime")
	check(b.p2.aura_front.aura_color == Color("00ff88") and b.p2.aura_front.aura_color2 == Color("ffffff"), "aura: set_aura_colors changes the front layer too")
	b.p2.set_aura_colors(vc[0], vc[1])
	check(b.p2.aura.aura_color == vc[0], "aura: the original colour can be restored")
	check(b.p2.aura_front.aura_color == vc[0], "aura: the front layer colour is restored as well")
	# Using the super spends the meter, drops the aura and keeps its normal damage.
	_step_battle(b, 1.0)
	b.p1.reset_round(560.0, 1)
	b.p2.reset_round(780.0, -1)
	b.p1.meter = 100.0
	b.p2.meter = 0.0
	b.p1.health = b.p1.max_health
	b.p2.health = b.p2.max_health
	b._clear_all_press()
	_step_battle(b, 0.3)
	check(b.p1.has_aura(), "aura: P1 is glowing before the super")
	check(b.p1.start_super(), "aura: the super starts from the full meter")
	check(b.p1.meter <= 0.01 and not b.p1.has_aura(), "aura: starting the super spends the meter and turns the aura off")
	check(is_equal_approx(b.p1.aura_attack_mult(), 1.0), "aura: the super itself gets no attack boost")
	var hp4: float = b.p2.health
	for i in 420:
		b._process(1.0 / 60.0)
	check(absf((hp4 - b.p2.health) - 33.0) < 0.05, "aura: the super deals its normal 33 damage (dealt %.2f)" % (hp4 - b.p2.health))
	check(not b.p1.has_aura() and not b.p1.aura.visible, "aura: the glow is gone after the super (intensity %.2f, meter %.1f)" % [b.p1.aura.intensity, b.p1.meter])
	check(not b.p1.aura_front.visible, "aura: the front layer is gone after the super")
	# A full bar never drains on its own.
	b.p1.reset_round(400.0, 1)
	b.p2.reset_round(880.0, -1)
	b.p1.meter = 100.0
	b.p2.meter = 0.0
	b._clear_all_press()
	_step_battle(b, 2.0)
	check(absf(b.p1.meter - 100.0) < 0.001 and b.p1.has_aura(), "aura: the full bar never drains on its own (meter=%.1f after 2s)" % b.p1.meter)
	# Pause freezes the aura animation with the fighter.
	var aura_t0: float = b.p1.aura.t
	b._open_pause()
	_step_battle(b, 0.5)
	check(is_equal_approx(b.p1.aura.t, aura_t0), "aura: the glow freezes while paused (t %.2f vs %.2f)" % [b.p1.aura.t, aura_t0])
	check(is_equal_approx(b.p1.aura_front.t, aura_t0), "aura: the front layer freezes while paused too (t %.2f vs %.2f)" % [b.p1.aura_front.t, aura_t0])
	check(b.p1.aura.visible, "aura: the glow stays visible while paused")
	b._close_overlay()
	_step_battle(b, 0.2)
	check(b.p1.aura.t > aura_t0, "aura: the glow animates again after resume")
	check(b.p1.aura_front.t > aura_t0, "aura: the front layer animates again after resume")
	# KO and win stop the aura; the fighter gets it back when able to fight.
	b.p1.won = true
	check(not b.p1.has_aura(), "aura: a winning fighter stops glowing")
	b.p1.won = false
	b.p1.ko = true
	check(not b.p1.has_aura(), "aura: a knocked-out fighter stops glowing")
	b.p1.ko = false
	check(b.p1.has_aura(), "aura: the aura returns when the fighter can fight again")
	_free_battle(b)
	# Training gives the player a full meter, so the same rule applies there.
	var tb = _battle("training", "kaito", "reina", 0)
	_disable_cpu(tb)
	_step_battle(tb, 1.05)
	check(tb.phase == "fight" and tb.p1.meter >= 99.99 and tb.p1.has_aura() and not tb.p2.has_aura(), "aura: the full training meter gives the player the aura, not the dummy")
	_free_battle(tb)


func _test_ai_aura_super_policy() -> void:
	print("-- ai: full-meter aura hold vs super")
	var me := _make_fighter(0, "kaito", 420.0, 1, 900.0)
	var foe := _make_fighter(1, "volt", 900.0, -1, 420.0)
	var ai := AIController.new()
	# Health lead: the AI holds a full bar (and its aura) and never presses super.
	ai.setup(me, foe, 0.9, 23)
	me.reset_match(420.0, 1)
	foe.reset_match(900.0, -1)
	me.meter = GameData.METER_MAX
	me.health = 80.0
	foe.health = 55.0
	check(ai.has_health_lead(), "ai aura: 80 HP vs 55 HP is a health lead")
	var held_ticks := 0
	for i in 1500:
		# Mix long range (where the AI often fires the super) and close range.
		me.x = 420.0 if i < 750 else 720.0
		foe.x = 900.0 if i < 750 else 880.0
		me.state = "idle"
		me.attack = {}
		me.meter = GameData.METER_MAX
		var inp: Dictionary = ai.update(1.0 / 60.0)
		if bool(inp.get("super", false)) or not me.has_aura():
			break
		held_ticks += 1
	check(held_ticks == 1500, "ai aura: with a health lead and a full meter the AI holds the bar for 25 s and never presses super (ticks %d/1500)" % held_ticks)
	# Behind in health: the AI still spends the full bar on the super.
	ai.setup(me, foe, 0.9, 29)
	me.reset_match(420.0, 1)
	foe.reset_match(900.0, -1)
	me.meter = GameData.METER_MAX
	me.health = 35.0
	foe.health = 80.0
	check(not ai.has_health_lead(), "ai aura: 35 HP vs 80 HP is not a health lead")
	var fired_behind := false
	for i in 1500:
		me.x = 420.0 if i < 750 else 720.0
		foe.x = 900.0 if i < 750 else 880.0
		me.state = "idle"
		me.attack = {}
		me.meter = GameData.METER_MAX
		var inp2: Dictionary = ai.update(1.0 / 60.0)
		if bool(inp2.get("super", false)):
			fired_behind = true
			break
	check(fired_behind, "ai aura: behind in health the AI still spends the full bar on the super")
	# Level health is not a lead: the super stays an option as before.
	ai.setup(me, foe, 0.9, 31)
	me.reset_match(420.0, 1)
	foe.reset_match(900.0, -1)
	me.meter = GameData.METER_MAX
	me.health = 60.0
	foe.health = 60.0
	check(not ai.has_health_lead(), "ai aura: level health (60 vs 60) is not a lead")
	var fired_level := false
	for i in 1500:
		me.x = 420.0 if i < 750 else 720.0
		foe.x = 900.0 if i < 750 else 880.0
		me.state = "idle"
		me.attack = {}
		me.meter = GameData.METER_MAX
		var inp3: Dictionary = ai.update(1.0 / 60.0)
		if bool(inp3.get("super", false)):
			fired_level = true
			break
	check(fired_level, "ai aura: level health keeps the old super option (spends within 25 s)")
	# The lead compares health percentages, not raw HP (fighters can have different max health).
	me.max_health = 120.0
	me.health = 80.0
	foe.max_health = 100.0
	foe.health = 70.0
	check(not ai.has_health_lead(), "ai aura: 80/120 HP vs 70/100 HP is not a lead (67%% vs 70%%)")
	me.max_health = 100.0
	me.health = 70.0
	foe.health = 70.0
	check(not ai.has_health_lead(), "ai aura: equal health is not a lead")
	me.health = 71.0
	check(ai.has_health_lead(), "ai aura: one HP more is a health lead")
	me.queue_free()
	foe.queue_free()

	# Real arcade battle: the CPU keeps the full bar and the aura while ahead,
	# then spends the bar on the super when it falls behind.
	var b = _battle("arcade", "kaito", "volt", 0)
	_step_battle(b, 1.05)
	check(b.phase == "fight" and b.ai != null, "ai aura: arcade battle creates the CPU controller")
	if b.ai != null and b.p2 != null:
		b._clear_all_press()
		b.p1.input = {}
		b.p2.input = {}
		b.p1.health = 70.0
		b.p2.health = 92.0
		b.p2.meter = GameData.METER_MAX
		var cpu_acted := false
		var super_shot := false
		for i in 120:
			b._process(1.0 / 60.0)
			if b.phase != "fight":
				break
			if b.p2.state in ["walk_f", "walk_b", "attack", "jump", "dp", "block", "block_crouch"]:
				cpu_acted = true
			if b.p2.state == "super":
				super_shot = true
			for p in b.projectiles:
				if p != null and is_instance_valid(p) and p.is_super:
					super_shot = true
		check(cpu_acted and not super_shot and b.p2.meter >= GameData.METER_MAX - 0.001 and b.p2.has_aura(), "ai aura: CPU with a lead (92 vs 70 HP) fights for 2 s, keeps its full bar and aura, and fires no super (acted=%s super=%s meter=%.1f)" % [str(cpu_acted), str(super_shot), b.p2.meter])
		b.p1.reset_round(420.0, 1)
		b.p2.reset_round(860.0, -1)
		b.ai.reset_round()
		b._clear_all_press()
		b.p1.health = 95.0
		b.p2.health = 25.0
		b.p2.meter = GameData.METER_MAX
		var spent := false
		var aura_off := false
		for i in 900:
			b._process(1.0 / 60.0)
			if b.phase != "fight":
				break
			if b.p2.state == "super" or b.p2.meter < GameData.METER_MAX - 0.001:
				spent = true
			if spent and not b.p2.has_aura():
				aura_off = true
				break
		check(spent and aura_off, "ai aura: CPU behind in health (25 vs 95 HP) spends the full bar on the super and its aura turns off (spent=%s aura_off=%s meter=%.1f)" % [str(spent), str(aura_off), b.p2.meter])
	_free_battle(b)

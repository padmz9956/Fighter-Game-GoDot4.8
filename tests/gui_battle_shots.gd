extends Node
## Deterministic battle-moment screenshots (manual stepping of Battle._process).

const DT := 1.0 / 60.0
var out_dir := "res://tests/"


func _ready() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(out_dir + name))
	print("[SHOTS] saved ", name)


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


func _new_battle(mode: String, p1c: String, p2c: String, stage: int, arcade_idx: int = 0) -> Node:
	GameState.mode = mode
	if mode == "arcade":
		GameState.start_arcade(p1c)
		for i in arcade_idx:
			GameState.next_bout()
	else:
		GameState.start_versus(p1c, p2c, stage)
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	b.set_process(false)
	return b


func _idle_cpu(b) -> void:
	b.ai = null
	b.p2.input = {}


func _force_win(b, winner: int) -> void:
	b._clear_all_press()
	b.p1.meter = 38.0
	b.p2.meter = 62.0
	if winner == 0:
		b.p1.reset_round(560.0, 1)
		b.p2.reset_round(630.0, -1)
		b.p2.health = 4.0
		_step(b, 0.05)
		b.p1.start_attack("hk")
	else:
		b.p1.reset_round(630.0, 1)
		b.p2.reset_round(560.0, -1)
		b.p1.health = 4.0
		_step(b, 0.05)
		b.p2.start_attack("hk")


func _finish_scene_win(b) -> void:
	_step_until(b, func() -> bool: return b.phase == "match_end", 5.0)
	_step_until(b, func() -> bool: return b.overlay_mode == "match_over", 4.0)


func _run() -> void:
	await _frames(3)

	# ---------------------------------------------------------------- Harbor action
	var b = _new_battle("versus", "kaito", "volt", 0)
	_step(b, 1.05)
	b.p1.meter = 42.0
	b.p2.meter = 68.0
	# Corner combo: LP -> LP -> HP for a 3-hit combo display.
	b.p1.reset_round(980.0, 1)
	b.p2.reset_round(1080.0, -1)
	b.p1.meter = 42.0
	b.p2.meter = 68.0
	b._clear_all_press()
	_step(b, 0.05)
	b._press(0, "lp")
	_step_until(b, func() -> bool: return b.p1.state == "idle", 1.0)
	b._press(0, "lp")
	_step_until(b, func() -> bool: return b.p1.state == "idle", 1.0)
	b._press(0, "hp")
	var ok := _step_until(b, func() -> bool: return b.hitstop > 0.0 and int(b.combo_hits[0]) >= 3, 1.5)
	print("[SHOTS] corner combo ok=", ok, " combo=", b.combo_hits[0], " dmg=", b.combo_dmg[0], " p2 hp=", b.p2.health)
	await _shot("battle_hit_combo.png")
	_step(b, 1.2)

	# Sunfire projectile in flight.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(880.0, -1)
	b.p1.meter = 55.0
	b.p2.meter = 72.0
	b._clear_all_press()
	_step(b, 0.05)
	b.p1._start_projectile(false)
	_step(b, 0.42)
	await _shot("battle_fireball.png")
	_step(b, 1.2)

	# Super cinematic + super projectile + super impacts.
	b.p1.reset_round(420.0, 1)
	b.p2.reset_round(880.0, -1)
	b.p1.meter = 100.0
	b._clear_all_press()
	_step(b, 0.05)
	b.p1.start_super()
	_step_until(b, func() -> bool: return float(b.hud.super_cine_t) >= 0.27, 1.0)
	await _shot("battle_super_cine.png")
	_step_until(b, func() -> bool: return not b.hud.super_cine_active, 1.5)
	_step(b, 0.5)
	await _shot("battle_super_projectile.png")
	var ok2 := _step_until(b, func() -> bool: return int(b.combo_hits[0]) >= 4 and b.hitstop > 0.0, 2.5)
	print("[SHOTS] super mid combo ok=", ok2, " hits=", b.combo_hits[0], " p2 hp=", b.p2.health)
	await _shot("battle_super_hit.png")
	_step(b, 3.0)
	b.queue_free()
	await _frames(2)

	# ---------------------------------------------------------------- Arcade win overlay (with KO + PERFECT)
	b = _new_battle("arcade", "kaito", "volt", 0)
	_step(b, 1.05)
	_idle_cpu(b)
	_force_win(b, 0)
	_step_until(b, func() -> bool: return b.phase == "round_end", 1.0)
	await _shot("battle_ko.png")
	var perfect_ok := _step_until(b, func() -> bool: return str(b.hud.announce.get("text", "")) == "PERFECT!", 2.5)
	print("[SHOTS] perfect banner=", perfect_ok)
	await _shot("battle_perfect.png")
	_step_until(b, func() -> bool: return b.phase == "intro" and b.round_number == 2, 4.0)
	_step(b, 1.0)
	_idle_cpu(b)
	_force_win(b, 0)
	_finish_scene_win(b)
	_step(b, 0.4)
	await _shot("match_over_arcade_win.png")
	b.queue_free()
	await _frames(2)

	# ---------------------------------------------------------------- Arcade loss overlay
	b = _new_battle("arcade", "reina", "volt", 0)
	_step(b, 1.05)
	_idle_cpu(b)
	_force_win(b, 1)
	_step_until(b, func() -> bool: return b.phase == "intro" and b.round_number == 2, 4.5)
	_step(b, 1.0)
	_idle_cpu(b)
	_force_win(b, 1)
	_finish_scene_win(b)
	_step(b, 0.4)
	await _shot("match_over_arcade_loss.png")
	b.queue_free()
	await _frames(2)

	# ---------------------------------------------------------------- Versus overlay (temple)
	b = _new_battle("versus", "reina", "volt", 1)
	_step(b, 1.05)
	_force_win(b, 0)
	_step_until(b, func() -> bool: return b.phase == "intro" and b.round_number == 2, 4.5)
	_step(b, 1.0)
	_force_win(b, 0)
	_finish_scene_win(b)
	_step(b, 0.4)
	await _shot("match_over_versus.png")
	b.queue_free()
	await _frames(2)

	# ---------------------------------------------------------------- Arcade champion overlay (final bout)
	b = _new_battle("arcade", "titan", "volt", 0, 2)
	_step(b, 1.05)
	_idle_cpu(b)
	_force_win(b, 0)
	_step_until(b, func() -> bool: return b.phase == "intro" and b.round_number == 2, 4.5)
	_step(b, 1.0)
	_idle_cpu(b)
	_force_win(b, 0)
	_finish_scene_win(b)
	_step(b, 0.4)
	await _shot("match_over_champion.png")
	b.queue_free()
	await _frames(2)

	print("[SHOTS] DONE")
	get_tree().quit()

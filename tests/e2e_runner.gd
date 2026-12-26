extends Node
## End-to-end flow test with real scene changes and keyboard-driven overlays.
## Arcade: clear 3 bouts via NEXT FIGHT, PLAY AGAIN, RETRY FIGHT, then pause and
## quit to the main menu. Versus: REMATCH overlay -> CHARACTER SELECT.

var checks: int = 0
var fails: int = 0


func _ready() -> void:
	Engine.time_scale = 3.0
	_run()


func _say(s: String) -> void:
	print("[E2E] ", s)


func check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		_say("ok   - " + label)
	else:
		fails += 1
		_say("FAIL - " + label)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait_until(cond: Callable, timeout: float = 10.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not bool(cond.call()):
		if Time.get_ticks_msec() - t0 > int(timeout * 1000.0):
			return false
		await get_tree().process_frame
	return true


func _tap(kc: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var ev2 := InputEventKey.new()
	ev2.keycode = kc
	ev2.physical_keycode = kc
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _frames(2)


func _await_scene(prev, sname: String, timeout: float = 10.0) -> Node:
	var prev_id: int = prev.get_instance_id() if prev != null else 0
	var ok: bool = await _wait_until(func() -> bool:
		var cs := get_tree().current_scene
		return cs != null and cs.get_instance_id() != prev_id and not cs.is_queued_for_deletion() and str(cs.name) == sname, timeout)
	if not ok:
		return null
	await _frames(2)
	return get_tree().current_scene


func _overlay_ready(b) -> bool:
	return await _wait_until(func() -> bool:
		return is_instance_valid(b) and b.overlay_mode == "match_over" and b.overlay_delay <= 0.0, 12.0)


func _force_win(b, winner: int) -> void:
	b._clear_all_press()
	if winner == 0:
		b.p1.reset_round(560.0, 1)
		b.p2.reset_round(630.0, -1)
		b.p2.health = 4.0
		b.p1.facing = 1
		b.p2.facing = -1
		b.p1.start_attack("hk")
	else:
		b.p1.reset_round(630.0, -1)
		b.p2.reset_round(560.0, 1)
		b.p1.health = 4.0
		b.p1.facing = -1
		b.p2.facing = 1
		b.p2.start_attack("hk")


func _win_bout(b, winner: int) -> bool:
	for r in 2:
		var okf: bool = await _wait_until(func() -> bool:
			return is_instance_valid(b) and b.phase == "fight" and b.overlay_mode == "", 12.0)
		if not okf:
			check(false, "round %d reaches fight phase" % (r + 1))
			return false
		await _frames(2)
		_force_win(b, winner)
		if r == 0:
			var okr: bool = await _wait_until(func() -> bool:
				return is_instance_valid(b) and b.round_number == 2 and b.phase == "fight" and b.round_wins[0 if winner == 0 else 1] == 1, 12.0)
			if not okr:
				check(false, "round 2 starts after round 1 KO")
				return false
		else:
			if not await _overlay_ready(b):
				check(false, "match over overlay opens")
				return false
			check(true, "two straight KOs end the bout")
	return true


func _tap_enter() -> void:
	await _tap(KEY_ENTER)


func _run() -> void:
	await _frames(3)
	var boot := get_tree().current_scene

	# ------------------------------------------------ Arcade bout 1 (Kaito vs Reina)
	GameState.start_arcade("kaito")
	get_tree().change_scene_to_file("res://scenes/battle.tscn")
	var b = await _await_scene(boot, "Battle")
	check(b != null, "arcade battle scene loads")
	if b == null:
		await _finish()
		return
	b.ai = null
	check(GameState.arcade_index == 0 and b.p2_is_cpu and str(b.p2.data.get("id", "")) == "reina" and str(b.p1.data.get("id", "")) == "kaito", "bout 1 is Kaito vs CPU Reina")
	check(int(GameState.stage_index) == 0, "bout 1 uses Harbor Clash")
	if not await _win_bout(b, 0):
		await _finish()
		return
	check(b.menu_options_ids == ["next", "main_menu"], "arcade win offers NEXT FIGHT / MAIN MENU")
	check(str(b.match_overlay_args.get("title", "")).contains("KAITO WINS"), "arcade win title names the winner")
	_say("overlay sub: " + str(b.match_overlay_args.get("sub", "")))
	await _tap_enter()
	var b2 = await _await_scene(b, "Battle")
	check(b2 != null, "NEXT FIGHT loads the next battle scene")
	if b2 == null:
		await _finish()
		return
	b2.ai = null
	check(GameState.arcade_index == 1 and str(b2.p2.data.get("id", "")) == "titan" and int(GameState.stage_index) == 1, "bout 2 is Kaito vs CPU Titan on Crimson Temple")
	check(str(b2.stage_info.get("name", "")).length() > 0, "bout 2 stage info loaded: " + str(b2.stage_info.get("name", "")))

	# ------------------------------------------------ Arcade bout 2 -> 3 -> champion
	if not await _win_bout(b2, 0):
		await _finish()
		return
	check(b2.menu_options_ids == ["next", "main_menu"], "bout 2 win offers NEXT FIGHT")
	await _tap_enter()
	var b3 = await _await_scene(b2, "Battle")
	check(b3 != null, "NEXT FIGHT loads bout 3")
	if b3 == null:
		await _finish()
		return
	b3.ai = null
	check(GameState.arcade_index == 2 and str(b3.p2.data.get("id", "")) == "volt" and int(GameState.stage_index) == 0, "bout 3 is Kaito vs CPU Volt at Harbor Clash")
	if not await _win_bout(b3, 0):
		await _finish()
		return
	check(b3.menu_options_ids == ["play_again", "main_menu"], "final win offers PLAY AGAIN / MAIN MENU")
	check(str(b3.match_overlay_args.get("title", "")) == "ARCADE CHAMPION!", "final win shows ARCADE CHAMPION! (" + str(b3.match_overlay_args.get("title", "")) + ")")
	await _tap_enter()
	var b4 = await _await_scene(b3, "Battle")
	check(b4 != null, "PLAY AGAIN restarts the arcade run")
	if b4 == null:
		await _finish()
		return
	b4.ai = null
	check(GameState.arcade_index == 0 and str(b4.p2.data.get("id", "")) == "reina" and b4.round_wins == [0, 0] and b4.round_number == 1, "restarted run begins at bout 1 with a clean score")

	# ------------------------------------------------ Arcade loss -> retry -> pause/quit
	if not await _win_bout(b4, 1):
		await _finish()
		return
	check(b4.round_wins == [0, 2], "CPU wins 2-0 on a loss (wins=%s)" % str(b4.round_wins))
	check(b4.menu_options_ids == ["retry", "main_menu"], "arcade loss offers RETRY FIGHT / MAIN MENU")
	await _tap_enter()
	var b5 = await _await_scene(b4, "Battle")
	check(b5 != null, "RETRY FIGHT reloads the battle")
	if b5 == null:
		await _finish()
		return
	b5.ai = null
	check(GameState.arcade_index == 0 and str(b5.p2.data.get("id", "")) == "reina" and b5.round_wins == [0, 0], "retry keeps the same bout with a clean score")
	var okf: bool = await _wait_until(func() -> bool: return is_instance_valid(b5) and b5.phase == "fight", 10.0)
	check(okf, "retry bout reaches the fight phase")
	await _frames(2)
	# Pause, resume with ENTER.
	await _tap(KEY_ESCAPE)
	var okp: bool = await _wait_until(func() -> bool: return b5.overlay_mode == "pause" and b5.overlay_delay <= 0.0, 3.0)
	check(okp and b5.menu_options_ids == ["resume", "controls", "quit"], "ESC opens pause menu with RESUME / CONTROLS / QUIT")
	await _tap_enter()
	var okr2: bool = await _wait_until(func() -> bool: return b5.overlay_mode == "" and b5.phase == "fight", 2.0)
	check(okr2, "RESUME returns to the fight")
	# Pause, move to QUIT TO MENU, confirm.
	await _tap(KEY_ESCAPE)
	okp = await _wait_until(func() -> bool: return b5.overlay_mode == "pause" and b5.overlay_delay <= 0.0, 3.0)
	await _tap(KEY_S)
	await _tap(KEY_S)
	check(okp and b5.menu_index == 2, "two DOWN presses select QUIT TO MENU (index=%d)" % b5.menu_index)
	await _tap_enter()
	var menu = await _await_scene(b5, "MainMenu")
	check(menu != null, "QUIT TO MENU loads the main menu")
	if menu == null:
		await _finish()
		return

	# ------------------------------------------------ Versus: rematch overlay -> character select
	GameState.start_versus("kaito", "volt", 1)
	get_tree().change_scene_to_file("res://scenes/battle.tscn")
	var v = await _await_scene(menu, "Battle")
	check(v != null and not v.p2_is_cpu and v.ai == null, "versus battle loads without CPU")
	if v == null:
		await _finish()
		return
	check(str(v.stage_info.get("name", "")).length() > 0, "versus stage: " + str(v.stage_info.get("name", "")))
	if not await _win_bout(v, 0):
		await _finish()
		return
	check(v.menu_options_ids == ["rematch", "character_select", "main_menu"], "versus result offers REMATCH / CHARACTER SELECT / MAIN MENU")
	check(str(v.match_overlay_args.get("tag", "")).begins_with("VERSUS MODE"), "versus overlay tag shows VERSUS MODE")
	await _tap(KEY_S)
	check(v.menu_index == 1, "DOWN moves to CHARACTER SELECT")
	await _tap_enter()
	var cs = await _await_scene(v, "CharacterSelect")
	check(cs != null and str(GameState.mode) == "versus", "CHARACTER SELECT loads from the versus result")

	# ------------------------------------------------ Training mode from the main menu
	if cs != null:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		var menu2 = await _await_scene(cs, "MainMenu")
		check(menu2 != null, "main menu loads again")
		if menu2 != null:
			await _frames(4)
			# Menu order: ARCADE, VERSUS, TRAINING, HOW TO PLAY, QUIT.
			await _tap(KEY_S)
			await _tap(KEY_S)
			await _tap(KEY_ENTER)
			var tsel = await _await_scene(menu2, "CharacterSelect")
			check(tsel != null and str(GameState.mode) == "training", "TRAINING menu option opens character select")
			if tsel != null:
				await _frames(4)
				await _tap(KEY_F)
				var tb = await _await_scene(tsel, "Battle")
				check(tb != null and str(tb.mode) == "training" and not tb.p2_is_cpu and tb.ai == null, "training battle loads with a passive dummy and no AI")
				if tb != null:
					check(str(tb.p1.data.get("id", "")) == "kaito" and str(tb.p2.data.get("id", "")) == str(GameState.training_dummy_for("kaito")) and int(GameState.stage_index) == 0, "training uses the locked fighter, the dummy and the Harbor stage")
					var ok_tf: bool = await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.phase == "fight", 10.0)
					check(ok_tf, "training reaches the fight phase")
					if ok_tf:
						var t_before: float = tb.timer_left
						await _frames(24)
						check(absf(tb.timer_left - t_before) < 0.01 and absf(tb.timer_left - 99.0) < 0.01, "training timer stays frozen at 99 (%.2f)" % tb.timer_left)
						check(str(tb.p2.state) == "idle" and int(tb.round_wins[0]) == 0 and int(tb.round_wins[1]) == 0, "dummy stays idle and no round points are given")
						# Practice room: dummy mode keys, reset, hitbox toggle and input history.
						await _tap(KEY_2)
						check(str(tb.training_dummy) == "block_low", "key 2 sets the dummy to BLOCK LOW")
						await _tap(KEY_1)
						check(str(tb.training_dummy) == "stand", "key 1 sets the dummy back to STAND")
						tb.p1.x = 320.0
						await _tap(KEY_R)
						check(absf(float(tb.p1.x) - (GameData.VIEW_W * 0.5 - GameData.START_X_OFFSET)) < 0.5, "R resets the player's position in training (x=%.1f)" % float(tb.p1.x))
						await _tap(KEY_5)
						check(bool(tb.training_hitboxes) and tb.training_overlay.visible, "key 5 turns the hitbox view on")
						await _tap(KEY_5)
						check(not bool(tb.training_hitboxes) and not tb.training_overlay.visible, "key 5 turns the hitbox view off again")
						await _tap(KEY_6)
						check(not bool(tb.training_input_history), "key 6 turns the input history off")
						await _tap(KEY_6)
						check(bool(tb.training_input_history), "key 6 turns the input history on again")
					await _tap(KEY_ESCAPE)
					var t_pause: bool = await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.overlay_mode == "pause" and tb.overlay_delay <= 0.0, 3.0)
					check(t_pause, "ESC opens the pause menu in training")
					if t_pause:
						check(tb.menu_options_ids == ["resume", "training_options", "controls", "quit"], "training pause menu offers TRAINING OPTIONS")
						await _tap(KEY_S)
						await _tap(KEY_F)
						var t_opts: bool = await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.overlay_mode == "training_opts" and tb.overlay_delay <= 0.0, 3.0)
						check(t_opts, "TRAINING OPTIONS opens from the pause menu")
						if t_opts:
							await _tap(KEY_D)
							check(str(tb.training_dummy) == "block_low", "right on the dummy row changes the dummy behavior")
							await _tap(KEY_A)
							check(str(tb.training_dummy) == "stand", "left on the dummy row changes it back")
							await _tap(KEY_ESCAPE)
							check(await _wait_until(func() -> bool: return is_instance_valid(tb) and tb.overlay_mode == "pause" and tb.overlay_delay <= 0.0, 3.0), "ESC returns from TRAINING OPTIONS to the pause menu")
						await _tap(KEY_S)
						await _tap(KEY_S)
						await _tap(KEY_S)
						await _tap(KEY_ENTER)
						var end_menu = await _await_scene(tb, "MainMenu")
						check(end_menu != null, "QUIT TO MENU leaves training and returns to the main menu")
	await _finish()


func _finish() -> void:
	Engine.time_scale = 1.0
	print("[E2E] RESULT passed=%d failed=%d" % [checks, fails])
	await _frames(3)
	get_tree().quit(1 if fails > 0 else 0)

extends Node
## Persistent GUI walkthrough driver. Added to the root so it survives scene changes.

var log_lines: Array = []


func _ready() -> void:
	_run()


func _say(s: String) -> void:
	print("[FLOW] ", s)
	log_lines.append(s)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://tests/" + name)
	img.save_png(path)
	_say("shot " + name)


func _key(kc: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = down
	Input.parse_input_event(ev)


func _tap(kc: int, hold: float = 0.05) -> void:
	_key(kc, true)
	await _frames(2)
	await _wait(hold)
	_key(kc, false)
	await _frames(2)


func _run() -> void:
	await _frames(2)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	await _wait(0.9)
	await _shot("menu.png")
	_say("current scene: " + str(get_tree().current_scene.name if get_tree().current_scene != null else "null"))

	# Training mode: third menu option (ARCADE, VERSUS, TRAINING, SURVIVAL, TIME ATTACK, HOW TO PLAY, QUIT).
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _wait(0.25)
	await _shot("menu_training.png")
	await _tap(KEY_F)
	await _wait(0.8)
	_say("after training confirm: " + str(get_tree().current_scene.name))
	await _shot("train_select.png")
	await _tap(KEY_F)
	await _wait(0.5)
	_say("training stage select phase: " + str(get_tree().current_scene.get("phase")))
	await _shot("train_stage_select.png")
	await _tap(KEY_F)
	var t_guard := 0
	while t_guard < 140:
		var tcs = get_tree().current_scene
		if tcs != null and is_instance_valid(tcs) and str(tcs.name) == "Battle" and str(tcs.get("phase")) == "fight":
			break
		await _wait(0.15)
		t_guard += 1
	var tb = get_tree().current_scene
	_say("training scene: %s phase=%s" % [str(tb.name), str(tb.get("phase"))])
	await _wait(0.3)
	# Put the fighters close and throw one heavy punch so the dummy shows damage.
	tb.p1.reset_round(560.0, 1)
	tb.p2.reset_round(630.0, -1)
	tb.p1.facing = 1
	tb.p2.facing = -1
	tb._clear_all_press()
	await _frames(2)
	tb.p1.start_attack("hp")
	await _wait(0.45)
	_say("training dummy hp=%.1f phase=%s" % [float(tb.p2.health), str(tb.phase)])
	await _shot("training_fight.png")
	# Pause and quit back to the title screen.
	await _tap(KEY_ESCAPE)
	await _wait(0.4)
	await _shot("training_pause.png")
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _tap(KEY_F)
	var m_guard := 0
	while m_guard < 60:
		if get_tree().current_scene != null and str(get_tree().current_scene.name) == "MainMenu":
			break
		await _wait(0.15)
		m_guard += 1
	_say("after training quit: " + str(get_tree().current_scene.name))
	await _wait(0.3)

	# How to play overlay (sixth option: ARCADE, VERSUS, TRAINING, SURVIVAL, TIME ATTACK, HOW TO PLAY, QUIT).
	for i in 5:
		await _tap(KEY_S)
	await _tap(KEY_F)
	await _wait(0.35)
	await _shot("menu_help.png")
	await _tap(KEY_ESCAPE)
	await _wait(0.25)

	# Arcade: move from HOW TO PLAY up to ARCADE, open the difficulty select and keep NORMAL.
	for i in 5:
		await _tap(KEY_W)
	await _tap(KEY_F)
	await _wait(0.3)
	await _shot("menu_arcade_difficulty.png")
	await _tap(KEY_F)
	await _wait(1.0)
	_say("after arcade confirm: " + str(get_tree().current_scene.name))
	await _shot("select_arcade.png")
	await _tap(KEY_D)
	await _wait(0.35)
	await _shot("select_arcade_titan.png")
	await _tap(KEY_F)
	await _wait(0.35)
	await _shot("select_roulette.png")
	await _wait(1.35)
	_say("after roulette: " + str(get_tree().current_scene.name))
	await _wait(0.3)
	await _shot("battle_intro.png")
	await _wait(1.15)
	_say("battle phase: " + str(get_tree().current_scene.phase))
	await _shot("battle_fight_arcade.png")
	# Throw a heavy punch.
	await _tap(KEY_G)
	await _wait(0.5)
	await _shot("battle_arcade_action.png")

	# Pause menu, controls, resume, then quit to title.
	await _tap(KEY_ESCAPE)
	await _wait(0.35)
	await _shot("pause.png")
	await _tap(KEY_S)
	await _tap(KEY_F)
	await _wait(0.35)
	await _shot("pause_controls.png")
	await _tap(KEY_ESCAPE)
	await _wait(0.35)
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _tap(KEY_F)
	await _wait(1.1)
	_say("after quit to menu: " + str(get_tree().current_scene.name))

	# Versus select with a stage pick, starting on the temple stage cursor.
	GameState.mode = "versus"
	GameState.p1_char = "reina"
	GameState.p2_char = "volt"
	GameState.stage_index = 1
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")
	await _wait(1.0)
	await _shot("select_versus.png")
	await _tap(KEY_F)
	await _wait(0.3)
	await _tap(KEY_J)
	await _wait(0.45)
	await _shot("stage_select.png")
	await _tap(KEY_A)
	await _wait(0.25)
	await _shot("stage_select_harbor.png")
	await _tap(KEY_D)
	await _wait(0.2)
	await _tap(KEY_F)
	await _wait(0.45)
	_say("versus battle: " + str(get_tree().current_scene.name) + " mode=" + str(GameState.mode))
	await _shot("battle_versus_intro.png")
	await _wait(2.55)
	await _shot("battle_versus_fight.png")
	# P1 walks in and throws a heavy kick.
	_key(KEY_D, true)
	await _wait(0.72)
	_key(KEY_D, false)
	await _frames(2)
	await _tap(KEY_V)
	await _wait(0.28)
	await _shot("battle_versus_hit.png")
	await _wait(0.15)
	_say("p1 hp=%.1f p2 hp=%.1f phase=%s" % [get_tree().current_scene.p1.health, get_tree().current_scene.p2.health, get_tree().current_scene.phase])
	_say("FLOW DONE")
	get_tree().quit()

extends Node
## Story intro cutscene snapshots (needs a display, like the other tests/gui_* scenes).
## Manual stepping keeps the pages and transitions deterministic.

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
	print("[INTRO] saved ", name)


func _advance_to(intro, target_page: int, hold_time: float) -> void:
	for i in 4000:
		intro._process(DT)
		if intro.page == target_page and intro.mode == "hold" and intro.phase_t >= hold_time:
			return


func _run() -> void:
	await _frames(3)
	# Use a test settings file so a saved "skip intro" choice in the real game cannot
	# replace the pages with blank frames.
	var real_settings_path: String = GameState.settings_path
	GameState.settings_path = "user://test_intro_shots_settings.cfg"
	GameState.reset_settings(true)
	var intro: Node = load("res://scenes/intro_cutscene.tscn").instantiate()
	add_child(intro)
	intro.set_process(false)
	intro.navigate_on_finish = false
	await _frames(2)

	# 1. Opening: the scroll is halfway up, rolling into view from below.
	for i in int(round(intro.OPEN_TIME * 0.55 / DT)):
		intro._process(DT)
	intro.queue_redraw()
	await _shot("intro_01_open_mid.png")

	# 2. Page 1 settled.
	_advance_to(intro, 0, 1.2)
	intro.queue_redraw()
	await _shot("intro_02_page1.png")

	# 3. Mid-roll: page 1 slides up and reveals page 2 below it.
	for i in 400:
		intro._process(DT)
		if intro.mode == "roll" and intro.phase_t >= intro.ROLL_TIME * 0.45:
			break
	intro.queue_redraw()
	await _shot("intro_03_roll_mid.png")

	# 4-7. Every remaining page settled.
	var names := ["intro_04_page2.png", "intro_05_page3.png", "intro_06_page4.png", "intro_07_page5.png"]
	for p in range(1, intro.PAGES.size()):
		_advance_to(intro, p, 1.4)
		intro.queue_redraw()
		await _shot(names[p - 1])

	print("[INTRO] DONE")
	intro.queue_free()
	await _frames(2)
	GameState.reset_settings(true)
	GameState.settings_path = real_settings_path
	GameState.load_settings()
	AudioDirector.apply_volume_settings()
	get_tree().quit()

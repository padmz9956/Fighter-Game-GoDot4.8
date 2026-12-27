extends Node
## Full-meter aura snapshots (needs a display, like the other tests/gui_* scenes).
## Manual battle stepping keeps the frames deterministic.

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
	print("[AURA] saved ", name)


func _step(b, seconds: float) -> void:
	for i in int(round(seconds / DT)):
		b._process(DT)


func _step_until(b, cond: Callable, max_seconds: float = 4.0) -> bool:
	for i in int(round(max_seconds / DT)):
		b._process(DT)
		if cond.call():
			return true
	return false


func _new_battle(p1c: String, p2c: String, stage: int) -> Node:
	GameState.start_versus(p1c, p2c, stage)
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	b.set_process(false)
	b.ai = null
	b.p2.input = {}
	b.p1.input = {}
	return b


func _stage(b, x1: float, x2: float) -> void:
	b.p1.air_height = 0.0
	b.p1.reset_round(x1, 1)
	b.p2.air_height = 0.0
	b.p2.reset_round(x2, -1)
	b._clear_all_press()
	b.p1.input = {}
	b.p2.input = {}
	# Let the round callout fade so the fighters and their auras are not covered.
	b.hud._process(2.0)
	_step(b, 0.03)


func _run() -> void:
	await _frames(3)

	# 1. Kaito holds a full meter (aura on) while Volt has not filled his bar yet.
	var b = _new_battle("kaito", "volt", 0)
	_step(b, 1.05)
	_stage(b, 430.0, 850.0)
	b.p1.meter = 100.0
	b.p2.meter = 62.0
	_step(b, 0.45)
	await _shot("aura_01_kaito_full.png")

	# 2. Both fighters hold a full meter: both auras glow in their own colours.
	_stage(b, 430.0, 850.0)
	b.p1.meter = 100.0
	b.p2.meter = 100.0
	_step(b, 0.45)
	await _shot("aura_02_both_full.png")

	# 3. Boosted hit: both bars are full, so Kaito deals +8% attack and Volt has +8% defense.
	_stage(b, 560.0, 630.0)
	b.p1.meter = 100.0
	b.p2.meter = 100.0
	_step(b, 0.4)
	b._press(0, "hp")
	var hit_ok := _step_until(b, func() -> bool: return int(b.combo_hits[0]) >= 1 and b.hitstop > 0.0, 1.0)
	print("[AURA] boosted heavy hit ok=", hit_ok, " p2 hp=", b.p2.health)
	await _shot("aura_03_attack_boost.png")
	_step(b, 0.8)
	b.queue_free()
	await _frames(2)

	# 4. Per-character colours: Reina (crimson) vs Titan (teal) on the Crimson Temple.
	b = _new_battle("reina", "titan", 1)
	_step(b, 1.05)
	_stage(b, 440.0, 840.0)
	b.p1.meter = 100.0
	b.p2.meter = 100.0
	_step(b, 0.45)
	await _shot("aura_04_reina_titan.png")

	# 5. Using the super spends the bar: Reina's aura is gone while her super flies out.
	_stage(b, 440.0, 900.0)
	b.p1.meter = 100.0
	b.p2.meter = 0.0
	_step(b, 0.4)
	b.p1.start_super()
	_step_until(b, func() -> bool: return not b.hud.super_cine_active, 1.5)
	_step(b, 0.42)
	print("[AURA] after super: p1 meter=", b.p1.meter, " aura=", b.p1.has_aura(), " aura visible=", b.p1.aura.visible, " projectiles=", b.projectiles.size())
	await _shot("aura_05_super_spent.png")
	_step(b, 0.8)
	b.queue_free()
	await _frames(2)

	# 6. Updated HOW TO PLAY text (rules and key cards mention the full-meter aura).
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(2)
	menu.showing_help = true
	menu.help_delay = 0.0
	menu.queue_redraw()
	await _shot("aura_06_howto.png")
	menu.queue_free()
	await _frames(2)

	print("[AURA] DONE")
	get_tree().quit()

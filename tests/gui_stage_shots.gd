extends Node
## Astral Colosseum snapshots: the clean backdrop with ambient effects, a live battle and the arena select cards.
## Needs a display, like the other tests/gui_* scenes. Manual stepping keeps the frames deterministic.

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
	print("[STAGE] saved ", name)


func _step(b, seconds: float) -> void:
	for i in int(round(seconds / DT)):
		b._process(DT)


func _run() -> void:
	await _frames(3)

	# 1. Clean backdrop with the ambient effects (no HUD, no fighters).
	var st := Stage.new()
	add_child(st)
	st.setup(2)
	st.set_process(false)
	st.t = 2.4
	st.update_particles(0.0)
	st.queue_redraw()
	await _shot("colosseum_01_stage.png")
	st.queue_free()
	await _frames(2)

	# 2. Live battle on the Astral Colosseum: Kaito fires Sunfire at Reina.
	GameState.start_versus("kaito", "reina", 2)
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	b.set_process(false)
	_step(b, 1.05)
	# Let the FIGHT! banner fade before the action frame.
	_step(b, 0.95)
	b.p1.reset_round(470.0, 1)
	b.p2.reset_round(810.0, -1)
	b.p1.meter = 55.0
	b.p2.meter = 64.0
	b._clear_all_press()
	_step(b, 0.05)
	b.p1._start_projectile(false)
	_step(b, 0.3)
	# Let the FIGHT! banner finish fading while the battle stays paused by hand.
	await get_tree().create_timer(0.8).timeout
	await _shot("colosseum_02_battle.png")
	b.queue_free()
	await _frames(2)

	# 3. Arena select: all three cards, with the Astral Colosseum highlighted.
	GameState.start_versus("kaito", "reina", 2)
	var sel: Node = load("res://scenes/character_select.tscn").instantiate()
	add_child(sel)
	sel.set_process(false)
	sel.p1_locked = true
	sel.p2_locked = true
	sel.phase = "stage"
	if sel.preview != null and is_instance_valid(sel.preview):
		sel.preview.visible = false
	sel.stage_cursor = 2
	sel.t = 0.7
	sel.queue_redraw()
	await _shot("colosseum_03_select.png")
	sel.queue_free()
	await _frames(2)

	print("[STAGE] DONE")
	get_tree().quit()

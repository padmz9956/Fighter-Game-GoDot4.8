extends Control
## Renders every special and super projectile side by side for visual review.

class DummyFighter:
	var data: Dictionary
	var player_index: int = 0
	var facing: int = 1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var font: Font = load("res://assets/fonts/PressStart2P-Regular.ttf")
	var big: Font = load("res://assets/fonts/Bangers-Regular.ttf")
	var ids := ["kaito", "titan", "reina", "volt"]
	var cols := 4
	for i in ids.size():
		var id: String = ids[i]
		var cx := 160.0 + float(i) * 315.0
		for row in 2:
			var use_super := row == 1
			var atk: Dictionary = GameData.make_super_attack(id) if use_super else GameData.make_projectile_attack(id, true)
			var d := DummyFighter.new()
			d.data = GameData.get_char(id)
			d.player_index = i % 2
			d.facing = 1
			var p := Projectile.new()
			add_child(p)
			p.setup(d, atk)
			p.z_index = 2
			p.z_as_relative = false
			p.place(cx, 250.0 + float(row) * 260.0)
			p.age = 0.42
			p.queue_redraw()
			last_info.append("%s %s" % [str(atk.get("name", "?")), "SUPER" if use_super else "SPECIAL"])
	_draw_refs = {"font": font, "big": big, "ids": ids}
	queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://tests/proj_gallery.png"))
	print("[GALLERY] saved")
	get_tree().quit()


var last_info: Array = []
var _draw_refs: Dictionary = {}


func _draw() -> void:
	# Dark backdrop with soft grid so sprite silhouettes are easy to judge.
	draw_rect(Rect2(0, 0, 1280, 720), Color("0b0e1e"))
	for gy in 12:
		draw_line(Vector2(0, float(gy) * 60.0), Vector2(1280, float(gy) * 60.0), Color(1, 1, 1, 0.04), 1.0)
	for gx in 16:
		draw_line(Vector2(float(gx) * 80.0, 0), Vector2(float(gx) * 80.0, 720), Color(1, 1, 1, 0.04), 1.0)
	if _draw_refs.is_empty():
		return
	var font: Font = _draw_refs["font"]
	var big: Font = _draw_refs["big"]
	var ids: Array = _draw_refs["ids"]
	draw_string(big, Vector2(36, 52), "SPECIAL & SUPER PROJECTILES", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("ffe14a"))
	for i in ids.size():
		var cx := 160.0 + float(i) * 315.0
		var ch: Dictionary = GameData.get_char(str(ids[i]))
		draw_string(font, Vector2(cx - 110.0, 108.0), str(ch.get("name", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ch.get("color", Color.WHITE))
		var n1: Dictionary = GameData.make_projectile_attack(str(ids[i]), true)
		var n2: Dictionary = GameData.make_super_attack(str(ids[i]))
		draw_string(font, Vector2(cx - 128.0, 345.0), str(n1.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("cfd6ff"))
		draw_string(font, Vector2(cx - 128.0, 610.0), str(n2.get("name", "")) + " (SUPER)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ffe14a"))
		draw_line(Vector2(cx, 130.0), Vector2(cx, 320.0), Color(1, 1, 1, 0.08), 1.0)
		draw_line(Vector2(cx, 390.0), Vector2(cx, 590.0), Color(1, 1, 1, 0.08), 1.0)

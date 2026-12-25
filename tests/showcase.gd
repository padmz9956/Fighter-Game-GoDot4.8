extends Node2D

var frames := 0
var out_path := "res://tests/showcase.png"
var visuals: Array = []

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	var bg := ColorRect.new()
	bg.color = Color("10152d")
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var ids := ["kaito", "titan", "reina", "volt"]
	for i in 4:
		var v := FighterVisual.new()
		v.setup(ids[i], false)
		v.auto_advance = false
		v.position = Vector2(170 + i * 313, 332)
		v.scale = Vector2(0.82, 0.82)
		v.play("idle", 999.0)
		v.anim_time = 0.4
		v.clock = 0.4
		add_child(v)
		visuals.append(v)
	var poses := [["jab", 0.13], ["straight", 0.14], ["hk", 0.17], ["fireball", 0.22]]
	for i in 4:
		var v := FighterVisual.new()
		v.setup(ids[i], false)
		v.auto_advance = false
		v.position = Vector2(170 + i * 313, 706)
		v.scale = Vector2(0.92, 0.92)
		v.play(poses[i][0], 0.3)
		v.anim_time = poses[i][1]
		v.clock = 0.6
		add_child(v)
		visuals.append(v)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 360), Color(0.12, 0.16, 0.34))
	draw_rect(Rect2(0, 360, 1280, 360), Color(0.08, 0.1, 0.22))
	draw_line(Vector2(0, 332), Vector2(1280, 332), Color(0.4, 0.5, 0.8, 0.25), 2.0)
	draw_line(Vector2(0, 706), Vector2(1280, 706), Color(0.4, 0.5, 0.8, 0.25), 2.0)
	for i in 4:
		draw_string(GameData.FONT_UI, Vector2(60 + i * 313, 30), ["IDLE KAITO", "IDLE TITAN", "IDLE REINA", "IDLE VOLT"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffd23f"))
		draw_string(GameData.FONT_UI, Vector2(60 + i * 313, 390), ["JAB", "STRAIGHT", "HEAVY KICK", "FIREBALL"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("4de8f0"))

func _process(_delta: float) -> void:
	frames += 1
	if frames == 5:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(out_path))
		print("saved ", out_path, " ", img.get_size())
		get_tree().quit()

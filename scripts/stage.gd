class_name Stage
extends Node2D
## Animated arcade stage: full-bleed background artwork plus ambient particles and light.

var stage_index: int = 0
var info: Dictionary = {}
var bg: Texture2D = null
var accent: Color = Color("ffbf3f")
var accent2: Color = Color("4de8f0")
var ambient: String = "harbor"
var t: float = 0.0
var motes: Array = []
var petals: Array = []
var _sd: float = 1.0


func setup(index: int) -> void:
	stage_index = index
	info = GameData.get_stage(index)
	ambient = str(info.get("ambient", "harbor"))
	accent = info.get("accent", accent)
	accent2 = info.get("accent2", accent2)
	var path := str(info.get("background", ""))
	if ResourceLoader.exists(path):
		bg = load(path)
	motes.clear()
	petals.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711 + index * 97
	if ambient == "harbor":
		for i in 34:
			motes.append({
				"x": rng.randf_range(0.0, 1280.0),
				"y": rng.randf_range(150.0, 620.0),
				"vx": rng.randf_range(-9.0, 12.0),
				"vy": rng.randf_range(-26.0, -7.0),
				"ph": rng.randf_range(0.0, TAU),
				"sz": rng.randf_range(1.4, 3.4),
				"kind": 1 if i % 3 == 0 else 0,
			})
	elif ambient == "temple":
		for i in 38:
			petals.append({
				"x": rng.randf_range(-60.0, 1340.0),
				"y": rng.randf_range(-30.0, 730.0),
				"vx": rng.randf_range(-38.0, -8.0),
				"vy": rng.randf_range(24.0, 62.0),
				"ph": rng.randf_range(0.0, TAU),
				"rot": rng.randf_range(0.0, TAU),
				"spin": rng.randf_range(-2.2, 2.2),
				"sz": rng.randf_range(5.0, 10.5),
				"c": rng.randi_range(0, 2),
			})
		for i in 14:
			motes.append({
				"x": rng.randf_range(80.0, 1200.0),
				"y": rng.randf_range(280.0, 620.0),
				"vx": rng.randf_range(-10.0, 10.0),
				"vy": rng.randf_range(-22.0, -5.0),
				"ph": rng.randf_range(0.0, TAU),
				"sz": rng.randf_range(1.2, 2.8),
				"kind": 0,
			})
	else:
		# Astral Colosseum: stardust rising off the rune ring (cyan, gold and pink sparks).
		for i in 48:
			motes.append({
				"x": rng.randf_range(70.0, 1210.0),
				"y": rng.randf_range(130.0, 640.0),
				"vx": rng.randf_range(-11.0, 11.0),
				"vy": rng.randf_range(-30.0, -8.0),
				"ph": rng.randf_range(0.0, TAU),
				"sz": rng.randf_range(1.3, 3.6),
				"kind": i % 3,
			})
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	update_particles(delta)
	queue_redraw()


func update_particles(delta: float) -> void:
	for m in motes:
		m["x"] = float(m.x) + (float(m.vx) + sin(t * 1.3 + float(m.ph)) * 9.0) * delta
		m["y"] = float(m.y) + float(m.vy) * delta
		if float(m.y) < 110.0:
			m["y"] = 640.0
			m["x"] = fposmod(float(m.x) + 317.0, 1260.0) + 10.0
		if float(m.x) < -20.0:
			m["x"] = 1300.0
		elif float(m.x) > 1300.0:
			m["x"] = -20.0
	for p in petals:
		p["x"] = float(p.x) + (float(p.vx) + sin(t * 1.25 + float(p.ph)) * 26.0) * delta
		p["y"] = float(p.y) + float(p.vy) * delta
		p["rot"] = float(p.rot) + float(p.spin) * delta
		if float(p.y) > 748.0:
			p["y"] = -24.0
			p["x"] = fposmod(float(p.x) + 413.0 + 170.0 * sin(float(p.ph) * 7.0), 1420.0) - 60.0
		if float(p.x) < -80.0:
			p["x"] = 1370.0
		elif float(p.x) > 1380.0:
			p["x"] = -70.0


func _draw() -> void:
	# Oversized draw so screen shake never reveals an edge.
	if bg != null:
		draw_texture_rect(bg, Rect2(-18, -18, GameData.VIEW_W + 36, GameData.VIEW_H + 36), false)
	else:
		draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), GameData.COL_BG_DARK)
	if ambient == "harbor":
		_draw_harbor()
	elif ambient == "temple":
		_draw_temple()
	else:
		_draw_colosseum()
	# Grounding shade at the very bottom for HUD legibility.
	UIKit.gradient_v(self, Rect2(0, 560, GameData.VIEW_W, 160), Color(0.02, 0.02, 0.06, 0.0), Color(0.02, 0.02, 0.06, 0.55))


func _draw_harbor() -> void:
	# Moon halo
	var pulse := 0.5 + 0.5 * sin(t * 0.9)
	draw_circle(Vector2(640, 128), 186.0, Color(accent2, 0.045 + 0.025 * pulse), true, -1.0, true)
	draw_circle(Vector2(640, 128), 122.0, Color(0.75, 0.93, 1.0, 0.035 + 0.02 * pulse), true, -1.0, true)
	# Shimmering water reflections
	for i in 18:
		var wy := 428.0 + float(i) * 7.0
		var wx := 300.0 + fposmod(float(i) * 113.0 + 40.0, 560.0)
		var wl := 26.0 + 44.0 * absf(sin(float(i) * 2.3 + 0.8))
		var wa := 0.10 + 0.13 * absf(sin(t * 2.1 + float(i) * 0.9))
		var col := Color(0.45, 0.95, 1.0, wa) if i % 3 != 0 else Color(1.0, 0.62, 0.25, wa * 0.85)
		draw_line(Vector2(wx - wl, wy), Vector2(wx + wl, wy), col, 2.0, true)
		if i % 4 == 0:
			var wx2 := 1000.0 - fposmod(float(i) * 97.0, 420.0)
			draw_line(Vector2(wx2 - wl * 0.7, wy + 3.0), Vector2(wx2 + wl * 0.7, wy + 3.0), Color(0.45, 0.95, 1.0, wa * 0.8), 2.0, true)
	# Lantern glows along the pier
	var lanterns := [Vector2(96, 150), Vector2(128, 205), Vector2(178, 246), Vector2(224, 290), Vector2(260, 309),
		Vector2(1203, 150), Vector2(1152, 205), Vector2(1106, 246), Vector2(1064, 290), Vector2(1028, 309)]
	for i in lanterns.size():
		var lp: Vector2 = lanterns[i]
		var la := 0.07 + 0.045 * sin(t * 3.0 + float(i) * 1.3)
		draw_circle(lp, 34.0, Color(1.0, 0.45, 0.15, la), true, -1.0, true)
		draw_circle(lp, 15.0, Color(1.0, 0.62, 0.25, la * 1.2), true, -1.0, true)
	# Soft horizon haze
	UIKit.gradient_v(self, Rect2(0, 350, GameData.VIEW_W, 150), Color(0.2, 0.65, 0.75, 0.0), Color(0.2, 0.65, 0.75, 0.06))
	# Drifting embers and cyan motes
	for m in motes:
		var col2 := Color(0.5, 0.95, 1.0) if int(m.kind) == 1 else Color(1.0, 0.68, 0.28)
		var a := 0.35 + 0.35 * sin(t * 2.4 + float(m.ph))
		var sz := float(m.sz)
		draw_circle(Vector2(float(m.x), float(m.y)), sz * 2.6, Color(col2, 0.12 * a), true, -1.0, true)
		draw_circle(Vector2(float(m.x), float(m.y)), sz, Color(col2, 0.85 * a), true, -1.0, true)


func _draw_temple() -> void:
	# Sun glow
	var pulse := 0.5 + 0.5 * sin(t * 0.8)
	draw_circle(Vector2(640, 228), 190.0, Color(1.0, 0.82, 0.32, 0.045 + 0.025 * pulse), true, -1.0, true)
	draw_circle(Vector2(640, 228), 118.0, Color(1.0, 0.9, 0.5, 0.075 + 0.03 * pulse), true, -1.0, true)
	# Lantern glows
	var lanterns := [Vector2(78, 110), Vector2(310, 165), Vector2(215, 285), Vector2(1215, 110), Vector2(955, 165), Vector2(1030, 285)]
	for i in lanterns.size():
		var lp: Vector2 = lanterns[i]
		var la := 0.075 + 0.04 * sin(t * 2.8 + float(i) * 1.4)
		draw_circle(lp, 56.0, Color(1.0, 0.55, 0.2, la), true, -1.0, true)
		draw_circle(lp, 24.0, Color(1.0, 0.72, 0.32, la * 1.2), true, -1.0, true)
	# Warm dusk haze
	UIKit.gradient_v(self, Rect2(0, 330, GameData.VIEW_W, 220), Color(1.0, 0.45, 0.25, 0.0), Color(1.0, 0.45, 0.25, 0.055))
	# Golden motes
	for m in motes:
		var a := 0.35 + 0.35 * sin(t * 2.2 + float(m.ph))
		var sz := float(m.sz)
		draw_circle(Vector2(float(m.x), float(m.y)), sz * 2.8, Color(1.0, 0.86, 0.45, 0.13 * a), true, -1.0, true)
		draw_circle(Vector2(float(m.x), float(m.y)), sz, Color(1.0, 0.92, 0.6, 0.85 * a), true, -1.0, true)
	# Falling sakura petals
	for p in petals:
		var cols := [Color("ffc0da"), Color("ff93bd"), Color("ffe3ef")]
		var col: Color = cols[int(p.c) % 3]
		_petal(Vector2(float(p.x), float(p.y)), float(p.sz), float(p.rot), col)


func _draw_colosseum() -> void:
	# Moon halo and twin throne glows: cyan from the golden god on the left, gold from the crimson warlord on the right.
	var pulse := 0.5 + 0.5 * sin(t * 0.85)
	draw_circle(Vector2(643, 78), 98.0, Color(0.72, 0.9, 1.0, 0.035 + 0.02 * pulse), true, -1.0, true)
	draw_circle(Vector2(112, 388), 150.0, Color(accent2, 0.035 + 0.025 * pulse), true, -1.0, true)
	draw_circle(Vector2(1168, 388), 150.0, Color(accent, 0.035 + 0.025 * pulse), true, -1.0, true)
	# Glints that circle the arena rune seal: cyan on the left half, gold on the right.
	var cx := 690.0
	var cy := 560.0
	for i in 28:
		var ang := t * 0.22 + float(i) * TAU / 28.0
		var p := Vector2(cx + cos(ang) * 386.0, cy + sin(ang) * 92.0)
		var rune_col := accent2 if p.x < cx else accent
		var tw := 0.35 + 0.45 * absf(sin(t * 2.0 + float(i) * 1.9))
		draw_circle(p, 7.5, Color(rune_col, 0.14 * tw), true, -1.0, true)
		draw_circle(p, 2.2, Color(1.0, 1.0, 1.0, 0.75 * tw), true, -1.0, true)
	# Soft nebula shimmer across the top of the sky.
	UIKit.gradient_v(self, Rect2(0, 0, GameData.VIEW_W, 210), Color(0.55, 0.3, 0.85, 0.05 + 0.04 * pulse), Color(0.55, 0.3, 0.85, 0.0))
	# Rising stardust: cyan wisps from the left, gold embers from the right, pale pink sparks everywhere.
	for m in motes:
		var col2: Color
		match int(m.kind):
			1: col2 = Color(1.0, 0.8, 0.4)
			2: col2 = Color(1.0, 0.65, 0.9)
			_: col2 = Color(0.45, 0.95, 1.0)
		var a := 0.3 + 0.35 * sin(t * 2.3 + float(m.ph))
		var sz := float(m.sz)
		draw_circle(Vector2(float(m.x), float(m.y)), sz * 2.8, Color(col2, 0.13 * a), true, -1.0, true)
		draw_circle(Vector2(float(m.x), float(m.y)), sz, Color(col2, 0.85 * a), true, -1.0, true)


func _petal(c: Vector2, s: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array([
		Vector2(s, 0.0), Vector2(s * 0.3, -s * 0.62), Vector2(-s * 0.75, -s * 0.4),
		Vector2(-s, 0.0), Vector2(-s * 0.75, s * 0.4), Vector2(s * 0.3, s * 0.62)
	])
	var cs := cos(rot)
	var sn := sin(rot)
	var out := PackedVector2Array()
	for q in pts:
		out.append(c + Vector2(q.x * cs - q.y * sn, q.x * sn + q.y * cs))
	draw_colored_polygon(out, Color(col, 0.9))
	out.append(out[0])
	draw_polyline(out, Color(1.0, 0.95, 0.98, 0.55), 1.2, true)

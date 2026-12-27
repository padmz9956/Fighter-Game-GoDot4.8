class_name Projectile
extends Node2D
## Signature special projectiles and multi-hit super projectiles.

var owner_fighter = null
var attack: Dictionary = {}
var style: String = "sunfire"
var dir: int = 1
var base_speed: float = 500.0
var speed: float = 500.0
var size: Vector2 = Vector2(60.0, 52.0)
var hits_left: int = 1
var hits_total: int = 1
var is_super: bool = false
var hit_interval: float = 0.13
var cooldown: float = 0.0
var alive: bool = true
var age: float = 0.0
var life: float = 3.2
var hit_flash: float = 0.0
var stuck_target = null
var base_y: float = 0.0
var color: Color = Color("ff8a1f")
var color2: Color = Color("ffe45c")
var color_dark: Color = Color("b93b12")
var data: Dictionary = {}
var _seed: float = 0.0


func setup(fighter, atk: Dictionary) -> void:
	owner_fighter = fighter
	attack = atk
	style = str(atk.get("style", "sunfire"))
	is_super = bool(atk.get("is_super", false))
	dir = int(fighter.facing)
	base_speed = float(atk.get("speed", 520.0))
	speed = base_speed
	var sz: Array = atk.get("size", [60.0, 52.0])
	size = Vector2(float(sz[0]), float(sz[1]))
	hits_left = int(atk.get("hits", 1))
	hits_total = hits_left
	hit_interval = float(atk.get("cooldown", 0.12))
	life = 4.0 if is_super else 3.2
	data = fighter.data
	color = data.get("effect", Color("ff8a1f"))
	color2 = data.get("effect2", Color("ffe45c"))
	color_dark = color.darkened(0.35)
	_seed = float(fighter.player_index * 37 + 11)
	z_index = 6
	z_as_relative = false
	queue_redraw()


func place(px: float, py: float) -> void:
	position = Vector2(px, py)
	base_y = py
	queue_redraw()


func get_hitbox() -> Rect2:
	return Rect2(position.x - size.x * 0.5, position.y - size.y * 0.5, size.x, size.y)


func tick(delta: float, target) -> void:
	age += delta
	cooldown = maxf(0.0, cooldown - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	if not alive:
		return
	if stuck_target != null and is_instance_valid(stuck_target) and hits_left > 0:
		# Pin multi-hit supers onto the target so every hit connects.
		position.x = stuck_target.x - float(dir) * size.x * 0.2
		position.y = base_y
		if stuck_target.state == "ko" or stuck_target.health <= 0.0:
			alive = false
	else:
		position.x += float(dir) * speed * delta
	if position.x < -220.0 or position.x > 1500.0 or age > life:
		alive = false
	queue_redraw()


func register_contact(target) -> void:
	hits_left -= 1
	hit_flash = 0.12
	if hits_left <= 0:
		alive = false
		return
	cooldown = hit_interval
	stuck_target = target
	base_y = position.y


func _r(i: int) -> float:
	var x := sin(float(i) * 12.9898 + _seed * 4.1414) * 43758.5453
	return x - floor(x)


func _poly(pts: Array, col: Color, outline_w: float = 0.0, outline_col: Color = Color("140f20")) -> void:
	if pts.size() < 3:
		return
	var pv := PackedVector2Array(pts)
	draw_colored_polygon(pv, col)
	if outline_w > 0.0:
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, outline_col, outline_w, true)


func _diamond(c: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
	var cs := cos(rot)
	var sn := sin(rot)
	var ax := Vector2(cs, sn) * rx
	var ay := Vector2(-sn, cs) * ry
	draw_colored_polygon(PackedVector2Array([c - ay, c + ax, c + ay, c - ax]), col)


func _circle(c: Vector2, rad: float, col: Color) -> void:
	if rad > 0.2:
		draw_circle(c, rad, col, true, -1.0, true)


func _crescent(center: Vector2, r_out: float, r_in: float, a0: float, a1: float, steps: int = 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var a := lerpf(a0, a1, float(i) / float(steps))
		pts.append(center + Vector2(cos(a), sin(a)) * r_out)
	for i in steps + 1:
		var a := lerpf(a1, a0, float(i) / float(steps))
		pts.append(center + Vector2(cos(a), sin(a)) * r_in)
	return pts


func _draw() -> void:
	match style:
		"sunfire":
			_draw_sun(false)
		"super_sunfire":
			_draw_sun(true)
		"quake":
			_draw_quake(false)
		"super_quake":
			_draw_quake(true)
		"gale":
			_draw_gale(false)
		"super_gale":
			_draw_gale(true)
		"bolt":
			_draw_bolt(false)
		"super_storm":
			_draw_bolt(true)
		_:
			_draw_sun(false)


func _draw_sun(big: bool) -> void:
	var t := age
	var rad := minf(size.x, size.y) * (0.42 if big else 0.48)
	var back := -float(dir)
	var spin := t * 5.2 * float(dir)
	# Trailing flames
	var trail_n := 9 if big else 6
	for i in trail_n:
		var u := float(i) / float(trail_n)
		var trail_x := back * (rad * 0.9 + u * size.x * (1.75 if big else 1.35) + sin(t * 19.0 + float(i) * 1.7) * 5.0)
		var trail_y := sin(t * 13.0 + float(i) * 1.4) * rad * 0.38 * (1.0 - u * 0.45)
		var tr := rad * (0.72 - u * 0.55)
		_circle(Vector2(trail_x, trail_y), tr * 1.35, Color(color_dark, 0.35 * (1.0 - u)))
		_circle(Vector2(trail_x, trail_y), tr, Color(color, 0.7 * (1.0 - u)))
		if i % 2 == 0:
			_circle(Vector2(trail_x, trail_y), tr * 0.55, Color(color2, 0.8 * (1.0 - u)))
	for i in 8:
		var u2 := float(i) / 8.0
		var p := Vector2(back * (rad + u2 * size.x * 1.25), sin(t * 16.0 + float(i) * 2.0) * rad * 0.6)
		_diamond(p, rad * 0.15 * (1.0 - u2 * 0.5), rad * 0.15 * (1.0 - u2 * 0.5), t * 4.0 + float(i), Color(color2, 0.75 * (1.0 - u2 * 0.7)))
	# Outer halo
	_circle(Vector2.ZERO, rad * (1.75 if big else 1.55), Color(color, 0.18))
	_circle(Vector2.ZERO, rad * (1.32 if big else 1.22), Color(color, 0.55))
	# Rotating flame spikes
	var spikes := 14 if big else 10
	for i in spikes:
		var a := spin + float(i) * TAU / float(spikes)
		var inner := rad * 0.86
		var outer := rad * (1.5 + 0.28 * sin(t * 18.0 + float(i) * 1.9)) * (1.18 if big else 1.0)
		var spread := 0.24
		var tip := Vector2(cos(a), sin(a)) * outer
		var p1 := Vector2(cos(a - spread), sin(a - spread)) * inner
		var p2 := Vector2(cos(a + spread), sin(a + spread)) * inner
		var col := color2 if i % 2 == 0 else color
		_poly([p1, tip, p2], Color(col, 0.92), 4.0, Color(color_dark, 0.95))
	# Core
	_circle(Vector2.ZERO, rad * 0.98, color)
	_circle(Vector2(rad * 0.08, -rad * 0.06), rad * 0.72, color2)
	_circle(Vector2(rad * 0.16, -rad * 0.12), rad * 0.46, Color("fffbe8"))
	# Swirling arcs
	draw_arc(Vector2.ZERO, rad * 0.8, spin, spin + 2.3, 18, Color(color_dark, 0.75), rad * 0.14, true)
	draw_arc(Vector2.ZERO, rad * 0.72, spin + PI, spin + PI + 1.8, 16, Color(1, 0.98, 0.86, 0.8), rad * 0.1, true)
	if big:
		draw_arc(Vector2.ZERO, rad * 1.62, -spin * 0.6, -spin * 0.6 + 4.8, 30, Color(color2, 0.65), rad * 0.09, true)
		draw_arc(Vector2.ZERO, rad * 1.92, spin * 0.4, spin * 0.4 + 2.4, 24, Color(color, 0.55), rad * 0.07, true)
	if hit_flash > 0.0:
		_circle(Vector2.ZERO, rad * 1.4, Color(1, 1, 1, 0.45))


func _draw_quake(big: bool) -> void:
	var t := age
	var w := size.x
	var h := size.y
	var ground := h * 0.5
	var back := -float(dir)
	# inner glow behind the rocks
	_circle(Vector2(0, ground - h * 0.3), w * 0.48, Color(color, 0.2))
	# trailing ground dust / cracks
	for i in 5:
		var tx := back * (w * 0.55 + float(i) * w * 0.22)
		draw_line(Vector2(tx, ground - 3.0), Vector2(tx + back * w * 0.14, ground - 3.0 + sin(t * 12.0 + float(i)) * 5.0), Color(color_dark, 0.55 * (1.0 - float(i) * 0.16)), 6.0, true)
	# jagged rock spikes
	var spikes := 9 if big else 7
	for layer in 2:
		for i in spikes:
			var fx := -w * 0.46 + (float(i) + 0.5) * (w * 0.92 / float(spikes))
			var env := 1.0 - absf(fx / (w * 0.52)) * 0.35
			var jitter := sin(t * 15.0 + float(i) * 2.1 + float(layer)) * 5.0
			var hh := h * env * (0.5 + 0.42 * absf(sin(float(i) * 1.9 + float(layer) * 2.0 + 0.7)))
			var base_y := ground - float(layer) * 6.0
			var half := w / float(spikes) * (0.44 if layer == 0 else 0.6)
			var tip := Vector2(fx + jitter, base_y - hh)
			var col := color if layer == 0 else color.lightened(0.16)
			if not big and layer == 0:
				col = color_dark.lerp(color, 0.45)
			_poly([Vector2(fx - half, base_y), tip, Vector2(fx + half, base_y)], col, 5.0, Color("140f20"))
			# gold energy crack
			if (i + layer) % 2 == 0:
				draw_polyline(PackedVector2Array([Vector2(fx - half * 0.3, base_y - 5.0), Vector2(fx + jitter * 0.4, base_y - hh * 0.55), Vector2(fx + half * 0.15, base_y - hh * 0.8)]), Color(color2, 0.95), 4.0 if big else 3.0, true)
			# bright top highlight
			draw_line(tip, tip + Vector2(half * 0.45, hh * 0.35), Color(color2, 0.8), 3.0, true)
	# Forward crest crescent
	var crest := _crescent(Vector2(0, ground - h * 0.15), w * 0.46, w * 0.28, -2.35 * float(dir), -0.35 * float(dir) if dir > 0 else 0.35, 10)
		# angle handling kept simple: mirror via points
	var crest_pts: Array = []
	for k in 11:
		var a := lerpf(-2.35, -0.35, float(k) / 10.0)
		crest_pts.append(Vector2(cos(a) * w * 0.48 * float(dir) + float(dir) * w * 0.05, sin(a) * h * 0.46 + ground - h * 0.14))
	for k in 11:
		var a := lerpf(-0.45, -2.25, float(k) / 10.0)
		crest_pts.append(Vector2(cos(a) * w * 0.34 * float(dir) + float(dir) * w * 0.05, sin(a) * h * 0.34 + ground - h * 0.14))
	_poly(crest_pts, Color(color, 0.88), 5.0, Color("140f20"))
	# front glowing core + flying shards
	_circle(Vector2(float(dir) * w * 0.16, ground - h * 0.35), w * (0.19 if big else 0.15), Color(color2, 0.9))
	_circle(Vector2(float(dir) * w * 0.16, ground - h * 0.35), w * (0.09 if big else 0.07), Color(1, 1, 0.9, 0.95))
	for i in (8 if big else 5):
		var p := Vector2(-w * 0.3 + _r(i) * w * 0.8, ground - h * (0.55 + _r(i + 9) * 0.45 + u_phase(i)))
		_diamond(p, 7.0 if big else 5.5, 7.0 if big else 5.5, t * 5.0 + float(i), Color(color2 if i % 2 == 0 else color, 0.92))
	if big:
		draw_arc(Vector2(0, ground - h * 0.25), w * 0.5, PI, TAU, 24, Color(color2, 0.6), 7.0, true)
		draw_arc(Vector2(0, ground - h * 0.12), w * 0.6, PI, TAU, 24, Color(color, 0.45), 5.0, true)
	if hit_flash > 0.0:
		_circle(Vector2(0, ground - h * 0.35), w * 0.4, Color(1, 1, 1, 0.4))


func u_phase(i: int) -> float:
	return 0.15 * sin(age * 9.0 + float(i) * 1.7)


func _draw_gale(big: bool) -> void:
	var t := age
	var rad := minf(size.x, size.y) * (0.43 if big else 0.4)
	var back := -float(dir)
	var spin := t * 10.0 * float(dir)
	# trail
	for i in (8 if big else 5):
		var tx := back * (rad * 1.1 + float(i) * rad * 0.55)
		var ty := sin(t * 16.0 + float(i) * 1.5) * rad * 0.34
		var cpts := _crescent(Vector2(tx, ty), rad * (0.62 - float(i) * 0.07), rad * 0.4, -1.2, 1.2, 8)
		draw_colored_polygon(cpts, Color(color if i % 2 == 0 else color2, 0.55 * (1.0 - float(i) / float(8 if big else 6))))
	# main spinning crescent blades
	var blades := 5 if big else 3
	for k in blades:
		var a_mid := spin + float(k) * TAU / float(blades)
		var pts := _crescent(Vector2.ZERO, rad * (1.55 if big else 1.45), rad * (1.05 if big else 0.95), a_mid - 0.95, a_mid + 0.95, 12)
		draw_colored_polygon(pts, Color(color2 if k % 2 == 1 else color, 0.92))
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, Color(color_dark, 0.95), 4.5, true)
		# white-hot edge arc
		draw_arc(Vector2.ZERO, rad * (1.57 if big else 1.47), a_mid - 0.8, a_mid + 0.8, 16, Color(1, 1, 1, 0.85), 3.0, true)
	# center vortex
	_circle(Vector2.ZERO, rad * 1.05, Color(color, 0.25))
	_circle(Vector2.ZERO, rad * 0.7, Color(color2, 0.55))
	_circle(Vector2.ZERO, rad * 0.34, Color(1, 1, 1, 0.9))
	draw_arc(Vector2.ZERO, rad * 0.86, -spin * 1.3, -spin * 1.3 + 4.2, 24, Color(color2, 0.85), rad * 0.1, true)
	draw_arc(Vector2.ZERO, rad * 1.22, spin * 0.8, spin * 0.8 + 2.8, 22, Color(color, 0.75), rad * 0.08, true)
	# Frost runes orbiting the eye of the storm.
	var rune_n := 6 if big else 4
	for i in rune_n:
		var ra := -spin * 0.9 + float(i) * TAU / float(rune_n)
		var rp := Vector2(cos(ra), sin(ra)) * rad * 0.62
		_diamond(rp, rad * 0.12, rad * 0.05, ra, Color(1, 1, 1, 0.9))
	if big:
		draw_arc(Vector2.ZERO, rad * 1.95, spin * 0.5, spin * 0.5 + 5.2, 34, Color(color2, 0.6), rad * 0.07, true)
		for i in 10:
			var a := -spin * 0.7 + float(i) * TAU / 10.0
			var d := rad * (1.6 + 0.25 * sin(t * 13.0 + float(i) * 2.0))
			_diamond(Vector2(cos(a), sin(a)) * d, 8.0, 8.0, a, Color(color2, 0.85))
	if hit_flash > 0.0:
		_circle(Vector2.ZERO, rad * 1.3, Color(1, 1, 1, 0.4))


func _draw_bolt(big: bool) -> void:
	var t := age
	var rad := minf(size.x, size.y) * (0.36 if big else 0.34)
	var back := -float(dir)
	var spin := t * 7.0 * float(dir)
	# trail bolts behind
	for k in (4 if big else 3):
		var pts := PackedVector2Array()
		var bx := back * rad * 1.1
		for s in 5:
			pts.append(Vector2(bx - back * float(s) * rad * 0.55, sin(t * 24.0 + float(k) * 2.1 + float(s) * 2.3) * rad * 0.55))
		draw_polyline(pts, Color(color_dark, 0.7 * (1.0 - float(k) * 0.15)), 9.0, true)
		draw_polyline(pts, Color(color2, 0.9 * (1.0 - float(k) * 0.15)), 4.5, true)
	# halo
	_circle(Vector2.ZERO, rad * (2.1 if big else 1.85), Color(color, 0.16))
	_circle(Vector2.ZERO, rad * 1.45, Color(color, 0.45))
	# crackling radial bolts
	var bolts := 9 if big else 7
	for i in bolts:
		var a := spin + float(i) * TAU / float(bolts)
		var p0 := Vector2(cos(a), sin(a)) * rad * 0.6
		var a2 := a + 0.28 * sin(t * 21.0 + float(i) * 2.4)
		var p1 := Vector2(cos(a2), sin(a2)) * rad * 1.25
		var a3 := a - 0.24 * sin(t * 17.0 + float(i) * 1.3)
		var p2 := Vector2(cos(a3), sin(a3)) * rad * (2.0 + 0.35 * sin(t * 15.0 + float(i)))
		draw_polyline(PackedVector2Array([p0, p1, p2]), Color(color_dark, 0.9), 8.0, true)
		draw_polyline(PackedVector2Array([p0, p1, p2]), color2, 4.5 if big else 3.8, true)
		draw_polyline(PackedVector2Array([p0, p1, p2]), Color(1, 1, 1, 0.9), 2.0, true)
	# core orb
	_circle(Vector2.ZERO, rad * 1.05, color)
	_circle(Vector2(-rad * 0.12, -rad * 0.12), rad * 0.8, color2)
	_circle(Vector2(-rad * 0.2, -rad * 0.2), rad * 0.46, Color(1, 1, 0.9, 0.96))
	# white-hot inner zigzag
	var zig := PackedVector2Array([Vector2(-rad * 0.5, rad * 0.25), Vector2(-rad * 0.12, -rad * 0.18), Vector2(-rad * 0.02, rad * 0.08), Vector2(rad * 0.45, -rad * 0.35)])
	draw_polyline(zig, Color(1, 1, 1, 0.9), 4.5, true)
	# sparks
	for i in (10 if big else 6):
		var a := _r(i) * TAU + t * 2.0
		var d := rad * (1.35 + _r(i + 7) * 0.9 + 0.2 * sin(t * 18.0 + float(i)))
		_diamond(Vector2(cos(a), sin(a)) * d, 6.5, 6.5, a, Color(color2 if i % 2 == 0 else Color.WHITE, 0.9))
	if big:
		draw_arc(Vector2.ZERO, rad * 1.85, -spin * 0.7, -spin * 0.7 + 4.9, 30, Color(color2, 0.6), rad * 0.12, true)
		draw_arc(Vector2.ZERO, rad * 2.25, spin * 0.5, spin * 0.5 + 2.8, 24, Color(color, 0.5), rad * 0.09, true)
	if hit_flash > 0.0:
		_circle(Vector2.ZERO, rad * 1.6, Color(1, 1, 1, 0.45))

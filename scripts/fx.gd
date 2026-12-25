class_name FX
extends Node2D
## Lightweight, code-drawn impact, dust and spark effects.

var kind: String = "hit"
var color: Color = Color("ffb13b")
var color2: Color = Color("fff3d6")
var age: float = 0.0
var life: float = 0.34
var fx_size: float = 1.0
var fx_seed: int = 1
var base_rot: float = 0.0
var vel: Vector2 = Vector2.ZERO
var drag: float = 4.0


func setup(p_kind: String, p_pos: Vector2, p_color: Color = Color("ffb13b"), p_color2: Color = Color("fff3d6"), p_life: float = 0.34, p_size: float = 1.0, p_rot: float = 0.0, p_seed: int = 1) -> void:
	kind = p_kind
	position = p_pos
	color = p_color
	color2 = p_color2
	life = maxf(0.05, p_life)
	fx_size = p_size
	base_rot = p_rot
	fx_seed = p_seed
	z_index = 12
	z_as_relative = false
	queue_redraw()


func _process(delta: float) -> void:
	age += delta
	if vel.length_squared() > 1.0:
		position += vel * delta
		vel = vel.lerp(Vector2.ZERO, clampf(drag * delta, 0.0, 1.0))
	if age >= life:
		queue_free()
		return
	queue_redraw()


func _h(i: int) -> float:
	var x := sin(float(i * 127 + fx_seed * 311) * 12.9898 + float(fx_seed) * 78.233) * 43758.5453
	return x - floor(x)


func _star(center: Vector2, r_out: float, r_in: float, points: int, rot: float, col: Color) -> void:
	if r_out <= 0.1:
		return
	var pts := PackedVector2Array()
	for i in points * 2:
		var r := r_out if i % 2 == 0 else r_in
		var a := rot + TAU * float(i) / float(points * 2)
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)


func _diamond(center: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
	if rx <= 0.1:
		return
	var c := cos(rot)
	var s := sin(rot)
	var ax := Vector2(c, s) * rx
	var ay := Vector2(-s, c) * ry
	draw_colored_polygon(PackedVector2Array([center - ay, center + ax, center + ay, center - ax]), col)


func _ring(center: Vector2, radius: float, width: float, col: Color) -> void:
	if radius > 1.0 and width > 0.1:
		draw_arc(center, radius, 0.0, TAU, 36, col, width, true)


func _draw() -> void:
	var u := clampf(age / life, 0.0, 1.0)
	var inv := 1.0 - u
	var s := fx_size
	match kind:
		"hit":
			_fx_burst(u, inv, s, 9, 46.0, 0.34)
		"heavy":
			_fx_burst(u, inv, s, 13, 70.0, 0.4)
			# square debris
			for i in 7:
				var a := base_rot + 0.4 + _h(i) * TAU
				var d := (18.0 + _h(i + 20) * 58.0) * s * (0.4 + u * 1.1)
				var p := Vector2(cos(a), sin(a)) * d + Vector2(0, 26.0 * u * u * s)
				_diamond(p, 7.5 * s * inv, 7.5 * s * inv, a + u * 5.0, Color(color2 if i % 2 == 0 else color, inv * 0.95))
		"block":
			var center := Vector2.ZERO
			for k in 3:
				var a0 := base_rot - 1.05 + float(k) * 0.25
				var rad := (24.0 + 30.0 * u + float(k) * 7.0) * s
				draw_arc(center, rad, a0, a0 + 1.3, 16, Color(color2 if k == 1 else color, inv * 0.95), 7.0 * s * inv + 1.5, true)
			for i in 5:
				var a := base_rot + (_h(i) - 0.5) * 2.2
				var d := (16.0 + _h(i + 9) * 42.0) * s * (0.35 + u)
				var p := Vector2(cos(a), sin(a)) * d
				_diamond(p, 6.0 * s * inv, 2.4 * s * inv, a, Color(color2, inv * 0.95))
			_ring(center, (18.0 + 34.0 * u) * s, 3.0 * inv * s, Color(color2, inv * 0.6))
		"dust":
			for i in 6:
				var ang := _h(i) * TAU
				var d := (8.0 + _h(i + 4) * 46.0) * s * (0.3 + u * 0.9)
				var p := Vector2(cos(ang) * d, -abs(sin(ang)) * d * 0.45 - u * 18.0 * s)
				draw_circle(p, (7.0 + _h(i + 8) * 10.0) * s * (0.5 + u * 0.7), Color(color, inv * 0.42), true, -1.0, true)
			for i in 4:
				var a := -PI + _h(i + 15) * PI
				var d2 := (20.0 + _h(i + 3) * 50.0) * s * (0.35 + u)
				_diamond(Vector2(cos(a), sin(a) * 0.4) * d2 + Vector2(0, -u * 20.0), 5.5 * s * inv, 2.5 * s * inv, a, Color(color2, inv * 0.8))
		"clash":
			_fx_burst(u, inv, s, 12, 86.0, 0.42)
			_ring(Vector2.ZERO, (26.0 + 92.0 * u) * s, 8.0 * inv * s, Color(color2, inv * 0.9))
			_ring(Vector2.ZERO, (10.0 + 60.0 * u) * s, 5.0 * inv * s, Color(color, inv * 0.85))
			for i in 9:
				var a := _h(i + 3) * TAU
				var d := (24.0 + _h(i + 11) * 80.0) * s * (0.3 + u * 1.3)
				_diamond(Vector2(cos(a), sin(a)) * d, 8.0 * s * inv, 8.0 * s * inv, a + u * 6.0, Color(color2 if i % 2 == 0 else color, inv))
		"super_hit":
			_fx_burst(u, inv, s, 16, 112.0, 0.43)
			_ring(Vector2.ZERO, (22.0 + 120.0 * u) * s, 9.0 * inv * s, Color(color, inv * 0.9))
			_ring(Vector2.ZERO, (10.0 + 76.0 * u) * s, 5.0 * inv * s, Color(color2, inv * 0.95))
			for i in 12:
				var a := base_rot + float(i) * TAU / 12.0 + u * 1.6
				var d0 := (34.0 + 30.0 * u) * s
				var d1 := d0 + (62.0 * inv + 8.0) * s
				draw_line(Vector2(cos(a), sin(a)) * d0, Vector2(cos(a), sin(a)) * d1, Color(color2 if i % 2 == 0 else color, inv * 0.95), 5.5 * inv * s + 1.0, true)
		"super_explode":
			_fx_burst(u, inv, s, 18, 170.0, 0.45)
			_ring(Vector2.ZERO, (36.0 + 190.0 * u) * s, 14.0 * inv * s, Color(color, inv * 0.9))
			_ring(Vector2.ZERO, (20.0 + 130.0 * u) * s, 9.0 * inv * s, Color(color2, inv * 0.95))
			_ring(Vector2.ZERO, (8.0 + 74.0 * u) * s, 5.0 * inv * s, Color(1, 1, 1, inv * 0.85))
			for i in 16:
				var a := _h(i + 7) * TAU
				var d := (50.0 + _h(i + 21) * 150.0) * s * (0.2 + u * 1.25)
				var p := Vector2(cos(a), sin(a)) * d + Vector2(0, 40.0 * u * u * s)
				_diamond(p, 11.0 * s * inv, 11.0 * s * inv, a + u * 5.0, Color(color2 if i % 2 == 0 else color, inv * 0.95))
		"ko":
			_ring(Vector2.ZERO, (26.0 + 190.0 * u) * s, 16.0 * inv * s, Color(1, 1, 1, inv * 0.9))
			_ring(Vector2.ZERO, (18.0 + 120.0 * u) * s, 9.0 * inv * s, Color(color, inv * 0.9))
			_fx_burst(u, inv, s, 14, 120.0, 0.38)
		"spark":
			for i in 4:
				var a := base_rot + (_h(i) - 0.5) * 1.1
				var d := (14.0 + 38.0 * u) * s
				draw_line(Vector2(cos(a), sin(a)) * (d * 0.55), Vector2(cos(a), sin(a)) * d, Color(color, inv * 0.9), 3.5 * inv * s + 0.6, true)
			_diamond(Vector2.ZERO, 8.0 * s * inv, 8.0 * s * inv, base_rot, Color(color2, inv))
		"ring":
			_ring(Vector2.ZERO, (8.0 + 70.0 * u) * s, 7.0 * inv * s, Color(color, inv * 0.85))
		_:
			_fx_burst(u, inv, s, 9, 46.0, 0.34)


func _fx_burst(u: float, inv: float, s: float, points: int, length: float, thick: float) -> void:
	var rot := base_rot + u * 1.4
	var outer := (length * (0.45 + 0.55 * u)) * s
	_star(Vector2.ZERO, outer, outer * 0.46, points, rot, Color(color, inv * 0.95))
	_star(Vector2.ZERO, outer * 0.68, outer * 0.3, points, rot + 0.3, Color(color2, inv * 0.95))
	_star(Vector2.ZERO, outer * 0.34, outer * 0.16, points - 2, rot + 0.7, Color(1, 1, 1, inv))
	draw_circle(Vector2.ZERO, outer * 0.2, Color(1, 1, 1, inv), true, -1.0, true)
	for i in points:
		var a := rot + float(i) * TAU / float(points)
		var r0 := outer * 0.65
		var r1 := outer * (1.15 + 0.55 * u)
		draw_line(Vector2(cos(a), sin(a)) * r0, Vector2(cos(a), sin(a)) * r1, Color(color2 if i % 2 == 0 else color, inv * 0.9), (thick * 22.0) * inv * s + 1.5, true)

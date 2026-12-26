class_name AuraFX
extends Node2D
## Full-meter energy aura drawn behind a fighter, in the style of a Dragon Ball Z
## Super Saiyan power-up: a tall jagged flame crown around the body, a white-hot
## core, a gold outer flame and small crackling lightning bolts.
##
## Reuse for any character: the colours come from GameData.aura_colors(data)
## (optional "aura_color" / "aura_color2" keys in GameData.CHARACTERS, falling back
## to the character's "effect" / "effect2" colours), so a new fighter gets the glow
## with no extra code. Change the colours per character in game_data.gd, or call
## Fighter.set_aura_colors() / AuraFX.set_colors() at runtime.
##
## The animation is driven by tick(delta) from Fighter.update(), so the aura
## freezes in pause, hitstop and super freeze together with the fighter.

var aura_color: Color = Color("ffb52e")
var aura_color2: Color = Color("fff1a8")
var active: bool = false
var intensity: float = 0.0
var t: float = 0.0
var body_h: float = 320.0
var body_w: float = 64.0
var fx_seed: int = 1
var fade_speed: float = 7.0

# Flame tongues around the body, back to front.
# [base_x (in w), base_y (in h), tip_x (in w), tip_y (in h), half_width (in w), bend (in w)]
const TONGUES: Array = [
	# Low side flames along the legs and hips.
	[-0.55, -0.02, -0.98, -0.58, 0.42, -0.22],
	[0.55, -0.02, 0.98, -0.58, 0.42, 0.22],
	[-0.80, -0.18, -1.55, -0.42, 0.40, -0.30],
	[0.80, -0.18, 1.55, -0.42, 0.40, 0.30],
	# Shoulder flames flaring out and up.
	[-0.72, -0.28, -1.38, -0.88, 0.42, -0.28],
	[0.72, -0.28, 1.38, -0.88, 0.42, 0.28],
	[-0.50, -0.20, -0.92, -1.08, 0.42, -0.20],
	[0.50, -0.20, 0.92, -1.08, 0.42, 0.20],
	# Secondary tongues for a jagged, less symmetric outline.
	[-0.66, -0.10, -1.18, -0.66, 0.34, -0.26],
	[0.66, -0.10, 1.18, -0.66, 0.34, 0.26],
	[-0.38, -0.14, -0.76, -1.14, 0.34, -0.16],
	[0.38, -0.14, 0.76, -1.14, 0.34, 0.16],
	# Crown: tall centre flames rising above the head.
	[-0.26, -0.10, -0.56, -1.24, 0.46, -0.16],
	[0.26, -0.10, 0.56, -1.24, 0.46, 0.16],
	[0.0, -0.10, 0.0, -1.34, 0.50, 0.0],
]

# Lightning bolts around the body: [start (in w, h), drift (in w, h)].
const BOLTS: Array = [
	[Vector2(-1.02, -0.80), Vector2(-0.52, 0.58)],
	[Vector2(0.98, -0.64), Vector2(0.52, -0.52)],
	[Vector2(0.96, -0.26), Vector2(0.60, 0.30)],
	[Vector2(-0.86, -0.20), Vector2(-0.55, 0.24)],
	[Vector2(-0.34, -1.16), Vector2(-0.50, -0.22)],
]


func configure(primary: Color, highlight: Color, p_height: float, p_width: float, p_seed: int = 1) -> void:
	body_h = maxf(120.0, p_height)
	body_w = maxf(30.0, p_width)
	fx_seed = p_seed
	z_as_relative = true
	z_index = -1
	visible = false
	set_colors(primary, highlight)


func set_colors(primary: Color, highlight: Color = Color(0, 0, 0, 0)) -> void:
	aura_color = primary
	aura_color2 = highlight if highlight.a > 0.0 else primary.lightened(0.55)
	queue_redraw()


func tick(delta: float) -> void:
	t += delta
	intensity = move_toward(intensity, 1.0 if active else 0.0, delta * fade_speed)
	var show: bool = intensity > 0.005
	if show != visible:
		visible = show
	if show:
		queue_redraw()


func _h(i: int) -> float:
	var x := sin(float(i * 127 + fx_seed * 311) * 12.9898 + float(fx_seed) * 78.233) * 43758.5453
	return x - floor(x)


func _diamond(center: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
	if rx <= 0.1:
		return
	var c := cos(rot)
	var s := sin(rot)
	var ax := Vector2(c, s) * rx
	var ay := Vector2(-s, c) * ry
	draw_colored_polygon(PackedVector2Array([center - ay, center + ax, center + ay, center - ax]), col)


## Flame tongue polygon: wide rounded base, pinched waist, sharp tip, bent sideways.
func _flame_poly(base: Vector2, tip: Vector2, half_w: float, bend: float) -> PackedVector2Array:
	var axis: Vector2 = tip - base
	var length: float = maxf(axis.length(), 1.0)
	var dir: Vector2 = axis / length
	var side := Vector2(-dir.y, dir.x)
	# Local points: x = lateral fraction of half_w, y = distance along the tongue (0 base .. 1 tip).
	var left_local := [Vector2(-1.0, 0.0), Vector2(-1.12, 0.28), Vector2(-0.72, 0.58), Vector2(-0.30, 0.84), Vector2(0.0, 1.0)]
	var right_local := [Vector2(0.32, 0.82), Vector2(0.78, 0.55), Vector2(1.08, 0.27), Vector2(1.0, 0.0)]
	var pts := PackedVector2Array()
	for p in left_local:
		var u: float = p.y
		pts.append(base + dir * (u * length) + side * (p.x * half_w + bend * sin(u * PI) * 0.6))
	for p in right_local:
		var u: float = p.y
		pts.append(base + dir * (u * length) + side * (p.x * half_w + bend * sin(u * PI) * 0.6))
	return pts


func _draw() -> void:
	if intensity <= 0.004:
		return
	var a: float = clampf(intensity, 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(t * 5.2)
	var breathe: float = 1.0 + 0.04 * pulse
	var c1 := aura_color
	var c2 := aura_color2
	var hot: Color = c2.lerp(Color(1, 1, 1), 0.45)
	var w := body_w
	var h := body_h
	var waist: Vector2 = Vector2(0.0, -h * 0.46)

	# Soft halo glow behind everything.
	draw_set_transform(waist, 0.0, Vector2(1.0, 1.55))
	draw_circle(Vector2.ZERO, w * 2.05 * breathe, Color(c1, 0.10 * a), true, -1.0, true)
	draw_circle(Vector2.ZERO, w * 1.50 * breathe, Color(c1, 0.16 * a), true, -1.0, true)
	draw_circle(Vector2.ZERO, w * 1.05 * breathe, Color(c2, 0.13 * a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Flame crown: each tongue has a saturated outer layer with a crisp edge and a pale hot core.
	for i in TONGUES.size():
		var tg: Array = TONGUES[i]
		var ph: float = float(i) * 1.37 + _h(i + 7) * 2.0
		var flick: float = 1.0 + 0.06 * sin(t * 8.5 + ph) + 0.03 * sin(t * 15.5 + ph * 2.1)
		var sway: float = (0.030 * sin(t * 4.2 + ph * 1.7) + 0.012 * sin(t * 9.1 + ph)) * h
		var base := Vector2(float(tg[0]) * w, float(tg[1]) * h)
		var tip_x: float = float(tg[2]) * w + (_h(i + 19) - 0.5) * 0.14 * w
		var tip_h: float = float(tg[3]) * (1.0 + (_h(i + 29) - 0.5) * 0.10)
		var tip := Vector2(tip_x + sway * (0.45 + 0.55 * absf(float(tg[2]))), tip_h * h * flick)
		var hw: float = float(tg[4]) * w
		var bend: float = float(tg[5]) * w
		var outer := _flame_poly(base, tip, hw, bend)
		draw_colored_polygon(outer, Color(c1, 0.76 * a))
		var loop := outer.duplicate()
		loop.append(outer[0])
		draw_polyline(loop, Color(c1.darkened(0.08), 0.92 * a), 3.0, true)
		# Pale inner flame sits inside the tongue, leaving the outer colour as a rim.
		var axis: Vector2 = tip - base
		var inner := _flame_poly(base + axis * 0.04, base + axis * 0.82, hw * 0.56, bend * 0.6)
		draw_colored_polygon(inner, Color(hot, 0.88 * a))

	# White-hot glow right behind the torso.
	draw_set_transform(waist, 0.0, Vector2(1.0, 1.62))
	draw_circle(Vector2.ZERO, w * 0.86 * breathe, Color(hot, 0.46 * a), true, -1.0, true)
	draw_circle(Vector2.ZERO, w * 0.58 * breathe, Color(1, 1, 1, 0.32 * a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Soft ground ring at the feet.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.24))
	var ring_r := w * (1.95 + 0.14 * pulse)
	draw_circle(Vector2.ZERO, ring_r * 0.72, Color(c1, 0.16 * a), true, -1.0, true)
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 44, Color(c1, 0.36 * a), 4.0, true)
	draw_arc(Vector2.ZERO, ring_r * 0.78, 0.0, TAU, 36, Color(c2, 0.48 * a), 2.4, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Crackling lightning bolts: pale edge with a white core, re-jittered often.
	var bolt_edge: Color = c2.lerp(Color(0.62, 0.86, 1.0), 0.45)
	var jit: int = int(floor(t * 16.0))
	for k in BOLTS.size():
		var cyc: float = fposmod(t * 1.9 + float(k) * 0.41, 1.0)
		if cyc > 0.42:
			continue
		var fade: float = sin(clampf(cyc / 0.42, 0.0, 1.0) * PI)
		var b_vec: Array = BOLTS[k]
		var b0: Vector2 = Vector2(b_vec[0].x * w, b_vec[0].y * h)
		var drift: Vector2 = Vector2(b_vec[1].x * w, b_vec[1].y * h)
		var dir: Vector2 = drift.normalized()
		var perp := Vector2(-dir.y, dir.x)
		var seg: float = drift.length() / 2.7
		var pts := PackedVector2Array([b0])
		var p := b0
		for j in 3:
			var step: float = seg * (0.75 + 0.5 * _h(k * 31 + j + jit * 7))
			var off: float = seg * 0.58 * (1.0 if j % 2 == 0 else -1.0) * (0.55 + 0.7 * _h(k * 47 + j + jit * 13))
			p += dir * step + perp * off
			pts.append(p)
		draw_polyline(pts, Color(bolt_edge, 0.80 * fade * a), 6.0, true)
		draw_polyline(pts, Color(1, 1, 1, 0.95 * fade * a), 2.4, true)

	# Small embers drifting up beside the flames.
	for i in 8:
		var sp: float = 0.65 + _h(i + 131) * 0.5
		var ph3: float = fposmod(t * sp * 0.45 + float(i) / 8.0 + _h(i + 151) * 0.2, 1.0)
		var side_i: float = -1.0 if i % 2 == 0 else 1.0
		var ex: float = side_i * w * (1.05 + 0.45 * _h(i + 161) + 0.16 * sin(t * 2.4 + float(i)))
		var ey: float = -ph3 * h * 1.12
		var s2: float = (2.2 + _h(i + 171) * 2.4) * (0.6 + 0.4 * sin(ph3 * PI)) * (w / 64.0)
		var efade: float = sin(ph3 * PI)
		_diamond(Vector2(ex, ey), s2 * 1.7, s2 * 0.65, t * 1.8 + float(i), Color(hot, 0.9 * efade * a))

class_name AuraFX
extends Node2D
## Full-meter energy aura drawn behind a fighter.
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


func _draw() -> void:
	if intensity <= 0.004:
		return
	var a: float = clampf(intensity, 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(t * 5.2)
	var breathe: float = 1.0 + 0.05 * pulse
	var c1 := aura_color
	var c2 := aura_color2
	var w := body_w
	var h := body_h
	# Tall energy column: soft ribbons rising behind the whole body, fading toward the top.
	for i in 3:
		var cx: float = (float(i) - 1.0) * w * 0.72
		var sway_top: float = sin(t * 2.2 + float(i) * 1.3) * w * 0.2
		var half_y: float = -h * 0.55
		var top_y: float = -h * (1.06 + 0.05 * sin(t * 3.0 + float(i)))
		var col: Color = c2 if i == 1 else c1
		var rib_w: float = w * (0.72 + 0.1 * float(i % 2))
		draw_line(Vector2(cx * 0.65, -h * 0.06), Vector2(cx * 0.8 + sway_top * 0.4, half_y), Color(col, 0.13 * a), rib_w, true)
		draw_line(Vector2(cx * 0.8 + sway_top * 0.4, half_y), Vector2(cx + sway_top, top_y), Color(col, 0.07 * a), rib_w * 0.8, true)
	# Body glow: tall soft ovals behind the fighter.
	draw_set_transform(Vector2(0.0, -h * 0.48), 0.0, Vector2(1.0, 1.52))
	draw_circle(Vector2.ZERO, w * 1.95 * breathe, Color(c1, 0.13 * a), true, -1.0, true)
	draw_circle(Vector2.ZERO, w * 1.45 * breathe, Color(c1, 0.19 * a), true, -1.0, true)
	draw_circle(Vector2.ZERO, w * 1.02 * breathe, Color(c2, 0.16 * a), true, -1.0, true)
	# Ground energy ring at the feet.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.24))
	var ring_r := w * (2.15 + 0.16 * pulse)
	draw_circle(Vector2.ZERO, ring_r * 0.7, Color(c1, 0.2 * a), true, -1.0, true)
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 44, Color(c1, 0.55 * a), 4.5, true)
	draw_arc(Vector2.ZERO, ring_r * 0.74, 0.0, TAU, 36, Color(c2, 0.65 * a), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Rising flames hugging the body silhouette.
	for i in 16:
		var hx: float = (_h(i + 1) - 0.5) * 2.0 * w * 1.12
		var speed: float = 0.8 + _h(i + 21) * 0.8
		var ph: float = fposmod(t * speed + _h(i + 41), 1.0)
		var y_tip: float = -ph * h * 1.12
		var seg: float = (40.0 + _h(i + 61) * 40.0) * (h / 300.0)
		var sway: float = sin(t * 3.4 + float(i) * 1.7) * 9.0
		var x_tip: float = hx + sway
		var x_base: float = hx + (_h(i + 81) - 0.5) * 12.0
		var col: Color = c2 if i % 3 == 0 else c1
		var fade: float = sin(ph * PI)
		var width: float = (4.0 + _h(i + 101) * 4.5) * (0.55 + 0.45 * fade)
		draw_line(Vector2(x_base, y_tip + seg), Vector2(x_tip, y_tip), Color(col, 0.78 * fade * a), width, true)
		if i % 2 == 0:
			draw_line(Vector2(x_base, y_tip + seg * 0.72), Vector2(x_tip, y_tip), Color(1, 1, 1, 0.55 * fade * a), width * 0.42, true)
	# Helix sparks rising around the body.
	for i in 12:
		var sp: float = 0.7 + _h(i + 131) * 0.5
		var ph2: float = fposmod(t * sp * 0.42 + float(i) / 12.0 + _h(i + 151) * 0.2, 1.0)
		var ang: float = t * 2.6 + float(i) * 1.2566
		var sx: float = cos(ang) * w * (1.08 + 0.28 * sin(ph2 * PI))
		var sy: float = -ph2 * h * 1.04 - 10.0
		var s2: float = (3.0 + _h(i + 171) * 3.2) * (0.6 + 0.4 * sin(ph2 * PI)) * (w / 64.0)
		var spark_fade: float = sin(ph2 * PI)
		var s_col: Color = c2 if i % 2 == 0 else c1
		_diamond(Vector2(sx, sy), s2 * 1.8, s2 * 0.75, ang + 0.6, Color(s_col, 0.9 * spark_fade * a))
		draw_circle(Vector2(sx, sy), s2 * 0.6, Color(1, 1, 1, 0.85 * spark_fade * a), true, -1.0, true)
	# Inner rim shimmer around the torso.
	draw_set_transform(Vector2(0.0, -h * 0.5), 0.0, Vector2(1.0, 1.4))
	draw_arc(Vector2.ZERO, w * (0.8 + 0.06 * pulse), -PI * 0.85, -PI * 0.15, 22, Color(c2, 0.38 * a), 6.0, true)
	draw_arc(Vector2.ZERO, w * (0.92 + 0.08 * sin(t * 3.1)), -PI * 0.22, PI * 0.22, 22, Color(c1, 0.32 * a), 4.5, true)
	draw_arc(Vector2.ZERO, w * (0.86 + 0.05 * sin(t * 4.3 + 1.0)), PI * 0.35, PI * 0.8, 16, Color(c1, 0.24 * a), 4.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

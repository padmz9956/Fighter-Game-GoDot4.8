class_name FighterVisual
extends Node2D
## Fighter renderer. Kaito, Titan and Volt are drawn with texture sprites
## (AnimatedSprite2D + SpriteFrames built from assets/fighters/<id>/<id>_sheet.png);
## Reina still uses the hand-drawn articulated vector rig. The vector rig is the
## fallback for all four and draws each fighter's current design (Volt's masked
## LIVE WIRE look included).

const SPRITE_SHEETS := {
	"kaito": "res://assets/fighters/kaito/kaito_frames.tres",
	"titan": "res://assets/fighters/titan/titan_frames.tres",
	"volt": "res://assets/fighters/volt/volt_frames.tres",
}
const SPRITE_ANCHOR := Vector2(170.0, 386.0)

const OUTLINE := Color("140f20")
const TORSO_LEN := 88.0
const NECK_LEN := 12.0
const HEAD_R := 31.0
const UPPER_ARM := 60.0
const FOREARM := 58.0
const THIGH := 86.0
const SHIN := 88.0

const POSE_DEFAULT := {
	"hip_y": -156.0, "dx": 0.0, "lean": 8.0, "head": -3.0,
	"af_u": 32.0, "af_e": 128.0, "ab_u": 16.0, "ab_e": 108.0,
	"lf_t": 28.0, "lf_k": 26.0, "lb_t": -24.0, "lb_k": 10.0
}
const CROUCH_O := {
	"hip_y": -112.0, "dx": -2.0, "lean": 24.0, "head": -8.0,
	"af_u": 40.0, "af_e": 116.0, "ab_u": 26.0, "ab_e": 100.0,
	"lf_t": 60.0, "lf_k": 95.0, "lb_t": 40.0, "lb_k": 98.0
}
const JUMP_O := {
	"hip_y": -150.0, "dx": 0.0, "lean": 12.0, "head": 2.0,
	"af_u": 46.0, "af_e": 122.0, "ab_u": 22.0, "ab_e": 112.0,
	"lf_t": 56.0, "lf_k": 84.0, "lb_t": 6.0, "lb_k": 92.0
}

var char_id: String = "kaito"
var alt_palette: bool = false
var pal: Dictionary = {}
var build: Dictionary = {}
var anim: String = "idle"
var anim_time: float = 0.0
var anim_total: float = 0.3
var clock: float = 0.0
var knock_angle: float = 0.0
var auto_advance: bool = true
var sprite_mode: bool = false
var _sprite: AnimatedSprite2D = null
var _sprite_frames: SpriteFrames = null
var _sprite_anim: String = "idle"
var _sprite_fps: float = 12.0
var _sprite_count: int = 1
var _sprite_loop: bool = true
var _clip_pos: float = 0.0
var _clip_done: bool = false
var _glow: Dictionary = {}


func _ready() -> void:
	if pal.is_empty():
		setup(char_id, alt_palette)


func setup(id: String, alt: bool = false) -> void:
	char_id = id
	alt_palette = alt
	_build_palette()
	_build_dims()
	_setup_sprite()
	queue_redraw()


# Texture sprite path. Falls back to the vector rig when the character has no
# sheet or the SpriteFrames resource is not available.
func _clear_sprite_node() -> void:
	if _sprite != null:
		if _sprite.get_parent() == self:
			remove_child(_sprite)
		_sprite.queue_free()
		_sprite = null


func _setup_sprite() -> void:
	var frames_path: String = str(SPRITE_SHEETS.get(char_id, ""))
	if frames_path == "" or not ResourceLoader.exists(frames_path):
		_clear_sprite_node()
		sprite_mode = false
		return
	var frames: SpriteFrames = load(frames_path) as SpriteFrames
	if frames == null:
		_clear_sprite_node()
		sprite_mode = false
		return
	if _sprite == null:
		_sprite = AnimatedSprite2D.new()
		_sprite.name = "Sprite"
		_sprite.centered = false
		_sprite.position = -SPRITE_ANCHOR
		# Frame time is driven by advance() (fighter time), never by wall clock.
		_sprite.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(_sprite)
	_sprite.sprite_frames = frames
	_sprite_frames = frames
	_sprite.visible = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Alt palette keeps the same art with a cooler tint.
	_sprite.modulate = Color(0.84, 0.93, 1.12) if alt_palette else Color.WHITE
	sprite_mode = true
	_sync_sprite_anim()


func _sync_sprite_anim() -> void:
	if not sprite_mode or _sprite == null or _sprite_frames == null:
		return
	var sprite_anim: String = anim if _sprite_frames.has_animation(anim) else "idle"
	_sprite_anim = sprite_anim
	_sprite_fps = maxf(1.0, _sprite_frames.get_animation_speed(sprite_anim))
	_sprite_count = maxi(1, _sprite_frames.get_frame_count(sprite_anim))
	_sprite_loop = _sprite_frames.get_animation_loop(sprite_anim)
	_sprite.play(sprite_anim)
	var natural_len: float = float(_sprite_count) / _sprite_fps
	if _sprite_loop or anim_total >= 50.0:
		# Looping states and open-ended states (knockdown / KO) use the
		# animation's own frame rate.
		_sprite.speed_scale = 1.0
	else:
		# Timed states (attacks, hit stun, get-up, landing) stretch the clip
		# to fill the state's duration exactly.
		_sprite.speed_scale = clampf(natural_len / anim_total, 0.15, 8.0)
	_clip_pos = 0.0
	_clip_done = false
	_sprite.set_frame_and_progress(0, 0.0)


func _drive_sprite(delta: float) -> void:
	if _sprite == null or _sprite_frames == null or _clip_done:
		return
	_clip_pos += delta * _sprite.speed_scale * _sprite_fps
	var total := float(_sprite_count)
	if _sprite_loop:
		_clip_pos = fposmod(_clip_pos, total)
	elif _clip_pos >= total:
		_clip_pos = total - 0.001
		_clip_done = true
		_sprite.pause()
	var idx: int = clampi(int(_clip_pos), 0, _sprite_count - 1)
	_sprite.frame = idx
	_sprite.frame_progress = clampf(_clip_pos - float(idx), 0.0, 1.0)


func _process(delta: float) -> void:
	if auto_advance:
		advance(delta)


func advance(delta: float) -> void:
	clock += delta
	anim_time += delta
	if sprite_mode:
		_drive_sprite(delta)
	else:
		queue_redraw()


func play(new_anim: String, total: float = 0.3) -> void:
	anim = new_anim
	anim_time = 0.0
	anim_total = maxf(0.02, total)
	if sprite_mode:
		_sync_sprite_anim()
	queue_redraw()


# ----------------------------------------------------------------------------
# Palettes and body dimensions
# ----------------------------------------------------------------------------
func _c(key: String) -> Color:
	return pal.get(key, Color.MAGENTA)


func _build_palette() -> void:
	match char_id:
		"kaito":
			pal = {
				"skin": Color("f0aa74"), "skin_sh": Color("b9714f"), "skin_hi": Color("ffd0a3"),
				"cloth": Color("ed6c1c"), "cloth_sh": Color("a63a12"), "cloth_hi": Color("ff9c42"),
				"cloth2": Color("191420"), "cloth2_sh": Color("0c0912"), "cloth2_hi": Color("3b334c"),
				"accent": Color("e32e2e"), "accent_sh": Color("95161b"), "accent_hi": Color("ff6b5b"),
				"hair": Color("17121f"), "hair_sh": Color("09060f"), "hair_hi": Color("40365a"),
				"hair2": Color("e32e2e"), "hair2_sh": Color("95161b"),
				"trim": Color("f6ecd6"), "trim_sh": Color("b8a98b"),
				"eye": Color("2a1a12"), "lip": Color("9c4a36"),
				"aura": Color("ff8a1f"), "aura2": Color("ffe45c"), "head_scale": 1.06
			}
			if alt_palette:
				pal["cloth"] = Color("2f6edb")
				pal["cloth_sh"] = Color("163b8f")
				pal["cloth_hi"] = Color("73a9ff")
				pal["accent"] = Color("ffd23f")
				pal["accent_sh"] = Color("a6780d")
				pal["accent_hi"] = Color("fff2a8")
				pal["hair2"] = Color("ffd23f")
				pal["hair2_sh"] = Color("a6780d")
		"titan":
			pal = {
				"skin": Color("9a5b3c"), "skin_sh": Color("663624"), "skin_hi": Color("c98761"),
				"cloth": Color("0c7f82"), "cloth_sh": Color("05454d"), "cloth_hi": Color("39c9c2"),
				"cloth2": Color("18273c"), "cloth2_sh": Color("0b1322"), "cloth2_hi": Color("31486b"),
				"accent": Color("f2b632"), "accent_sh": Color("9d6a10"), "accent_hi": Color("ffe58a"),
				"glow": Color("4de8f0"), "glow_sh": Color("168fa8"), "glow_hi": Color("d8ffff"),
				"hair": Color("18121c"), "hair_hi": Color("3a3145"),
				"eye": Color("27150f"), "lip": Color("6b3324"),
				"aura": Color("2fe6d8"), "aura2": Color("ffd23f"), "head_scale": 1.08
			}
			if alt_palette:
				pal["cloth"] = Color("6d3eb5")
				pal["cloth_sh"] = Color("3b2074")
				pal["cloth_hi"] = Color("b18bf0")
				pal["accent"] = Color("d6dfed")
				pal["accent_sh"] = Color("7a859c")
				pal["accent_hi"] = Color("ffffff")
				pal["cloth2"] = Color("221a36")
				pal["cloth2_sh"] = Color("100c1c")
				pal["cloth2_hi"] = Color("45386a")
		"reina":
			# Viking shield-maiden of Valhalla: crimson tunic, fur mantle, iron and gold,
			# copper-red braids and ice-blue eyes.
			pal = {
				"skin": Color("f3c3a0"), "skin_sh": Color("bd7f61"), "skin_hi": Color("ffe2c9"),
				"cloth": Color("b8212f"), "cloth_sh": Color("6f101c"), "cloth_hi": Color("f24d59"),
				"cloth2": Color("3a2b2d"), "cloth2_sh": Color("1e1416"), "cloth2_hi": Color("674b4c"),
				"accent": Color("f0b43a"), "accent_sh": Color("a06c12"), "accent_hi": Color("ffe28a"),
				"steel": Color("9fb0c4"), "steel_sh": Color("5a6a80"), "steel_hi": Color("e8f2ff"),
				"fur": Color("d8d0bf"), "fur_sh": Color("978d79"), "fur_hi": Color("f7f2e6"),
				"leather": Color("7a4b2e"), "leather_sh": Color("4a2b1a"), "leather_hi": Color("a87246"),
				"hair": Color("b8452a"), "hair_sh": Color("742312"), "hair_hi": Color("f08a5a"),
				"hair2": Color("f0b43a"), "hair2_sh": Color("a06c12"),
				"trim": Color("f3e7d2"),
				"eye": Color("3b9bd8"), "lip": Color("c04a58"),
				"aura": Color("ff425a"), "aura2": Color("a6edff"), "head_scale": 1.0
			}
			if alt_palette:
				pal["cloth"] = Color("246fd6")
				pal["cloth_sh"] = Color("103e86")
				pal["cloth_hi"] = Color("72b1ff")
				pal["aura"] = Color("4da6ff")
				pal["aura2"] = Color("ffe28a")
		"volt":
			# LIVE WIRE look (docs/design/volt/README.md design lock): midnight-navy
			# cowl, panels, gloves and boots; warm-gold bodysuit; arc-cyan trim;
			# silver high-top fade; warm-brown open jaw; white lenses and teeth.
			pal = {
				"skin": Color("9a5c3d"), "skin_sh": Color("65391f"), "skin_hi": Color("cf9265"),
				"cloth": Color("f2b62b"), "cloth_sh": Color("b56812"), "cloth_hi": Color("ffdf68"),
				"cloth2": Color("1b2748"), "cloth2_sh": Color("0f1932"), "cloth2_hi": Color("344b7c"),
				"accent": Color("27e3ea"), "accent_sh": Color("128b9c"), "accent_hi": Color("a8fbff"),
				"hair": Color("d4d6dc"), "hair_sh": Color("8c93a3"), "hair_hi": Color("ffffff"),
				"trim": Color("f8fbff"),
				"aura": Color("ffe14a"), "aura2": Color("65e8ff"), "head_scale": 1.04
			}
			if alt_palette:
				pal["cloth"] = Color("e43b48")
				pal["cloth_sh"] = Color("8c1622")
				pal["cloth_hi"] = Color("ff7d86")
				pal["cloth2"] = Color("17171f")
				pal["cloth2_sh"] = Color("08080e")
				pal["cloth2_hi"] = Color("353548")
				pal["accent"] = Color("ffd21f")
				pal["accent_sh"] = Color("a87a10")
				pal["accent_hi"] = Color("fff2a8")
		_:
			setup("kaito", false)


func _build_dims() -> void:
	match char_id:
		"titan":
			build = {"arm_w": [43.0, 34.0, 28.0], "leg_w": [38.0, 30.0, 25.0], "sw_f": 41.0, "sw_b": 37.0, "ww": 32.0, "hw": 35.0, "neck_w": 28.0}
		"reina":
			build = {"arm_w": [25.0, 21.0, 16.0], "leg_w": [28.0, 24.0, 22.0], "sw_f": 25.0, "sw_b": 23.0, "ww": 15.0, "hw": 24.0, "neck_w": 16.0}
		"volt":
			build = {"arm_w": [33.0, 26.0, 21.0], "leg_w": [31.0, 24.0, 20.0], "sw_f": 30.0, "sw_b": 27.0, "ww": 20.0, "hw": 26.0, "neck_w": 19.0}
		_:
			build = {"arm_w": [31.0, 25.0, 20.0], "leg_w": [32.0, 25.0, 21.0], "sw_f": 28.0, "sw_b": 25.0, "ww": 19.0, "hw": 25.0, "neck_w": 21.0}


# ----------------------------------------------------------------------------
# Pose selection and animation
# ----------------------------------------------------------------------------
func _mk(overrides: Dictionary = {}) -> Dictionary:
	var p := POSE_DEFAULT.duplicate()
	for k in overrides:
		p[k] = overrides[k]
	return p


func _merge(base: Dictionary, overrides: Dictionary) -> Dictionary:
	var p := base.duplicate()
	for k in overrides:
		p[k] = overrides[k]
	return p


func _interp(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerpf(float(a[k]), float(b.get(k, a[k])), u)
	return out


func _keys(keys: Array, t: float, base: Dictionary = {}) -> Dictionary:
	var b := POSE_DEFAULT if base.is_empty() else base
	var prev := _merge(b, keys[0][1])
	if t <= float(keys[0][0]):
		return prev
	for i in range(1, keys.size()):
		var kt: float = keys[i][0]
		var cur := _merge(b, keys[i][1])
		if t <= kt:
			var t0: float = keys[i - 1][0]
			var u := 0.0 if kt <= t0 else clampf((t - t0) / (kt - t0), 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			return _interp(prev, cur, u)
		prev = cur
	return prev


func _crouch_base() -> Dictionary:
	return _mk(CROUCH_O)


func _jump_base() -> Dictionary:
	return _mk(JUMP_O)


func _get_pose() -> Dictionary:
	var t := clampf(anim_time / maxf(0.02, anim_total), 0.0, 1.0)
	var bump := sin(clock * 3.0)
	match anim:
		"idle", "intro":
			return _mk({
				"hip_y": -156.0 + bump * 2.2, "lean": 8.0 + sin(clock * 3.0 + 0.4) * 0.8,
				"af_e": 128.0 + bump * 2.2, "ab_e": 108.0 + sin(clock * 3.0 + 0.6) * 2.0,
				"head": -3.0 + sin(clock * 1.5) * 1.2
			})
		"walk_f", "walk_b":
			var dir := 1.0 if anim == "walk_f" else -1.0
			var ph := anim_time * 11.5 * dir
			var s := sin(ph)
			var c := cos(ph)
			return _mk({
				"hip_y": -155.0 + absf(c) * 3.0, "lean": 9.0 + dir * 2.0,
				"lf_t": 28.0 + s * 19.0, "lf_k": 26.0 + maxf(0.0, -s) * 26.0,
				"lb_t": -24.0 + s * 19.0, "lb_k": 10.0 + maxf(0.0, s) * 22.0,
				"af_e": 128.0 + s * 4.0, "ab_u": 16.0 - s * 5.0,
				"head": -3.0 + sin(clock * 1.5) * 1.0
			})
		"crouch":
			var p := _crouch_base()
			p["hip_y"] = float(p["hip_y"]) + bump * 1.0
			return p
		"jump", "fall":
			return _jump_base()
		"land":
			return _keys([[0.0, {"hip_y": -138.0, "lean": 18.0, "af_u": 30.0, "af_e": 110.0, "ab_u": 16.0, "ab_e": 100.0}],
				[0.45, {"hip_y": -146.0, "lean": 12.0}], [1.0, {}]], t)
		"block":
			return _mk({
				"hip_y": -152.0 + bump * 1.5, "dx": -2.0, "lean": -3.0, "head": 2.0,
				"af_u": 72.0, "af_e": 108.0, "ab_u": 58.0, "ab_e": 112.0,
				"lf_t": 22.0, "lf_k": 26.0, "lb_t": -26.0, "lb_k": 8.0
			})
		"block_crouch":
			var bp := _merge(_crouch_base(), {"lean": 10.0, "af_u": 68.0, "af_e": 110.0, "ab_u": 54.0, "ab_e": 114.0})
			return bp
		"hit":
			return _keys([[0.0, {"hip_y": -150.0, "dx": -16.0, "lean": -22.0, "head": 13.0, "af_u": 12.0, "af_e": 55.0, "ab_u": -18.0, "ab_e": 48.0, "lf_t": 18.0, "lf_k": 36.0, "lb_t": -28.0, "lb_k": 16.0}],
				[0.55, {"hip_y": -152.0, "dx": -10.0, "lean": -14.0, "head": 8.0, "af_u": 18.0, "af_e": 75.0, "ab_u": -4.0, "ab_e": 78.0}],
				[1.0, {}]], t)
		"hit_crouch":
			return _merge(_crouch_base(), {"dx": -8.0, "lean": -2.0, "head": 10.0, "af_u": 18.0, "af_e": 70.0, "ab_u": 2.0, "ab_e": 76.0})
		"knockdown":
			return _mk({"hip_y": -150.0, "lean": -28.0, "head": 16.0, "af_u": -34.0, "af_e": 52.0, "ab_u": -52.0, "ab_e": 42.0, "lf_t": 38.0, "lf_k": 44.0, "lb_t": -14.0, "lb_k": 62.0})
		"getup":
			return _merge(_crouch_base(), {"lean": 32.0, "head": 4.0, "af_u": 48.0, "af_e": 70.0, "ab_u": 35.0, "ab_e": 88.0, "hip_y": -104.0})
		"jab":
			return _keys([
				[0.0, {}],
				[0.24, {"dx": -3.0, "lean": 3.0, "af_u": 26.0, "af_e": 138.0, "ab_u": 12.0, "ab_e": 110.0}],
				[0.44, {"dx": 11.0, "lean": 15.0, "head": -2.0, "af_u": 86.0, "af_e": 4.0, "ab_u": 8.0, "ab_e": 116.0, "lf_t": 32.0, "lf_k": 30.0, "lb_t": -30.0, "lb_k": 8.0}],
				[0.62, {"dx": 10.0, "lean": 14.0, "head": -2.0, "af_u": 84.0, "af_e": 8.0, "ab_u": 8.0, "ab_e": 116.0, "lf_t": 32.0, "lf_k": 30.0, "lb_t": -30.0, "lb_k": 8.0}],
				[1.0, {}]
			], t)
		"straight":
			return _keys([
				[0.0, {}],
				[0.28, {"dx": -8.0, "lean": -6.0, "hip_y": -152.0, "af_u": 18.0, "af_e": 138.0, "ab_u": 8.0, "ab_e": 112.0, "lf_t": 24.0, "lf_k": 28.0, "lb_t": -27.0, "lb_k": 10.0}],
				[0.48, {"dx": 19.0, "lean": 21.0, "head": -4.0, "hip_y": -150.0, "af_u": 88.0, "af_e": 3.0, "ab_u": 16.0, "ab_e": 128.0, "lf_t": 38.0, "lf_k": 32.0, "lb_t": -36.0, "lb_k": 12.0}],
				[0.65, {"dx": 17.0, "lean": 20.0, "head": -4.0, "hip_y": -150.0, "af_u": 86.0, "af_e": 6.0, "ab_u": 14.0, "ab_e": 126.0, "lf_t": 38.0, "lf_k": 32.0, "lb_t": -36.0, "lb_k": 12.0}],
				[1.0, {}]
			], t)
		"lk":
			return _keys([
				[0.0, {}],
				[0.24, {"hip_y": -152.0, "dx": -2.0, "lean": 0.0, "af_u": 26.0, "af_e": 122.0, "ab_u": 6.0, "ab_e": 96.0, "lf_t": 74.0, "lf_k": 112.0, "lb_t": -12.0, "lb_k": 8.0}],
				[0.42, {"hip_y": -153.0, "dx": -4.0, "lean": -9.0, "head": 2.0, "af_u": 16.0, "af_e": 92.0, "ab_u": -14.0, "ab_e": 62.0, "lf_t": 96.0, "lf_k": 5.0, "lb_t": -12.0, "lb_k": 6.0}],
				[0.62, {"hip_y": -153.0, "dx": -4.0, "lean": -8.0, "head": 2.0, "af_u": 16.0, "af_e": 94.0, "ab_u": -12.0, "ab_e": 64.0, "lf_t": 96.0, "lf_k": 5.0, "lb_t": -12.0, "lb_k": 6.0}],
				[1.0, {}]
			], t)
		"hk":
			return _keys([
				[0.0, {}],
				[0.26, {"hip_y": -152.0, "dx": -6.0, "lean": -8.0, "head": 2.0, "af_u": 35.0, "af_e": 105.0, "ab_u": 10.0, "ab_e": 95.0, "lf_t": 80.0, "lf_k": 116.0, "lb_t": -14.0, "lb_k": 10.0}],
				[0.48, {"hip_y": -150.0, "dx": -14.0, "lean": -24.0, "head": 6.0, "af_u": 22.0, "af_e": 100.0, "ab_u": -34.0, "ab_e": 46.0, "lf_t": 122.0, "lf_k": 6.0, "lb_t": -14.0, "lb_k": 8.0}],
				[0.66, {"hip_y": -150.0, "dx": -13.0, "lean": -22.0, "head": 6.0, "af_u": 22.0, "af_e": 100.0, "ab_u": -32.0, "ab_e": 48.0, "lf_t": 121.0, "lf_k": 6.0, "lb_t": -14.0, "lb_k": 8.0}],
				[1.0, {}]
			], t)
		"clp":
			return _keys([
				[0.0, {}],
				[0.28, {"af_u": 26.0, "af_e": 132.0, "ab_u": 20.0, "ab_e": 104.0}],
				[0.46, {"dx": 6.0, "lean": 27.0, "af_u": 84.0, "af_e": 4.0, "ab_u": 22.0, "ab_e": 104.0}],
				[0.64, {"dx": 6.0, "lean": 26.0, "af_u": 82.0, "af_e": 8.0, "ab_u": 22.0, "ab_e": 104.0}],
				[1.0, {}]
			], t, _crouch_base())
		"chp":
			return _keys([
				[0.0, {}],
				[0.24, {"hip_y": -116.0, "lean": 28.0, "af_u": 22.0, "af_e": 112.0, "ab_u": 18.0, "ab_e": 104.0, "lf_t": 62.0, "lf_k": 98.0, "lb_t": 42.0, "lb_k": 100.0}],
				[0.46, {"hip_y": -152.0, "dx": 6.0, "lean": 6.0, "head": -8.0, "af_u": 162.0, "af_e": 12.0, "ab_u": 28.0, "ab_e": 96.0, "lf_t": 26.0, "lf_k": 28.0, "lb_t": -24.0, "lb_k": 12.0}],
				[0.66, {"hip_y": -152.0, "dx": 6.0, "lean": 4.0, "head": -8.0, "af_u": 160.0, "af_e": 16.0, "ab_u": 28.0, "ab_e": 96.0, "lf_t": 26.0, "lf_k": 28.0, "lb_t": -24.0, "lb_k": 12.0}],
				[1.0, {}]
			], t, _crouch_base())
		"clk":
			return _keys([
				[0.0, {}],
				[0.26, {"lean": 22.0, "af_u": 38.0, "af_e": 112.0, "ab_u": 26.0, "ab_e": 100.0, "lf_t": 66.0, "lf_k": 104.0, "lb_t": 42.0, "lb_k": 98.0, "hip_y": -114.0}],
				[0.44, {"lean": 20.0, "dx": 2.0, "af_u": 34.0, "af_e": 104.0, "ab_u": 22.0, "ab_e": 92.0, "lf_t": 85.0, "lf_k": 72.0, "lb_t": 40.0, "lb_k": 98.0, "hip_y": -112.0}],
				[0.64, {"lean": 20.0, "dx": 2.0, "af_u": 34.0, "af_e": 104.0, "ab_u": 22.0, "ab_e": 92.0, "lf_t": 85.0, "lf_k": 72.0, "lb_t": 40.0, "lb_k": 98.0, "hip_y": -112.0}],
				[1.0, {}]
			], t, _crouch_base())
		"chk":
			return _keys([
				[0.0, {}],
				[0.28, {"hip_y": -102.0, "dx": -2.0, "lean": 32.0, "af_u": 45.0, "af_e": 95.0, "ab_u": 20.0, "ab_e": 95.0, "lf_t": 62.0, "lf_k": 82.0, "lb_t": 44.0, "lb_k": 104.0}],
				[0.48, {"hip_y": -90.0, "dx": 4.0, "lean": 38.0, "head": -4.0, "af_u": 58.0, "af_e": 32.0, "ab_u": -34.0, "ab_e": 24.0, "lf_t": 105.0, "lf_k": 95.0, "lb_t": 22.0, "lb_k": 118.0}],
				[0.66, {"hip_y": -90.0, "dx": 4.0, "lean": 37.0, "head": -4.0, "af_u": 58.0, "af_e": 32.0, "ab_u": -34.0, "ab_e": 24.0, "lf_t": 105.0, "lf_k": 95.0, "lb_t": 22.0, "lb_k": 118.0}],
				[1.0, {}]
			], t, _crouch_base())
		"alp":
			return _keys([
				[0.0, {"af_u": 40.0, "af_e": 120.0}],
				[0.30, {"af_u": 50.0, "af_e": 118.0, "lean": 8.0}],
				[0.48, {"af_u": 47.0, "af_e": 4.0, "lean": 18.0, "dx": 8.0, "ab_u": -8.0, "ab_e": 95.0, "lf_t": 50.0, "lf_k": 80.0, "lb_t": 10.0, "lb_k": 95.0}],
				[0.68, {"af_u": 46.0, "af_e": 7.0, "lean": 18.0, "dx": 8.0, "ab_u": -8.0, "ab_e": 95.0, "lf_t": 50.0, "lf_k": 80.0, "lb_t": 10.0, "lb_k": 95.0}],
				[1.0, {"af_u": 44.0, "af_e": 112.0, "lean": 14.0}]
			], t, _jump_base())
		"ahp":
			return _keys([
				[0.0, {"af_u": 38.0, "af_e": 120.0}],
				[0.32, {"af_u": 44.0, "af_e": 124.0, "lean": 4.0, "dx": -3.0}],
				[0.50, {"af_u": 54.0, "af_e": 3.0, "lean": 27.0, "dx": 12.0, "ab_u": -28.0, "ab_e": 68.0, "lf_t": 54.0, "lf_k": 84.0, "lb_t": 8.0, "lb_k": 95.0}],
				[0.72, {"af_u": 53.0, "af_e": 6.0, "lean": 26.0, "dx": 12.0, "ab_u": -28.0, "ab_e": 68.0, "lf_t": 54.0, "lf_k": 84.0, "lb_t": 8.0, "lb_k": 95.0}],
				[1.0, {"af_u": 42.0, "af_e": 112.0, "lean": 14.0}]
			], t, _jump_base())
		"alk":
			return _keys([
				[0.0, {"lf_t": 58.0, "lf_k": 88.0}],
				[0.28, {"lf_t": 70.0, "lf_k": 95.0, "lean": 4.0}],
				[0.46, {"lf_t": 64.0, "lf_k": 6.0, "lean": -4.0, "dx": -2.0, "af_u": 28.0, "af_e": 100.0, "ab_u": -12.0, "ab_e": 72.0, "lb_t": -8.0, "lb_k": 96.0, "hip_y": -150.0}],
				[0.70, {"lf_t": 63.0, "lf_k": 8.0, "lean": -3.0, "dx": -2.0, "af_u": 28.0, "af_e": 100.0, "ab_u": -12.0, "ab_e": 72.0, "lb_t": -8.0, "lb_k": 96.0, "hip_y": -150.0}],
				[1.0, {"lf_t": 56.0, "lf_k": 86.0, "lean": 10.0}]
			], t, _jump_base())
		"ahk":
			return _keys([
				[0.0, {"lf_t": 62.0, "lf_k": 96.0, "lean": 4.0}],
				[0.30, {"lf_t": 78.0, "lf_k": 108.0, "lean": 2.0, "dx": -2.0}],
				[0.50, {"lf_t": 76.0, "lf_k": 5.0, "lean": 12.0, "dx": 6.0, "af_u": 38.0, "af_e": 72.0, "ab_u": -32.0, "ab_e": 55.0, "lb_t": -26.0, "lb_k": 92.0, "hip_y": -150.0}],
				[0.72, {"lf_t": 75.0, "lf_k": 7.0, "lean": 12.0, "dx": 6.0, "af_u": 38.0, "af_e": 72.0, "ab_u": -32.0, "ab_e": 55.0, "lb_t": -26.0, "lb_k": 92.0, "hip_y": -150.0}],
				[1.0, {"lf_t": 56.0, "lf_k": 86.0, "lean": 12.0}]
			], t, _jump_base())
		"fireball":
			return _keys([
				[0.0, {}],
				[0.34, {"hip_y": -148.0, "dx": -10.0, "lean": -10.0, "head": 2.0, "af_u": 24.0, "af_e": 132.0, "ab_u": 14.0, "ab_e": 126.0, "lf_t": 24.0, "lf_k": 30.0, "lb_t": -30.0, "lb_k": 14.0}],
				[0.50, {"hip_y": -146.0, "dx": 14.0, "lean": 20.0, "af_u": 84.0, "af_e": 10.0, "ab_u": 70.0, "ab_e": 26.0, "lf_t": 36.0, "lf_k": 40.0, "lb_t": -38.0, "lb_k": 10.0}],
				[0.68, {"hip_y": -146.0, "dx": 14.0, "lean": 19.0, "af_u": 83.0, "af_e": 12.0, "ab_u": 69.0, "ab_e": 28.0, "lf_t": 36.0, "lf_k": 40.0, "lb_t": -38.0, "lb_k": 10.0}],
				[1.0, {}]
			], t)
		"dp":
			return _keys([
				[0.0, {"hip_y": -140.0, "lean": 10.0, "af_u": 28.0, "af_e": 112.0, "ab_u": 16.0, "ab_e": 106.0, "lf_t": 28.0, "lf_k": 34.0, "lb_t": -24.0, "lb_k": 14.0}],
				[0.16, {"hip_y": -156.0, "lean": 0.0, "af_u": 95.0, "af_e": 70.0, "ab_u": 20.0, "ab_e": 100.0, "lf_t": 20.0, "lf_k": 24.0, "lb_t": -18.0, "lb_k": 18.0}],
				[0.36, {"hip_y": -156.0, "lean": -10.0, "head": -6.0, "af_u": 176.0, "af_e": 6.0, "ab_u": 28.0, "ab_e": 98.0, "lf_t": 24.0, "lf_k": 70.0, "lb_t": -10.0, "lb_k": 74.0}],
				[0.70, {"hip_y": -156.0, "lean": -6.0, "head": -4.0, "af_u": 172.0, "af_e": 10.0, "ab_u": 24.0, "ab_e": 100.0, "lf_t": 22.0, "lf_k": 64.0, "lb_t": -12.0, "lb_k": 68.0}],
				[1.0, {}]
			], t)
		"super":
			return _keys([
				[0.0, {}],
				[0.34, {"hip_y": -138.0, "dx": -12.0, "lean": -14.0, "head": 3.0, "af_u": 8.0, "af_e": 132.0, "ab_u": -2.0, "ab_e": 128.0, "lf_t": 24.0, "lf_k": 30.0, "lb_t": -30.0, "lb_k": 16.0}],
				[0.52, {"hip_y": -144.0, "dx": 16.0, "lean": 24.0, "af_u": 88.0, "af_e": 4.0, "ab_u": 76.0, "ab_e": 20.0, "lf_t": 40.0, "lf_k": 44.0, "lb_t": -40.0, "lb_k": 8.0}],
				[0.80, {"hip_y": -144.0, "dx": 16.0, "lean": 22.0, "af_u": 87.0, "af_e": 6.0, "ab_u": 75.0, "ab_e": 22.0, "lf_t": 40.0, "lf_k": 44.0, "lb_t": -40.0, "lb_k": 8.0}],
				[1.0, {}]
			], t)
		"win":
			return _win_pose()
	return _get_idle()


func _get_idle() -> Dictionary:
	return _mk({"hip_y": -156.0 + sin(clock * 3.0) * 2.0})


func _win_pose() -> Dictionary:
	var t := clock
	match char_id:
		"titan":
			return _mk({"hip_y": -156.0 + sin(t * 2.4) * 2.2, "lean": -4.0, "head": -2.0, "af_u": 92.0, "af_e": 112.0 + sin(t * 2.4) * 2.0, "ab_u": 82.0, "ab_e": 115.0, "lf_t": 30.0, "lf_k": 28.0, "lb_t": -30.0, "lb_k": 8.0})
		"reina":
			# Proud shield-maiden salute: fist raised high to Valhalla, back fist on her hip.
			return _mk({"hip_y": -152.0 + sin(t * 3.0) * 2.2, "lean": -3.0, "head": -8.0, "af_u": 170.0 + sin(t * 3.0) * 2.5, "af_e": 8.0, "ab_u": -26.0, "ab_e": 44.0, "lf_t": 30.0, "lf_k": 26.0, "lb_t": -30.0, "lb_k": 10.0})
		"volt":
			return _mk({"hip_y": -154.0 + sin(t * 6.0) * 3.0, "lean": -5.0, "head": 4.0, "af_u": 92.0 + sin(t * 6.0) * 4.0, "af_e": 36.0, "ab_u": -64.0 + sin(t * 6.0) * 4.0, "ab_e": 32.0, "lf_t": 30.0, "lf_k": 28.0, "lb_t": -30.0, "lb_k": 8.0})
		_:
			return _mk({"hip_y": -158.0 + sin(t * 3.0) * 2.0, "lean": -2.0, "head": -4.0, "af_u": 172.0 + sin(t * 3.0) * 2.0, "af_e": 6.0, "ab_u": 42.0, "ab_e": 105.0, "lf_t": 26.0, "lf_k": 24.0, "lb_t": -26.0, "lb_k": 8.0})


# ----------------------------------------------------------------------------
# Rig
# ----------------------------------------------------------------------------
func _dir(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a), cos(a))


func _compute_joints(p: Dictionary) -> Dictionary:
	var hip := Vector2(float(p["dx"]), float(p["hip_y"]))
	var lean := deg_to_rad(float(p["lean"]))
	var u := Vector2(sin(lean), -cos(lean))
	var r := Vector2(cos(lean), sin(lean))
	var chest := hip + u * TORSO_LEN
	var shoulder_f := chest - u * 7.0 + r * 2.0
	var shoulder_b := chest - u * 6.0 - r * 5.0
	var af_u := float(p["af_u"])
	var af_e := float(p["af_e"])
	var ab_u := float(p["ab_u"])
	var ab_e := float(p["ab_e"])
	var elbow_f := shoulder_f + _dir(af_u) * UPPER_ARM
	var wrist_f := elbow_f + _dir(af_u + af_e) * FOREARM
	var elbow_b := shoulder_b + _dir(ab_u) * UPPER_ARM
	var wrist_b := elbow_b + _dir(ab_u + ab_e) * FOREARM
	var hip_f := hip + Vector2(4.0, 0.0)
	var hip_b := hip + Vector2(-4.0, 0.0)
	var lf_t := float(p["lf_t"])
	var lf_k := float(p["lf_k"])
	var lb_t := float(p["lb_t"])
	var lb_k := float(p["lb_k"])
	var knee_f := hip_f + _dir(lf_t) * THIGH
	var ankle_f := knee_f + _dir(lf_t - lf_k) * SHIN
	var knee_b := hip_b + _dir(lb_t) * THIGH
	var ankle_b := knee_b + _dir(lb_t - lb_k) * SHIN
	var ha := deg_to_rad(float(p["lean"]) + float(p["head"]))
	var hu := Vector2(sin(ha), -cos(ha))
	var hr := Vector2(cos(ha), sin(ha))
	var neck_base := chest + u * 4.0
	var head_c := neck_base + hu * (NECK_LEN + HEAD_R * 0.82)
	return {
		"hip": hip, "chest": chest, "u": u, "r": r, "lean": lean,
		"shoulder_f": shoulder_f, "elbow_f": elbow_f, "wrist_f": wrist_f,
		"shoulder_b": shoulder_b, "elbow_b": elbow_b, "wrist_b": wrist_b,
		"hip_f": hip_f, "knee_f": knee_f, "ankle_f": ankle_f,
		"hip_b": hip_b, "knee_b": knee_b, "ankle_b": ankle_b,
		"neck": neck_base, "head_c": head_c, "head_u": hu, "head_r": hr,
		"af_u": af_u, "af_e": af_e, "ab_u": ab_u, "ab_e": ab_e,
		"lf_t": lf_t, "lf_k": lf_k, "lb_t": lb_t, "lb_k": lb_k
	}


# ----------------------------------------------------------------------------
# Low-level drawing
# ----------------------------------------------------------------------------
func _circ(c: Vector2, rad: float, col: Color) -> void:
	draw_circle(c, rad, col, true, -1.0, true)


func _line(a: Vector2, b: Vector2, col: Color, w: float = 4.0) -> void:
	draw_line(a, b, col, w, true)


func _poly(pts: Array, fill: Color, outlined: bool = true, ow: float = 5.0, outline_col: Color = OUTLINE) -> void:
	var pv := PackedVector2Array(pts)
	if pv.size() < 3:
		return
	draw_colored_polygon(pv, fill)
	if outlined:
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, outline_col, ow, true)
		for pt in pts:
			_circ(pt, ow * 0.42, outline_col)


func _chain(points: Array, widths: Array, base: Color, sh: Color, hi: Color, ow: float = 5.0, back: bool = false) -> void:
	if points.size() < 2:
		return
	var b := base
	var s := sh
	var h := hi
	if back:
		b = base.lerp(sh, 0.55)
		s = sh.darkened(0.12)
		h = sh.lerp(hi, 0.35)
	# Outline pass
	for i in points.size() - 1:
		var w: float = (float(widths[i]) + float(widths[i + 1])) * 0.5
		draw_line(points[i], points[i + 1], OUTLINE, w + ow * 2.0, true)
	for i in points.size():
		_circ(points[i], float(widths[i]) * 0.5 + ow, OUTLINE)
	# Fill pass
	for i in points.size() - 1:
		var w: float = (float(widths[i]) + float(widths[i + 1])) * 0.5
		draw_line(points[i], points[i + 1], b, w, true)
	for i in points.size():
		_circ(points[i], float(widths[i]) * 0.5, b)
	# Shade pass
	var so := Vector2(-1.6, 3.0) if not back else Vector2(-2.0, 2.6)
	for i in points.size() - 1:
		var w: float = (float(widths[i]) + float(widths[i + 1])) * 0.5
		draw_line(points[i] + so, points[i + 1] + so, Color(s, 0.82), w * 0.28, true)
	# Highlight pass
	var ho := Vector2(2.0, -3.0)
	for i in points.size() - 1:
		var w: float = (float(widths[i]) + float(widths[i + 1])) * 0.5
		draw_line(points[i] + ho, points[i + 1] + ho, Color(h, 0.72), w * 0.16, true)


# ----------------------------------------------------------------------------
# Main draw
# ----------------------------------------------------------------------------
func _draw() -> void:
	if pal.is_empty():
		setup(char_id, alt_palette)
	if sprite_mode:
		return
	var knocked := knock_angle > 0.01
	if knocked:
		draw_set_transform(Vector2(0.0, -8.0), -deg_to_rad(knock_angle), Vector2.ONE)
	var p := _get_pose()
	var j := _compute_joints(p)
	_draw_back_layers(j, p)
	_draw_arm("b", j, p)
	_draw_leg("b", j, p)
	_draw_torso(j, p)
	_draw_leg("f", j, p)
	_draw_head(j, p)
	_draw_arm("f", j, p)
	_draw_front_fx(j, p)
	if knocked:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ----------------------------------------------------------------------------
# Back layers: headband tails, braid and shield, ponytail, sash tails
# ----------------------------------------------------------------------------
func _draw_round_shield(c: Vector2, r_vec: Vector2, u_vec: Vector2, rad: float) -> void:
	# Viking round shield strapped to her back: iron rim, crimson and cream painted
	# boards, plank seams, rivets and a steel boss.
	_circ(c, rad + 4.0, OUTLINE)
	_circ(c, rad, _c("steel"))
	_circ(c + Vector2(-rad * 0.16, rad * 0.13), rad * 0.84, _c("steel_sh"))
	_circ(c, rad * 0.9, _c("steel"))
	_circ(c, rad * 0.79, _c("leather"))
	for q in 4:
		var a0 := float(q) * 0.5 * PI + 0.05
		var a1 := a0 + 0.5 * PI - 0.10
		var pts: Array = [c]
		for k in 7:
			var a := lerpf(a0, a1, float(k) / 6.0)
			pts.append(c + r_vec * (cos(a) * rad * 0.74) + u_vec * (sin(a) * rad * 0.74))
		_poly(pts, _c("cloth") if q % 2 == 0 else _c("trim"), false)
	for off in [-0.42, 0.0, 0.42]:
		var dx: float = float(off) * rad * 0.74
		var half: float = sqrt(maxf(0.0, rad * rad * 0.5476 - dx * dx))
		_line(c + r_vec * dx - u_vec * half, c + r_vec * dx + u_vec * half, Color(_c("leather_sh"), 0.85), 2.6)
	draw_arc(c, rad * 0.78, 0.0, TAU, 28, OUTLINE, 4.0, true)
	draw_arc(c, rad * 0.91, 0.0, TAU, 28, Color(_c("steel_hi"), 0.85), 3.0, true)
	for k in 10:
		var a := float(k) * TAU / 10.0 + 0.3
		var rp := c + r_vec * (cos(a) * rad * 0.865) + u_vec * (sin(a) * rad * 0.865)
		_circ(rp, 3.4, OUTLINE)
		_circ(rp, 2.2, _c("steel_hi"))
	_circ(c, rad * 0.28 + 4.0, OUTLINE)
	_circ(c, rad * 0.28, _c("steel"))
	_circ(c + Vector2(-rad * 0.07, -rad * 0.08), rad * 0.17, _c("steel_hi"))
	_circ(c + Vector2(rad * 0.09, rad * 0.10), rad * 0.07, _c("steel_sh"))


func _draw_back_layers(j: Dictionary, p: Dictionary) -> void:
	var t := clock
	match char_id:
		"kaito":
			var base: Vector2 = j["head_c"] - j["head_r"] * 25.0 + j["head_u"] * 8.0
			for k in 2:
				var pos := base + Vector2(0.0, float(k) * 5.0)
				var pts: Array = [pos]
				for s in range(1, 5):
					pos += Vector2(-18.0 - float(k) * 2.0, 6.0 + float(s) * 2.4 + sin(t * 4.4 + float(k) * 1.8 - float(s) * 0.95) * 6.5)
					pts.append(pos)
				_chain(pts, [11.0, 10.0, 9.0, 7.0, 4.0], _c("accent"), _c("accent_sh"), _c("accent_hi"), 4.0)
		"reina":
			# Round wooden shield strapped to her back.
			var shield_c: Vector2 = j["chest"] - j["r"] * 27.0 - j["u"] * 27.0
			_draw_round_shield(shield_c, j["r"], j["u"], 44.0)
			# Long copper braid hanging from the back of her head.
			var tie: Vector2 = j["head_c"] - j["head_r"] * 12.0 + j["head_u"] * 24.0
			var bpos := tie
			var bpts: Array = [bpos]
			for s in range(1, 7):
				bpos += Vector2(-7.0 - float(s) * 0.9, 4.0 + float(s) * 3.9 + sin(t * 3.3 - float(s) * 0.85 + float(p["lean"]) * 0.02) * (2.5 + float(s) * 0.8))
				bpts.append(bpos)
			var bwid: Array = [19.0, 21.0, 20.0, 18.0, 15.0, 11.0, 6.0]
			_chain(bpts, bwid, _c("hair"), _c("hair_sh"), _c("hair_hi"), 4.5)
			# Braid weave: crossed strands along the tail.
			for s in range(0, bpts.size() - 1):
				var ba: Vector2 = bpts[s]
				var bb: Vector2 = bpts[s + 1]
				var bseg := bb - ba
				var bperp := Vector2(bseg.y, -bseg.x).normalized()
				var bhw: float = float(bwid[s]) * 0.30
				_line(ba + bperp * bhw, bb - bperp * bhw, Color(_c("hair_sh"), 0.95), 3.2)
				_line(ba - bperp * bhw, bb + bperp * bhw, Color(_c("hair_hi"), 0.9), 2.4)
			# Gold rings clasping the braid.
			for ring_i in [2, 4]:
				var ra: Vector2 = bpts[ring_i]
				var rb: Vector2 = bpts[ring_i + 1]
				var rperp := Vector2((rb - ra).y, -(rb - ra).x).normalized()
				var rw: float = float(bwid[ring_i]) * 0.42
				_chain([ra - rperp * rw, ra + rperp * rw], [11.0, 11.0], _c("hair2"), _c("hair2_sh"), _c("accent_hi"), 3.0)
			# Loose tuft at the tip.
			var btip: Vector2 = bpts[bpts.size() - 1]
			_chain([btip, btip + Vector2(-5.0, 9.0 + sin(t * 4.0) * 2.0), btip + Vector2(-9.0, 18.0 + sin(t * 4.0 + 0.7) * 3.0)], [8.0, 6.0, 2.5], _c("hair"), _c("hair_sh"), _c("hair_hi"), 3.5)


# ----------------------------------------------------------------------------
# Legs
# ----------------------------------------------------------------------------
func _fur_cuff(center: Vector2, along: Vector2, width: float, fluff: float, is_back: bool = false) -> void:
	# Shaggy fur band: overlapping tufts spread across a limb. `along` is the
	# limb direction; the fur piles across it.
	var perp := Vector2(-along.y, along.x)
	var base := _c("fur").lerp(_c("fur_sh"), 0.4) if is_back else _c("fur")
	var offs := [-0.42, -0.14, 0.14, 0.42]
	# solid fur band under the tufts so the cuff reads as one piece
	var hw: float = width * 0.46 + fluff * 0.72
	_chain([center - perp * hw, center + perp * hw], [fluff * 1.7, fluff * 1.7], base, _c("fur_sh"), _c("fur_hi"), 4.0, is_back)
	for k in offs.size():
		var rr: float = fluff * (0.96 + 0.12 * float(k % 2))
		_circ(center + perp * (float(offs[k]) * width), rr + 4.0, OUTLINE)
	for k in offs.size():
		var rr: float = fluff * (0.96 + 0.12 * float(k % 2))
		_circ(center + perp * (float(offs[k]) * width), rr, base)
	# Soft, low-contrast shading so the tufts read as one fur band at battle scale.
	for k in offs.size():
		var rr: float = fluff * (0.96 + 0.12 * float(k % 2))
		var pt := center + perp * (float(offs[k]) * width)
		_circ(pt + Vector2(-rr * 0.2, rr * 0.36), rr * 0.42, Color(_c("fur_sh"), 0.55))
		_circ(pt + Vector2(rr * 0.24, -rr * 0.32), rr * 0.3, Color(_c("fur_hi"), 0.8))


func _draw_foot(ankle: Vector2, toe: Vector2, base: Color, sh: Color, hi: Color, width: float, is_back: bool, sole: Color = Color(0, 0, 0, 0), sole_w: float = 0.0) -> void:
	_chain([ankle, toe], [width, width * 0.82], base, sh, hi, 4.2, is_back)
	if sole_w > 0.0:
		var s0 := ankle + Vector2(2.0, width * 0.34)
		var s1 := toe + Vector2(-3.0, width * 0.24)
		_line(s0, s1, OUTLINE, sole_w + 3.0)
		_line(s0, s1, sole, sole_w)


func _draw_leg(side: String, j: Dictionary, p: Dictionary) -> void:
	var is_back := side == "b"
	var hip: Vector2 = j["hip_b"] if is_back else j["hip_f"]
	var knee: Vector2 = j["knee_b"] if is_back else j["knee_f"]
	var ankle: Vector2 = j["ankle_b"] if is_back else j["ankle_f"]
	var toe := ankle + Vector2(21.0, 5.0)
	var lw: Array = build["leg_w"]
	var w0: float = lw[0]
	var w1: float = lw[1]
	var w2: float = lw[2]
	match char_id:
		"kaito":
			_chain([hip, knee, ankle], [w0 + 3.0, w1 + 2.0, w2 + 2.0], _c("cloth"), _c("cloth_sh"), _c("cloth_hi"), 5.0, is_back)
			# gi cuff highlight just above the ankle
			var c0 := knee.lerp(ankle, 0.84)
			var c1 := knee.lerp(ankle, 0.92)
			_chain([c0, c1], [w2 + 2.0, w2 + 2.5], _c("cloth_hi"), _c("cloth"), _c("cloth_hi"), 3.0, is_back)
			_draw_foot(ankle, toe, _c("skin"), _c("skin_sh"), _c("skin_hi"), 19.0, is_back)
			# ankle wrap
			var a0 := ankle.lerp(knee, 0.08)
			_chain([a0, ankle], [19.0, 19.0], _c("trim"), _c("trim_sh"), Color.WHITE, 3.0, is_back)
		"titan":
			# Dark tactical trousers, then armored greave, knee plate and boot.
			_chain([hip, knee], [w0, w1], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 5.0, is_back)
			var shin_top := knee.lerp(ankle, 0.10)
			_chain([shin_top, ankle], [w1 + 4.0, w2 + 5.0], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 5.0, is_back)
			var gp0 := knee.lerp(ankle, 0.24)
			var gp1 := knee.lerp(ankle, 0.82)
			_chain([gp0, gp1], [w1 - 2.0, w2 - 1.0], _c("cloth"), _c("cloth_sh"), _c("cloth_hi"), 3.6, is_back)
			_chain([knee.lerp(ankle, 0.32), knee.lerp(ankle, 0.76)], [3.8, 3.6], _c("glow"), _c("glow_sh"), _c("glow_hi"), 1.8, is_back)
			var kp: Array = [
				knee + Vector2(-w1 * 0.46, -2.0), knee + Vector2(-w1 * 0.18, -w1 * 0.46),
				knee + Vector2(w1 * 0.30, -w1 * 0.42), knee + Vector2(w1 * 0.48, 0.0),
				knee + Vector2(w1 * 0.24, w1 * 0.42), knee + Vector2(-w1 * 0.28, w1 * 0.40)
			]
			_poly(kp, _c("cloth2"), true, 4.2)
			_line(knee + Vector2(-w1 * 0.26, -w1 * 0.34), knee + Vector2(w1 * 0.24, -w1 * 0.30), _c("glow"), 3.0)
			_poly([knee + Vector2(1.0, -6.0), knee + Vector2(6.0, 1.0), knee + Vector2(1.0, 8.0), knee + Vector2(-4.0, 1.0)], _c("cloth"), false)
			_draw_foot(ankle, toe, _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 30.0, is_back, _c("glow"), 5.0)
			_chain([toe - Vector2(10.0, 2.0), toe], [21.0, 18.0], _c("cloth"), _c("cloth_sh"), _c("cloth_hi"), 3.5, is_back)
		"reina":
			# Wool trousers, fur-trimmed leather boots and iron toe caps.
			_chain([hip, knee], [w0 + 3.0, w1 + 3.0], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 5.0, is_back)
			var boot_top := knee.lerp(ankle, 0.16)
			_chain([boot_top, ankle], [w1 + 4.0, w2 + 5.0], _c("leather"), _c("leather_sh"), _c("leather_hi"), 5.0, is_back)
			# leather strap with a gold buckle below the knee
			var strap := knee.lerp(ankle, 0.60)
			var sd := (ankle - knee).normalized()
			var sp := Vector2(sd.y, -sd.x)
			_chain([strap - sp * (w1 + 1.5), strap + sp * (w1 + 1.5)], [5.5, 5.5], _c("leather_sh"), _c("cloth2_sh"), _c("leather_hi"), 3.4, is_back)
			_draw_bolt(strap + sp * (w1 * 0.1), 3.0)
			# shaggy fur cuff around the top of the boot
			_fur_cuff(knee.lerp(ankle, 0.10), sd, w1 + 5.0, 7.2, is_back)
			_draw_foot(ankle, toe, _c("leather"), _c("leather_sh"), _c("leather_hi"), 22.0, is_back)
			# iron toe cap
			_chain([toe - Vector2(11.0, 0.5), toe + Vector2(1.0, 0.0)], [16.0, 12.0], _c("steel"), _c("steel_sh"), _c("steel_hi"), 3.0, is_back)
		"volt":
			# LIVE WIRE: warm-gold bodysuit legs, navy side panel with cyan piping,
			# tall navy hero boots with cyan cuffs.
			_chain([hip, knee, ankle], [w0, w1, w2], _c("cloth"), _c("cloth_sh"), _c("cloth_hi"), 5.0, is_back)
			var leg_dir := (knee - hip).normalized()
			var lside := Vector2(-leg_dir.y, leg_dir.x)
			# Navy side panel down the outer thigh, edged with cyan piping.
			var pt0 := hip + lside * (w0 * 0.26)
			var pt1 := hip.lerp(knee, 0.62) + lside * (w0 * 0.24)
			var pt2 := knee + lside * (w1 * 0.20)
			_chain([pt0, pt1, pt2], [w0 * 0.38, w0 * 0.34, w1 * 0.34], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 4.0, is_back)
			_chain([pt0 - lside * (w0 * 0.14), pt1 - lside * (w0 * 0.12), pt2 - lside * (w1 * 0.085)], [4.6, 4.4, 4.0], _c("accent"), _c("accent_sh"), _c("accent_hi"), 2.4, is_back)
			# Tall navy hero boot with a slim cyan cuff band at the top.
			var boot_top := knee.lerp(ankle, 0.24)
			_chain([boot_top, ankle], [w2 + 5.0, w2 + 6.0], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 5.0, is_back)
			_chain([boot_top, boot_top.lerp(ankle, 0.25)], [w2 + 5.6, w2 + 5.4], _c("accent"), _c("accent_sh"), _c("accent_hi"), 2.8, is_back)
			_draw_foot(ankle, toe, _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 25.0, is_back, _c("cloth2_sh"), 5.0)
			_line(toe + Vector2(-17.0, -8.0), toe + Vector2(-6.0, -5.0), Color(_c("cloth2_hi"), 0.95), 3.0)
			_line(ankle + Vector2(4.0, -6.0), ankle + Vector2(11.0, 1.0), Color(_c("cloth2_hi"), 0.8), 2.6)


# ----------------------------------------------------------------------------
# Arms
# ----------------------------------------------------------------------------
func _draw_hand(wrist: Vector2, rad: float, base: Color, sh: Color, hi: Color, accent: Color = Color(0, 0, 0, 0)) -> void:
	_circ(wrist, rad + 5.0, OUTLINE)
	_circ(wrist, rad, base)
	_circ(wrist + Vector2(-rad * 0.25, rad * 0.25), rad * 0.55, Color(sh, 0.55))
	_circ(wrist + Vector2(rad * 0.28, -rad * 0.3), rad * 0.3, Color(hi, 0.85))
	if accent.a > 0.0:
		_line(wrist + Vector2(-rad * 0.55, -rad * 0.15), wrist + Vector2(rad * 0.5, -rad * 0.45), accent, 3.2)


func _draw_bolt(pt: Vector2, rad: float = 3.0) -> void:
	_circ(pt, rad + 1.8, OUTLINE)
	_circ(pt, rad, _c("accent"))
	_circ(pt + Vector2(-rad * 0.3, -rad * 0.3), rad * 0.36, _c("accent_hi"))


func _bolt_pts(w: float, h: float, rot_deg: float = 0.0) -> Array:
	# Classic zigzag lightning bolt centred on (0, 0) in a w x h box, +y up.
	var raw: Array = [Vector2(2.0, 16.0), Vector2(-7.0, 2.0), Vector2(-1.0, 2.0), Vector2(-4.0, -14.0), Vector2(7.0, 0.0), Vector2(1.0, 0.0), Vector2(5.0, 16.0)]
	var out: Array = []
	var a := deg_to_rad(rot_deg)
	for lp in raw:
		var px: float = float(lp.x) / 14.0 * w
		var py: float = (float(lp.y) - 1.0) / 30.0 * h
		out.append(Vector2(px * cos(a) - py * sin(a), px * sin(a) + py * cos(a)))
	return out


func _draw_pauldron(center: Vector2) -> void:
	# Layered cyberpunk shoulder plate: dark rim, gunmetal mid, teal core, cyan seam, gold bolts.
	var rim: Array = [
		center + Vector2(-27.5, 4.5), center + Vector2(-24.0, -8.0), center + Vector2(-12.5, -21.0),
		center + Vector2(3.5, -26.5), center + Vector2(17.5, -20.0), center + Vector2(26.5, -5.5),
		center + Vector2(24.5, 10.0), center + Vector2(13.0, 20.5), center + Vector2(-10.5, 20.5)
	]
	_poly(rim, _c("cloth2"), true, 5.0)
	draw_polyline(PackedVector2Array([rim[1], rim[2], rim[3], rim[4]]), Color(_c("cloth2_hi"), 0.9), 4.0, true)
	var mid: Array = []
	var shell: Array = []
	for pt in rim:
		mid.append(center + (pt - center) * 0.78)
		shell.append(center + Vector2(0.0, -2.0) + (pt - center) * 0.56)
	_poly(mid, _c("cloth2_hi"), true, 3.4)
	_poly(shell, _c("cloth"), true, 3.2)
	draw_polyline(PackedVector2Array([shell[2], shell[3], shell[4]]), Color(_c("cloth_hi"), 0.9), 3.0, true)
	draw_polyline(PackedVector2Array([shell[7], shell[8], shell[0], shell[1]]), Color(_c("cloth_sh"), 0.85), 4.0, true)
	_chain([center + Vector2(-15.0, -2.0), center + Vector2(-4.0, -6.5), center + Vector2(9.5, -8.5), center + Vector2(16.0, -3.0)], [4.2, 4.2, 3.8, 3.2], _c("glow"), _c("glow_sh"), _c("glow_hi"), 2.0)
	for off in [Vector2(12.0, 7.0), Vector2(-10.5, 10.5), Vector2(2.0, 16.0)]:
		_draw_bolt(center + off, 3.0)


func _draw_arm(side: String, j: Dictionary, p: Dictionary) -> void:
	var is_back := side == "b"
	var shoulder: Vector2 = j["shoulder_b"] if is_back else j["shoulder_f"]
	var elbow: Vector2 = j["elbow_b"] if is_back else j["elbow_f"]
	var wrist: Vector2 = j["wrist_b"] if is_back else j["wrist_f"]
	var aw: Array = build["arm_w"]
	var w0: float = aw[0]
	var w1: float = aw[1]
	var w2: float = aw[2]
	_chain([shoulder, elbow, wrist], [w0, w1, w2], _c("skin"), _c("skin_sh"), _c("skin_hi"), 5.0, is_back)
	match char_id:
		"kaito":
			var mid := shoulder.lerp(elbow, 0.58)
			_chain([shoulder, mid], [w0 + 8.0, w1 + 8.0], _c("cloth"), _c("cloth_sh"), _c("cloth_hi"), 5.0, is_back)
			var w0p := elbow.lerp(wrist, 0.66)
			_chain([w0p, wrist], [w2 - 1.0, w2 + 1.0], _c("trim"), _c("trim_sh"), Color.WHITE, 3.5, is_back)
			_draw_hand(wrist, 13.5, _c("trim"), _c("trim_sh"), Color.WHITE)
			_line(wrist + Vector2(-9.0, 2.0), wrist + Vector2(8.0, -3.0), _c("trim_sh"), 2.2)
			_line(wrist + Vector2(-8.0, 6.0), wrist + Vector2(6.0, 2.0), _c("trim_sh"), 2.0)
		"titan":
			# Bare bicep with a dark armor band and a cyan status light.
			var bi0 := shoulder.lerp(elbow, 0.50)
			var bi1 := shoulder.lerp(elbow, 0.66)
			_chain([bi0, bi1], [w0 + 2.0, w0 + 2.0], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 3.8, is_back)
			_chain([bi0.lerp(bi1, 0.42), bi0.lerp(bi1, 0.62)], [11.0, 11.0], _c("glow"), _c("glow_sh"), _c("glow_hi"), 2.0, is_back)
			# Armored forearm gauntlet: gunmetal shell, teal plate, cyan seam, gold bolt.
			var g0 := elbow.lerp(wrist, 0.24)
			var g1 := elbow.lerp(wrist, 0.86)
			_chain([g0, wrist], [w1 + 4.5, w2 + 5.0], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 4.6, is_back)
			_chain([g0.lerp(wrist, 0.18), g1], [w1 - 3.0, w2 - 2.0], _c("cloth"), _c("cloth_sh"), _c("cloth_hi"), 3.2, is_back)
			_chain([g0.lerp(wrist, 0.30), g0.lerp(wrist, 0.82)], [3.8, 3.6], _c("glow"), _c("glow_sh"), _c("glow_hi"), 1.8, is_back)
			var gb := g0.lerp(wrist, 0.74)
			_draw_bolt(gb, 3.0)
			_draw_hand(wrist, 15.5, _c("skin"), _c("skin_sh"), _c("skin_hi"))
			if not is_back:
				_draw_pauldron(shoulder + Vector2(0.0, -8.0))
		"reina":
			# Gold arm ring on the upper arm.
			var ring := shoulder.lerp(elbow, 0.70)
			var rd := (elbow - shoulder).normalized()
			var rp := Vector2(rd.y, -rd.x)
			_chain([ring - rp * (w0 * 0.6), ring + rp * (w0 * 0.6)], [6.5, 6.5], _c("accent"), _c("accent_sh"), _c("accent_hi"), 3.2, is_back)
			# Leather bracer with an iron plate and gold studs.
			var b0 := elbow.lerp(wrist, 0.32)
			_chain([b0, wrist], [w2 + 4.0, w2 + 4.5], _c("leather"), _c("leather_sh"), _c("leather_hi"), 4.2, is_back)
			_chain([elbow.lerp(wrist, 0.44), elbow.lerp(wrist, 0.80)], [w2 * 0.62, w2 * 0.58], _c("steel"), _c("steel_sh"), _c("steel_hi"), 2.6, is_back)
			_draw_bolt(elbow.lerp(wrist, 0.56), 2.4)
			_draw_bolt(elbow.lerp(wrist, 0.74), 2.4)
			_draw_hand(wrist, 11.5, _c("skin"), _c("skin_sh"), _c("skin_hi"))
			# Fur mantle tuft over the shoulder with a gold clasp.
			if not is_back:
				_fur_cuff(shoulder + Vector2(-2.0, -7.0), Vector2.DOWN, 24.0, 10.5, is_back)
				var clasp := shoulder + Vector2(6.0, 5.0)
				_circ(clasp, 7.6, OUTLINE)
				_circ(clasp, 5.0, _c("accent"))
				_circ(clasp + Vector2(-1.4, -1.6), 1.8, _c("accent_hi"))
			else:
				_fur_cuff(shoulder + Vector2(-2.0, -6.0), Vector2.DOWN, 20.0, 9.0, is_back)
		"volt":
			# Full warm-gold sleeve, navy mid-forearm glove with a cyan cuff band.
			var sleeve_end := elbow.lerp(wrist, 0.30)
			_chain([shoulder, elbow, sleeve_end], [w0 + 4.0, w1 + 4.0, w2 + 3.0], _c("cloth"), _c("cloth_sh"), _c("cloth_hi"), 5.0, is_back)
			var g0 := elbow.lerp(wrist, 0.32)
			_chain([g0, wrist], [w2 + 3.6, w2 + 4.6], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 4.5, is_back)
			_chain([g0, g0.lerp(wrist, 0.30)], [w2 + 4.4, w2 + 4.2], _c("accent"), _c("accent_sh"), _c("accent_hi"), 2.8, is_back)
			_draw_hand(wrist, 13.5, _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), _c("accent"))


# ----------------------------------------------------------------------------
# Torso clothing
# ----------------------------------------------------------------------------
func _base_torso_points(j: Dictionary) -> Array:
	var hip: Vector2 = j["hip"]
	var chest: Vector2 = j["chest"]
	var u: Vector2 = j["u"]
	var r: Vector2 = j["r"]
	var sw_f: float = build["sw_f"]
	var sw_b: float = build["sw_b"]
	var ww: float = build["ww"]
	var hw: float = build["hw"]
	return [
		chest + u * 2.0 - r * sw_b,
		chest + u * 2.0 + r * sw_f,
		chest - u * 18.0 + r * (sw_f + 3.0),
		chest - u * 56.0 + r * (ww + 1.0),
		hip - u * 2.0 + r * (hw + 1.0),
		hip - u * 9.0 - r * (hw + 1.0),
		chest - u * 54.0 - r * (ww + 1.0),
		chest - u * 20.0 - r * (sw_b + 2.0)
	]


func _draw_torso(j: Dictionary, p: Dictionary) -> void:
	match char_id:
		"titan":
			_draw_torso_titan(j, p)
		"reina":
			_draw_torso_reina(j, p)
		"volt":
			_draw_torso_volt(j, p)
		_:
			_draw_torso_kaito(j, p)


func _draw_belt(hip: Vector2, u: Vector2, r: Vector2, ww: float, base: Color, sh: Color, hi: Color, gold_buckle: bool = false) -> void:
	var bc := hip + u * 12.5
	var b0 := bc - r * (ww + 4.0)
	var b1 := bc + r * (ww + 5.0)
	_line(b0, b1, OUTLINE, 31.0)
	_line(b0, b1, sh, 21.0)
	_line(b0, b1, base, 16.0)
	_line(b0 + u * 4.5, b1 + u * 4.5, Color(hi, 0.75), 3.5)
	if gold_buckle:
		var kc := bc + r * (ww * 0.2)
		_poly([kc + u * 17.0, kc + r * 15.5, kc - u * 17.0, kc - r * 15.5], hi, true, 4.5)
		_poly([kc + u * 8.0, kc + r * 7.5, kc - u * 8.0, kc - r * 7.5], sh, false)
		_circ(kc + Vector2(-2.0, -3.0), 3.0, Color.WHITE)


func _draw_torso_kaito(j: Dictionary, p: Dictionary) -> void:
	var hip: Vector2 = j["hip"]
	var chest: Vector2 = j["chest"]
	var u: Vector2 = j["u"]
	var r: Vector2 = j["r"]
	var sw_f: float = build["sw_f"]
	var sw_b: float = build["sw_b"]
	var ww: float = build["ww"]
	var hw: float = build["hw"]
	_poly(_base_torso_points(j), _c("cloth"), true, 5.0)
	var A: Vector2 = chest + u * 2.0 - r * sw_b
	var B: Vector2 = chest + u * 2.0 + r * sw_f
	var C: Vector2 = chest - u * 18.0 + r * (sw_f + 3.0)
	var T: Vector2 = hip + u * 32.0
	# Back shade and chest highlight
	draw_polyline(PackedVector2Array([chest - u * 22.0 - r * (sw_b + 1.0), T - u * 24.0 - r * ww + r * 5.0, hip - u * 7.0 - r * hw + r * 6.0]), Color(_c("cloth_sh"), 0.8), 10.0, true)
	draw_polyline(PackedVector2Array([B.lerp(C, 0.25) - r * 5.0, B.lerp(C, 0.85) - r * 6.0, C.lerp(T, 0.18) - r * 8.0]), Color(_c("cloth_hi"), 0.8), 5.0, true)
	# Open chest skin V
	var top_c := chest - u * 1.0 + r * (sw_f * 0.2)
	var front_c := chest - u * 4.0 + r * (sw_f * 0.93)
	var bot_c := hip + u * 19.0 + r * (ww * 0.36)
	_poly([top_c, front_c, bot_c], _c("skin"), true, 4.0)
	_line(chest - u * 31.0 + r * 4.0, chest - u * 33.0 + r * (sw_f * 0.62), Color(_c("skin_sh"), 0.9), 3.4)
	_line(chest - u * 38.0 + r * (sw_f * 0.25), bot_c, Color(_c("skin_sh"), 0.7), 2.8)
	# Lapel bands
	_line(front_c.lerp(bot_c, 0.03), bot_c, OUTLINE, 10.0)
	_line(front_c.lerp(bot_c, 0.04), bot_c, _c("trim"), 5.0)
	_line(front_c.lerp(bot_c, 0.05) + r * 3.0, bot_c + r * 3.0, Color(_c("trim_sh"), 0.9), 2.0)
	_line(top_c, bot_c, Color(_c("cloth_hi"), 0.9), 4.0)
	# Black belt with knot and tails
	_draw_belt(hip, u, r, ww, _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"))
	var bc := hip + u * 12.5
	var knot := bc + r * (ww + 2.5)
	_circ(knot, 12.5, OUTLINE)
	_circ(knot, 8.5, _c("cloth2"))
	_circ(knot + Vector2(-2.0, -2.5), 3.0, _c("cloth2_hi"))
	var t := clock
	var k0 := knot + Vector2(-2.0, 4.0)
	var tail1: Array = [k0, k0 + Vector2(-6.0 + sin(t * 4.0) * 4.0, 22.0), k0 + Vector2(3.0 + sin(t * 4.0 + 0.7) * 5.5, 43.0)]
	var tail2: Array = [k0 + Vector2(4.0, 2.0), k0 + Vector2(9.0 + sin(t * 4.0 + 1.0) * 4.0, 18.0), k0 + Vector2(4.0 + sin(t * 4.0 + 1.8) * 5.0, 35.0)]
	_chain(tail1, [10.0, 9.0, 5.0], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 3.5)
	_chain(tail2, [9.0, 8.0, 4.0], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 3.5)


func _draw_torso_titan(j: Dictionary, p: Dictionary) -> void:
	var hip: Vector2 = j["hip"]
	var chest: Vector2 = j["chest"]
	var u: Vector2 = j["u"]
	var r: Vector2 = j["r"]
	var sw_f: float = build["sw_f"]
	var sw_b: float = build["sw_b"]
	var ww: float = build["ww"]
	var hw: float = build["hw"]
	_poly(_base_torso_points(j), _c("skin"), true, 5.0)
	# Dark gunmetal power-armor shell (inset so the huge shoulders stay bare).
	var A := chest + u * 2.0 - r * (sw_b - 4.0)
	var B := chest + u * 2.0 + r * (sw_f - 9.0)
	var C := chest - u * 20.0 + r * (sw_f - 1.0)
	var D := chest - u * 56.0 + r * ww
	var E := hip - u * 2.0 + r * (hw * 0.9)
	var F := hip - u * 9.0 - r * (hw * 0.9)
	var G := chest - u * 54.0 - r * ww
	var H := chest - u * 20.0 - r * (sw_b - 1.0)
	_poly([A, B, C, D, E, F, G, H], _c("cloth2"), true, 5.0)
	# Armor shading.
	draw_polyline(PackedVector2Array([H.lerp(G, 0.2) + r * 5.0, G + r * 5.0, F.lerp(E, 0.1) + r * 5.0]), Color(_c("cloth2_sh"), 0.85), 10.0, true)
	draw_polyline(PackedVector2Array([B.lerp(C, 0.18) - r * 7.0, C.lerp(D, 0.10) - r * 7.0, D.lerp(E, 0.28) - r * 8.0]), Color(_c("cloth2_hi"), 0.85), 5.0, true)
	# Teal ceramic chest plates around the glowing core.
	var core := chest - u * 48.0 + r * 2.0
	var pec_f: Array = [
		core + r * 10.0 + u * 23.0, core + r * 26.0 + u * 15.0, core + r * 29.0 - u * 8.0,
		core + r * 21.0 - u * 20.0, core + r * 9.0 - u * 14.0
	]
	var pec_b: Array = [
		core - r * 10.0 + u * 23.0, core - r * 26.0 + u * 15.0, core - r * 28.0 - u * 8.0,
		core - r * 20.0 - u * 20.0, core - r * 9.0 - u * 14.0
	]
	_poly(pec_f, _c("cloth"), true, 3.8)
	_poly(pec_b, _c("cloth"), true, 3.8)
	draw_polyline(PackedVector2Array([pec_f[0], pec_f[1], pec_f[2]]), Color(_c("cloth_hi"), 0.9), 3.2, true)
	draw_polyline(PackedVector2Array([pec_f[3], pec_f[4], pec_f[0]]), Color(_c("cloth_sh"), 0.8), 4.0, true)
	draw_polyline(PackedVector2Array([pec_b[4], pec_b[3], pec_b[2]]), Color(_c("cloth_sh"), 0.8), 4.0, true)
	# Cyan energy trim along the outer plate edges.
	_chain([core + r * 24.0 + u * 14.0, core + r * 26.0 - u * 5.0, core + r * 19.0 - u * 17.0], [4.2, 4.2, 3.6], _c("glow"), _c("glow_sh"), _c("glow_hi"), 2.0)
	_chain([core - r * 24.0 + u * 14.0, core - r * 25.0 - u * 5.0, core - r * 18.0 - u * 17.0], [4.2, 4.2, 3.6], _c("glow"), _c("glow_sh"), _c("glow_hi"), 2.0)
	# Hex power core in a dark socket.
	var hex_o: Array = []
	var hex_i: Array = []
	for k in 6:
		var ang := TAU * (float(k) + 0.5) / 6.0
		hex_o.append(core + r * (cos(ang) * 13.0) + u * (sin(ang) * 13.0))
		hex_i.append(core + r * (cos(ang) * 8.0) + u * (sin(ang) * 8.0))
	_poly(hex_o, _c("cloth2_sh"), true, 4.0)
	_poly(hex_i, _c("glow"), false)
	_circ(core + Vector2(-1.5, -2.0), 3.2, _c("glow_hi"))
	# Gold rivets on the front plate.
	for rp in [core + r * 18.0 + u * 11.0, core + r * 18.0 - u * 9.0]:
		_draw_bolt(rp, 2.8)
	# High armored collar ring behind the neck.
	_chain([chest + u * 3.0 - r * (sw_b * 0.62), chest + u * 3.0 + r * (sw_f * 0.55)], [15.0, 15.0], _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"), 4.5)
	_chain([chest + u * 6.0 - r * (sw_b * 0.52), chest + u * 6.0 + r * (sw_f * 0.44)], [3.6, 3.6], _c("glow"), _c("glow_sh"), _c("glow_hi"), 1.8)
	# Dark tech belt with a glowing core buckle.
	_draw_belt(hip, u, r, ww, _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"))
	var kc := hip + u * 12.5 + r * (ww * 0.2)
	_poly([kc + u * 19.0, kc + r * 15.5, kc - u * 19.0, kc - r * 15.5], _c("cloth2_hi"), true, 4.5)
	_poly([kc + u * 8.0, kc + r * 7.0, kc - u * 8.0, kc - r * 7.0], _c("glow"), false)
	_circ(kc + Vector2(-1.5, -2.5), 2.8, _c("glow_hi"))


func _draw_torso_reina(j: Dictionary, p: Dictionary) -> void:
	var hip: Vector2 = j["hip"]
	var chest: Vector2 = j["chest"]
	var u: Vector2 = j["u"]
	var r: Vector2 = j["r"]
	var sw_f: float = build["sw_f"]
	var sw_b: float = build["sw_b"]
	var ww: float = build["ww"]
	var hw: float = build["hw"]
	# Wool underlayer peeks out at the edges of the crimson leather tunic.
	_poly(_base_torso_points(j), _c("cloth2"), true, 5.0)
	var A: Vector2 = chest + u * 2.0 - r * (sw_b - 1.0)
	var B: Vector2 = chest + u * 2.0 + r * (sw_f - 1.0)
	var C: Vector2 = chest - u * 18.0 + r * (sw_f + 2.0)
	var D: Vector2 = chest - u * 56.0 + r * (ww + 1.5)
	var E: Vector2 = hip - u * 1.0 + r * (hw + 1.0)
	var F: Vector2 = hip - u * 10.0 - r * (hw + 1.0)
	var G: Vector2 = chest - u * 54.0 - r * (ww + 1.5)
	var H: Vector2 = chest - u * 20.0 - r * sw_b
	_poly([A, B, C, D, E, F, G, H], _c("cloth"), true, 5.0)
	# Back shade and chest highlight.
	draw_polyline(PackedVector2Array([H.lerp(G, 0.2) + r * 4.5, G + r * 4.5, F.lerp(E, 0.1) + r * 4.5]), Color(_c("cloth_sh"), 0.85), 9.0, true)
	draw_polyline(PackedVector2Array([B.lerp(C, 0.2) - r * 5.0, C.lerp(D, 0.25) - r * 6.0, D.lerp(E, 0.2) - r * 6.0]), Color(_c("cloth_hi"), 0.8), 5.0, true)
	# Gold-stitched hem above the belt.
	var hem0: Vector2 = G.lerp(D, 0.44)
	var hem1: Vector2 = D.lerp(E, 0.44)
	_line(hem0, hem1, OUTLINE, 9.0)
	_line(hem0, hem1, _c("accent_sh"), 5.0)
	_line(hem0 + u * 1.5, hem1 + u * 1.5, Color(_c("accent_hi"), 0.7), 1.8)
	# V-neck and gold trim.
	var n0: Vector2 = chest + u * 2.0 - r * 2.0
	var n1: Vector2 = chest + u * 0.0 + r * (sw_f * 0.64)
	var n2: Vector2 = chest - u * 24.0 + r * (sw_f * 0.28)
	_poly([n0, n1, n2], _c("skin"), true, 3.8)
	_line(n0.lerp(n1, 0.24), n1.lerp(n2, 0.92), OUTLINE, 9.0)
	_line(n0.lerp(n1, 0.24), n1.lerp(n2, 0.92), _c("accent"), 5.0)
	_line(n2, n0.lerp(n2, 0.9), OUTLINE, 8.0)
	_line(n2, n0.lerp(n2, 0.9), _c("accent"), 4.4)
	_line(chest - u * 26.0 + r * 3.0, chest - u * 34.0 + r * (sw_f * 0.5), Color(_c("skin_sh"), 0.85), 3.0)
	# Round gold brooch pinned below the collar.
	var bro: Vector2 = chest - u * 28.0 + r * (sw_f * 0.54)
	_circ(bro, 11.8, OUTLINE)
	_circ(bro, 8.6, _c("accent"))
	_circ(bro + Vector2(-2.4, -2.6), 5.0, _c("accent_hi"))
	_circ(bro, 3.5, _c("cloth"))
	_circ(bro + Vector2(-1.0, -1.2), 1.5, _c("accent_hi"))
	# Leather strap for the shield: over the back shoulder, across the chest to the hip.
	var s_top: Vector2 = chest - u * 2.0 - r * (sw_b * 0.62)
	var s_bot: Vector2 = hip + u * 9.0 + r * (ww - 2.0)
	_line(s_top, s_bot, OUTLINE, 14.0)
	_line(s_top, s_bot, _c("leather"), 8.0)
	_line(s_top + r * 2.0 + u * 1.0, s_bot + r * 2.0 + u * 1.0, Color(_c("leather_hi"), 0.85), 2.2)
	for st in [0.32, 0.58, 0.84]:
		_draw_bolt(s_top.lerp(s_bot, float(st)), 2.6)
	# Fur mantle draped across both shoulders.
	for k in 6:
		var fu := float(k) / 5.0
		var fp: Vector2 = chest + u * (4.0 + 2.0 * sin(fu * PI)) + r * lerpf(-sw_b - 3.0, sw_f + 4.0, fu)
		var fr: float = 9.5 + 3.5 * sin(fu * PI)
		_circ(fp, fr + 4.5, OUTLINE)
	for k in 6:
		var fu := float(k) / 5.0
		var fp: Vector2 = chest + u * (4.0 + 2.0 * sin(fu * PI)) + r * lerpf(-sw_b - 3.0, sw_f + 4.0, fu)
		var fr: float = 9.5 + 3.5 * sin(fu * PI)
		_circ(fp, fr, _c("fur"))
		_circ(fp + Vector2(-fr * 0.22, fr * 0.36), fr * 0.5, Color(_c("fur_sh"), 0.8))
		_circ(fp + Vector2(fr * 0.26, -fr * 0.3), fr * 0.36, _c("fur_hi"))
	# Lower row of fur tufts across the front of the collar.
	for k in 3:
		var fu2 := 0.46 + float(k) * 0.27
		var fp2: Vector2 = chest - u * 3.0 + r * lerpf(-sw_b, sw_f + 2.0, fu2)
		_circ(fp2, 14.5, OUTLINE)
	for k in 3:
		var fu2 := 0.46 + float(k) * 0.27
		var fp2: Vector2 = chest - u * 3.0 + r * lerpf(-sw_b, sw_f + 2.0, fu2)
		_circ(fp2, 10.0, _c("fur"))
		_circ(fp2 + Vector2(-2.0, 3.4), 4.9, Color(_c("fur_sh"), 0.75))
		_circ(fp2 + Vector2(2.4, -2.9), 3.4, _c("fur_hi"))
	# Wide leather war belt with a rune-cut gold buckle.
	var bc: Vector2 = hip + u * 13.0
	var b0 := bc - r * (ww + 5.0)
	var b1 := bc + r * (ww + 6.0)
	_line(b0, b1, OUTLINE, 31.0)
	_line(b0, b1, _c("leather_sh"), 21.0)
	_line(b0, b1, _c("leather"), 16.0)
	_line(b0 + u * 4.5, b1 + u * 4.5, Color(_c("leather_hi"), 0.8), 3.5)
	for sb in [-0.82, -0.4, 0.44]:
		_draw_bolt(bc + r * (ww * float(sb) + 2.0), 2.8)
	var kc: Vector2 = bc + r * (ww * 0.28)
	_poly([kc + u * 20.0, kc + r * 17.0, kc - u * 20.0, kc - r * 17.0], _c("accent"), true, 4.6)
	_poly([kc + u * 10.0, kc + r * 8.5, kc - u * 10.0, kc - r * 8.5], _c("accent_sh"), false)
	_line(kc + u * 6.0, kc - u * 6.0, _c("accent_hi"), 2.6)
	_line(kc + u * 4.0, kc + r * 4.5 - u * 1.0, _c("accent_hi"), 2.4)
	_line(kc + u * 1.0, kc + r * 4.5, _c("accent_hi"), 2.4)
	# Hanging belt strap with a gold tip.
	var st0: Vector2 = bc - r * (ww * 0.42)
	var st1: Vector2 = st0 - u * 26.0 + r * (2.0 + sin(clock * 3.0) * 1.5)
	_line(st0, st1, OUTLINE, 13.0)
	_line(st0, st1, _c("leather"), 7.5)
	_chain([st1 - Vector2(0.0, 4.5), st1 + Vector2(0.0, 5.5)], [9.0, 8.0], _c("accent"), _c("accent_sh"), _c("accent_hi"), 2.8)
	# Belt pouch on the back hip.
	var pp: Vector2 = bc - r * (ww * 0.9) - u * 13.0
	_poly([pp + r * 12.0 - u * 12.0, pp + r * 14.0 + u * 10.0, pp - r * 10.0 + u * 12.0, pp - r * 12.0 - u * 10.0], _c("leather"), true, 4.0)
	_line(pp - r * 11.0 + u * 4.0, pp + r * 13.0 + u * 5.0, Color(_c("leather_sh"), 0.9), 3.0)
	_circ(pp + r * 2.0 + u * 5.0, 2.8, OUTLINE)
	_circ(pp + r * 2.0 + u * 5.0, 1.7, _c("accent"))


func _draw_torso_volt(j: Dictionary, p: Dictionary) -> void:
	var hip: Vector2 = j["hip"]
	var chest: Vector2 = j["chest"]
	var u: Vector2 = j["u"]
	var r: Vector2 = j["r"]
	var sw_f: float = build["sw_f"]
	var sw_b: float = build["sw_b"]
	var ww: float = build["ww"]
	var hw: float = build["hw"]
	# LIVE WIRE: full warm-gold bodysuit torso (no hood, no zip).
	_poly(_base_torso_points(j), _c("cloth"), true, 5.0)
	var B: Vector2 = chest + u * 2.0 + r * sw_f
	var C: Vector2 = chest - u * 18.0 + r * (sw_f + 3.0)
	var Dp: Vector2 = hip + u * 32.0 + r * (ww + 3.0)
	var Ep: Vector2 = hip - u * 2.0 + r * (hw * 0.98)
	# Back shade and chest highlight.
	draw_polyline(PackedVector2Array([chest - u * 20.0 - r * (sw_b - 3.0), chest - u * 54.0 - r * (ww - 3.0), hip - u * 7.0 - r * (hw - 3.0)]), Color(_c("cloth_sh"), 0.8), 9.0, true)
	draw_polyline(PackedVector2Array([B.lerp(C, 0.22) - r * 5.0, C.lerp(Dp, 0.2) - r * 7.0, Dp.lerp(Ep, 0.25) - r * 7.0]), Color(_c("cloth_hi"), 0.85), 5.0, true)
	# Midnight-navy side panel under the arm, edged with cyan piping.
	var back_top := chest + u * 1.0 - r * (sw_b - 2.0)
	var back_mid := chest - u * 22.0 - r * (sw_b + 0.5)
	var back_waist := chest - u * 54.0 - r * (ww - 0.5)
	var back_low := hip - u * 6.0 - r * (hw - 2.0)
	var in_low := hip - u * 4.0 - r * (hw * 0.10)
	var in_hip := hip + u * 22.0 - r * (ww * 0.10)
	var in_waist := chest - u * 50.0 - r * (ww * 0.30)
	var in_ribs := chest - u * 26.0 - r * (sw_b * 0.40)
	var in_arm := chest - u * 2.0 - r * (sw_b * 0.42)
	_poly([back_top, back_mid, back_waist, back_low, in_low, in_hip, in_waist, in_ribs, in_arm], _c("cloth2"), true, 4.5)
	draw_polyline(PackedVector2Array([in_arm, in_ribs, in_waist, in_hip, in_low]), _c("accent"), 4.6, true)
	draw_polyline(PackedVector2Array([back_top.lerp(in_arm, 0.5) - u * 2.0, back_mid.lerp(in_ribs, 0.5) - u * 2.0, back_waist.lerp(in_waist, 0.5)]), Color(_c("cloth2_hi"), 0.9), 4.0, true)
	# Solid cyan lightning bolt on the chest.
	var ec := chest - u * 33.0 + r * (sw_f * 0.52)
	var bpts: Array = []
	for lp in _bolt_pts(16.0, 28.0, -4.0):
		bpts.append(ec + r * float(lp.x) + u * float(lp.y))
	_poly(bpts, _c("accent"), true, 4.0)
	# Slim navy bolt belt with a cyan-rimmed navy lightning buckle.
	_draw_belt(hip, u, r, ww, _c("cloth2"), _c("cloth2_sh"), _c("cloth2_hi"))
	# The front thigh is drawn over the torso, so the buckle sits on the visible
	# side of the belt band (left of the thigh cap).
	var kc := hip + u * 13.0 - r * (ww * 0.68)
	var outer: Array = []
	var inner: Array = []
	for lp in _bolt_pts(14.5, 27.0):
		outer.append(kc + r * float(lp.x) + u * float(lp.y))
	for lp in _bolt_pts(14.5 * 0.62, 27.0 * 0.62):
		inner.append(kc + r * float(lp.x) + u * float(lp.y))
	_poly(outer, _c("accent"), true, 4.2)
	_poly(inner, _c("cloth2"), false)


# ----------------------------------------------------------------------------
# Head, hair, face
# ----------------------------------------------------------------------------
func _hp(j: Dictionary, x: float, y: float) -> Vector2:
	var s: float = float(pal.get("head_scale", 1.0))
	return j["head_c"] + j["head_r"] * (x * s) + j["head_u"] * (y * s)


func _head_ellipse(j: Dictionary, x: float, y: float, rx: float, ry: float, col: Color, outline_w: float = 0.0, outline_col: Color = OUTLINE) -> void:
	var s: float = float(pal.get("head_scale", 1.0))
	var c: Vector2 = _hp(j, x, y)
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * float(i) / 18.0
		pts.append(c + j["head_r"] * (cos(a) * rx * s) + j["head_u"] * (sin(a) * ry * s))
	draw_colored_polygon(pts, col)
	if outline_w > 0.0:
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, outline_col, outline_w, true)


func _face_poly(j: Dictionary, local_pts: Array, col: Color, outline_w: float = 0.0, outline_col: Color = OUTLINE) -> void:
	var pts: Array = []
	for lp in local_pts:
		pts.append(_hp(j, lp.x, lp.y))
	if outline_w > 0.0:
		_poly(pts, col, true, outline_w, outline_col)
	else:
		_poly(pts, col, false)


func _face_line(j: Dictionary, x1: float, y1: float, x2: float, y2: float, col: Color, w: float) -> void:
	draw_line(_hp(j, x1, y1), _hp(j, x2, y2), col, w, true)


func _face_lines(j: Dictionary, lines: Array, col: Color, w: float) -> void:
	for ln in lines:
		draw_line(_hp(j, float(ln[0]), float(ln[1])), _hp(j, float(ln[2]), float(ln[3])), col, w, true)


func _expression() -> String:
	match anim:
		"straight", "hk", "chp", "chk", "ahp", "ahk", "fireball", "dp", "super":
			return "shout"
		"jab", "lk", "clp", "clk", "alp", "alk", "block", "block_crouch":
			return "focus"
		"hit", "hit_crouch", "knockdown", "getup", "land":
			return "hurt"
		"win":
			return "smile"
	return "normal"


func _draw_face(j: Dictionary, expr: String) -> void:
	var eye_col := _c("eye")
	var cream := Color("fff7e8")
	var lip := _c("lip")
	var brow_col := _c("hair")
	if expr == "hurt":
		_face_line(j, 9.0, 8.4, 16.0, 4.4, OUTLINE, 3.8)
		_face_line(j, 9.0, 0.8, 16.0, 4.4, OUTLINE, 3.8)
		_face_line(j, 0.0, 7.2, 6.0, 4.4, OUTLINE, 3.0)
		_face_line(j, 0.0, 1.4, 6.0, 4.4, OUTLINE, 3.0)
		_face_line(j, 7.0, 17.0, 22.0, 15.0, brow_col, 3.8)
		_face_line(j, -1.0, 16.0, 6.0, 16.2, brow_col, 3.0)
		_head_ellipse(j, 15.0, -13.2, 6.0, 5.4, Color("38131c"), 2.2, OUTLINE)
		_face_line(j, 10.8, -10.4, 19.2, -10.6, cream, 2.4)
		_face_line(j, 20.0, 1.0, 24.0, 5.0, Color(_c("skin_sh"), 0.9), 2.6)
		return
	var angry := expr == "shout" or expr == "focus"
	if expr == "smile":
		# Cocky, closed-eye grin
		_face_line(j, 11.0, 5.0, 16.0, 7.8, OUTLINE, 3.0)
		_face_line(j, 16.0, 7.8, 21.5, 5.0, OUTLINE, 3.0)
		_face_line(j, -0.5, 5.0, 3.0, 6.9, OUTLINE, 2.2)
		_face_line(j, 3.0, 6.9, 6.3, 5.0, OUTLINE, 2.2)
	else:
		_head_ellipse(j, 16.0, 5.2, 4.3, 2.9, cream, 1.3, OUTLINE)
		_head_ellipse(j, 3.2, 4.8, 2.6, 2.4, cream, 1.0, OUTLINE)
		_circ(_hp(j, 16.5, 5.1), 1.95, eye_col)
		_circ(_hp(j, 17.1, 5.8), 0.75, cream)
		_circ(_hp(j, 3.7, 4.8), 1.3, eye_col)
		_circ(_hp(j, 4.1, 5.3), 0.5, cream)
		_face_line(j, 10.4, 7.3, 21.6, 7.1, OUTLINE, 1.6)
		if char_id == "reina":
			_face_line(j, 10.8, 8.0, 8.0, 10.0, OUTLINE, 2.2)
			_face_line(j, 20.8, 8.0, 23.4, 9.2, OUTLINE, 2.0)
	# Brows
	var b1y0 := 10.0 if angry else 13.0
	var b1y1 := 17.2 if angry else 15.6
	_face_line(j, 8.0, b1y0, 22.2, b1y1, brow_col, 3.8)
	_face_line(j, -1.0, 13.0, 6.4, 12.0 + (1.8 if angry else 0.0), brow_col, 3.0)
	# Nose
	_face_line(j, 24.0, 1.2, 26.2, -4.4, _c("skin_sh").darkened(0.1), 2.5)
	_face_line(j, 26.2, -4.4, 21.6, -5.8, _c("skin_sh").darkened(0.1), 2.3)
	# Mouth
	if expr == "shout":
		_head_ellipse(j, 15.0, -13.5, 6.2, 5.8, Color("38131c"), 2.2, OUTLINE)
		_face_line(j, 10.4, -10.5, 19.6, -10.4, cream, 2.6)
		_head_ellipse(j, 15.0, -16.2, 3.8, 2.0, lip)
	elif expr == "smile":
		_face_poly(j, [Vector2(8.0, -10.8), Vector2(14.0, -10.0), Vector2(21.2, -12.0), Vector2(18.2, -17.2), Vector2(11.0, -16.0)], cream, 2.3, OUTLINE)
		_face_line(j, 10.0, -13.3, 19.2, -13.8, OUTLINE, 1.2)
	elif expr == "focus":
		_face_line(j, 9.5, -13.4, 19.0, -12.2, Color(lip, 0.95), 2.8)
		_face_line(j, 19.0, -12.2, 21.6, -14.0, Color(lip, 0.95), 2.0)
	else:
		_face_line(j, 10.0, -13.0, 18.0, -12.2, Color(lip, 0.95), 2.6)
		_face_line(j, 18.0, -12.2, 21.0, -14.2, Color(lip, 0.95), 2.0)
		_face_line(j, 12.0, -17.0, 17.5, -16.0, Color(lip, 0.55), 1.8)


func _volt_mouth(j: Dictionary, dark_pts: Array, teeth_pts: Array, tooth_lines: Array, split: Array = [], tongue_pts: Array = []) -> void:
	var dark := Color("38131c")
	_face_poly(j, dark_pts, dark, 2.8, OUTLINE)
	if not tongue_pts.is_empty():
		_face_poly(j, tongue_pts, Color("a84852"), false)
	_face_poly(j, teeth_pts, _c("trim"), false)
	if split.size() == 4:
		_face_line(j, float(split[0]), float(split[1]), float(split[2]), float(split[3]), dark, 1.5)
	_face_lines(j, tooth_lines, dark, 1.4)


func _draw_volt_face(j: Dictionary, expr: String) -> void:
	# LIVE WIRE mask face: white angular lenses (no pupils) and a big open-jaw grin.
	var lens := _c("trim")
	var near_lens: Array = [Vector2(10.4, 6.0), Vector2(12.8, 9.2), Vector2(18.8, 8.8), Vector2(23.2, 5.6), Vector2(20.6, 2.6), Vector2(15.2, 2.0), Vector2(11.2, 3.4)]
	var far_lens: Array = [Vector2(-1.4, 5.4), Vector2(0.4, 7.8), Vector2(4.6, 7.9), Vector2(7.2, 5.6), Vector2(5.4, 3.2), Vector2(1.6, 2.6), Vector2(-0.8, 3.6)]
	if expr == "hurt":
		near_lens = [Vector2(10.6, 5.6), Vector2(13.6, 7.6), Vector2(19.4, 7.0), Vector2(22.8, 4.4), Vector2(19.8, 2.6), Vector2(14.8, 2.2), Vector2(11.4, 3.4)]
		far_lens = [Vector2(-1.2, 5.0), Vector2(0.8, 6.8), Vector2(4.6, 6.6), Vector2(7.0, 4.8), Vector2(5.0, 3.0), Vector2(1.6, 2.8), Vector2(-0.6, 3.6)]
	elif expr == "shout" or expr == "focus":
		# Narrowed, determined lenses.
		near_lens = [Vector2(10.2, 6.4), Vector2(13.2, 8.8), Vector2(19.4, 8.2), Vector2(23.4, 4.8), Vector2(20.4, 2.6), Vector2(15.0, 2.2), Vector2(11.2, 3.8)]
	_face_poly(j, far_lens, lens, 2.5)
	_face_poly(j, near_lens, lens, 2.8)
	# Mask brow creases over the lenses.
	_face_line(j, 9.0, 10.2, 22.6, 8.0, Color(_c("cloth2_sh"), 0.95), 2.6)
	_face_line(j, -1.8, 8.6, 6.8, 8.4, Color(_c("cloth2_sh"), 0.95), 2.2)
	# Nose tip and cheek fold under the mask edge.
	_face_line(j, 22.4, -4.4, 26.8, -4.6, Color(_c("skin_hi"), 0.9), 2.8)
	_face_line(j, 28.2, -5.4, 24.0, -7.2, Color(_c("skin_sh").darkened(0.12), 0.95), 2.4)
	_face_line(j, 24.0, -7.2, 21.4, -6.4, Color(_c("skin_sh"), 0.9), 2.0)
	_face_line(j, 7.4, -10.4, 8.6, -12.0, Color(_c("skin_sh"), 0.9), 2.0)
	# Mouth: big white-toothed grin; the mouth shape varies by expression.
	var m_dark: Array = []
	var m_teeth: Array = []
	var m_lines: Array = []
	var m_split: Array = []
	var m_tongue: Array = []
	if expr == "shout":
		m_dark = [Vector2(7.6, -14.0), Vector2(11.6, -10.6), Vector2(18.0, -9.8), Vector2(25.0, -12.0), Vector2(23.6, -19.4), Vector2(16.8, -23.2), Vector2(9.8, -20.8)]
		m_tongue = [Vector2(12.4, -19.4), Vector2(17.0, -18.2), Vector2(21.8, -19.2), Vector2(20.2, -21.8), Vector2(15.8, -22.4)]
		m_teeth = [Vector2(8.8, -14.2), Vector2(12.0, -11.6), Vector2(17.8, -11.0), Vector2(24.0, -12.8), Vector2(22.8, -16.0), Vector2(17.0, -16.6), Vector2(10.4, -16.4)]
		m_lines = [[12.9, -12.8, 12.5, -16.3], [15.8, -12.1, 15.6, -16.6], [18.8, -12.1, 19.0, -16.3], [21.5, -13.2, 21.7, -15.8]]
	elif expr == "focus":
		# Tight, clenched grin.
		m_dark = [Vector2(9.0, -15.6), Vector2(13.0, -13.8), Vector2(18.0, -13.4), Vector2(23.4, -15.0), Vector2(22.0, -17.8), Vector2(16.4, -18.8), Vector2(10.8, -17.6)]
		m_teeth = [Vector2(10.2, -15.8), Vector2(13.2, -14.4), Vector2(17.9, -14.0), Vector2(22.4, -15.4), Vector2(21.4, -17.0), Vector2(16.4, -17.9), Vector2(11.6, -17.1)]
		m_split = [10.4, -16.5, 22.0, -16.0]
		m_lines = [[13.0, -14.7, 12.7, -17.6], [15.9, -14.3, 15.8, -17.9], [18.8, -14.3, 18.9, -17.7], [21.2, -15.1, 21.3, -17.1]]
	elif expr == "hurt":
		# Open pained grimace with clenched teeth.
		m_dark = [Vector2(8.4, -13.8), Vector2(12.4, -15.8), Vector2(18.0, -16.6), Vector2(23.4, -15.2), Vector2(22.2, -20.6), Vector2(16.2, -22.8), Vector2(10.2, -20.8)]
		m_teeth = [Vector2(9.4, -15.2), Vector2(12.8, -16.8), Vector2(18.0, -17.5), Vector2(22.8, -16.3), Vector2(21.9, -19.0), Vector2(16.1, -20.3), Vector2(11.2, -19.0)]
		m_split = [10.0, -17.7, 22.2, -18.0]
		m_lines = [[13.0, -17.2, 12.7, -20.3], [15.9, -17.7, 15.8, -20.6], [18.8, -17.8, 18.9, -20.5], [21.2, -17.4, 21.1, -19.6]]
	elif expr == "smile":
		m_dark = [Vector2(8.0, -15.0), Vector2(12.0, -12.0), Vector2(18.0, -11.2), Vector2(24.4, -13.2), Vector2(22.6, -19.6), Vector2(16.6, -22.6), Vector2(10.4, -20.6)]
		m_teeth = [Vector2(9.2, -15.0), Vector2(12.4, -12.8), Vector2(17.9, -12.0), Vector2(23.6, -13.8), Vector2(22.2, -17.2), Vector2(16.8, -18.4), Vector2(11.2, -17.2)]
		m_lines = [[12.9, -13.6, 12.3, -17.6], [15.8, -12.9, 15.6, -18.3], [18.8, -12.9, 19.1, -18.1], [21.6, -14.0, 21.9, -17.3]]
	else:
		m_dark = [Vector2(8.6, -14.4), Vector2(12.2, -11.8), Vector2(17.6, -11.2), Vector2(23.6, -13.0), Vector2(22.0, -18.8), Vector2(16.4, -21.4), Vector2(10.8, -19.8)]
		m_teeth = [Vector2(9.6, -14.5), Vector2(12.6, -12.5), Vector2(17.6, -11.9), Vector2(22.9, -13.5), Vector2(21.6, -16.6), Vector2(16.6, -17.5), Vector2(11.4, -16.5)]
		m_lines = [[12.9, -13.2, 12.3, -16.8], [15.7, -12.5, 15.5, -17.4], [18.6, -12.5, 18.9, -17.2], [21.3, -13.6, 21.5, -16.6]]
	_volt_mouth(j, m_dark, m_teeth, m_lines, m_split, m_tongue)
	# Lower lip highlight.
	_face_line(j, 12.0, -23.2, 17.4, -24.4, Color(_c("skin_hi"), 0.65), 2.0)


func _draw_head(j: Dictionary, p: Dictionary) -> void:
	var skin := _c("skin")
	var skin_sh := _c("skin_sh")
	var skin_hi := _c("skin_hi")
	# Neck
	var neck_top: Vector2 = j["head_c"] - j["head_u"] * 23.0
	var nw: float = build["neck_w"]
	_chain([j["neck"], neck_top], [nw, nw - 2.0], skin, skin_sh, skin_hi, 4.5)
	# Head silhouette (local x forward, local y up)
	var raw_head: Array = [
		Vector2(8, 32), Vector2(20, 28), Vector2(27, 17), Vector2(30, 4), Vector2(28, -8),
		Vector2(24, -19), Vector2(17, -28), Vector2(7, -32), Vector2(-5, -31), Vector2(-16, -26),
		Vector2(-23, -16), Vector2(-27, -3), Vector2(-25, 10), Vector2(-18, 22), Vector2(-7, 29), Vector2(2, 32)
	]
	var head_pts: Array = []
	for lp in raw_head:
		head_pts.append(_hp(j, lp.x, lp.y))
	_poly(head_pts, skin, true, 5.0)
	# Ear
	var ear: Vector2 = _hp(j, -12.0, -1.5)
	_circ(ear, 7.2 * float(pal.get("head_scale", 1.0)), OUTLINE)
	_circ(ear, 4.8 * float(pal.get("head_scale", 1.0)), skin)
	_face_line(j, -13.0, 1.0, -11.5, -3.8, skin_sh, 2.4)
	# Cheek highlight + jaw shade
	_face_line(j, 18.5, 1.0, 21.8, -7.0, Color(skin_hi, 0.85), 3.6)
	_face_poly(j, [Vector2(-22.0, -8.0), Vector2(-16.0, -21.0), Vector2(-4.0, -28.5), Vector2(7.0, -30.5), Vector2(1.0, -31.2), Vector2(-12.0, -26.0), Vector2(-21.0, -16.0), Vector2(-25.0, -6.0)], Color(skin_sh, 0.5))
	var expr := _expression()
	match char_id:
		"titan":
			_draw_face(j, expr)
			# Full beard + moustache
			_face_poly(j, [Vector2(-15.0, -3.0), Vector2(-18.0, -14.0), Vector2(-12.0, -26.0), Vector2(0.0, -35.0), Vector2(13.0, -36.5), Vector2(24.0, -29.5), Vector2(29.5, -19.5), Vector2(23.0, -17.0), Vector2(18.0, -21.0), Vector2(12.0, -23.0), Vector2(6.0, -18.0), Vector2(0.0, -16.0), Vector2(-7.0, -9.0)], _c("hair"), 4.5)
			_face_line(j, 8.0, -10.2, 15.0, -11.2, _c("hair"), 5.0)
			_face_line(j, 15.0, -11.2, 25.0, -12.4, _c("hair"), 4.6)
			_face_line(j, 3.5, -25.0, 10.0, -29.5, Color(_c("hair_hi"), 0.75), 3.0)
			_face_line(j, 6.5, 11.0, 22.5, 17.0, _c("hair"), 5.0)
			_face_line(j, -2.0, 11.5, 6.5, 10.5, _c("hair"), 4.2)
			# Small scar on the cheek
			_face_line(j, 19.0, -2.0, 22.0, -7.0, skin_sh, 2.0)
			_face_line(j, 5.0, 27.5, 16.0, 24.5, Color(skin_hi, 0.8), 4.0)
			# Gold stud
			_circ(_hp(j, -15.0, -4.0), 4.6, OUTLINE)
			_circ(_hp(j, -15.0, -4.0), 2.8, _c("accent"))
		"reina":
			# Viking shield-maiden: copper-red hair, swept fringe, braided crown,
			# face-framing braid, gold circlet with a silver Valkyrie wing.
			_face_poly(j, [Vector2(24.0, 10.0), Vector2(25.0, 24.0), Vector2(16.0, 35.0), Vector2(3.0, 39.0), Vector2(-12.0, 37.0), Vector2(-24.0, 29.0), Vector2(-31.0, 15.0), Vector2(-30.0, 0.0), Vector2(-23.0, -6.0), Vector2(-16.0, 2.0), Vector2(-12.0, 12.0), Vector2(-2.0, 18.0), Vector2(9.0, 20.0), Vector2(18.0, 17.0)], _c("hair"), 4.5)
			# Braid ridge crossing the top of the head.
			draw_polyline(PackedVector2Array([_hp(j, 17.0, 31.0), _hp(j, 6.0, 36.0), _hp(j, -8.0, 35.0), _hp(j, -21.0, 28.0), _hp(j, -28.0, 16.0)]), _c("hair_sh"), 5.5, true)
			for cp in [Vector2(13.0, 31.0), Vector2(1.0, 34.5), Vector2(-11.0, 32.0), Vector2(-22.0, 24.0)]:
				_line(_hp(j, cp.x - 3.5, cp.y - 4.0), _hp(j, cp.x + 3.5, cp.y + 3.0), Color(_c("hair_hi"), 0.9), 2.8)
			# Swept fringe.
			_face_poly(j, [Vector2(18.0, 27.0), Vector2(27.0, 19.0), Vector2(31.0, 5.0), Vector2(25.0, 11.0), Vector2(20.0, 19.0), Vector2(12.0, 23.0), Vector2(7.0, 27.0)], _c("hair"), 4.0)
			draw_polyline(PackedVector2Array([_hp(j, 9.0, 31.0), _hp(j, 15.0, 26.0), _hp(j, 19.0, 20.0)]), Color(_c("hair_hi"), 0.85), 3.0, true)
			# Face-framing braid on the back side, pinned with a gold bead.
			var side_pts := [Vector2(-16.0, 16.0), Vector2(-21.0, 6.0), Vector2(-22.0, -5.0), Vector2(-19.0, -15.0), Vector2(-15.0, -23.0)]
			for k in side_pts.size():
				var spc: Vector2 = side_pts[k]
				_circ(_hp(j, spc.x, spc.y), 8.2, OUTLINE)
			for k in side_pts.size():
				var spc: Vector2 = side_pts[k]
				var scp: Vector2 = _hp(j, spc.x, spc.y)
				_circ(scp, 4.8, _c("hair") if k % 2 == 0 else _c("hair_hi").lerp(_c("hair"), 0.4))
				_line(scp + Vector2(-3.4, -0.6), scp + Vector2(3.4, 1.6), Color(_c("hair_sh"), 0.85), 2.2)
			var bead: Vector2 = _hp(j, -15.0, -25.0)
			_circ(bead, 6.6, OUTLINE)
			_circ(bead, 4.0, _c("accent"))
			_circ(bead + Vector2(-1.2, -1.4), 1.4, _c("accent_hi"))
			_draw_face(j, expr)
			# Freckles across the nose and cheeks.
			for fp in [Vector2(9.0, -0.4), Vector2(12.0, -2.2), Vector2(15.4, -3.6), Vector2(19.0, -2.0), Vector2(21.8, 0.9), Vector2(17.4, 0.4)]:
				_circ(_hp(j, fp.x, fp.y), 0.95, Color(skin_sh.darkened(0.14), 0.9))
			# Gold brow circlet with a silver Valkyrie wing at the temple.
			draw_polyline(PackedVector2Array([_hp(j, -26.0, 19.5), _hp(j, 0.0, 22.5), _hp(j, 26.0, 20.5)]), OUTLINE, 9.0, true)
			draw_polyline(PackedVector2Array([_hp(j, -26.0, 19.5), _hp(j, 0.0, 22.5), _hp(j, 26.0, 20.5)]), _c("accent"), 4.6, true)
			draw_polyline(PackedVector2Array([_hp(j, -6.0, 23.6), _hp(j, 24.0, 22.6)]), Color(_c("accent_hi"), 0.85), 1.6, true)
			var wc: Vector2 = _hp(j, 22.5, 21.5)
			_poly([_hp(j, 20.0, 19.0), _hp(j, 31.0, 22.0), _hp(j, 39.0, 29.0), _hp(j, 26.0, 26.0), _hp(j, 18.0, 22.0)], _c("steel_sh"), true, 3.0)
			_poly([_hp(j, 21.0, 21.0), _hp(j, 34.0, 29.0), _hp(j, 41.0, 40.0), _hp(j, 28.0, 33.0), _hp(j, 19.0, 24.0)], _c("steel"), true, 3.2)
			_poly([_hp(j, 22.0, 23.0), _hp(j, 33.0, 34.0), _hp(j, 36.0, 47.0), _hp(j, 27.0, 38.0), _hp(j, 20.0, 26.0)], _c("steel_hi"), true, 3.4)
			_line(_hp(j, 25.0, 25.0), _hp(j, 33.0, 40.0), Color(_c("steel"), 0.9), 2.0)
			_line(_hp(j, 23.0, 23.0), _hp(j, 36.0, 31.0), Color(_c("steel_sh"), 0.9), 2.0)
			_circ(wc, 5.6, OUTLINE)
			_circ(wc, 3.4, _c("accent"))
			# Gold ear stud.
			_circ(_hp(j, -14.0, -4.0), 4.8, OUTLINE)
			_circ(_hp(j, -14.0, -4.0), 2.9, _c("accent"))
			_circ(_hp(j, -14.6, -4.6), 1.1, _c("accent_hi"))
		"volt":
			# LIVE WIRE: open-jaw midnight-navy cowl over the ears and skull, white
			# angular lenses, cyan temple bolt, silver high-top fade and full grin.
			_face_poly(j, [Vector2(-23.0, -15.0), Vector2(-26.2, -4.0), Vector2(-24.5, 9.0), Vector2(-18.4, 20.5), Vector2(-9.5, 27.6), Vector2(4.0, 32.0), Vector2(13.5, 29.8), Vector2(22.3, 24.5), Vector2(27.4, 14.5), Vector2(29.4, 5.5), Vector2(29.0, 0.5), Vector2(26.0, -2.0), Vector2(21.0, -3.0), Vector2(18.0, -6.0), Vector2(15.5, -9.0), Vector2(12.5, -5.0), Vector2(8.5, -2.5), Vector2(2.0, -3.0), Vector2(-4.0, -5.0), Vector2(-10.0, -11.0), Vector2(-18.0, -14.0)], _c("cloth2"), 4.5)
			# Thin navy rim highlight along the cowl.
			draw_polyline(PackedVector2Array([_hp(j, -23.5, 6.0), _hp(j, -20.5, 16.0), _hp(j, -13.5, 24.0), _hp(j, -4.0, 29.0)]), Color(_c("cloth2_hi"), 0.95), 3.0, true)
			draw_polyline(PackedVector2Array([_hp(j, 25.5, 20.5), _hp(j, 28.0, 13.0), _hp(j, 29.0, 6.5)]), Color(_c("cloth2_hi"), 0.95), 2.8, true)
			# Angled cyan temple bolt beside the near lens.
			var tb: Array = []
			for lp in _bolt_pts(9.2, 19.5, -17.0):
				tb.append(Vector2(1.2 + float(lp.x), 13.0 + float(lp.y)))
			_face_poly(j, tb, _c("accent"), 2.6)
			_face_line(j, 2.6, 17.0, 0.2, 10.0, Color(_c("accent_hi"), 0.9), 1.8)
			_draw_volt_face(j, expr)
			# Silver high-top fade, brushed up and back.
			_face_poly(j, [Vector2(26.0, 14.0), Vector2(26.5, 24.0), Vector2(21.5, 34.0), Vector2(12.5, 41.0), Vector2(3.0, 40.0), Vector2(-7.0, 44.0), Vector2(-17.0, 38.5), Vector2(-23.5, 28.0), Vector2(-25.0, 18.5), Vector2(-18.0, 18.0), Vector2(-8.0, 25.0), Vector2(4.0, 28.0), Vector2(15.0, 26.0), Vector2(22.0, 20.0)], _c("hair"), 4.5)
			draw_polyline(PackedVector2Array([_hp(j, 19.0, 25.0), _hp(j, 13.5, 34.0), _hp(j, 6.0, 38.5)]), _c("hair_sh"), 3.6, true)
			draw_polyline(PackedVector2Array([_hp(j, 21.0, 27.0), _hp(j, 15.5, 36.5), _hp(j, 8.5, 40.0)]), _c("hair_hi"), 2.8, true)
			draw_polyline(PackedVector2Array([_hp(j, -2.0, 32.0), _hp(j, -7.0, 38.0), _hp(j, -15.0, 36.5)]), _c("hair_sh"), 2.8, true)
			draw_polyline(PackedVector2Array([_hp(j, 5.0, 30.5), _hp(j, 14.0, 29.0)]), Color(_c("hair_sh"), 0.8), 2.4, true)
		_:
			# Kaito: spiky hair
			_face_poly(j, [Vector2(23.0, 13.0), Vector2(27.0, 23.0), Vector2(17.0, 25.0), Vector2(15.0, 37.0), Vector2(5.0, 28.0), Vector2(-4.0, 39.0), Vector2(-10.0, 26.0), Vector2(-25.0, 32.0), Vector2(-23.0, 17.0), Vector2(-33.0, 14.0), Vector2(-23.0, 7.0), Vector2(-27.0, -1.0), Vector2(-18.0, -4.0), Vector2(-20.0, -12.0), Vector2(-9.0, -1.0), Vector2(-8.0, 17.0), Vector2(-1.0, 23.0), Vector2(7.0, 19.0), Vector2(14.0, 22.0), Vector2(20.0, 17.0)], _c("hair"), 4.5)
			draw_polyline(PackedVector2Array([_hp(j, 3.0, 30.0), _hp(j, 7.0, 24.0), _hp(j, 13.0, 20.0)]), Color(_c("hair_hi"), 0.85), 3.2, true)
			_face_line(j, -10.0, 24.0, -19.0, 24.0, Color(_c("hair_hi"), 0.7), 2.8)
			_draw_face(j, expr)
			# Red headband over the hair
			_line(_hp(j, -27.0, 11.0), _hp(j, 27.0, 12.0), OUTLINE, 16.0)
			_line(_hp(j, -27.0, 11.0), _hp(j, 27.0, 12.0), _c("accent"), 9.0)
			_line(_hp(j, -25.0, 13.5), _hp(j, 25.0, 14.5), Color(_c("accent_hi"), 0.85), 2.5)
			_circ(_hp(j, -28.0, 11.0), 10.5, OUTLINE)
			_circ(_hp(j, -28.0, 11.0), 7.0, _c("accent"))
			_circ(_hp(j, -29.0, 12.0), 2.6, _c("accent_hi"))


# ----------------------------------------------------------------------------
# On-body aura particles for charges, supers, DP and victory poses
# ----------------------------------------------------------------------------
func _draw_front_fx(j: Dictionary, p: Dictionary) -> void:
	var charging := false
	match anim:
		"dp", "win":
			charging = true
		"fireball", "super":
			charging = anim_time < anim_total * 0.46
	if not charging:
		return
	var focus: Vector2 = j["wrist_f"]
	var aura := _c("aura")
	var aura2 := _c("aura2")
	var t := clock
	_circ(focus, 15.0 + 2.0 * sin(t * 9.0), Color(aura, 0.22))
	for i in 6:
		var ang := t * 3.2 + float(i) * TAU / 6.0
		var rad := 17.0 + 5.0 * sin(t * 7.0 + float(i) * 1.7)
		var pt := focus + Vector2(cos(ang) * rad, sin(ang) * rad * 0.85 - 3.0)
		var sz := 4.2 + 1.6 * sin(t * 11.0 + float(i) * 2.1)
		var pts := PackedVector2Array([pt + Vector2(0, -sz), pt + Vector2(sz, 0), pt + Vector2(0, sz), pt + Vector2(-sz, 0)])
		draw_colored_polygon(pts, Color(aura2 if i % 2 == 0 else aura, 0.92))
	if char_id == "volt":
		var zig := PackedVector2Array([focus + Vector2(8, -27), focus + Vector2(-4, -12), focus + Vector2(5, -10), focus + Vector2(-8, 8)])
		draw_polyline(zig, Color(aura2, 0.9), 3.0, true)
	elif char_id == "kaito":
		var flame := PackedVector2Array([focus + Vector2(0, -30), focus + Vector2(8, -16), focus + Vector2(4, -8), focus + Vector2(-5, -15)])
		draw_colored_polygon(flame, Color(aura, 0.75))
	elif char_id == "reina":
		draw_arc(focus, 25.0, t * 3.0, t * 3.0 + 4.4, 18, Color(aura2, 0.8), 2.6, true)
		# Frost runes orbiting her fist.
		for k in 4:
			var ra := -t * 2.4 + float(k) * TAU / 4.0
			var rp := focus + Vector2(cos(ra), sin(ra)) * 30.0
			var rs := 4.4
			draw_colored_polygon(PackedVector2Array([rp + Vector2(0.0, -rs), rp + Vector2(rs * 0.6, 0.0), rp + Vector2(0.0, rs), rp + Vector2(-rs * 0.6, 0.0)]), Color(aura2, 0.9))

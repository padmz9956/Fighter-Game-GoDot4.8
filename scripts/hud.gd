class_name BattleHUD
extends Control
## Custom-drawn battle HUD: health bars, timer, super meters, combos, announcements,
## super-freeze cinematics, pause and match-result overlays.

var battle = null
var p1 = null
var p2 = null

var t: float = 0.0
var mode: String = "arcade"
var bout_label: String = ""
var stage_name: String = ""
var stage_sub: String = ""
var p1_portrait: Texture2D = null
var p2_portrait: Texture2D = null

var ghost1: float = 100.0
var ghost2: float = 100.0
var ghost_delay: Array = [0.0, 0.0]

var combo_hits: Array = [0, 0]
var combo_dmg: Array = [0.0, 0.0]
var combo_timer: Array = [0.0, 0.0]
var combo_pop: Array = [0.0, 0.0]

var announce: Dictionary = {"active": false, "text": "", "sub": "", "color": Color("fff3d6"), "accent": Color("ff8a1f"), "life": 1.0, "age": 0.0, "style": "round"}

var flash_alpha: float = 0.0
var flash_color: Color = Color(1, 1, 1, 1)
var flash_decay: float = 3.0

var show_hint: bool = false
var hint_a: float = 0.0

var super_cine_active: bool = false
var super_cine_owner: int = 0
var super_cine_t: float = 0.0
var super_cine_total: float = 0.66
var super_cine_name: String = ""

var overlay_mode: String = ""
var overlay_options: Array = []
var overlay_title: String = ""
var overlay_sub: String = ""
var overlay_tag: String = ""
var overlay_color: Color = Color("ffd23f")
var overlay_score: String = ""
var overlay_portrait: Texture2D = null
var overlay_char_name: String = ""
var overlay_char_title: String = ""
var menu_index: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func setup(p1_ref, p2_ref, battle_ref, stage_info: Dictionary, mode_str: String, bout_str: String) -> void:
	p1 = p1_ref
	p2 = p2_ref
	battle = battle_ref
	mode = mode_str
	bout_label = bout_str
	stage_name = str(stage_info.get("name", ""))
	stage_sub = str(stage_info.get("subtitle", ""))
	p1_portrait = _load_tex(str(p1.data.get("portrait", "")))
	p2_portrait = _load_tex(str(p2.data.get("portrait", "")))
	ghost1 = p1.health
	ghost2 = p2.health
	ghost_delay = [0.0, 0.0]
	combo_hits = [0, 0]
	combo_dmg = [0.0, 0.0]
	combo_timer = [0.0, 0.0]
	super_cine_active = false
	overlay_mode = ""
	announce["active"] = false
	hint_a = 0.0
	queue_redraw()


func _load_tex(path: String) -> Texture2D:
	if path != "" and ResourceLoader.exists(path):
		return load(path)
	return null


func reset_for_round() -> void:
	if p1 != null:
		ghost1 = p1.health
	if p2 != null:
		ghost2 = p2.health
	ghost_delay = [0.0, 0.0]
	combo_hits = [0, 0]
	combo_dmg = [0.0, 0.0]
	combo_timer = [0.0, 0.0]
	super_cine_active = false
	announce["active"] = false
	hint_a = 0.0
	show_hint = false
	flash_alpha = 0.0


func _process(delta: float) -> void:
	# Pause freezes the fight: keep the HUD clock, combo, ghost health, announcement and
	# flash timers still until play resumes.
	if battle != null and battle.is_paused():
		return
	t += delta
	if p1 == null or p2 == null:
		return
	# Delayed "ghost" damage on health bars.
	var hps := [p1.health, p2.health]
	for i in 2:
		var hp := float(hps[i])
		var g := ghost1 if i == 0 else ghost2
		if hp > g:
			g = hp
			ghost_delay[i] = 0.0
		elif hp < g:
			if float(ghost_delay[i]) > 0.0:
				ghost_delay[i] = maxf(0.0, float(ghost_delay[i]) - delta)
			else:
				g = move_toward(g, hp, delta * 34.0)
		if i == 0:
			ghost1 = g
		else:
			ghost2 = g
	# Combo timers.
	for i in 2:
		combo_timer[i] = maxf(0.0, float(combo_timer[i]) - delta)
		combo_pop[i] = float(combo_pop[i]) + delta
	# Announcement.
	if bool(announce.get("active", false)):
		announce["age"] = float(announce.get("age", 0.0)) + delta
		if float(announce.age) > float(announce.life) + 0.3:
			announce["active"] = false
	# Flash.
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * flash_decay)
	# Hint fade.
	hint_a = move_toward(hint_a, 1.0 if show_hint else 0.0, delta * 2.5)
	queue_redraw()


func on_damage(def_idx: int) -> void:
	if def_idx >= 0 and def_idx < 2:
		ghost_delay[def_idx] = 0.5


func set_combo(attacker_idx: int, hits: int, dmg: float) -> void:
	if attacker_idx < 0 or attacker_idx >= 2:
		return
	combo_hits[attacker_idx] = hits
	combo_dmg[attacker_idx] = dmg
	if hits > 0:
		combo_timer[attacker_idx] = 1.25
		combo_pop[attacker_idx] = 0.0
	else:
		combo_timer[attacker_idx] = 0.0


func show_announce(text: String, sub: String, color: Color, life: float = 1.2, style: String = "round", accent: Color = Color("ff8a1f")) -> void:
	announce = {"active": true, "text": text, "sub": sub, "color": color, "accent": accent, "life": maxf(0.1, life), "age": 0.0, "style": style}


func flash(color: Color, duration: float = 0.25) -> void:
	flash_color = color
	flash_alpha = 1.0
	flash_decay = 1.0 / maxf(0.02, duration)


func start_super_cine(owner_idx: int, super_name: String) -> void:
	super_cine_active = true
	super_cine_owner = owner_idx
	super_cine_t = 0.0
	super_cine_total = 0.66
	super_cine_name = super_name


func show_overlay(kind: String, options: Array = [], title: String = "", sub: String = "", tag: String = "", color: Color = Color("ffd23f"), score: String = "", portrait: Texture2D = null, char_name: String = "", char_title: String = "") -> void:
	overlay_mode = kind
	overlay_options = options.duplicate()
	overlay_title = title
	overlay_sub = sub
	overlay_tag = tag
	overlay_color = color
	overlay_score = score
	overlay_portrait = portrait
	overlay_char_name = char_name
	overlay_char_title = char_title
	queue_redraw()


func hide_overlay() -> void:
	overlay_mode = ""
	overlay_options = []


## Change the selected menu row and redraw at once. The HUD stops processing
## while paused, so selection changes must request their own redraw.
func set_menu_index(idx: int) -> void:
	menu_index = idx
	queue_redraw()


func _pause_rects(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(Rect2(430, 286 + i * 70, 420, 56))
	return out


func _match_rects(n: int) -> Array:
	var out: Array = []
	var y0 := 386.0 if n >= 3 else 438.0
	for i in n:
		out.append(Rect2(548, y0 + i * 60, 468, 52))
	return out


func get_option_rects() -> Array:
	if overlay_mode == "pause":
		return _pause_rects(overlay_options.size())
	if overlay_mode == "training_opts":
		return _training_rects(overlay_options.size())
	if overlay_mode == "match_over":
		return _match_rects(overlay_options.size())
	return []


func _training_rects(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(Rect2(388, 252 + i * 58, 504, 48))
	return out


# ----------------------------------------------------------------------------
# Drawing
# ----------------------------------------------------------------------------
func _draw() -> void:
	if p1 == null or p2 == null:
		return
	if super_cine_active and float(super_cine_t) < float(super_cine_total):
		_draw_super_cine()
		return
	_draw_base_hud()
	_draw_announce()
	if flash_alpha > 0.0:
		draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(flash_color, flash_alpha * 0.72))
	if overlay_mode != "":
		_draw_overlay()


func _p2_accent() -> Color:
	if mode == "training":
		return Color("b6a6ff")
	if bool(battle.p2_is_cpu):
		return Color("ff6a7a")
	return Color("4fd9f2")


func _draw_base_hud() -> void:
	var w := GameData.VIEW_W
	# Top readability shade.
	UIKit.gradient_v(self, Rect2(0, 0, w, 158), Color(0.025, 0.03, 0.08, 0.82), Color(0.025, 0.03, 0.08, 0.0))
	# Health bars.
	_draw_health(false, float(p1.health) / float(p1.max_health), ghost1 / float(p1.max_health), Color("ffc247"))
	_draw_health(true, float(p2.health) / float(p2.max_health), ghost2 / float(p2.max_health), _p2_accent())
	# Names + tags + round pips.
	_draw_name_row(false)
	_draw_name_row(true)
	# Timer.
	_draw_timer()
	# Super meters.
	_draw_super_meter(false)
	_draw_super_meter(true)
	# Combo counters.
	_draw_combo(false)
	_draw_combo(true)
	if mode == "training":
		_draw_training_hud()
	elif mode in GameState.SCORE_MODES:
		_draw_score_hud()
	# Control hint strip. Hidden while an overlay is open so it cannot sit under the
	# overlay footer text.
	if hint_a > 0.01 and overlay_mode == "":
		var hint := ""
		if mode == "training":
			hint = "1-4: DUMMY MODE   ·   5: HITBOXES   ·   6: INPUTS   ·   R: RESET   ·   DOUBLE-TAP LEFT/RIGHT: DASH   ·   ESC: PAUSE"
		elif bool(battle.p2_is_cpu):
			hint = "QCF + ATTACK: SPECIAL   ·   DP + ATTACK: RISING   ·   H: SUPER   ·   DOUBLE-TAP LEFT/RIGHT: DASH   ·   ESC: PAUSE"
		else:
			hint = "P1  F G C V / H     ·     P2  J K N M / L     ·     HOLD BACK: BLOCK     ·     DOUBLE-TAP LEFT/RIGHT: DASH     ·     ESC: PAUSE"
		UIKit.text_c(self, GameData.FONT_UI, 640.0, 714.0, hint, 12, Color(GameData.COL_CREAM, 0.78 * hint_a), 4, Color(0.04, 0.04, 0.09, 0.9 * hint_a))


func _piece_points(x: float, y: float, w: float, h: float, skew: float, frac: float, anchor_right: bool) -> PackedVector2Array:
	var xv := x if not anchor_right else GameData.VIEW_W - (x + w)
	var f := clampf(frac, 0.0, 1.0)
	var span := w - skew
	var pts := PackedVector2Array([
		Vector2(xv + skew, y),
		Vector2(xv + skew + span * f, y),
		Vector2(xv + span * f, y + h),
		Vector2(xv, y + h),
	])
	if anchor_right:
		for i in pts.size():
			pts[i] = Vector2(GameData.VIEW_W - pts[i].x, pts[i].y)
	return pts


func _hp_color(frac: float) -> Color:
	if frac > 0.5:
		return Color("ffa726").lerp(Color("ffe04a"), clampf((frac - 0.5) * 2.0, 0.0, 1.0))
	return Color("ff3b3b").lerp(Color("ffa726"), clampf(frac * 2.0, 0.0, 1.0))


func _draw_health(anchor_right: bool, frac: float, ghost_frac: float, accent: Color) -> void:
	var x := 700.0 if anchor_right else 32.0
	var y := 38.0
	var w := 548.0
	var h := 42.0
	var skew := 16.0
	# Drop shadow.
	var sh := _piece_points(x - 4.0, y - 4.0 + 5.0, w + 8.0, h + 8.0, skew + 1.0, 1.0, anchor_right)
	draw_colored_polygon(sh, Color(0, 0, 0, 0.42))
	# Outer frame.
	var outer := _piece_points(x - 5.0, y - 5.0, w + 10.0, h + 10.0, skew + 1.5, 1.0, anchor_right)
	draw_colored_polygon(outer, Color("120e1c"))
	var closed := PackedVector2Array(outer)
	closed.append(outer[0])
	draw_polyline(closed, accent, 3.2, true)
	var inner_line := _piece_points(x - 2.0, y - 2.0, w + 4.0, h + 4.0, skew + 0.8, 1.0, anchor_right)
	var il_closed := PackedVector2Array(inner_line)
	il_closed.append(inner_line[0])
	draw_polyline(il_closed, Color(1, 1, 1, 0.18), 1.2, true)
	# Inner track.
	var track := _piece_points(x + 1.0, y + 1.0, w - 2.0, h - 2.0, skew, 1.0, anchor_right)
	draw_colored_polygon(track, Color("2a1d2e"))
	# Ghost (recent damage) fill.
	if ghost_frac > frac + 0.001:
		var gp := _piece_points(x + 1.0, y + 1.0, w - 2.0, h - 2.0, skew, ghost_frac, anchor_right)
		draw_colored_polygon(gp, Color("fff3d6", 0.88))
	# Health fill.
	if frac > 0.0005:
		var fcol := _hp_color(frac)
		var fp := _piece_points(x + 1.0, y + 1.0, w - 2.0, h - 2.0, skew, frac, anchor_right)
		draw_colored_polygon(fp, fcol)
		# Lower shaded band for depth.
		var hf := _piece_points(x + 1.0, y + h * 0.55, w - 2.0, h * 0.45 - 1.5, skew, frac, anchor_right)
		draw_colored_polygon(hf, Color(0.35, 0.08, 0.05, 0.22))
		# Top shine line along the filled part.
		var span := w - 2.0 - skew
		var top_a := Vector2(x + 1.0 + skew + 4.0, y + 5.0)
		var top_b := Vector2(x + 1.0 + skew + span * clampf(frac, 0.0, 1.0) - 4.0, y + 5.0)
		if anchor_right:
			top_a.x = GameData.VIEW_W - top_a.x
			top_b.x = GameData.VIEW_W - top_b.x
		if absf(top_b.x - top_a.x) > 4.0:
			draw_line(top_a, top_b, Color(1, 1, 1, 0.35), 3.5, true)
		# Bright tip on the draining edge.
		var edge_top := Vector2(x + 1.0 + skew + span * frac, y + 2.0)
		var edge_bot := Vector2(x + 1.0 + span * frac, y + h - 2.0)
		if anchor_right:
			edge_top.x = GameData.VIEW_W - edge_top.x
			edge_bot.x = GameData.VIEW_W - edge_bot.x
		draw_line(edge_top, edge_bot, Color(1, 1, 1, 0.55), 2.5, true)
		# Critical pulse.
		if frac < 0.25:
			var pa := 0.16 + 0.14 * sin(t * 12.0)
			draw_colored_polygon(fp, Color(1.0, 0.25, 0.2, maxf(pa, 0.0)))
	# Quarter ticks.
	for k in [0.25, 0.5, 0.75]:
		var tx_top := Vector2(x + 1.0 + skew + (w - 2.0 - skew) * float(k), y + 1.0)
		var tx_bot := Vector2(x + 1.0 + (w - 2.0 - skew) * float(k), y + h - 1.0)
		if anchor_right:
			tx_top.x = GameData.VIEW_W - tx_top.x
			tx_bot.x = GameData.VIEW_W - tx_bot.x
		draw_line(tx_top, tx_bot, Color(0.05, 0.04, 0.08, 0.32), 2.0, true)


func _draw_name_row(anchor_right: bool) -> void:
	var cdata: Dictionary = p1.data if not anchor_right else p2.data
	var name_txt := str(cdata.get("name", "FIGHTER"))
	var name_col: Color = cdata.get("color", GameData.COL_GOLD)
	name_col = name_col.lightened(0.18)
	var accent := Color("ffc247") if not anchor_right else _p2_accent()
	var tag := "P1" if not anchor_right else ("DUMMY" if mode == "training" else ("CPU" if bool(battle.p2_is_cpu) else "P2"))
	var pip_count: int = int(battle.rounds_to_win)
	var nw := UIKit.text_w(GameData.FONT_DISPLAY, name_txt, 28)
	var tw := UIKit.text_w(GameData.FONT_UI, tag, 14)
	var wins := int(battle.round_wins[0 if not anchor_right else 1])
	if not anchor_right:
		var x := 42.0
		UIKit.text(self, GameData.FONT_DISPLAY, Vector2(x, 29.0), name_txt, 28, name_col, 5, GameData.COL_INK, 2)
		x += nw + 12.0
		# Player tag pill.
		UIKit.round_rect(self, Rect2(x, 10.0, tw + 18.0, 21.0), Color(accent, 0.95), 4)
		UIKit.text_c(self, GameData.FONT_UI, x + (tw + 18.0) * 0.5, 25.5, tag, 14, Color("140f20"))
		x += tw + 18.0 + 14.0
		# Round pips.
		for i in pip_count:
			UIKit.diamond(self, Vector2(x + 8.0 + i * 20.0, 21.0), 8.0, 8.0, GameData.COL_GOLD if i < wins else Color("231a33"), Color("0d0a16"), 2.0)
	else:
		var x := 1238.0
		UIKit.text_r(self, GameData.FONT_DISPLAY, x, 29.0, name_txt, 28, name_col, 5, GameData.COL_INK, 2)
		x -= nw + 12.0
		UIKit.round_rect(self, Rect2(x - tw - 18.0, 10.0, tw + 18.0, 21.0), Color(accent, 0.95), 4)
		UIKit.text_c(self, GameData.FONT_UI, x - (tw + 18.0) * 0.5, 25.5, tag, 14, Color("140f20"))
		x -= tw + 18.0 + 14.0
		for i in pip_count:
			UIKit.diamond(self, Vector2(x - 8.0 - i * 20.0, 21.0), 8.0, 8.0, GameData.COL_GOLD if i < wins else Color("231a33"), Color("0d0a16"), 2.0)


func _draw_timer() -> void:
	var tv := clampi(int(ceil(maxf(0.0, float(battle.timer_left)))), 0, 99)
	# Badge.
	var sh := _piece_points(594.0, 20.0 + 5.0, 92.0, 66.0, 10.0, 1.0, false)
	draw_colored_polygon(sh, Color(0, 0, 0, 0.45))
	UIKit.slanted_frame(self, Rect2(594.0, 20.0, 92.0, 66.0), Color("10152d"), Color("ffd23f"), 10.0, 3.5)
	var inner := _piece_points(599.0, 25.0, 82.0, 54.0, 8.0, 1.0, false)
	draw_colored_polygon(inner, Color("1c2247"))
	var tcol := GameData.COL_CREAM
	var low := tv <= 10 and str(battle.phase) == "fight"
	if low:
		var pulse := 0.5 + 0.5 * sin(t * 14.0)
		tcol = Color("fff3d6").lerp(Color("ff4d4d"), pulse)
	var txt := "--" if mode == "training" else "%02d" % tv
	UIKit.text_c(self, GameData.FONT_DISPLAY, 640.0, 72.0, txt, 56, tcol, 7, GameData.COL_INK, 3)
	if mode == "training":
		UIKit.text_c(self, GameData.FONT_UI, 640.0, 109.0, "TRAINING", 12, Color(GameData.COL_GOLD, 0.95), 4, GameData.COL_INK)


func _super_fill_color(idx: int) -> Color:
	var d: Dictionary = p1.data if idx == 0 else p2.data
	return d.get("effect", Color("ffd23f"))


func _draw_super_meter(anchor_right: bool) -> void:
	var x := 916.0 if anchor_right else 34.0
	var y := 682.0
	var w := 330.0
	var h := 22.0
	var skew := 9.0
	var idx := 1 if anchor_right else 0
	var fighter = p2 if anchor_right else p1
	var frac := clampf(float(fighter.meter) / GameData.METER_MAX, 0.0, 1.0)
	var accent := Color("ffc247") if not anchor_right else _p2_accent()
	var full := frac >= 0.999
	# Frame.
	var outer := _piece_points(x - 3.0, y - 3.0, w + 6.0, h + 6.0, skew + 1.0, 1.0, anchor_right)
	draw_colored_polygon(outer, Color("0e1226"))
	var closed := PackedVector2Array(outer)
	closed.append(outer[0])
	var border_col := Color(accent, 0.85)
	if full:
		border_col = Color("fff3d6").lerp(Color("ffd23f"), 0.5 + 0.5 * sin(t * 9.0))
	draw_polyline(closed, border_col, 3.5 if full else 2.2, true)
	# Track.
	var track := _piece_points(x, y, w, h, skew, 1.0, anchor_right)
	draw_colored_polygon(track, Color("1d1830"))
	# Fill.
	if frac > 0.001:
		var fill_col := _super_fill_color(idx)
		var fp := _piece_points(x, y, w, h, skew, frac, anchor_right)
		draw_colored_polygon(fp, fill_col)
		var hp := _piece_points(x, y, w, h * 0.42, skew, frac, anchor_right)
		draw_colored_polygon(hp, Color(1, 1, 1, 0.3))
		if full:
			var pa := 0.12 + 0.15 * (0.5 + 0.5 * sin(t * 9.0))
			draw_colored_polygon(fp, Color(1, 1, 1, pa))
		# Moving sheen.
		var sheen_x := fposmod(t * 140.0 + (160.0 if anchor_right else 0.0), w + 120.0) - 60.0
		if sheen_x > 0.0 and sheen_x < w:
			var sx := x + (w - sheen_x) if anchor_right else x + sheen_x
			draw_line(Vector2(sx, y + 3.0), Vector2(sx - 14.0, y + h - 3.0), Color(1, 1, 1, 0.3), 5.0, true)
	# Mid tick.
	var mx_top := Vector2(x + skew + (w - skew) * 0.5, y)
	var mx_bot := Vector2(x + (w - skew) * 0.5, y + h)
	if anchor_right:
		mx_top.x = GameData.VIEW_W - mx_top.x
		mx_bot.x = GameData.VIEW_W - mx_bot.x
	draw_line(mx_top, mx_bot, Color(0.05, 0.04, 0.08, 0.45), 2.0, true)
	# Labels.
	var label_y := y - 8.0
	var pct := int(round(frac * 100.0))
	if not anchor_right:
		UIKit.text(self, GameData.FONT_UI, Vector2(x + 2.0, label_y), "SUPER", 14, accent, 4, GameData.COL_INK)
		if full:
			var pulse2 := 0.5 + 0.5 * sin(t * 9.0)
			UIKit.text_r(self, GameData.FONT_UI, x + w, label_y, "AURA MAX!", 16, Color("fff3d6").lerp(Color("ffd23f"), pulse2), 4, GameData.COL_INK)
		else:
			UIKit.text_r(self, GameData.FONT_UI, x + w, label_y, "%d%%" % pct, 13, Color(GameData.COL_CREAM, 0.85), 3, GameData.COL_INK)
	else:
		UIKit.text_r(self, GameData.FONT_UI, x + w, label_y, "SUPER", 14, accent, 4, GameData.COL_INK)
		if full:
			var pulse3 := 0.5 + 0.5 * sin(t * 9.0)
			UIKit.text(self, GameData.FONT_UI, Vector2(x, label_y), "AURA MAX!", 16, Color("fff3d6").lerp(Color("ffd23f"), pulse3), 4, GameData.COL_INK)
		else:
			UIKit.text(self, GameData.FONT_UI, Vector2(x, label_y), "%d%%" % pct, 13, Color(GameData.COL_CREAM, 0.85), 3, GameData.COL_INK)


func _draw_combo(anchor_right: bool) -> void:
	var idx := 1 if anchor_right else 0
	var hits := int(combo_hits[idx])
	var timer := float(combo_timer[idx])
	if hits < 2 or timer <= 0.0:
		return
	var alpha := clampf(timer / 0.25, 0.0, 1.0)
	var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - float(combo_pop[idx]) / 0.11)
	var d: Dictionary = p2.data if anchor_right else p1.data
	var ccol: Color = d.get("color", Color("ffd23f"))
	ccol = ccol.lightened(0.2)
	var num_txt := str(hits)
	var num_size := int(64.0 * pop)
	var nw := UIKit.text_w(GameData.FONT_DISPLAY, num_txt, num_size)
	var hw := UIKit.text_w(GameData.FONT_DISPLAY, "HITS", 32)
	var total_w := nw + 8.0 + hw
	var base_y := 198.0
	if not anchor_right:
		var x := 58.0
		UIKit.text(self, GameData.FONT_DISPLAY, Vector2(x, base_y), num_txt, num_size, Color(GameData.COL_GOLD, alpha), 7, Color(0.05, 0.04, 0.08, alpha), 4)
		UIKit.text(self, GameData.FONT_DISPLAY, Vector2(x + nw + 8.0, base_y - 4.0), "HITS", 32, Color(GameData.COL_CREAM, alpha), 5, Color(0.05, 0.04, 0.08, alpha), 2)
		UIKit.text(self, GameData.FONT_UI, Vector2(x + 4.0, base_y + 24.0), "COMBO DAMAGE  %d" % int(round(float(combo_dmg[idx]))), 15, Color(ccol, alpha), 4, Color(0.05, 0.04, 0.08, alpha))
	else:
		var x2 := 1222.0
		UIKit.text_r(self, GameData.FONT_DISPLAY, x2, base_y, num_txt, num_size, Color(GameData.COL_GOLD, alpha), 7, Color(0.05, 0.04, 0.08, alpha), 4)
		UIKit.text_r(self, GameData.FONT_DISPLAY, x2 - nw - 8.0, base_y - 4.0, "HITS", 32, Color(GameData.COL_CREAM, alpha), 5, Color(0.05, 0.04, 0.08, alpha), 2)
		UIKit.text_r(self, GameData.FONT_UI, x2 - 4.0, base_y + 24.0, "COMBO DAMAGE  %d" % int(round(float(combo_dmg[idx]))), 15, Color(ccol, alpha), 4, Color(0.05, 0.04, 0.08, alpha))
	# Keep the compiler from warning about unused locals.
	if total_w < 0.0:
		pass


# ----------------------------------------------------------------------------
# Training practice room HUD: status strip, combo damage readout, input history
# ----------------------------------------------------------------------------
func _training_status_text() -> String:
	var hb := "ON" if bool(battle.training_hitboxes) else "OFF"
	var ih := "ON" if bool(battle.training_input_history) else "OFF"
	return "DUMMY: %s   ·   HITBOXES: %s   ·   INPUTS: %s" % [str(battle.training_dummy_label()), hb, ih]


func _draw_training_hud() -> void:
	# Status strip under the timer.
	var status := _training_status_text()
	var sw := UIKit.text_w(GameData.FONT_UI, status, 12)
	var pill := Rect2(640.0 - (sw + 34.0) * 0.5, 116.0, sw + 34.0, 26.0)
	UIKit.round_rect(self, pill, Color(0.043, 0.063, 0.141, 0.8), 6, Color(GameData.COL_GOLD, 0.45), 1.5)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, 134.0, status, 12, GameData.COL_CREAM, 3, Color(0.04, 0.03, 0.08))
	# Persistent combo damage readout: last combo and best combo.
	var lh := int(battle.training_last_hits)
	var ld := float(battle.training_last_dmg)
	var bh := int(battle.training_best_hits)
	var bd := float(battle.training_best_dmg)
	# Below the ground line (GROUND_Y 620) so it never covers the fighters' feet at start.
	var panel := Rect2(392.0, 634.0, 496.0, 58.0)
	UIKit.round_rect(self, panel, Color(0.043, 0.063, 0.141, 0.82), 8, Color(GameData.COL_GOLD, 0.45), 2)
	UIKit.text(self, GameData.FONT_UI, Vector2(panel.position.x + 16.0, panel.position.y + 18.0), "COMBO DAMAGE", 11, Color(GameData.COL_MUTED, 0.95))
	UIKit.text(self, GameData.FONT_DISPLAY, Vector2(panel.position.x + 16.0, panel.position.y + 44.0), "%d HITS  /  %d DMG" % [lh, int(round(ld))], 24, GameData.COL_GOLD, 4, GameData.COL_INK)
	UIKit.text_r(self, GameData.FONT_UI, panel.end.x - 16.0, panel.position.y + 18.0, "BEST", 11, Color(GameData.COL_MUTED, 0.95))
	UIKit.text_r(self, GameData.FONT_UI, panel.end.x - 16.0, panel.position.y + 42.0, "%d HITS  ·  %d DMG" % [bh, int(round(bd))], 14, GameData.COL_CREAM if bh > 0 else Color(GameData.COL_MUTED, 0.8), 3, Color(0.04, 0.03, 0.08))
	_draw_training_history()


func _draw_training_history() -> void:
	if not bool(battle.training_input_history):
		return
	var log: Array = battle.training_input_log
	var rows := 9
	# Narrow column at the far right edge: a fighter at the right wall ends at x 1128,
	# so the panel starts at 1134 and does not cover a cornered fighter.
	var w := 132.0
	var x := 1134.0
	var y := 248.0
	var h := 30.0 + float(rows) * 26.0 + 8.0
	UIKit.round_rect(self, Rect2(x, y, w, h), Color(0.043, 0.063, 0.141, 0.74), 8, Color(GameData.COL_CYAN, 0.35), 2)
	UIKit.text(self, GameData.FONT_UI, Vector2(x + 10.0, y + 20.0), "INPUT HISTORY", 11, Color(GameData.COL_CYAN, 0.95))
	var n := log.size()
	var shown := mini(n, rows)
	for r in shown:
		var entry: Dictionary = log[n - 1 - r]
		var txt := str(entry.get("text", ""))
		var is_button: bool = str(entry.get("kind", "dir")) == "button"
		var col: Color = GameData.COL_GOLD if is_button else GameData.COL_CYAN
		var row_y := y + 30.0 + float(r) * 26.0
		var alpha := clampf(1.0 - float(r) * 0.07, 0.4, 1.0)
		UIKit.slanted_rect(self, Rect2(x + 8.0, row_y, w - 16.0, 22.0), Color(col, 0.16 if r == 0 else 0.08), 6.0)
		UIKit.text(self, GameData.FONT_UI, Vector2(x + 16.0, row_y + 16.0), txt, 13, Color(col.lightened(0.18), alpha), 2, Color(0.04, 0.03, 0.08, alpha))


func _draw_score_hud() -> void:
	# Score strip under the timer for Survival and Time Attack.
	var txt := ""
	if mode == "survival":
		txt = "SCORE %d   ·   RIVALS %d   ·   BEST %d" % [GameState.survival_score, GameState.survival_wins, GameState.best_survival_score]
	else:
		var cur: float = GameState.time_attack_total
		if str(battle.phase) != "match_end":
			cur += float(battle.round_time)
		var best_txt := "--:--.--" if GameState.best_time_attack_time <= 0.0 else GameState.format_time(GameState.best_time_attack_time)
		txt = "TIME %s   ·   BEST %s" % [GameState.format_time(cur), best_txt]
	var sw := UIKit.text_w(GameData.FONT_UI, txt, 12)
	var pill := Rect2(640.0 - (sw + 34.0) * 0.5, 116.0, sw + 34.0, 26.0)
	UIKit.round_rect(self, pill, Color(0.043, 0.063, 0.141, 0.8), 6, Color(GameData.COL_GOLD, 0.45), 1.5)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, 134.0, txt, 12, GameData.COL_CREAM, 3, Color(0.04, 0.03, 0.08))


func _draw_big_text(txt: String, cx: float, cy: float, base_size: int, max_w: float, color: Color, accent: Color, alpha: float = 1.0, outline: int = 10, drop: Vector2 = Vector2(5, 6)) -> void:
	var size := base_size
	var w := UIKit.text_w(GameData.FONT_DISPLAY, txt, size)
	while size > 18 and w > max_w:
		size -= 2
		w = UIKit.text_w(GameData.FONT_DISPLAY, txt, size)
	var x := cx - w * 0.5
	var by := cy + float(size) * 0.34
	var font := GameData.FONT_DISPLAY
	var ink := Color(0.05, 0.04, 0.08, alpha)
	draw_string_outline(font, Vector2(x + drop.x * 1.3, by + drop.y * 1.3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline + 4, Color(0.03, 0.025, 0.06, alpha * 0.85))
	draw_string_outline(font, Vector2(x + drop.x, by + drop.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(accent, alpha * 0.95))
	draw_string_outline(font, Vector2(x, by), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, ink)
	draw_string(font, Vector2(x, by), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color, alpha))


func _draw_announce() -> void:
	if not bool(announce.get("active", false)):
		return
	var age := float(announce.get("age", 0.0))
	var life := float(announce.get("life", 1.0))
	var style := str(announce.get("style", "round"))
	var txt := str(announce.get("text", ""))
	var col: Color = announce.get("color", GameData.COL_CREAM)
	var accent: Color = announce.get("accent", GameData.COL_ORANGE)
	var base := 90
	match style:
		"fight":
			base = 144
		"ko":
			base = 156
		"perfect":
			base = 104
		"draw":
			base = 116
		"time":
			base = 100
		_:
			base = 90
	var fade := 1.0
	if age > life * 0.8:
		fade = clampf(1.0 - (age - life * 0.8) / maxf(0.05, life * 0.2), 0.0, 1.0)
	if fade <= 0.0:
		return
	var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - age / 0.14)
	var size := int(float(base) * pop)
	var cy := 286.0
	var w := UIKit.text_w(GameData.FONT_DISPLAY, txt, size)
	# Impact bands behind the big call-outs.
	if style in ["fight", "ko", "perfect", "draw", "time"]:
		var grow := clampf(age / 0.22, 0.0, 1.0)
		var band_h := float(size) * 0.74
		var bw := (w + 200.0) * (0.7 + 0.3 * grow) + age * 90.0
		UIKit.slanted_rect(self, Rect2(640.0 - bw * 0.5, cy - band_h * 0.5, bw, band_h), Color(0.035, 0.04, 0.1, 0.62 * fade), 30.0)
		draw_line(Vector2(640.0 - bw * 0.5 + 12.0, cy - band_h * 0.5), Vector2(640.0 + bw * 0.5 - 6.0, cy - band_h * 0.5), Color(accent, 0.85 * fade), 4.0, true)
		draw_line(Vector2(640.0 - bw * 0.5 + 6.0, cy + band_h * 0.5), Vector2(640.0 + bw * 0.5 - 12.0, cy + band_h * 0.5), Color(accent, 0.85 * fade), 4.0, true)
	_draw_big_text(txt, 640.0, cy, int(float(base) * pop), 1180.0, col, accent, fade, 12, Vector2(6, 7))
	var sub := str(announce.get("sub", ""))
	if sub != "":
		var sub_y := cy + float(size) * 0.34 + 46.0
		var sub_w := UIKit.text_w(GameData.FONT_UI, sub, 18)
		# Dark plate behind the line so it stays readable when a fighter stands behind it.
		UIKit.round_rect(self, Rect2(640.0 - sub_w * 0.5 - 18.0, sub_y - 20.0, sub_w + 36.0, 30.0), Color(0.035, 0.04, 0.1, 0.74 * fade), 9, Color(accent, 0.55 * fade), 1.5)
		UIKit.text_c(self, GameData.FONT_UI, 640.0, sub_y, sub, 18, Color(GameData.COL_CREAM, fade), 4, Color(0.05, 0.04, 0.08, fade))


# ----------------------------------------------------------------------------
# Super-freeze cinematic
# ----------------------------------------------------------------------------
func _draw_super_cine() -> void:
	var total := maxf(0.1, float(super_cine_total))
	var p := clampf(float(super_cine_t) / total, 0.0, 1.0)
	var fade := 1.0
	if p > 0.82:
		fade = clampf(1.0 - (p - 0.82) / 0.18, 0.0, 1.0)
	var ease_in := clampf(p / 0.22, 0.0, 1.0)
	ease_in = 1.0 - (1.0 - ease_in) * (1.0 - ease_in)
	var idx := super_cine_owner
	var d: Dictionary = p1.data if idx == 0 else p2.data
	var c1: Color = d.get("color", Color("ffd23f"))
	var c2: Color = d.get("effect2", Color("fff3d6"))
	var tex: Texture2D = p1_portrait if idx == 0 else p2_portrait
	# Dim arena.
	draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.02, 0.07, 0.66 * fade))
	# Speed lines.
	for i in 20:
		var dir_speed := 2200.0 if idx == 0 else -2200.0
		var lx := fposmod(float(i) * 113.0 + float(super_cine_t) * dir_speed, 1600.0) - 160.0
		var ly := 60.0 + float((i * 67) % 600)
		var ln := 150.0 + float((i * 37) % 130)
		draw_line(Vector2(lx, ly), Vector2(lx + ln, ly - 18.0 + float((i * 13) % 36)), Color(c2, 0.2 * fade), 4.0, true)
	# Diagonal color bands.
	var slide := (1.0 - ease_in) * 520.0 * (-1.0 if idx == 0 else 1.0)
	if idx == 0:
		draw_colored_polygon(PackedVector2Array([Vector2(-40.0 + slide, 232.0), Vector2(1320.0 + slide, 188.0), Vector2(1320.0 + slide, 512.0), Vector2(-40.0 + slide, 556.0)]), Color(c1.darkened(0.35), 0.92 * fade))
		draw_colored_polygon(PackedVector2Array([Vector2(-40.0 + slide, 486.0), Vector2(1320.0 + slide, 442.0), Vector2(1320.0 + slide, 512.0), Vector2(-40.0 + slide, 556.0)]), Color(c2, 0.86 * fade))
		draw_colored_polygon(PackedVector2Array([Vector2(-40.0 + slide, 232.0), Vector2(1320.0 + slide, 188.0), Vector2(1320.0 + slide, 205.0), Vector2(-40.0 + slide, 249.0)]), Color(0.04, 0.04, 0.1, 0.9 * fade))
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-40.0 + slide, 188.0), Vector2(1320.0 + slide, 232.0), Vector2(1320.0 + slide, 556.0), Vector2(-40.0 + slide, 512.0)]), Color(c1.darkened(0.35), 0.92 * fade))
		draw_colored_polygon(PackedVector2Array([Vector2(-40.0 + slide, 442.0), Vector2(1320.0 + slide, 486.0), Vector2(1320.0 + slide, 556.0), Vector2(-40.0 + slide, 512.0)]), Color(c2, 0.86 * fade))
		draw_colored_polygon(PackedVector2Array([Vector2(-40.0 + slide, 188.0), Vector2(1320.0 + slide, 232.0), Vector2(1320.0 + slide, 249.0), Vector2(-40.0 + slide, 205.0)]), Color(0.04, 0.04, 0.1, 0.9 * fade))
	# Portrait on the owner's side.
	var pw := 320.0
	var ph_ := 420.0
	var px := (60.0 if idx == 0 else GameData.VIEW_W - 60.0 - pw) + (-46.0 if idx == 0 else 46.0) * (1.0 - ease_in)
	var py := 148.0
	UIKit.round_rect(self, Rect2(px - 10.0, py - 10.0, pw + 20.0, ph_ + 20.0), Color("0c0f20"), 16, Color(c2, 0.95 * fade), 4, Color(0, 0, 0, 0.5 * fade), 14)
	if tex != null:
		draw_texture_rect_region(tex, Rect2(px, py, pw, ph_), Rect2(91.0, 0.0, 585.0, 768.0), Color(1, 1, 1, fade))
	UIKit.gradient_v(self, Rect2(px, py + ph_ - 110.0, pw, 110.0), Color(0.03, 0.03, 0.08, 0.0), Color(0.03, 0.03, 0.08, 0.75 * fade))
	UIKit.round_rect(self, Rect2(px, py, pw, ph_), Color(0, 0, 0, 0), 8, Color(c1, 0.5 * fade), 2)
	# Text block on the other side.
	var cx := 830.0 if idx == 0 else 450.0
	var max_w := 760.0
	UIKit.diamond(self, Vector2(cx - 150.0, 316.0), 8.0, 8.0, Color(c2, fade))
	UIKit.diamond(self, Vector2(cx + 150.0, 316.0), 8.0, 8.0, Color(c2, fade))
	UIKit.text_c(self, GameData.FONT_UI, cx, 322.0, "SUPER ART", 22, Color(c2, fade), 5, Color(0.05, 0.04, 0.09, fade))
	_draw_big_text(super_cine_name, cx, 390.0, 82, max_w, Color(GameData.COL_CREAM, fade), Color(c1, fade), 1.0, 11, Vector2(5, 6))
	var subline := "%s  ·  %s" % [str(d.get("name", "")), str(d.get("title", ""))]
	UIKit.text_c(self, GameData.FONT_UI, cx, 470.0, subline, 24, Color(GameData.COL_CREAM, fade), 5, Color(0.05, 0.04, 0.09, fade))
	draw_line(Vector2(cx - 210.0, 492.0), Vector2(cx + 210.0, 492.0), Color(c2, 0.8 * fade), 3.0, true)


# ----------------------------------------------------------------------------
# Overlays (pause / controls / match results)
# ----------------------------------------------------------------------------
func _draw_overlay() -> void:
	match overlay_mode:
		"controls":
			UIKit.draw_controls_overlay(self, [p1.char_id, p2.char_id], "ESC / B / RIGHT-CLICK  —  BACK")
		"pause":
			_draw_pause_overlay()
		"training_opts":
			_draw_training_overlay()
		"match_over":
			_draw_match_overlay()


func _draw_option(rect: Rect2, label: String, selected: bool, accent: Color, skew: float, font_size: int = 23, value: String = "") -> void:
	var cy := rect.position.y + rect.size.y * 0.5
	var baseline := cy + float(font_size) * 0.35
	var value_size := maxi(14, font_size - 3)
	if selected:
		var pulse := 0.5 + 0.5 * sin(t * 7.0)
		var fill := accent.lerp(Color(1, 1, 1), 0.1 + 0.08 * pulse)
		UIKit.slanted_frame(self, rect.grow(2.0), fill, Color(1, 1, 1, 0.85), skew, 3.0)
		UIKit.diamond(self, Vector2(rect.position.x + 22.0, cy), 7.5, 7.5, Color("140f20"))
		UIKit.text(self, GameData.FONT_UI, Vector2(rect.position.x + 42.0, baseline), label, font_size, Color("140f20"))
		if value != "":
			UIKit.text_r(self, GameData.FONT_UI, rect.end.x - 20.0, baseline - 1.0, value, value_size, Color("140f20"))
	else:
		UIKit.slanted_frame(self, rect, Color(0.055, 0.075, 0.17, 0.94), Color(accent, 0.45), skew, 2.0)
		UIKit.diamond(self, Vector2(rect.position.x + 22.0, cy), 5.0, 5.0, Color(accent, 0.65))
		UIKit.text(self, GameData.FONT_UI, Vector2(rect.position.x + 42.0, baseline), label, font_size, GameData.COL_CREAM, 3, Color(0.04, 0.03, 0.08))
		if value != "":
			UIKit.text_r(self, GameData.FONT_UI, rect.end.x - 20.0, baseline - 1.0, value, value_size, GameData.COL_GOLD, 3, Color(0.04, 0.03, 0.08))


func _footer_hint(text: String) -> void:
	UIKit.text_c(self, GameData.FONT_UI, 640.0, 702.0, text, 14, Color(GameData.COL_CREAM, 0.8), 4, Color(0.04, 0.03, 0.08, 0.9))


func _draw_pause_overlay() -> void:
	draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.025, 0.06, 0.76))
	UIKit.vignette(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 0.55)
	var px := 340.0
	var py := 104.0
	var pw := 600.0
	var ph := 514.0
	UIKit.round_rect(self, Rect2(px + 6.0, py + 8.0, pw, ph), Color(0, 0, 0, 0.45), 20)
	UIKit.round_rect(self, Rect2(px, py, pw, ph), Color("10152d"), 20, Color(GameData.COL_GOLD, 0.8), 3)
	UIKit.header_tint(self, Rect2(px + 3.0, py + 3.0, pw - 6.0, 190.0), Color(0.38, 0.13, 0.08, 0.5), Color(0.08, 0.12, 0.3, 0.2), Color("10152d"), 80.0)
	var mode_name := "VERSUS MODE"
	match mode:
		"arcade":
			mode_name = "ARCADE MODE  ·  %s" % GameState.difficulty_label(GameState.arcade_difficulty)
		"training":
			mode_name = "TRAINING MODE"
		"survival":
			mode_name = "SURVIVAL MODE"
		"time_attack":
			mode_name = "TIME ATTACK"
		"versus_cpu":
			mode_name = "VERSUS CPU  ·  %s" % GameState.difficulty_label(GameState.versus_cpu_difficulty)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 34.0, "NEON RIVALS  ·  %s" % mode_name, 14, Color(GameData.COL_MUTED, 0.95))
	_draw_big_text("PAUSED", 640.0, py + 84.0, 82, 520.0, GameData.COL_GOLD, GameData.COL_ORANGE, 1.0, 9, Vector2(4, 5))
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 138.0, "TAKE A BREATH — THE FIGHT WAITS.", 14, GameData.COL_MUTED)
	var rects := _pause_rects(overlay_options.size())
	for i in rects.size():
		_draw_option(rects[i], str(overlay_options[i]), i == menu_index, GameData.COL_GOLD, 13.0, 23)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + ph - 26.0, "W / S or ARROWS — SELECT     ENTER / F — CONFIRM     ESC — RESUME", 13, Color(GameData.COL_CREAM, 0.8))
	_footer_hint("MOUSE: HOVER + CLICK   ·   GAMEPAD: D-PAD + A")


func _training_row_value(row_id: String) -> String:
	match row_id:
		"dummy":
			return str(battle.training_dummy_label())
		"hitboxes":
			return "ON" if bool(battle.training_hitboxes) else "OFF"
		"inputs":
			return "ON" if bool(battle.training_input_history) else "OFF"
	return ""


func _draw_training_overlay() -> void:
	draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.025, 0.06, 0.78))
	UIKit.vignette(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 0.55)
	var px := 352.0
	var py := 96.0
	var pw := 576.0
	var ph := 528.0
	UIKit.round_rect(self, Rect2(px + 6.0, py + 8.0, pw, ph), Color(0, 0, 0, 0.45), 20)
	UIKit.round_rect(self, Rect2(px, py, pw, ph), Color("10152d"), 20, Color(GameData.COL_GOLD, 0.8), 3)
	UIKit.header_tint(self, Rect2(px + 3.0, py + 3.0, pw - 6.0, 180.0), Color(0.38, 0.13, 0.08, 0.5), Color(0.08, 0.12, 0.3, 0.2), Color("10152d"), 72.0)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 30.0, "NEON RIVALS  ·  TRAINING MODE", 14, Color(GameData.COL_MUTED, 0.95))
	_draw_big_text("TRAINING OPTIONS", 640.0, py + 78.0, 62, 520.0, GameData.COL_GOLD, GameData.COL_ORANGE, 1.0, 9, Vector2(4, 5))
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 122.0, "THE FIGHT STAYS PAUSED WHILE YOU CHANGE THESE.", 13, GameData.COL_MUTED)
	var rects := _training_rects(overlay_options.size())
	for i in rects.size():
		var row_id := str(battle.menu_options_ids[i])
		_draw_option(rects[i], str(overlay_options[i]), i == menu_index, GameData.COL_GOLD, 12.0, 21, _training_row_value(row_id))
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + ph - 28.0, "W / S — SELECT     A / D — CHANGE     ENTER — TOGGLE / RESET     ESC — BACK", 12, Color(GameData.COL_CREAM, 0.8))
	_footer_hint("MOUSE: HOVER + CLICK ROW   ·   GAMEPAD: D-PAD + A / B")


func _draw_match_overlay() -> void:
	draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.025, 0.06, 0.72))
	UIKit.vignette(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 0.6)
	var accent := overlay_color
	# Top tag + title.
	if overlay_tag != "":
		var tw := UIKit.text_w(GameData.FONT_UI, overlay_tag, 16)
		var tx := 640.0 - tw * 0.5
		UIKit.slanted_rect(self, Rect2(tx - 20.0, 24.0, tw + 40.0, 30.0), Color(0.05, 0.06, 0.14, 0.9), 8.0)
		UIKit.text_c(self, GameData.FONT_UI, 640.0, 45.0, overlay_tag, 16, GameData.COL_CREAM)
	_draw_big_text(overlay_title, 640.0, 106.0, 88, 1140.0, Color("fff3d6"), accent, 1.0, 11, Vector2(5, 6))
	# Panel.
	var px := 220.0
	var py := 170.0
	var pw := 840.0
	var ph := 492.0
	UIKit.round_rect(self, Rect2(px + 6.0, py + 8.0, pw, ph), Color(0, 0, 0, 0.48), 20)
	UIKit.round_rect(self, Rect2(px, py, pw, ph), Color("10152d"), 20, Color(accent, 0.85), 3)
	UIKit.gradient_h(self, Rect2(px + 3.0, py + 3.0, pw - 6.0, ph - 6.0), Color(accent.r * 0.3, accent.g * 0.3, accent.b * 0.3, 0.35), Color(0.06, 0.08, 0.2, 0.0))
	# Portrait card (left).
	var port_x := 246.0
	var port_y := 196.0
	var port_w := 272.0
	var port_h := 320.0
	UIKit.round_rect(self, Rect2(port_x - 7.0, port_y - 7.0, port_w + 14.0, port_h + 14.0), Color("0b0e1e"), 14, Color(accent, 0.9), 3)
	if overlay_portrait != null:
		draw_texture_rect_region(overlay_portrait, Rect2(port_x, port_y, port_w, port_h), Rect2(70.0, 0.0, 628.0, 738.0))
	UIKit.gradient_v(self, Rect2(port_x, port_y + port_h - 96.0, port_w, 96.0), Color(0.03, 0.03, 0.08, 0.0), Color(0.03, 0.03, 0.08, 0.72))
	UIKit.round_rect(self, Rect2(port_x, port_y, port_w, port_h), Color(0, 0, 0, 0), 8, Color(1, 1, 1, 0.16), 2)
	var name_col := accent.lightened(0.18)
	UIKit.fit_text_c(self, GameData.FONT_DISPLAY, 382.0, 566.0, overlay_char_name, 300.0, 42, name_col, 24, 6, GameData.COL_INK)
	UIKit.text_c(self, GameData.FONT_UI, 382.0, 592.0, overlay_char_title, 13, GameData.COL_MUTED)
	# Right column: story text, score, options.
	var rx := 548.0
	var rw := 476.0
	UIKit.gradient_v(self, Rect2(rx, 198.0, rw, 4.0), Color(accent, 0.85), Color(accent, 0.15))
	UIKit.wrap_text(self, GameData.FONT_UI, Vector2(rx + 2.0, 232.0), overlay_sub, 17, GameData.COL_CREAM, rw - 8.0, 1.4)
	if overlay_score != "":
		var score_w := clampf(UIKit.text_w(GameData.FONT_UI, overlay_score, 22) + 32.0, 260.0, rw)
		UIKit.slanted_rect(self, Rect2(rx, 318.0, score_w, 44.0), Color(accent, 0.16), 8.0)
		UIKit.text(self, GameData.FONT_UI, Vector2(rx + 16.0, 347.0), overlay_score, 22, GameData.COL_GOLD, 4, GameData.COL_INK)
	var rects := _match_rects(overlay_options.size())
	for i in rects.size():
		_draw_option(rects[i], str(overlay_options[i]), i == menu_index, accent, 12.0, 22)
	UIKit.slanted_rect(self, Rect2(px + 26.0, py + ph - 38.0, 2.0, 2.0), Color(0, 0, 0, 0), 0.0)
	_footer_hint("W / S or ARROWS — SELECT     ENTER / F — CONFIRM     MOUSE: HOVER + CLICK")

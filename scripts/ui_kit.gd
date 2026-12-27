class_name UIKit
extends RefCounted
## Shared drawing helpers for the custom-drawn arcade UI.

static func text(ci: CanvasItem, font: Font, pos: Vector2, t: String, size: int, color: Color, outline: int = 0, outline_color: Color = Color("100d1c"), shadow: int = 0) -> void:
	if shadow > 0:
		ci.draw_string(font, pos + Vector2(shadow, shadow), t, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(0.0, 0.0, 0.0, 0.55))
	if outline > 0:
		ci.draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, outline, outline_color)
	ci.draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


static func text_outlined(ci: CanvasItem, font: Font, pos: Vector2, t: String, size: int, color: Color, outline: int, outline_color: Color, shadow: int = 0) -> void:
	text(ci, font, pos, t, size, color, outline, outline_color, shadow)


static func text_w(font: Font, t: String, size: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


static func text_c(ci: CanvasItem, font: Font, center_x: float, baseline_y: float, t: String, size: int, color: Color, outline: int = 0, outline_color: Color = Color("100d1c"), shadow: int = 0) -> void:
	var w := text_w(font, t, size)
	text(ci, font, Vector2(center_x - w * 0.5, baseline_y), t, size, color, outline, outline_color, shadow)


static func text_r(ci: CanvasItem, font: Font, right_x: float, baseline_y: float, t: String, size: int, color: Color, outline: int = 0, outline_color: Color = Color("100d1c"), shadow: int = 0) -> void:
	var w := text_w(font, t, size)
	text(ci, font, Vector2(right_x - w, baseline_y), t, size, color, outline, outline_color, shadow)


static func fit_text(ci: CanvasItem, font: Font, pos: Vector2, t: String, max_width: float, size: int, color: Color, min_size: int = 10, outline: int = 0, outline_color: Color = Color("100d1c")) -> void:
	var s := size
	while s > min_size and text_w(font, t, s) > max_width:
		s -= 1
	text(ci, font, pos, t, s, color, outline, outline_color)


static func fit_text_c(ci: CanvasItem, font: Font, center_x: float, baseline_y: float, t: String, max_width: float, size: int, color: Color, min_size: int = 10, outline: int = 0, outline_color: Color = Color("100d1c")) -> void:
	var s := size
	while s > min_size and text_w(font, t, s) > max_width:
		s -= 1
	text_c(ci, font, center_x, baseline_y, t, s, color, outline, outline_color)


static func wrap_text(ci: CanvasItem, font: Font, pos: Vector2, t: String, size: int, color: Color, width: float, line_spacing: float = 1.35) -> float:
	ci.draw_multiline_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, color)
	# Return approximate height for callers.
	var lines := _count_lines(font, t, size, width)
	return lines * size * line_spacing


static func _count_lines(font: Font, t: String, size: int, width: float) -> int:
	var total := 0
	for para in t.split("\n"):
		var words := para.split(" ")
		var line := ""
		var count := 1
		for w in words:
			var test := w if line == "" else line + " " + w
			if text_w(font, test, size) > width and line != "":
				count += 1
				line = w
			else:
				line = test
		total += count
	return max(1, total)


static func round_rect(ci: CanvasItem, rect: Rect2, color: Color, radius: int = 12, border_color: Color = Color(0, 0, 0, 0), border: int = 0, shadow_color: Color = Color(0, 0, 0, 0), shadow_size: int = 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_color = border_color
	sb.set_border_width_all(border)
	sb.anti_aliasing = true
	if shadow_size > 0:
		sb.shadow_color = shadow_color
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, 5)
	ci.draw_style_box(sb, rect)


static func gradient_rect(ci: CanvasItem, rect: Rect2, c_tl: Color, c_tr: Color, c_br: Color, c_bl: Color) -> void:
	var pts := PackedVector2Array([
		Vector2(rect.position.x, rect.position.y),
		Vector2(rect.end.x, rect.position.y),
		Vector2(rect.end.x, rect.end.y),
		Vector2(rect.position.x, rect.end.y)
	])
	ci.draw_polygon(pts, PackedColorArray([c_tl, c_tr, c_br, c_bl]))


static func gradient_v(ci: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	gradient_rect(ci, rect, top, top, bottom, bottom)


static func gradient_h(ci: CanvasItem, rect: Rect2, left: Color, right: Color) -> void:
	gradient_rect(ci, rect, left, right, right, left)


static func header_tint(ci: CanvasItem, rect: Rect2, left: Color, right: Color, base: Color, fade_from: float = 80.0, top_radius: float = 17.0) -> void:
	# Panel header wash: horizontal colour tint that fades softly into the panel base
	# colour, so there is no hard horizontal edge through the title or subtitle.
	# The tint follows the panel's rounded top corners (17 px = 20 px border radius
	# minus the 3 px inset) so it never paints a square nub outside the border.
	var r := clampf(top_radius, 0.0, minf(rect.size.x * 0.5, rect.size.y))
	if r <= 0.5:
		gradient_h(ci, rect, left, right)
	else:
		var x0 := rect.position.x
		var y0 := rect.position.y
		var x1 := rect.end.x
		var y1 := rect.end.y
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var steps := 10
		# Top-left arc (left edge up to the top edge).
		for i in steps + 1:
			var a := PI + PI * 0.5 * float(i) / float(steps)
			var p := Vector2(x0 + r + cos(a) * r, y0 + r + sin(a) * r)
			pts.append(p)
			cols.append(left.lerp(right, clampf((p.x - x0) / rect.size.x, 0.0, 1.0)))
		# Top-right arc (top edge down to the right edge).
		for i in steps + 1:
			var a := PI * 1.5 + PI * 0.5 * float(i) / float(steps)
			var p := Vector2(x1 - r + cos(a) * r, y0 + r + sin(a) * r)
			pts.append(p)
			cols.append(left.lerp(right, clampf((p.x - x0) / rect.size.x, 0.0, 1.0)))
		# Bottom corners are square; the vertical fade reaches the base colour there.
		pts.append(Vector2(x1, y1))
		cols.append(right)
		pts.append(Vector2(x0, y1))
		cols.append(left)
		ci.draw_polygon(pts, cols)
	gradient_v(ci, Rect2(rect.position.x, rect.position.y + fade_from, rect.size.x, rect.size.y - fade_from), Color(base, 0.0), Color(base, 1.0))


static func slanted_points(rect: Rect2, skew: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(rect.position.x + skew, rect.position.y),
		Vector2(rect.end.x, rect.position.y),
		Vector2(rect.end.x - skew, rect.end.y),
		Vector2(rect.position.x, rect.end.y)
	])


static func slanted_rect(ci: CanvasItem, rect: Rect2, color: Color, skew: float = 14.0) -> void:
	ci.draw_colored_polygon(slanted_points(rect, skew), color)


static func slanted_frame(ci: CanvasItem, rect: Rect2, fill: Color, border: Color, skew: float = 14.0, border_w: float = 3.0) -> void:
	ci.draw_colored_polygon(slanted_points(rect, skew), fill)
	var pts := slanted_points(rect, skew)
	pts.append(pts[0])
	ci.draw_polyline(pts, border, border_w, true)


static func diamond(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, border: Color = Color(0, 0, 0, 0), border_w: float = 0.0) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0, -ry), center + Vector2(rx, 0), center + Vector2(0, ry), center + Vector2(-rx, 0)
	])
	ci.draw_colored_polygon(pts, color)
	if border_w > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, border, border_w, true)


static func star(ci: CanvasItem, center: Vector2, r_out: float, r_in: float, color: Color, points: int = 5, rotation: float = -PI * 0.5) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var r := r_out if i % 2 == 0 else r_in
		var a := rotation + TAU * float(i) / float(points * 2)
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(pts, color)


static func pips(ci: CanvasItem, x: float, y: float, value: int, max_value: int, filled: Color, empty: Color, size: float = 5.0, gap: float = 17.0, border: Color = Color("100d1c"), vertical: bool = false) -> void:
	for i in max_value:
		var c := Vector2(x + (0.0 if vertical else i * gap), y + (i * gap if vertical else 0.0))
		diamond(ci, c, size, size, filled if i < value else empty, border, 1.5)


static func key_cap(ci: CanvasItem, x: float, y: float, label: String, accent: Color, font_size: int = 14, height: float = 26.0) -> float:
	var w := maxf(height, text_w(GameData.FONT_UI, label, font_size) + 16.0)
	round_rect(ci, Rect2(x, y, w, height), Color("11162c"), 5, Color(accent, 0.85), 2)
	round_rect(ci, Rect2(x + 2, y + 2, w - 4, height - 5), Color("1b2242"), 4)
	var baseline := y + height * 0.5 + font_size * 0.36
	text_c(ci, GameData.FONT_UI, x + w * 0.5, baseline, label, font_size, GameData.COL_CREAM)
	return w


static func key_row(ci: CanvasItem, x: float, y: float, labels: Array, accent: Color, font_size: int = 14, height: float = 26.0) -> float:
	var cx := x
	for i in labels.size():
		if i > 0:
			cx += 4.0
		cx += key_cap(ci, cx, y, str(labels[i]), accent, font_size, height) + 3.0
	return cx - x - 3.0


static func vignette(ci: CanvasItem, rect: Rect2, strength: float = 0.65) -> void:
	var w := rect.size.x
	var h := rect.size.y
	var x := rect.position.x
	var y := rect.position.y
	gradient_v(ci, Rect2(x, y, w, 120.0), Color(0.02, 0.02, 0.06, strength), Color(0.02, 0.02, 0.06, 0.0))
	gradient_v(ci, Rect2(x, y + h - 170.0, w, 170.0), Color(0.02, 0.02, 0.06, 0.0), Color(0.02, 0.02, 0.06, strength))
	gradient_h(ci, Rect2(x, y, 150.0, h), Color(0.02, 0.02, 0.06, strength * 0.7), Color(0.02, 0.02, 0.06, 0.0))
	gradient_h(ci, Rect2(x + w - 150.0, y, 150.0, h), Color(0.02, 0.02, 0.06, 0.0), Color(0.02, 0.02, 0.06, strength * 0.7))


static func scanlines(ci: CanvasItem, rect: Rect2, spacing: float = 4.0, alpha: float = 0.045) -> void:
	var y := rect.position.y
	while y < rect.end.y:
		ci.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0, 0, 0, alpha), 1.0)
		y += spacing


# ----------------------------------------------------------------------------
# Shared "How to play" / move list overlay content.
# ----------------------------------------------------------------------------
static func draw_controls_overlay(ci: CanvasItem, active_chars: Array = [], footer: String = "ESC / RIGHT-CLICK — BACK") -> void:
	ci.draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.025, 0.06, 0.82))
	var px := 70.0
	var py := 38.0
	var pw := 1140.0
	var ph := 644.0
	round_rect(ci, Rect2(px + 5, py + 7, pw, ph), Color(0, 0, 0, 0.45), 18)
	round_rect(ci, Rect2(px, py, pw, ph), Color("10152d"), 18, Color(GameData.COL_GOLD, 0.75), 3)
	# Header
	gradient_h(ci, Rect2(px + 3, py + 3, pw - 6, 70), Color(0.35, 0.12, 0.08, 0.55), Color(0.08, 0.12, 0.28, 0.25))
	text_c(ci, GameData.FONT_DISPLAY, 640.0, py + 58.0, "HOW TO PLAY", 52, GameData.COL_GOLD, 6, GameData.COL_INK, 3)
	text_c(ci, GameData.FONT_UI, 640.0, py + 88.0, "FOUR ATTACKS. ONE SUPER. FIRST TO TWO ROUNDS TAKES THE MATCH.", 14, GameData.COL_CREAM)
	ci.draw_line(Vector2(px + 26, py + 104), Vector2(px + pw - 26, py + 104), Color(GameData.COL_CREAM, 0.18), 2.0)

	# --- Left: controls ---
	var lx := px + 28.0
	var card_w := 486.0
	_control_card(ci, Rect2(lx, py + 122, card_w, 146), "PLAYER 1", GameData.COL_ORANGE, "W A S D", ["F", "G", "C", "V"], "H")
	_control_card(ci, Rect2(lx, py + 280, card_w, 146), "PLAYER 2", GameData.COL_CYAN, "ARROW KEYS", ["J", "K", "N", "M"], "L")

	# Gamepad card
	round_rect(ci, Rect2(lx, py + 438, card_w, 132), Color("0b1024"), 10, Color(GameData.COL_CREAM, 0.18), 2)
	text(ci, GameData.FONT_UI, Vector2(lx + 16, py + 466), "GAMEPAD (BOTH PLAYERS)", 16, GameData.COL_GOLD)
	var gy := py + 480.0
	var gx := lx + 16.0
	gx += key_cap(ci, gx, gy, "STICK / D-PAD", GameData.COL_GOLD, 12, 24) + 5
	text(ci, GameData.FONT_UI, Vector2(gx, gy + 18), "MOVE", 13, GameData.COL_MUTED)
	gx += 54
	gx += key_cap(ci, gx, gy, "A", GameData.COL_GOLD, 12, 24) + 4
	text(ci, GameData.FONT_UI, Vector2(gx, gy + 18), "LP", 13, GameData.COL_MUTED)
	gx += 30
	gx += key_cap(ci, gx, gy, "B", GameData.COL_GOLD, 12, 24) + 4
	text(ci, GameData.FONT_UI, Vector2(gx, gy + 18), "HP", 13, GameData.COL_MUTED)
	gx += 32
	gx += key_cap(ci, gx, gy, "X", GameData.COL_GOLD, 12, 24) + 4
	text(ci, GameData.FONT_UI, Vector2(gx, gy + 18), "LK", 13, GameData.COL_MUTED)
	gx += 30
	gx += key_cap(ci, gx, gy, "Y", GameData.COL_GOLD, 12, 24) + 4
	text(ci, GameData.FONT_UI, Vector2(gx, gy + 18), "HK", 13, GameData.COL_MUTED)
	gx = lx + 16.0
	gy += 34.0
	gx += key_cap(ci, gx, gy, "RB", GameData.COL_GOLD, 12, 24) + 5
	text(ci, GameData.FONT_UI, Vector2(gx, gy + 18), "SUPER", 13, GameData.COL_MUTED)
	gx += 66
	gx += key_cap(ci, gx, gy, "START", GameData.COL_GOLD, 12, 24) + 5
	text(ci, GameData.FONT_UI, Vector2(gx, gy + 18), "PAUSE", 13, GameData.COL_MUTED)
	gx += 64
	text(ci, GameData.FONT_UI, Vector2(gx, gy + 18), "B / ESC = CANCEL", 12, GameData.COL_MUTED)
	text(ci, GameData.FONT_UI, Vector2(lx + 16, py + 556), "DOWN: CROUCH · UP: JUMP · HOLD BACK: BLOCK · DOUBLE-TAP L/R: DASH", 12, GameData.COL_MUTED)

	# --- Right: rules + moves ---
	var rx := lx + card_w + 22.0
	var rw := pw - (rx - px) - 26.0
	round_rect(ci, Rect2(rx, py + 122, rw, 208), Color("0b1024"), 10, Color(GameData.COL_CREAM, 0.18), 2)
	text(ci, GameData.FONT_UI, Vector2(rx + 16, py + 152), "COMBAT BASICS", 16, GameData.COL_GOLD)
	var rules := [
		"HOLD BACK to block. Hold DOWN-BACK to guard LOW attacks.",
		"LOW attacks beat standing block. JUMP-IN attacks beat crouch block.",
		"QCF = DOWN, DOWN-FORWARD, FORWARD.  DP = FORWARD, DOWN, DOWN-FORWARD.",
		"QCF + ATTACK = special projectile.  DP + ATTACK = rising anti-air.",
		"Hits fill the SUPER meter. Keep it full for an AURA boost (attack + defense), or press SUPER to spend it. Win 2 rounds!"
	]
	var ry := py + 172.0
	for r in rules:
		diamond(ci, Vector2(rx + 23, ry - 5), 4.5, 4.5, GameData.COL_ORANGE)
		var used := wrap_text(ci, GameData.FONT_UI, Vector2(rx + 37, ry), str(r), 13, GameData.COL_CREAM, rw - 56.0)
		ry += maxf(25.0, used + 4.0)

	# Moves panel
	var my := py + 344.0
	var mh := 226.0
	round_rect(ci, Rect2(rx, my, rw, mh), Color("0b1024"), 10, Color(GameData.COL_CREAM, 0.18), 2)
	if active_chars.is_empty():
		text(ci, GameData.FONT_UI, Vector2(rx + 16, my + 28), "SIGNATURE MOVES", 16, GameData.COL_GOLD)
		var row := 0
		for c in GameData.CHARACTERS:
			var cy := my + 44.0 + row * 43.0
			var col: Color = c["color"]
			round_rect(ci, Rect2(rx + 14, cy, rw - 28, 37), Color(col, 0.1), 6, Color(col, 0.55), 1)
			text(ci, GameData.FONT_UI, Vector2(rx + 24, cy + 24), str(c["name"]), 14, col)
			text(ci, GameData.FONT_UI, Vector2(rx + 112, cy + 24), "%s  ·  %s" % [str(c["special"]["name"]), str(c["dp"]["name"])], 12, GameData.COL_CREAM)
			text_r(ci, GameData.FONT_UI, rx + rw - 24, cy + 24, "SUPER: " + str(c["super"]["name"]), 12, GameData.COL_GOLD)
			row += 1
	else:
		text(ci, GameData.FONT_UI, Vector2(rx + 16, my + 28), "ACTIVE FIGHTERS — SPECIAL MOVES", 16, GameData.COL_GOLD)
		var r2 := 0
		for cid in active_chars:
			var c := GameData.get_char(str(cid))
			var cy := my + 44.0 + r2 * 88.0
			var col: Color = c["color"]
			round_rect(ci, Rect2(rx + 14, cy, rw - 28, 80), Color(col, 0.08), 6, Color(col, 0.5), 1)
			text(ci, GameData.FONT_UI, Vector2(rx + 24, cy + 24), "%s  —  %s" % [str(c["name"]), str(c["archetype"])], 14, col)
			text(ci, GameData.FONT_UI, Vector2(rx + 24, cy + 46), "%s  ·  QCF + ATTACK" % str(c["special"]["name"]), 13, GameData.COL_CREAM)
			text(ci, GameData.FONT_UI, Vector2(rx + 300, cy + 46), "%s  ·  DP + ATTACK" % str(c["dp"]["name"]), 13, GameData.COL_CREAM)
			text(ci, GameData.FONT_UI, Vector2(rx + 24, cy + 68), "SUPER: %s   —   press SUPER with a full meter" % str(c["super"]["name"]), 12, GameData.COL_GOLD)
			r2 += 1
		if active_chars.size() == 1:
			var note := "Also available from the pause menu. Practice the motion slowly: DOWN, DOWN-FORWARD, FORWARD, then ATTACK."
			wrap_text(ci, GameData.FONT_UI, Vector2(rx + 20, my + 140.0), note, 13, GameData.COL_MUTED, rw - 40.0)
	# Training practice room keys, in one strip under the cards and the moves panel.
	round_rect(ci, Rect2(lx, py + 574, pw - 56, 30), Color(0.16, 0.12, 0.08, 0.55), 6, Color(GameData.COL_GOLD, 0.45), 1.5)
	text_c(ci, GameData.FONT_UI, 640.0, py + 594, "TRAINING:  1-4 DUMMY MODE  ·  5 HITBOXES  ·  6 INPUT HISTORY  ·  R RESET  ·  ESC > TRAINING OPTIONS", 12, Color(GameData.COL_CREAM, 0.92))
	text_c(ci, GameData.FONT_UI, 640.0, py + ph - 22.0, footer, 13, GameData.COL_GOLD)


static func _control_card(ci: CanvasItem, rect: Rect2, who: String, accent: Color, move_label: String, attacks: Array, super_key: String) -> void:
	round_rect(ci, rect, Color("0b1024"), 10, Color(accent, 0.6), 2)
	slanted_rect(ci, Rect2(rect.position.x + 8, rect.position.y + 8, 130, 28), Color(accent, 0.9), 6)
	text_c(ci, GameData.FONT_UI, rect.position.x + 73, rect.position.y + 28, who, 15, GameData.COL_INK)
	var x0 := rect.position.x + 16.0
	var y0 := rect.position.y + 48.0
	text(ci, GameData.FONT_UI, Vector2(x0, y0 + 19), "MOVE", 13, GameData.COL_MUTED)
	var mx := x0 + 58.0
	for m in str(move_label).split(" "):
		mx += key_cap(ci, mx, y0, m, accent, 14, 26) + 4.0
	text(ci, GameData.FONT_UI, Vector2(x0, y0 + 56), "ATTACKS", 13, GameData.COL_MUTED)
	var ax := x0 + 82.0
	var labels := ["LP", "HP", "LK", "HK"]
	for i in attacks.size():
		ax += key_cap(ci, ax, y0 + 35.0, str(attacks[i]), accent, 14, 26) + 5.0
		text(ci, GameData.FONT_UI, Vector2(ax, y0 + 54.0), labels[i], 12, GameData.COL_CREAM)
		ax += text_w(GameData.FONT_UI, labels[i], 12) + 12.0
	text(ci, GameData.FONT_UI, Vector2(x0, y0 + 93), "SUPER", 13, GameData.COL_MUTED)
	key_cap(ci, x0 + 58.0, y0 + 74.0, super_key, GameData.COL_GOLD, 14, 26)
	text(ci, GameData.FONT_UI, Vector2(x0 + 104.0, y0 + 93), "full bar = AURA boost · press to spend", 12, GameData.COL_MUTED)

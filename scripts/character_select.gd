extends Control
## Character select: 2x2 portrait cards, dual cursors, arcade CPU roulette, versus stage pick.

const CARD_X := 54.0
const CARD_Y := 134.0
const CARD_W := 264.0
const CARD_H := 236.0
const CARD_GAP_X := 12.0
const CARD_GAP_Y := 12.0
const PANEL_X := 620.0
const PANEL_Y := 134.0
const PANEL_W := 606.0
const PANEL_H := 484.0
const HEADERS := {
	"arcade": ["NEON RIVALS  ·  ARCADE MODE", "ARCADE LADDER  ·  %s  ·  3 BOUTS"],
	"versus": ["NEON RIVALS  ·  VERSUS MODE", "VERSUS  ·  LOCAL 2 PLAYERS"],
	"versus_cpu": ["NEON RIVALS  ·  VERSUS CPU", "VERSUS CPU  ·  %s"],
	"training": ["NEON RIVALS  ·  TRAINING MODE", "TRAINING  ·  PRACTICE ROOM"],
	"survival": ["NEON RIVALS  ·  SURVIVAL MODE", "SURVIVAL  ·  ENDLESS GAUNTLET"],
	"time_attack": ["NEON RIVALS  ·  TIME ATTACK", "TIME ATTACK  ·  THREE RIVALS  ·  ONE ROUND EACH"],
}
const PICK_HINTS := {
	"arcade": "WASD / ARROWS: MOVE  ·  F / ENTER / CLICK: LOCK IN  ·  ESC: BACK",
	"versus": "P1: WASD + F   ·   P2: ARROWS + J   ·   G / K: UNLOCK",
	"training": "WASD / ARROWS: MOVE  ·  F / ENTER / CLICK: CHOOSE ARENA  ·  ESC: BACK",
	"survival": "WASD / ARROWS: MOVE  ·  F / ENTER / CLICK: START SURVIVAL  ·  ESC: BACK",
	"time_attack": "WASD / ARROWS: MOVE  ·  F / ENTER / CLICK: START TIME ATTACK  ·  ESC: BACK",
}

var mode: String = "arcade"
var phase: String = "pick"  # pick / roulette / roulette_hold / stage
var phase_time: float = 0.0
var t: float = 0.0
var leaving: bool = false
var frame: int = 0

var roster: Array = []
var portraits: Dictionary = {}
var backgrounds: Array = []
var bg: Texture2D = null
var motes: Array = []

var p1_cursor: int = 0
var p2_cursor: int = 1
var display_owner: int = 0
var display_idx: int = -1
var p1_locked: bool = false
var p2_locked: bool = false
var stage_cursor: int = 0

var preview: FighterVisual = null
var p1_pad: int = -1
var p2_pad: int = -1
var pad_stick: Array = [0, 0]
var roulette_order: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	roster = GameData.CHARACTERS
	mode = str(GameState.mode)
	if mode not in GameState.MODES:
		mode = "arcade"
	for c in roster:
		var cid := str((c as Dictionary).get("id", ""))
		var pp := str((c as Dictionary).get("portrait", ""))
		if pp != "" and ResourceLoader.exists(pp):
			portraits[cid] = load(pp)
	for s in GameData.STAGES:
		var bp := str((s as Dictionary).get("background", ""))
		backgrounds.append(load(bp) if (bp != "" and ResourceLoader.exists(bp)) else null)
	if backgrounds.size() > 0:
		bg = backgrounds[0]
	p1_cursor = GameData.get_char_index(GameState.p1_char)
	p2_cursor = GameData.get_char_index(GameState.p2_char)
	if p2_cursor == p1_cursor:
		p2_cursor = (p1_cursor + 1) % roster.size()
	stage_cursor = posmod(GameState.stage_index, GameData.STAGES.size())
	display_owner = 0
	p1_locked = false
	p2_locked = false
	phase = "pick"
	phase_time = 0.0
	_init_motes()
	_refresh_pads()
	_update_preview(true)
	AudioDirector.play_music("select", true, 0.3)


func _init_motes() -> void:
	motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99173
	for i in 26:
		motes.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(0.0, 720.0),
			"vx": rng.randf_range(-9.0, 9.0),
			"vy": rng.randf_range(-20.0, -4.0),
			"ph": rng.randf_range(0.0, TAU),
			"sz": rng.randf_range(1.2, 2.8),
			"kind": i % 3,
		})


func _refresh_pads() -> void:
	var pads: Array = Input.get_connected_joypads()
	pads.sort()
	p1_pad = int(pads[0]) if pads.size() >= 1 else -1
	p2_pad = int(pads[1]) if (mode == "versus" and pads.size() >= 2) else -1


func _cpu_versus() -> bool:
	return mode == "versus_cpu"


func _cpu_preview_id() -> String:
	# First CPU rival for the solo modes shown on the second chip before the fight.
	var cid := str((roster[p1_cursor] as Dictionary).get("id", "kaito"))
	if mode == "survival":
		return GameState.survival_rival_for(cid, 0)
	if mode == "time_attack":
		var lad: Array = GameState.build_ladder(cid)
		if lad.size() > 0:
			return str(lad[0])
	return cid


func _process(delta: float) -> void:
	if leaving:
		return
	var dt: float = minf(delta, 0.05)
	t += dt
	frame += 1
	if frame % 30 == 0:
		_refresh_pads()
	_poll_stick()
	for m in motes:
		m["x"] = float(m.x) + (float(m.vx) + sin(t * 1.2 + float(m.ph)) * 10.0) * dt
		m["y"] = float(m.y) + float(m.vy) * dt
		if float(m.y) < -12.0:
			m["y"] = 730.0
			m["x"] = fposmod(float(m.x) + 307.0, 1260.0) + 10.0
		if float(m.x) < -20.0:
			m["x"] = 1300.0
		elif float(m.x) > 1300.0:
			m["x"] = -20.0
	match phase:
		"pick":
			pass
		"roulette":
			phase_time += dt
			var order: Array = roulette_order
			if order.size() > 0:
				var cyc: int = int(phase_time / 0.085) % order.size()
				var ci := GameData.get_char_index(str(order[cyc]))
				if ci != p2_cursor:
					p2_cursor = ci
					AudioDirector.sfx("select_tick", 1.0 + 0.05 * float(cyc), -8.0)
			if phase_time >= 0.88:
				phase = "roulette_hold"
				phase_time = 0.0
				if order.size() > 0:
					p2_cursor = GameData.get_char_index(str(order[0]))
				p2_locked = true
				AudioDirector.sfx("ui_confirm", 1.0, -2.0)
		"roulette_hold":
			phase_time += dt
			if phase_time >= 0.42:
				_go_battle()
		"stage":
			pass
	_update_preview()
	queue_redraw()


func _poll_stick() -> void:
	for owner_idx in 2:
		var pad := p1_pad if owner_idx == 0 else p2_pad
		if pad == -1:
			pad_stick[owner_idx] = 0
			continue
		var ax := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y)
		var d := 0
		if absf(ax) > 0.55 or absf(ay) > 0.55:
			if absf(ax) >= absf(ay):
				d = 1 if ax < 0.0 else 2
			else:
				d = 3 if ay < 0.0 else 4
		if d != 0 and d != int(pad_stick[owner_idx]):
			var dx := -1 if d == 1 else (1 if d == 2 else 0)
			var dy := -1 if d == 3 else (1 if d == 4 else 0)
			if phase == "pick":
				if owner_idx == 0 and (not p1_locked or (_cpu_versus() and not p2_locked)):
					_move_cursor(0, dx, dy)
				elif owner_idx == 1 and mode == "versus" and not p2_locked:
					_move_cursor(1, dx, dy)
			elif phase == "stage" and dx != 0:
				_move_stage(dx)
		pad_stick[owner_idx] = d


func _update_preview(force: bool = false) -> void:
	var want_owner := 0
	if mode == "versus" and phase == "pick":
		want_owner = display_owner
	elif _cpu_versus() and phase == "pick":
		want_owner = 1 if (p1_locked and not p2_locked) else 0
	var idx: int = p1_cursor if want_owner == 0 else p2_cursor
	if idx == display_idx and not force:
		if preview != null and is_instance_valid(preview):
			preview.visible = phase in ["pick", "roulette", "roulette_hold"]
		return
	display_idx = idx
	if preview != null and is_instance_valid(preview):
		preview.queue_free()
		preview = null
	if idx < 0 or idx >= roster.size():
		return
	var c: Dictionary = roster[idx]
	preview = FighterVisual.new()
	preview.name = "FighterPreview"
	preview.setup(str(c.get("id", "kaito")), false)
	preview.auto_advance = true
	preview.z_index = 5
	add_child(preview)
	var hs: float = float(c.get("height_scale", 1.0))
	preview.position = Vector2(1104.0, 606.0)
	preview.scale = Vector2(-0.92 * hs, 0.92 * hs)
	preview.play("idle", 999.0)
	preview.visible = phase in ["pick", "roulette", "roulette_hold"]


func _card_rect(i: int) -> Rect2:
	var row := 0 if i < 2 else 1
	var col := i - row * 2
	return Rect2(CARD_X + float(col) * (CARD_W + CARD_GAP_X), CARD_Y + float(row) * (CARD_H + CARD_GAP_Y), CARD_W, CARD_H)


func _card_at(pos: Vector2) -> int:
	for i in roster.size():
		if _card_rect(i).has_point(pos):
			return i
	return -1


func _stage_rect(i: int) -> Rect2:
	return Rect2(160.0 + float(i) * 330.0, 252.0, 300.0, 304.0)


func _stage_at(pos: Vector2) -> int:
	for i in GameData.STAGES.size():
		if _stage_rect(i).has_point(pos):
			return i
	return -1


func _key_is(event: InputEventKey, kc: int) -> bool:
	# Match the physical key position (US layout) only. Matching the key label as well
	# would let two physical keys trigger one action on AZERTY (for example Q and A).
	var phys := int(event.physical_keycode)
	if phys != 0:
		return phys == kc
	# Synthetic events without a physical key fall back to the label.
	return int(event.keycode) == kc


# ----------------------------------------------------------------------------
# Selection logic
# ----------------------------------------------------------------------------
func _move_cursor(player: int, dx: int, dy: int) -> void:
	if phase != "pick":
		return
	if player == 0 or _cpu_versus():
		# In Versus CPU one player picks both sides: first P1, then the CPU rival.
		if _cpu_versus() and p1_locked:
			if p2_locked:
				return
			var row2 := 0 if p2_cursor < 2 else 1
			var col2 := p2_cursor - row2 * 2
			col2 = posmod(col2 + dx, 2)
			row2 = posmod(row2 + dy, 2)
			p2_cursor = row2 * 2 + col2
			display_owner = 1
			AudioDirector.sfx("select_tick", 1.0, -4.0)
			return
		if p1_locked:
			return
		var row := 0 if p1_cursor < 2 else 1
		var col := p1_cursor - row * 2
		col = posmod(col + dx, 2)
		row = posmod(row + dy, 2)
		p1_cursor = row * 2 + col
		display_owner = 0
		AudioDirector.sfx("select_tick", 1.0, -4.0)
		return
	if mode != "versus" or p2_locked:
		return
	var row_b := 0 if p2_cursor < 2 else 1
	var col_b := p2_cursor - row_b * 2
	col_b = posmod(col_b + dx, 2)
	row_b = posmod(row_b + dy, 2)
	p2_cursor = row_b * 2 + col_b
	display_owner = 1
	AudioDirector.sfx("select_tick", 1.07, -4.0)


func _lock(player: int) -> void:
	if phase != "pick":
		return
	if _cpu_versus():
		# One player picks both sides: first P1, then the CPU rival, then the stage.
		if player != 0:
			return
		if not p1_locked:
			p1_locked = true
			AudioDirector.sfx("ui_confirm", 1.0, -2.0)
		elif not p2_locked:
			p2_locked = true
			AudioDirector.sfx("ui_confirm", 1.0, -2.0)
			_enter_stage()
		return
	if player == 0:
		if p1_locked:
			return
		p1_locked = true
	elif player == 1:
		if mode != "versus" or p2_locked:
			return
		p2_locked = true
	else:
		return
	AudioDirector.sfx("ui_confirm", 1.0, -2.0)
	if mode == "versus":
		if p1_locked and p2_locked:
			_enter_stage()
		return
	var cid := str((roster[p1_cursor] as Dictionary).get("id", "kaito"))
	if mode == "arcade":
		GameState.start_arcade(cid)
		roulette_order = GameState.arcade_ladder.duplicate()
		phase = "roulette"
		phase_time = 0.0
		display_owner = 0
		p2_locked = false
		AudioDirector.sfx("round_start", 0.9, -5.0)
		return
	match mode:
		"training":
			_enter_stage()
			return
		"survival":
			GameState.start_survival(cid)
		"time_attack":
			GameState.start_time_attack(cid)
	_go_battle()


func _unlock(player: int) -> void:
	if phase != "pick":
		return
	if player == 0:
		if p1_locked and not (mode == "versus" and p2_locked):
			p1_locked = false
			AudioDirector.sfx("ui_back", 1.0, -4.0)
	elif player == 1:
		if p2_locked and mode == "versus":
			p2_locked = false
			AudioDirector.sfx("ui_back", 1.0, -4.0)


func _enter_stage() -> void:
	phase = "stage"
	phase_time = 0.0
	if preview != null and is_instance_valid(preview):
		preview.visible = false
	AudioDirector.sfx("round_start", 1.0, -4.0)


func _back_from_stage() -> void:
	if phase != "stage":
		return
	phase = "pick"
	p1_locked = false
	p2_locked = false
	display_owner = 0
	AudioDirector.sfx("ui_back", 1.0, -4.0)
	if preview != null and is_instance_valid(preview):
		preview.visible = true


func _move_stage(dir: int) -> void:
	if phase != "stage":
		return
	stage_cursor = posmod(stage_cursor + dir, GameData.STAGES.size())
	AudioDirector.sfx("select_tick", 1.0, -4.0)


func _confirm_stage() -> void:
	if phase != "stage":
		return
	var p1_id := str((roster[p1_cursor] as Dictionary).get("id", "kaito"))
	var p2_id := str((roster[p2_cursor] as Dictionary).get("id", "volt"))
	AudioDirector.sfx("ui_confirm", 0.95, 0.0)
	if mode == "training":
		GameState.start_training(p1_id, stage_cursor)
	elif _cpu_versus():
		GameState.start_versus_cpu(p1_id, p2_id, stage_cursor)
	else:
		GameState.start_versus(p1_id, p2_id, stage_cursor)
	_go_battle()


func _go_battle() -> void:
	if leaving:
		return
	leaving = true
	GameState.goto_scene("res://scenes/battle.tscn")


func _go_menu() -> void:
	if leaving:
		return
	leaving = true
	AudioDirector.sfx("ui_back", 1.0, -4.0)
	GameState.goto_scene("res://scenes/main_menu.tscn")


func _escape() -> void:
	if phase == "stage":
		_back_from_stage()
	elif mode in ["versus", "versus_cpu"] and (p1_locked or p2_locked):
		p1_locked = false
		p2_locked = false
		AudioDirector.sfx("ui_back", 1.0, -4.0)
	else:
		_go_menu()


func _mouse_target() -> int:
	# Pick cursor the mouse controls, or -1 when both sides are locked.
	if _cpu_versus() and p1_locked:
		return -1 if p2_locked else 1
	return -1 if p1_locked else 0


func _mouse_card(ci: int) -> bool:
	# Moves the mouse-controlled cursor to card ci. Returns true when it was already there.
	var who := _mouse_target()
	if who < 0:
		return false
	if who == 0 and ci != p1_cursor:
		p1_cursor = ci
		display_owner = 0
	elif who == 1 and ci != p2_cursor:
		p2_cursor = ci
		display_owner = 1
	else:
		return true
	AudioDirector.sfx("select_tick", 1.0, -6.0)
	return false


func _unhandled_input(event: InputEvent) -> void:
	if leaving:
		return
	if event is InputEventKey and not event.pressed:
		return
	if phase == "roulette" or phase == "roulette_hold":
		return
	if phase == "stage":
		_stage_input(event)
		return
	if event is InputEventMouseMotion:
		var ci := _card_at(event.position)
		if ci >= 0:
			_mouse_card(ci)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var ci2 := _card_at(event.position)
			if ci2 >= 0 and _mouse_card(ci2):
				_lock(0)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_escape()
		return
	if event is InputEventKey and event.pressed:
		var is_nav := _key_is(event, KEY_W) or _key_is(event, KEY_A) or _key_is(event, KEY_S) or _key_is(event, KEY_D) \
			or _key_is(event, KEY_UP) or _key_is(event, KEY_DOWN) or _key_is(event, KEY_LEFT) or _key_is(event, KEY_RIGHT)
		if event.echo and not is_nav:
			return
		# P1 movement: WASD (plus arrows in arcade mode).
		var p1_left := _key_is(event, KEY_A) or (mode != "versus" and _key_is(event, KEY_LEFT))
		var p1_right := _key_is(event, KEY_D) or (mode != "versus" and _key_is(event, KEY_RIGHT))
		var p1_up := _key_is(event, KEY_W) or (mode != "versus" and _key_is(event, KEY_UP))
		var p1_down := _key_is(event, KEY_S) or (mode != "versus" and _key_is(event, KEY_DOWN))
		if p1_left or p1_right or p1_up or p1_down:
			var dx := -1 if p1_left else (1 if p1_right else 0)
			var dy := -1 if p1_up else (1 if p1_down else 0)
			_move_cursor(0, dx, dy)
			return
		if _key_is(event, KEY_F) or _key_is(event, KEY_ENTER) or _key_is(event, KEY_KP_ENTER) or _key_is(event, KEY_SPACE):
			if not event.echo:
				_lock(0)
			return
		if _key_is(event, KEY_G):
			if not event.echo:
				_unlock(0)
			return
		if _key_is(event, KEY_ESCAPE) or _key_is(event, KEY_BACKSPACE):
			if not event.echo:
				_escape()
			return
		# P2 movement: arrow keys, J lock, K unlock (versus only).
		if mode == "versus":
			if _key_is(event, KEY_LEFT) or _key_is(event, KEY_RIGHT) or _key_is(event, KEY_UP) or _key_is(event, KEY_DOWN):
				var dx2 := -1 if _key_is(event, KEY_LEFT) else (1 if _key_is(event, KEY_RIGHT) else 0)
				var dy2 := -1 if _key_is(event, KEY_UP) else (1 if _key_is(event, KEY_DOWN) else 0)
				_move_cursor(1, dx2, dy2)
				return
			if _key_is(event, KEY_J):
				if not event.echo:
					_lock(1)
				return
			if _key_is(event, KEY_K):
				if not event.echo:
					_unlock(1)
				return
	elif event is InputEventJoypadButton and event.pressed:
		var dev: int = event.device
		var btn: int = event.button_index
		if dev == p1_pad and p1_pad != -1:
			match btn:
				JOY_BUTTON_DPAD_LEFT:
					_move_cursor(0, -1, 0)
				JOY_BUTTON_DPAD_RIGHT:
					_move_cursor(0, 1, 0)
				JOY_BUTTON_DPAD_UP:
					_move_cursor(0, 0, -1)
				JOY_BUTTON_DPAD_DOWN:
					_move_cursor(0, 0, 1)
				JOY_BUTTON_A, JOY_BUTTON_START:
					_lock(0)
				JOY_BUTTON_B:
					if p1_locked and mode == "versus" and not p2_locked:
						_unlock(0)
					else:
						_escape()
		elif mode == "versus" and dev == p2_pad and p2_pad != -1:
			match btn:
				JOY_BUTTON_DPAD_LEFT:
					_move_cursor(1, -1, 0)
				JOY_BUTTON_DPAD_RIGHT:
					_move_cursor(1, 1, 0)
				JOY_BUTTON_DPAD_UP:
					_move_cursor(1, 0, -1)
				JOY_BUTTON_DPAD_DOWN:
					_move_cursor(1, 0, 1)
				JOY_BUTTON_A, JOY_BUTTON_START:
					_lock(1)
				JOY_BUTTON_B:
					_unlock(1)


func _stage_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.echo:
			return
		if _key_is(event, KEY_LEFT) or _key_is(event, KEY_A):
			_move_stage(-1)
		elif _key_is(event, KEY_RIGHT) or _key_is(event, KEY_D):
			_move_stage(1)
		elif _key_is(event, KEY_ENTER) or _key_is(event, KEY_KP_ENTER) or _key_is(event, KEY_F) or _key_is(event, KEY_J) or _key_is(event, KEY_SPACE):
			_confirm_stage()
		elif _key_is(event, KEY_ESCAPE) or _key_is(event, KEY_BACKSPACE):
			_back_from_stage()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT:
				_move_stage(-1)
			JOY_BUTTON_DPAD_RIGHT:
				_move_stage(1)
			JOY_BUTTON_A, JOY_BUTTON_START:
				_confirm_stage()
			JOY_BUTTON_B:
				_back_from_stage()
	elif event is InputEventMouseMotion:
		var si := _stage_at(event.position)
		if si >= 0 and si != stage_cursor:
			stage_cursor = si
			AudioDirector.sfx("select_tick", 1.0, -6.0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var si2 := _stage_at(event.position)
			if si2 >= 0:
				if si2 != stage_cursor:
					stage_cursor = si2
					AudioDirector.sfx("select_tick", 1.0, -6.0)
				else:
					_confirm_stage()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_back_from_stage()


# ----------------------------------------------------------------------------
# Drawing
# ----------------------------------------------------------------------------
func _draw() -> void:
	# Dimmed harbor artwork for atmosphere.
	if bg != null:
		draw_texture_rect(bg, Rect2(-14, -12, 1308, 744), false)
	draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.03, 0.04, 0.1, 0.8))
	UIKit.gradient_v(self, Rect2(0, 0, GameData.VIEW_W, 150), Color(0.02, 0.025, 0.07, 0.92), Color(0.02, 0.025, 0.07, 0.0))
	UIKit.gradient_v(self, Rect2(0, 600, GameData.VIEW_W, 120), Color(0.02, 0.025, 0.07, 0.0), Color(0.02, 0.025, 0.07, 0.92))
	# Diagonal neon stripes in the backdrop.
	for i in 6:
		UIKit.slanted_rect(self, Rect2(-80.0 + float(i) * 250.0, 108.0 + float(i % 2) * 430.0, 120.0, 190.0), Color(GameData.COL_CYAN if i % 2 == 0 else GameData.COL_ORANGE, 0.035), 24.0)
	# Drifting motes.
	for m in motes:
		var cols := [Color(1.0, 0.7, 0.3), Color(0.4, 0.9, 1.0), Color(1.0, 0.45, 0.75)]
		var col: Color = cols[int(m.kind) % 3]
		var a: float = 0.22 + 0.3 * sin(t * 2.0 + float(m.ph))
		var pos := Vector2(float(m.x), float(m.y))
		draw_circle(pos, float(m.sz) * 2.6, Color(col, 0.1 * a), true, -1.0, true)
		draw_circle(pos, float(m.sz), Color(col, 0.8 * a), true, -1.0, true)

	_draw_header()
	# Cards.
	for i in roster.size():
		_draw_card(i)
	_draw_detail()
	if phase != "stage":
		_draw_footer()
	UIKit.scanlines(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 4.0, 0.03)
	if phase == "stage":
		_draw_stage_overlay()


func _training_dummy_idx() -> int:
	var cid := str((roster[p1_cursor] as Dictionary).get("id", "kaito"))
	return clampi(GameData.get_char_index(GameState.training_dummy_for(cid)), 0, roster.size() - 1)


func _draw_header() -> void:
	UIKit.slanted_rect(self, Rect2(46.0, 22.0, 30.0, 6.0), Color("ff8a1f"), 3.0)
	var hdr: Array = HEADERS.get(mode, HEADERS["arcade"])
	var left_txt := str(hdr[0])
	var right_txt := str(hdr[1])
	if mode == "arcade":
		right_txt = right_txt % GameState.difficulty_label(GameState.arcade_difficulty)
	elif mode == "versus_cpu":
		right_txt = right_txt % GameState.difficulty_label(GameState.versus_cpu_difficulty)
	UIKit.text(self, GameData.FONT_UI, Vector2(86.0, 33.0), left_txt, 14, Color(GameData.COL_GOLD, 0.95), 4, GameData.COL_INK)
	UIKit.text_r(self, GameData.FONT_UI, 1234.0, 33.0, right_txt, 14, Color(GameData.COL_CREAM, 0.8), 4, GameData.COL_INK)
	# Title.
	UIKit.text_c(self, GameData.FONT_DISPLAY, 646.0, 99.0, "CHOOSE YOUR FIGHTER", 60, Color(0.03, 0.02, 0.07, 0.75), 10, Color(0.03, 0.02, 0.07, 0.75))
	UIKit.text_c(self, GameData.FONT_DISPLAY, 640.0, 94.0, "CHOOSE YOUR FIGHTER", 60, Color("ffd23f"), 10, GameData.COL_INK, 3)
	# Accent slashes flanking the title.
	UIKit.slanted_rect(self, Rect2(188.0, 86.0, 40.0, 8.0), Color("ff8a1f"), 5.0)
	UIKit.slanted_rect(self, Rect2(236.0, 86.0, 16.0, 8.0), Color("4de8f0"), 4.0)
	UIKit.slanted_rect(self, Rect2(1052.0, 86.0, 40.0, 8.0), Color("ff8a1f"), 5.0)
	UIKit.slanted_rect(self, Rect2(1028.0, 86.0, 16.0, 8.0), Color("4de8f0"), 4.0)


func _draw_card(i: int) -> void:
	var c: Dictionary = roster[i]
	var ccol: Color = c.get("color", Color("ffd23f"))
	var rect := _card_rect(i)
	var rp := rect.position
	var re := rect.end
	var p1_here := i == p1_cursor
	var p2_here := i == p2_cursor and mode == "versus"
	var cpu_here := i == p2_cursor and ((mode == "arcade" and phase in ["roulette", "roulette_hold"]) or (_cpu_versus() and (p1_locked or p2_locked)))
	var active_here := (p1_here and not p1_locked) or (p2_here and not p2_locked) or cpu_here
	# Shadow, card fill, portrait.
	UIKit.round_rect(self, Rect2(rp.x + 3.0, rp.y + 5.0, CARD_W, CARD_H), Color(0, 0, 0, 0.46), 10)
	UIKit.round_rect(self, rect, Color("0b1024"), 10)
	var cid := str(c.get("id", ""))
	var tex: Texture2D = portraits.get(cid)
	if tex != null:
		draw_texture_rect_region(tex, Rect2(rp.x, rp.y, CARD_W, CARD_H), Rect2(0.0, 40.0, 768.0, 688.0), Color(1, 1, 1, 1))
	UIKit.gradient_v(self, Rect2(rp.x, re.y - 96.0, CARD_W, 96.0), Color(0.02, 0.025, 0.06, 0.0), Color(0.02, 0.025, 0.06, 0.94))
	if not active_here:
		draw_rect(Rect2(rp.x + 4.0, rp.y + 4.0, CARD_W - 8.0, CARD_H - 8.0), Color(0.03, 0.04, 0.1, 0.32))
	# Archetype pill.
	var arch := str(c.get("archetype", ""))
	var aw := UIKit.text_w(GameData.FONT_UI, arch, 12)
	UIKit.slanted_rect(self, Rect2(rp.x + 9.0, rp.y + 9.0, aw + 20.0, 23.0), Color(0.04, 0.05, 0.11, 0.86), 5.0)
	UIKit.text(self, GameData.FONT_UI, Vector2(rp.x + 19.0, rp.y + 25.0), arch, 12, ccol.lightened(0.2))
	# Name.
	UIKit.text(self, GameData.FONT_DISPLAY, Vector2(rp.x + 12.0, re.y - 14.0), str(c.get("name", "")), 40, ccol.lightened(0.24), 6, GameData.COL_INK, 2)

	# Cursor borders.
	var p1_ready := p1_here and p1_locked
	if active_here or p1_ready or (p2_here and p2_locked and mode == "versus"):
		var pulse: float = 0.5 + 0.5 * sin(t * 6.0)
		var glow_a: float = 0.18 + 0.16 * pulse
		if p2_here or cpu_here:
			var c2 := Color("4de8f0") if p2_here else Color("ff5e7a")
			UIKit.round_rect(self, Rect2(rp.x - 5.0, rp.y - 5.0, CARD_W + 10.0, CARD_H + 10.0), Color(0, 0, 0, 0), 13, Color(c2, glow_a), 10)
		if p1_here:
			UIKit.round_rect(self, Rect2(rp.x - 5.0, rp.y - 5.0, CARD_W + 10.0, CARD_H + 10.0), Color(0, 0, 0, 0), 13, Color(1.0, 0.72, 0.2, glow_a), 10)
		if cpu_here:
			UIKit.round_rect(self, Rect2(rp.x - 2.0, rp.y - 2.0, CARD_W + 4.0, CARD_H + 4.0), Color(0, 0, 0, 0), 11, Color("ff5e7a"), 4)
		elif p1_here and p2_here:
			UIKit.round_rect(self, Rect2(rp.x - 5.0, rp.y - 5.0, CARD_W + 10.0, CARD_H + 10.0), Color(0, 0, 0, 0), 13, Color("4de8f0"), 3)
			UIKit.round_rect(self, Rect2(rp.x - 1.0, rp.y - 1.0, CARD_W + 2.0, CARD_H + 2.0), Color(0, 0, 0, 0), 11, Color("ffc247"), 4)
		elif p1_here:
			UIKit.round_rect(self, Rect2(rp.x - 2.0, rp.y - 2.0, CARD_W + 4.0, CARD_H + 4.0), Color(0, 0, 0, 0), 11, Color("ffc247"), 4)
		elif p2_here:
			UIKit.round_rect(self, Rect2(rp.x - 2.0, rp.y - 2.0, CARD_W + 4.0, CARD_H + 4.0), Color(0, 0, 0, 0), 11, Color("4de8f0"), 4)
	else:
		UIKit.round_rect(self, rect, Color(0, 0, 0, 0), 10, Color(1, 1, 1, 0.16), 2)

	# Cursor badges (top-right).
	var badges: Array = []
	if p1_here:
		badges.append(["P1 READY" if p1_locked else "P1", Color("ffc247")])
	if p2_here:
		badges.append(["P2 READY" if p2_locked else "P2", Color("4de8f0")])
	if cpu_here:
		badges.append(["RIVAL" if phase == "roulette_hold" else "CPU", Color("ff5e7a")])
	if mode == "training" and i == _training_dummy_idx():
		badges.append(["DUMMY", Color("9fb0e6")])
	var bx := re.x - 10.0
	for b in badges:
		var btxt := str(b[0])
		var bcol: Color = b[1]
		var bw := UIKit.text_w(GameData.FONT_UI, btxt, 13) + 20.0
		bx -= bw
		UIKit.slanted_rect(self, Rect2(bx, rp.y + 9.0, bw, 25.0), bcol, 5.0)
		UIKit.text_c(self, GameData.FONT_UI, bx + bw * 0.5, rp.y + 26.5, btxt, 13, Color("140f20"))
		bx -= 6.0


func _detail_cursor_index() -> int:
	if mode == "versus" and display_owner == 1:
		return p2_cursor
	if _cpu_versus() and p1_locked:
		return p2_cursor
	return p1_cursor


func _draw_detail() -> void:
	var idx: int = _detail_cursor_index()
	if idx < 0 or idx >= roster.size():
		return
	var c: Dictionary = roster[idx]
	var ccol: Color = c.get("color", Color("ffd23f"))
	var px := PANEL_X
	var py := PANEL_Y
	var pw := PANEL_W
	var ph := PANEL_H
	UIKit.round_rect(self, Rect2(px + 4.0, py + 6.0, pw, ph), Color(0, 0, 0, 0.45), 16)
	UIKit.round_rect(self, Rect2(px, py, pw, ph), Color("0d1228"), 16, Color(ccol, 0.85), 3)
	UIKit.gradient_h(self, Rect2(px + 3.0, py + 3.0, pw - 6.0, 112.0), Color(ccol.r * 0.28, ccol.g * 0.28, ccol.b * 0.28, 0.55 + 0.1 * float(idx % 2)), Color(0.05, 0.07, 0.18, 0.0))
	var lx := px + 24.0
	# Name, title, country, archetype.
	UIKit.text(self, GameData.FONT_DISPLAY, Vector2(lx - 2.0, py + 62.0), str(c.get("name", "")), 60, ccol.lightened(0.24), 7, GameData.COL_INK, 2)
	UIKit.text(self, GameData.FONT_UI, Vector2(lx, py + 90.0), "%s  ·  %s  ·  %s" % [str(c.get("title", "")), str(c.get("country", "")), str(c.get("archetype", ""))], 14, Color(GameData.COL_CREAM, 0.92), 4, GameData.COL_INK)
	draw_line(Vector2(lx, py + 105.0), Vector2(px + pw - 22.0, py + 105.0), Color(ccol, 0.45), 2.0, true)

	# Stats.
	var stats: Array = c.get("stats", [3, 3, 3, 3])
	for s in 4:
		var sy: float = py + 127.0 + float(s) * 25.0
		UIKit.text(self, GameData.FONT_UI, Vector2(lx, sy), str(GameData.STAT_LABELS[s]), 13, Color(GameData.COL_MUTED, 0.96))
		var val := int(stats[s])
		for k in 5:
			var filled := k < val
			UIKit.diamond(self, Vector2(lx + 108.0 + float(k) * 23.0, sy - 5.0), 8.0, 8.0, ccol.lightened(0.12) if filled else Color("221a34"), Color("0c0a16"), 2.0)

	# Bio.
	UIKit.wrap_text(self, GameData.FONT_UI, Vector2(lx, py + 242.0), str(c.get("bio", "")), 13, Color(GameData.COL_CREAM, 0.86), 288.0, 1.4)

	# Signature moves.
	draw_line(Vector2(lx, py + 308.0), Vector2(lx + 292.0, py + 308.0), Color(1, 1, 1, 0.12), 1.5)
	var moves := [
		["QCF+ATK", str((c.get("special", {}) as Dictionary).get("name", ""))],
		["DP+ATK", str((c.get("dp", {}) as Dictionary).get("name", ""))],
		["SUPER", str((c.get("super", {}) as Dictionary).get("name", ""))],
	]
	for m in 3:
		var my: float = py + 332.0 + float(m) * 33.0
		UIKit.round_rect(self, Rect2(lx, my - 16.0, 66.0, 22.0), Color(ccol, 0.18), 5, Color(ccol, 0.6), 1.5)
		UIKit.text_c(self, GameData.FONT_UI, lx + 33.0, my, str(moves[m][0]), 10, ccol.lightened(0.25))
		var mname := str(moves[m][1])
		var msize := 14
		while msize > 10 and UIKit.text_w(GameData.FONT_UI, mname, msize) > 202.0:
			msize -= 1
		UIKit.text(self, GameData.FONT_UI, Vector2(lx + 78.0, my), mname, msize, GameData.COL_CREAM)

	# Pedestal under the live rig preview.
	draw_set_transform(Vector2(1104.0, 604.0), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, 102.0, Color(0.0, 0.0, 0.0, 0.5), true, -1.0, true)
	draw_arc(Vector2.ZERO, 102.0, 0.0, TAU, 40, Color(ccol, 0.5), 5.0, true)
	draw_arc(Vector2.ZERO, 76.0, 0.0, TAU, 36, Color(1, 1, 1, 0.14), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_footer() -> void:
	# P1 chip, then the P2 / CPU / dummy chip.
	_draw_roster_chip(Rect2(54.0, 640.0, 252.0, 30.0), "P1", Color("ffc247"), p1_cursor, "READY!" if p1_locked else "CHOOSING", p1_locked)
	_draw_second_chip()
	# Context hint (right side).
	var hint := ""
	if phase == "pick":
		if mode == "versus_cpu":
			hint = "WASD / ARROWS: MOVE  ·  F / ENTER / CLICK: %s  ·  G: UNLOCK  ·  ESC: BACK" % ("PICK CPU RIVAL" if p1_locked else "LOCK IN")
		else:
			hint = str(PICK_HINTS.get(mode, PICK_HINTS["arcade"]))
	elif phase == "roulette" or phase == "roulette_hold":
		hint = "SCANNING THE LADDER FOR YOUR FIRST RIVAL..."
	UIKit.text_r(self, GameData.FONT_UI, 1226.0, 662.0, hint, 13, Color(GameData.COL_CREAM, 0.84), 4, GameData.COL_INK)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, 702.0, "GAMEPAD: D-PAD / STICK + A TO LOCK IN   ·   B TO GO BACK   ·   MOUSE: HOVER + CLICK TO SELECT & LOCK", 12, Color(GameData.COL_CREAM, 0.62), 4, GameData.COL_INK)


func _draw_second_chip() -> void:
	var rect := Rect2(318.0, 640.0, 252.0, 30.0)
	if mode == "versus":
		_draw_roster_chip(rect, "P2", Color("4de8f0"), p2_cursor, "READY!" if p2_locked else "CHOOSING", p2_locked)
		return
	if mode == "training":
		_draw_roster_chip(rect, "DUMMY", Color("9fb0e6"), _training_dummy_idx(), "PASSIVE", false)
		return
	if mode in GameState.SCORE_MODES:
		var first_idx := clampi(GameData.get_char_index(_cpu_preview_id()), 0, roster.size() - 1)
		_draw_roster_chip(rect, "CPU", Color("ff5e7a"), first_idx, "FIRST RIVAL" if mode == "survival" else "RIVAL 1 / 3", false)
		return
	# CPU chip: Arcade ladder roulette or Versus CPU.
	var state := "STANDBY"
	var ready := false
	var show_name := _cpu_versus()
	if _cpu_versus():
		if p2_locked:
			state = "RIVAL READY!"
			ready = true
		elif p1_locked:
			state = "CHOOSE RIVAL"
	elif phase == "roulette":
		show_name = true
		state = "SCANNING..."
	elif phase == "roulette_hold" or p2_locked:
		show_name = true
		state = "RIVAL FOUND!"
		ready = true
	_draw_roster_chip(rect, "CPU", Color("ff5e7a"), p2_cursor, state, ready, show_name)


func _draw_roster_chip(rect: Rect2, tag: String, accent: Color, idx: int, status: String, ready: bool, show_name: bool = true) -> void:
	var c: Dictionary = roster[clampi(idx, 0, roster.size() - 1)]
	_draw_chip(rect, tag, accent, str(c.get("name", "")) if show_name else "WAITING", status, ready, Color(c.get("color", Color("ffd23f"))))


func _draw_chip(rect: Rect2, tag: String, accent: Color, cname: String, status: String, ready: bool, name_col: Color) -> void:
	UIKit.round_rect(self, rect, Color(0.04, 0.055, 0.13, 0.9), 8, Color(accent, 0.75), 2)
	# Widen the tag pill when the label is longer than P1 / P2 / CPU (for example DUMMY).
	var tag_w: float = maxf(44.0, UIKit.text_w(GameData.FONT_UI, tag, 13) + 14.0)
	UIKit.slanted_rect(self, Rect2(rect.position.x + 5.0, rect.position.y + 4.0, tag_w, 22.0), accent, 5.0)
	UIKit.text_c(self, GameData.FONT_UI, rect.position.x + 5.0 + tag_w * 0.5, rect.position.y + 20.5, tag, 13, Color("140f20"))
	UIKit.text(self, GameData.FONT_DISPLAY, Vector2(rect.position.x + tag_w + 16.0, rect.position.y + 24.0), cname, 22, name_col.lightened(0.25), 4, GameData.COL_INK)
	var scol := Color("7dff9b") if ready else Color(GameData.COL_MUTED, 0.85)
	UIKit.text_r(self, GameData.FONT_UI, rect.end.x - 10.0, rect.position.y + 20.5, status, 12, scol, 3, GameData.COL_INK)


func _draw_stage_overlay() -> void:
	draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.025, 0.065, 0.86))
	UIKit.vignette(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 0.5)
	var px := 140.0
	var py := 110.0
	var pw := 1000.0
	var ph := 536.0
	UIKit.round_rect(self, Rect2(px + 6.0, py + 8.0, pw, ph), Color(0, 0, 0, 0.45), 20)
	UIKit.round_rect(self, Rect2(px, py, pw, ph), Color("10152d"), 20, Color(GameData.COL_GOLD, 0.8), 3)
	UIKit.header_tint(self, Rect2(px + 3.0, py + 3.0, pw - 6.0, 174.0), Color(0.36, 0.13, 0.08, 0.5), Color(0.08, 0.12, 0.3, 0.15), Color("10152d"), 78.0)
	var stage_tag := "VERSUS CPU (%s)  ·  FINAL STEP" % GameState.difficulty_label(GameState.versus_cpu_difficulty) if _cpu_versus() else "VERSUS MODE  ·  FINAL STEP"
	if mode == "training":
		stage_tag = "TRAINING MODE  ·  FINAL STEP"
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 34.0, stage_tag, 14, Color(GameData.COL_GOLD, 0.95))
	UIKit.text_c(self, GameData.FONT_DISPLAY, 640.0, py + 102.0, "CHOOSE YOUR ARENA", 62, Color("fff3d6"), 10, GameData.COL_INK, 3)
	var p1_name := str((roster[p1_cursor] as Dictionary).get("name", ""))
	var p2_name := str((roster[p2_cursor] as Dictionary).get("name", ""))
	var stage_sub := "%s   VS   %s   ·   BEST OF THREE ROUNDS" % [p1_name, p2_name]
	if mode == "training":
		var d_idx := _training_dummy_idx()
		p2_name = str((roster[d_idx] as Dictionary).get("name", ""))
		stage_sub = "%s   VS   %s   ·   PRACTICE ROOM   ·   NO TIMER" % [p1_name, p2_name]
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 130.0, stage_sub, 14, Color(GameData.COL_CREAM, 0.85))
	var pulse: float = 0.5 + 0.5 * sin(t * 6.0)
	for i in GameData.STAGES.size():
		var st: Dictionary = GameData.STAGES[i]
		var r := _stage_rect(i)
		var rp := r.position
		var re := r.end
		var accent: Color = st.get("accent", Color("ffd23f"))
		var selected := i == stage_cursor
		UIKit.round_rect(self, Rect2(rp.x + 3.0, rp.y + 5.0, r.size.x, r.size.y), Color(0, 0, 0, 0.45), 12)
		UIKit.round_rect(self, r, Color("0b1024"), 12)
		var tex: Texture2D = backgrounds[i] if i < backgrounds.size() else null
		if tex != null:
			draw_texture_rect_region(tex, Rect2(rp.x, rp.y, r.size.x, 169.0), Rect2(0.0, 0.0, 1280.0, 720.0))
		UIKit.gradient_v(self, Rect2(rp.x, rp.y + 104.0, r.size.x, 65.0), Color(0.03, 0.03, 0.08, 0.0), Color(0.03, 0.04, 0.1, 0.9))
		# Arena label pill.
		UIKit.slanted_rect(self, Rect2(rp.x + 8.0, rp.y + 8.0, 80.0, 22.0), Color(0.04, 0.05, 0.12, 0.88), 5.0)
		UIKit.text_c(self, GameData.FONT_UI, rp.x + 48.0, rp.y + 23.5, "ARENA 0%d" % (i + 1), 11, Color(accent, 0.98))
		UIKit.text(self, GameData.FONT_DISPLAY, Vector2(rp.x + 12.0, rp.y + 212.0), str(st.get("name", "")), 32, Color("fff3d6"), 5, GameData.COL_INK, 2)
		UIKit.text(self, GameData.FONT_UI, Vector2(rp.x + 14.0, rp.y + 238.0), str(st.get("subtitle", "")), 12, Color(GameData.COL_MUTED, 0.95))
		if selected:
			UIKit.round_rect(self, Rect2(rp.x - 5.0, rp.y - 5.0, r.size.x + 10.0, r.size.y + 10.0), Color(0, 0, 0, 0), 15, Color(GameData.COL_GOLD, 0.18 + 0.16 * pulse), 10)
			UIKit.round_rect(self, Rect2(rp.x - 2.0, rp.y - 2.0, r.size.x + 4.0, r.size.y + 4.0), Color(0, 0, 0, 0), 13, Color("ffd23f"), 4)
			UIKit.slanted_rect(self, Rect2(re.x - 132.0, re.y - 36.0, 118.0, 24.0), Color("ffd23f"), 6.0)
			UIKit.text_c(self, GameData.FONT_UI, re.x - 73.0, re.y - 19.0, "SELECTED", 11, Color("140f20"))
		else:
			UIKit.round_rect(self, r, Color(0, 0, 0, 0), 12, Color(1, 1, 1, 0.2), 2)
	var start_txt := "START TRAINING" if mode == "training" else "START FIGHT"
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + ph - 22.0, "A / D or ARROWS — STAGE     F / J / ENTER — %s     ESC — BACK" % start_txt, 14, Color(GameData.COL_GOLD, 0.95))
	UIKit.text_c(self, GameData.FONT_UI, 640.0, 702.0, "GAMEPAD: D-PAD / STICK + A TO START   ·   B TO GO BACK   ·   MOUSE: HOVER + CLICK", 12, Color(GameData.COL_CREAM, 0.62), 4, GameData.COL_INK)

extends Control
## Neon Rivals title screen: key art, animated logo, main menu, controls overlay.

const OPTIONS := [
	{"id": "arcade", "label": "ARCADE", "desc": "Climb a 3-bout ladder vs CPU — pick Easy, Normal or Hard"},
	{"id": "versus", "label": "VERSUS", "desc": "Local 2 players, or fight the CPU with any matchup"},
	{"id": "training", "label": "TRAINING", "desc": "Practice specials and combos on a dummy"},
	{"id": "survival", "label": "SURVIVAL", "desc": "Endless CPU gauntlet — one round per rival, chase a high score"},
	{"id": "time_attack", "label": "TIME ATTACK", "desc": "Beat three rivals as fast as you can — set a best time"},
	{"id": "howto", "label": "HOW TO PLAY", "desc": "Controls, moves and rules"},
	{"id": "settings", "label": "SETTINGS", "desc": "Music, sound, fullscreen, screen shake and intro skip"},
	{"id": "quit", "label": "QUIT", "desc": "Leave the arena"},
]
const SUBMENUS := {
	"arcade_diff": {
		"tag": "NEON RIVALS  ·  ARCADE MODE",
		"title": "ARCADE DIFFICULTY",
		"sub": "CHOOSE THE CPU DIFFICULTY FOR THE THREE-BOUT LADDER",
		"choices": [
			{"id": "easy", "label": "EASY", "desc": "Relaxed rivals: slower reactions and fewer guards."},
			{"id": "normal", "label": "NORMAL", "desc": "The standard three-bout arcade ladder."},
			{"id": "hard", "label": "HARD", "desc": "Fast rivals that block, punish and use supers."},
			{"id": "back", "label": "BACK", "desc": "Return to the main menu."},
		],
	},
	"versus_type": {
		"tag": "NEON RIVALS  ·  VERSUS MODE",
		"title": "VERSUS MODE",
		"sub": "CHOOSE LOCAL TWO PLAYERS OR A CPU RIVAL",
		"choices": [
			{"id": "local", "label": "2 PLAYERS  ·  LOCAL", "desc": "Two players on one keyboard or two gamepads."},
			{"id": "cpu_easy", "label": "VS CPU  ·  EASY", "desc": "Pick any fighter, rival and stage against a relaxed CPU."},
			{"id": "cpu_normal", "label": "VS CPU  ·  NORMAL", "desc": "Pick any fighter, rival and stage against a solid CPU."},
			{"id": "cpu_hard", "label": "VS CPU  ·  HARD", "desc": "Pick any fighter, rival and stage against a fierce CPU."},
			{"id": "back", "label": "BACK", "desc": "Return to the main menu."},
		],
	},
}
const SETTING_ROWS := [
	{"id": "music_volume", "kind": "volume", "label": "MUSIC VOLUME", "help": "SET THE MUSIC LEVEL FOR MENUS AND FIGHTS."},
	{"id": "sfx_volume", "kind": "volume", "label": "SOUND VOLUME", "help": "SET THE LEVEL OF HITS, SPECIALS AND MENU SOUNDS."},
	{"id": "fullscreen", "kind": "toggle", "label": "FULLSCREEN", "help": "SWITCH BETWEEN WINDOWED AND FULL SCREEN."},
	{"id": "screen_shake", "kind": "toggle", "label": "SCREEN SHAKE", "help": "SHAKE THE ARENA ON HEAVY HITS AND KNOCKOUTS."},
	{"id": "skip_intro_on_later", "kind": "toggle", "label": "SKIP INTRO ON LATER LAUNCHES", "help": "ON: THE STORY PLAYS ONCE, THEN LATER LAUNCHES SKIP IT."},
	{"id": "back", "kind": "back", "label": "BACK", "help": "SETTINGS SAVE AT ONCE. CLOSE THIS PANEL."},
]
const OPT_X := 66.0
const OPT_Y := 406.0
const OPT_W := 360.0
const OPT_H := 31.0
const OPT_STEP := 34.0
const SETTINGS_PX := 340.0
const SETTINGS_PY := 96.0
const SETTINGS_PW := 600.0
const SETTINGS_PH := 524.0
const SETTINGS_ROW_X := 380.0
const SETTINGS_ROW_Y := 246.0
const SETTINGS_ROW_W := 520.0
const SETTINGS_ROW_H := 42.0
const SETTINGS_ROW_STEP := 48.0
const SETTINGS_BAR_X := 240.0
const SETTINGS_BAR_W := 170.0

var t: float = 0.0
var index: int = 0
var showing_help: bool = false
var help_delay: float = 0.0
var submenu: String = ""
var sub_index: int = 0
var sub_delay: float = 0.0
var showing_settings: bool = false
var settings_index: int = 0
var settings_delay: float = 0.0
var leaving: bool = false
var bg: Texture2D = null
var motes: Array = []
var p1_pad: int = -1
var stick_dir: int = 0
var stick_x_dir: int = 0
var frame: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := "res://assets/ui/title_keyart.jpg"
	if ResourceLoader.exists(path):
		bg = load(path)
	_init_motes()
	AudioDirector.play_music("menu", true, 0.4)
	_refresh_pad()


func _init_motes() -> void:
	motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225
	for i in 30:
		motes.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(0.0, 720.0),
			"vx": rng.randf_range(-7.0, 7.0),
			"vy": rng.randf_range(-24.0, -6.0),
			"ph": rng.randf_range(0.0, TAU),
			"sz": rng.randf_range(1.3, 3.2),
			"kind": 1 if i % 4 == 0 else 0,
		})


func _refresh_pad() -> void:
	var pads: Array = Input.get_connected_joypads()
	pads.sort()
	p1_pad = int(pads[0]) if pads.size() >= 1 else -1


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	t += dt
	frame += 1
	if frame % 30 == 0:
		_refresh_pad()
	_poll_stick()
	if showing_help:
		help_delay = maxf(0.0, help_delay - dt)
	if submenu != "":
		sub_delay = maxf(0.0, sub_delay - dt)
	if showing_settings:
		settings_delay = maxf(0.0, settings_delay - dt)
	for m in motes:
		m["x"] = float(m.x) + (float(m.vx) + sin(t * 1.1 + float(m.ph)) * 9.0) * dt
		m["y"] = float(m.y) + float(m.vy) * dt
		if float(m.y) < -12.0:
			m["y"] = 730.0
			m["x"] = fposmod(float(m.x) + 331.0, 1260.0) + 10.0
		if float(m.x) < -20.0:
			m["x"] = 1300.0
		elif float(m.x) > 1300.0:
			m["x"] = -20.0
	queue_redraw()


func _poll_stick() -> void:
	if p1_pad == -1:
		stick_dir = 0
		stick_x_dir = 0
		return
	var ay := Input.get_joy_axis(p1_pad, JOY_AXIS_LEFT_Y)
	var d := 0
	if ay < -0.55:
		d = -1
	elif ay > 0.55:
		d = 1
	var ax := Input.get_joy_axis(p1_pad, JOY_AXIS_LEFT_X)
	var dx := 0
	if ax < -0.55:
		dx = -1
	elif ax > 0.55:
		dx = 1
	if showing_settings and not showing_help and settings_delay <= 0.0:
		if d != 0 and d != stick_dir:
			_move_settings(d)
		if dx != 0 and dx != stick_x_dir:
			_adjust_setting(settings_index, dx)
	elif d != 0 and d != stick_dir and not showing_help and not (submenu != "" and sub_delay > 0.0):
		_move_active(d)
	stick_dir = d
	stick_x_dir = dx


func _option_rect(i: int) -> Rect2:
	return Rect2(OPT_X, OPT_Y + float(i) * OPT_STEP, OPT_W, OPT_H)


func _option_at(pos: Vector2) -> int:
	for i in OPTIONS.size():
		if _option_rect(i).has_point(pos):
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


func _unhandled_input(event: InputEvent) -> void:
	if leaving:
		return
	if event is InputEventKey and not event.pressed:
		return
	if showing_help:
		_help_input(event)
		return
	if showing_settings:
		if settings_delay <= 0.0:
			_settings_input(event)
		return
	if submenu != "" and sub_delay > 0.0:
		return
	if event is InputEventKey and event.pressed:
		if event.echo:
			return
		if _key_is(event, KEY_UP) or _key_is(event, KEY_W):
			_move_active(-1)
		elif _key_is(event, KEY_DOWN) or _key_is(event, KEY_S):
			_move_active(1)
		elif _key_is(event, KEY_ENTER) or _key_is(event, KEY_KP_ENTER) or _key_is(event, KEY_SPACE) or _key_is(event, KEY_F) or _key_is(event, KEY_J):
			_confirm_active()
		elif _key_is(event, KEY_ESCAPE) or _key_is(event, KEY_BACKSPACE):
			_back_active()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				_move_active(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move_active(1)
			JOY_BUTTON_A, JOY_BUTTON_START:
				_confirm_active()
			JOY_BUTTON_B:
				_back_active()
	elif event is InputEventMouseMotion:
		_hover_active(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if _hover_active(event.position, true) >= 0:
				_confirm_active()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_back_active()


func _help_input(event: InputEvent) -> void:
	if help_delay > 0.0:
		return
	var close := false
	if event is InputEventKey and event.pressed and not event.echo:
		if _key_is(event, KEY_ESCAPE) or _key_is(event, KEY_BACKSPACE) or _key_is(event, KEY_ENTER) or _key_is(event, KEY_SPACE) or _key_is(event, KEY_F):
			close = true
	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]:
		close = true
	elif event is InputEventMouseButton and event.pressed:
		close = true
	if close:
		showing_help = false
		AudioDirector.sfx("ui_back", 1.0, -4.0)


func _confirm() -> void:
	AudioDirector.sfx("ui_confirm", 1.0, -2.0)
	match str(OPTIONS[index]["id"]):
		"arcade":
			_open_submenu("arcade_diff", GameState.arcade_difficulty_index())
		"versus":
			_open_submenu("versus_type", 0)
		"training":
			_start_mode("training")
		"survival":
			_start_mode("survival")
		"time_attack":
			_start_mode("time_attack")
		"howto":
			showing_help = true
			help_delay = 0.14
		"settings":
			_open_settings()
		"quit":
			get_tree().quit()


# The main menu and the submenus share hover, movement, confirm and back handling.
func _choice_list() -> Array:
	if SUBMENUS.has(submenu):
		return SUBMENUS[submenu]["choices"]
	return []


func _choice_rect(i: int) -> Rect2:
	return Rect2(380.0, 246.0 + float(i) * 46.0, 520.0, 42.0)


func _active_index() -> int:
	return sub_index if submenu != "" else index


func _move_active(dir: int) -> void:
	if submenu != "":
		sub_index = posmod(sub_index + dir, _choice_list().size())
	else:
		index = posmod(index + dir, OPTIONS.size())
	AudioDirector.sfx("ui_move", 1.0, -6.0)


func _hover_active(pos: Vector2, silent: bool = false) -> int:
	var hit := -1
	if submenu != "":
		for i in _choice_list().size():
			if _choice_rect(i).has_point(pos):
				hit = i
				break
	else:
		hit = _option_at(pos)
	if hit >= 0 and hit != _active_index():
		if submenu != "":
			sub_index = hit
		else:
			index = hit
		if not silent:
			AudioDirector.sfx("ui_move", 1.0, -8.0)
	return hit


func _confirm_active() -> void:
	if submenu != "":
		_confirm_sub()
	else:
		_confirm()


func _back_active() -> void:
	if submenu != "":
		_close_sub()
	else:
		_back()


func _open_submenu(kind: String, start: int) -> void:
	submenu = kind
	sub_index = clampi(start, 0, _choice_list().size() - 1)
	sub_delay = 0.14


func _close_sub() -> void:
	submenu = ""
	sub_delay = 0.0
	AudioDirector.sfx("ui_back", 1.0, -4.0)


func _confirm_sub() -> void:
	var list := _choice_list()
	if list.is_empty():
		return
	var cid := str(list[sub_index]["id"])
	if cid == "back":
		_close_sub()
		return
	AudioDirector.sfx("ui_confirm", 1.0, -2.0)
	match submenu:
		"arcade_diff":
			GameState.set_arcade_difficulty(cid)
			submenu = ""
			_start_mode("arcade")
		"versus_type":
			submenu = ""
			if cid == "local":
				_start_mode("versus")
			else:
				GameState.set_versus_cpu_difficulty(cid.trim_prefix("cpu_"))
				_start_mode("versus_cpu")


func _start_mode(m: String) -> void:
	if leaving:
		return
	leaving = true
	GameState.mode = m
	GameState.goto_scene("res://scenes/character_select.tscn")


func _back() -> void:
	if index != OPTIONS.size() - 1:
		index = OPTIONS.size() - 1
		AudioDirector.sfx("ui_move", 1.0, -6.0)
	else:
		get_tree().quit()


# ----------------------------------------------------------------------------
# Settings panel
# ----------------------------------------------------------------------------
func _open_settings() -> void:
	showing_settings = true
	settings_index = 0
	settings_delay = 0.14


func _close_settings() -> void:
	showing_settings = false
	settings_delay = 0.0
	AudioDirector.sfx("ui_back", 1.0, -4.0)


func _setting_rect(i: int) -> Rect2:
	return Rect2(SETTINGS_ROW_X, SETTINGS_ROW_Y + float(i) * SETTINGS_ROW_STEP, SETTINGS_ROW_W, SETTINGS_ROW_H)


func _setting_bar_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.position.x + SETTINGS_BAR_X, rect.position.y + rect.size.y * 0.5 - 6.0, SETTINGS_BAR_W, 12.0)


func _setting_at(pos: Vector2) -> int:
	for i in SETTING_ROWS.size():
		if _setting_rect(i).has_point(pos):
			return i
	return -1


func _setting_kind(i: int) -> String:
	if i < 0 or i >= SETTING_ROWS.size():
		return ""
	return str(SETTING_ROWS[i].get("kind", ""))


func _setting_is_volume(id: String) -> bool:
	return id == "music_volume" or id == "sfx_volume"


func _setting_volume(id: String) -> float:
	return GameState.music_volume if id == "music_volume" else GameState.sfx_volume


func _apply_setting_volume(id: String, volume: float) -> void:
	if id == "music_volume":
		GameState.set_music_volume(volume)
	else:
		GameState.set_sfx_volume(volume)


func _setting_value(id: String) -> String:
	if _setting_is_volume(id):
		return "%d%%" % int(round(_setting_volume(id) * 100.0))
	if id == "back":
		return ""
	return "ON" if _setting_bool(id) else "OFF"


func _setting_bool(id: String) -> bool:
	match id:
		"fullscreen":
			return GameState.fullscreen
		"screen_shake":
			return GameState.screen_shake
		"skip_intro_on_later":
			return GameState.skip_intro_on_later
	return false


func _apply_setting_bool(id: String, on: bool) -> void:
	match id:
		"fullscreen":
			GameState.set_fullscreen(on)
		"screen_shake":
			GameState.set_screen_shake(on)
		"skip_intro_on_later":
			GameState.set_skip_intro_on_later(on)


func _move_settings(dir: int) -> void:
	settings_index = posmod(settings_index + dir, SETTING_ROWS.size())
	AudioDirector.sfx("ui_move", 1.0, -6.0)


func _hover_setting(pos: Vector2, silent: bool = false) -> int:
	var hit := _setting_at(pos)
	if hit >= 0 and hit != settings_index:
		settings_index = hit
		if not silent:
			AudioDirector.sfx("ui_move", 1.0, -8.0)
	return hit


func _step_volume(id: String, delta: int) -> void:
	# Volume moves in 10% steps and stops at 0% and 100%.
	var cur: float = _setting_volume(id)
	var v: float = clampf(snappedf(cur + 0.1 * float(delta), 0.1), 0.0, 1.0)
	_apply_setting_volume(id, v)
	if absf(v - cur) > 0.0001:
		AudioDirector.sfx("ui_move", 1.0, -6.0)


func _adjust_setting(i: int, delta: int) -> void:
	# Left/right change the value: volume steps by 10%, switches go OFF (left) / ON (right).
	var kind := _setting_kind(i)
	var id := str(SETTING_ROWS[i]["id"]) if kind != "" else ""
	if kind == "volume":
		_step_volume(id, delta)
	elif kind == "toggle":
		var want: bool = delta > 0
		if _setting_bool(id) != want:
			_apply_setting_bool(id, want)
			AudioDirector.sfx("ui_confirm", 1.0, -2.0)


func _toggle_setting(i: int) -> void:
	var id := str(SETTING_ROWS[i]["id"])
	_apply_setting_bool(id, not _setting_bool(id))
	AudioDirector.sfx("ui_confirm", 1.0, -2.0)


func _confirm_setting(i: int) -> void:
	# Confirm toggles a switch or steps a volume row up 10% (no change at 100%).
	var kind := _setting_kind(i)
	if kind == "back":
		_close_settings()
	elif kind == "volume":
		_step_volume(str(SETTING_ROWS[i]["id"]), 1)
	elif kind == "toggle":
		_toggle_setting(i)


func _click_setting(i: int, pos: Vector2) -> void:
	var kind := _setting_kind(i)
	if kind == "back":
		_close_settings()
		return
	var id := str(SETTING_ROWS[i]["id"])
	if kind == "volume":
		var bar := _setting_bar_rect(_setting_rect(i))
		var cur: float = _setting_volume(id)
		var v: float = cur
		if pos.x >= bar.position.x - 10.0 and pos.x <= bar.end.x + 10.0:
			# A click on the bar sets the level.
			v = clampf(snappedf(clampf((pos.x - bar.position.x) / bar.size.x, 0.0, 1.0), 0.1), 0.0, 1.0)
		else:
			# A click elsewhere on the row steps it up 10%.
			v = clampf(snappedf(cur + 0.1, 0.1), 0.0, 1.0)
		_apply_setting_volume(id, v)
		if absf(v - cur) > 0.0001:
			AudioDirector.sfx("ui_move", 1.0, -6.0)
	elif kind == "toggle":
		_toggle_setting(i)


func _settings_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.echo:
			return
		if _key_is(event, KEY_UP) or _key_is(event, KEY_W):
			_move_settings(-1)
		elif _key_is(event, KEY_DOWN) or _key_is(event, KEY_S):
			_move_settings(1)
		elif _key_is(event, KEY_LEFT) or _key_is(event, KEY_A):
			_adjust_setting(settings_index, -1)
		elif _key_is(event, KEY_RIGHT) or _key_is(event, KEY_D):
			_adjust_setting(settings_index, 1)
		elif _key_is(event, KEY_ENTER) or _key_is(event, KEY_KP_ENTER) or _key_is(event, KEY_SPACE) or _key_is(event, KEY_F) or _key_is(event, KEY_J):
			_confirm_setting(settings_index)
		elif _key_is(event, KEY_ESCAPE) or _key_is(event, KEY_BACKSPACE):
			_close_settings()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				_move_settings(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move_settings(1)
			JOY_BUTTON_DPAD_LEFT:
				_adjust_setting(settings_index, -1)
			JOY_BUTTON_DPAD_RIGHT:
				_adjust_setting(settings_index, 1)
			JOY_BUTTON_A, JOY_BUTTON_START:
				_confirm_setting(settings_index)
			JOY_BUTTON_B:
				_close_settings()
	elif event is InputEventMouseMotion:
		_hover_setting(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var hit := _hover_setting(event.position, true)
			if hit >= 0:
				_click_setting(hit, event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_close_settings()


# ----------------------------------------------------------------------------
# Drawing
# ----------------------------------------------------------------------------
func _draw() -> void:
	# Background key art with a slow drift.
	if bg != null:
		var dx := -22.0 - 9.0 * sin(t * 0.13)
		var dy := -16.0 + 6.0 * sin(t * 0.09)
		draw_texture_rect(bg, Rect2(dx, dy, GameData.VIEW_W + 52.0, GameData.VIEW_H + 40.0), false)
	else:
		draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), GameData.COL_BG_DARK)
	# Legibility gradients.
	UIKit.gradient_h(self, Rect2(0, 0, 800, 720), Color(0.03, 0.035, 0.085, 0.94), Color(0.03, 0.035, 0.085, 0.0))
	UIKit.gradient_v(self, Rect2(0, 0, 1280, 110), Color(0.02, 0.02, 0.06, 0.62), Color(0.02, 0.02, 0.06, 0.0))
	UIKit.gradient_v(self, Rect2(0, 560, 1280, 160), Color(0.02, 0.02, 0.06, 0.0), Color(0.02, 0.02, 0.06, 0.6))
	UIKit.vignette(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 0.5)
	# Decorative speed stripes behind the logo.
	for i in 3:
		UIKit.slanted_rect(self, Rect2(40.0 - float(i) * 22.0, 346.0 + float(i) * 9.0, 520.0 + float(i) * 60.0, 3.0), Color(0xff8a1f, 0.16), 4.0)
	# Floating embers.
	for m in motes:
		var col := Color(0.5, 0.95, 1.0) if int(m.kind) == 1 else Color(1.0, 0.68, 0.28)
		var a: float = 0.25 + 0.35 * sin(t * 2.2 + float(m.ph))
		var pos := Vector2(float(m.x), float(m.y))
		var sz := float(m.sz)
		draw_circle(pos, sz * 2.8, Color(col, 0.1 * a), true, -1.0, true)
		draw_circle(pos, sz, Color(col, 0.9 * a), true, -1.0, true)

	# Kicker.
	UIKit.slanted_rect(self, Rect2(66.0, 70.0, 34.0, 7.0), Color("ff8a1f"), 3.0)
	UIKit.text(self, GameData.FONT_UI, Vector2(112.0, 81.0), "NIGHT CIRCUIT ARCADE PRESENTS", 14, Color(GameData.COL_GOLD, 0.95), 4, GameData.COL_INK)
	# Logo.
	_logo("NEON", 58.0, 216.0, 146, Color("fff3d6"), Color("ff8a1f"))
	_logo("RIVALS", 58.0, 338.0, 146, Color("ffd23f"), Color("ff5a2a"))
	# Subtitle row.
	UIKit.slanted_rect(self, Rect2(68.0, 356.0, 92.0, 8.0), Color("ff8a1f"), 5.0)
	UIKit.text(self, GameData.FONT_UI, Vector2(178.0, 371.0), "ARCADE FIGHTING", 26, GameData.COL_CREAM, 6, GameData.COL_INK, 2)
	UIKit.text(self, GameData.FONT_UI, Vector2(68.0, 396.0), "BEST OF THREE  ·  FOUR FIGHTERS  ·  TWO ARENAS", 14, Color("c4cdf0"), 4, GameData.COL_INK)

	# Menu options.
	for i in OPTIONS.size():
		_draw_option(i)
	var sel: Dictionary = OPTIONS[index]
	var desc: String = str(sel["desc"])
	UIKit.diamond(self, Vector2(440.0, OPT_Y + float(index) * OPT_STEP + OPT_H * 0.5), 5.0, 5.0, Color("ffd23f"))
	UIKit.text(self, GameData.FONT_UI, Vector2(454.0, OPT_Y + float(index) * OPT_STEP + OPT_H * 0.5 + 5.0), desc, 15, Color(GameData.COL_CREAM, 0.88), 4, Color(0.04, 0.04, 0.09, 0.95))

	# Corner badges.
	UIKit.text_r(self, GameData.FONT_UI, 1238.0, 36.0, "GODOT 4.8  ·  v1.0", 13, Color(GameData.COL_CREAM, 0.7), 4, GameData.COL_INK)
	UIKit.slanted_rect(self, Rect2(930.0, 666.0, 312.0, 34.0), Color(0.04, 0.05, 0.12, 0.78), 8.0)
	UIKit.text_r(self, GameData.FONT_UI, 1228.0, 689.0, "4 FIGHTERS  ·  %d STAGES  ·  BEST OF 3" % GameData.STAGES.size(), 13, Color(GameData.COL_GOLD, 0.95), 3, GameData.COL_INK)

	# Footer.
	UIKit.text(self, GameData.FONT_UI, Vector2(68.0, 702.0), "W / S or ARROWS — SELECT    ENTER / F — CONFIRM    ESC — BACK    ·    MOUSE + GAMEPAD READY", 13, Color(GameData.COL_CREAM, 0.72), 4, GameData.COL_INK)
	UIKit.scanlines(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 4.0, 0.035)

	if showing_help:
		UIKit.draw_controls_overlay(self, [], "ESC / B / CLICK  —  BACK TO MENU")
	elif submenu != "":
		_draw_submenu()
	elif showing_settings:
		_draw_settings()


func _draw_submenu() -> void:
	draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.025, 0.06, 0.78))
	UIKit.vignette(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 0.55)
	var px := 340.0
	var py := 120.0
	var pw := 600.0
	var ph := 436.0
	UIKit.round_rect(self, Rect2(px + 6.0, py + 8.0, pw, ph), Color(0, 0, 0, 0.45), 20)
	UIKit.round_rect(self, Rect2(px, py, pw, ph), Color("10152d"), 20, Color(GameData.COL_GOLD, 0.8), 3)
	UIKit.header_tint(self, Rect2(px + 3.0, py + 3.0, pw - 6.0, 178.0), Color(0.38, 0.13, 0.08, 0.5), Color(0.08, 0.12, 0.3, 0.2), Color("10152d"), 70.0)
	var meta: Dictionary = SUBMENUS[submenu]
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 28.0, str(meta["tag"]), 14, Color(GameData.COL_MUTED, 0.95))
	UIKit.text_c(self, GameData.FONT_DISPLAY, 640.0, py + 82.0, str(meta["title"]), 58, Color("ffd23f"), 8, GameData.COL_INK, 3)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 110.0, str(meta["sub"]), 12, Color(GameData.COL_CREAM, 0.75))
	var list := _choice_list()
	for i in list.size():
		_draw_row(_choice_rect(i), str(list[i]["label"]), "", i == sub_index)
	if list.size() > 0:
		var desc := str(list[clampi(sub_index, 0, list.size() - 1)]["desc"])
		UIKit.text_c(self, GameData.FONT_UI, 640.0, 504.0, desc, 14, Color(GameData.COL_CREAM, 0.9), 3, Color(0.04, 0.03, 0.08))
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + ph - 24.0, "W / S or ARROWS — SELECT     ENTER / F — CONFIRM     ESC — BACK", 12, Color(GameData.COL_CREAM, 0.78), 4, Color(0.04, 0.03, 0.08))


func _draw_settings() -> void:
	draw_rect(Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), Color(0.02, 0.025, 0.06, 0.78))
	UIKit.vignette(self, Rect2(0, 0, GameData.VIEW_W, GameData.VIEW_H), 0.55)
	var px := SETTINGS_PX
	var py := SETTINGS_PY
	var pw := SETTINGS_PW
	var ph := SETTINGS_PH
	UIKit.round_rect(self, Rect2(px + 6.0, py + 8.0, pw, ph), Color(0, 0, 0, 0.45), 20)
	UIKit.round_rect(self, Rect2(px, py, pw, ph), Color("10152d"), 20, Color(GameData.COL_GOLD, 0.8), 3)
	UIKit.header_tint(self, Rect2(px + 3.0, py + 3.0, pw - 6.0, 172.0), Color(0.38, 0.13, 0.08, 0.5), Color(0.08, 0.12, 0.3, 0.2), Color("10152d"), 66.0)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 28.0, "NEON RIVALS  ·  SETTINGS", 14, Color(GameData.COL_MUTED, 0.95))
	UIKit.text_c(self, GameData.FONT_DISPLAY, 640.0, py + 90.0, "SETTINGS", 62, Color("ffd23f"), 8, GameData.COL_INK, 3)
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 120.0, "MUSIC, SOUND, SCREEN AND INTRO OPTIONS", 12, Color(GameData.COL_CREAM, 0.75))
	for i in SETTING_ROWS.size():
		_draw_setting_row(i)
	var sel: Dictionary = SETTING_ROWS[clampi(settings_index, 0, SETTING_ROWS.size() - 1)]
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + 462.0, str(sel["help"]), 13, Color(GameData.COL_CREAM, 0.9), 3, Color(0.04, 0.03, 0.08))
	UIKit.text_c(self, GameData.FONT_UI, 640.0, py + ph - 24.0, "W / S or ARROWS — SELECT     A / D — CHANGE     ENTER — TOGGLE / +10%     ESC — BACK", 12, Color(GameData.COL_CREAM, 0.78), 4, Color(0.04, 0.03, 0.08))
	UIKit.text_c(self, GameData.FONT_UI, 640.0, 702.0, "MOUSE: HOVER + CLICK ROW OR BAR   ·   GAMEPAD: D-PAD + A / B", 14, Color(GameData.COL_CREAM, 0.8), 4, Color(0.04, 0.03, 0.08, 0.9))


func _setting_label_width(kind: String) -> float:
	if kind == "volume":
		return SETTINGS_BAR_X - 44.0 - 12.0
	return SETTINGS_ROW_W - 44.0 - 92.0


func _draw_setting_row(i: int) -> void:
	var rect := _setting_rect(i)
	var row: Dictionary = SETTING_ROWS[i]
	var id := str(row["id"])
	var kind := str(row.get("kind", ""))
	var selected := i == settings_index
	var cy := rect.position.y + rect.size.y * 0.5
	var label := str(row["label"])
	var value := _setting_value(id)
	if selected:
		var pulse: float = 0.5 + 0.5 * sin(t * 6.0)
		var fill := Color("ffb52e").lerp(Color("ffd23f"), 0.3 + 0.25 * pulse)
		UIKit.round_rect(self, Rect2(rect.position.x + 4.0, rect.position.y + 5.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.35), 8)
		UIKit.slanted_frame(self, rect.grow(2.0), fill, Color(1, 1, 1, 0.85), 12.0, 3.0)
		UIKit.slanted_rect(self, Rect2(rect.position.x + 5.0, rect.position.y + 4.0, rect.size.x - 12.0, 10.0), Color(1, 1, 1, 0.22), 9.0)
		UIKit.fit_text(self, GameData.FONT_UI, Vector2(rect.position.x + 44.0, cy + 6.5), label, _setting_label_width(kind), 21, Color("140f20"), 16)
		_draw_setting_value(rect, kind, id, value, true)
	else:
		UIKit.slanted_frame(self, rect, Color(0.04, 0.05, 0.12, 0.82), Color(GameData.COL_CREAM, 0.26), 12.0, 2.0)
		UIKit.fit_text(self, GameData.FONT_UI, Vector2(rect.position.x + 44.0, cy + 6.0), label, _setting_label_width(kind), 20, GameData.COL_CREAM, 16, 4, GameData.COL_INK)
		_draw_setting_value(rect, kind, id, value, false)


func _draw_setting_value(rect: Rect2, kind: String, id: String, value: String, selected: bool) -> void:
	var cy := rect.position.y + rect.size.y * 0.5
	if kind == "volume":
		var bar := _setting_bar_rect(rect)
		var frac: float = _setting_volume(id)
		var track_col := Color(0.12, 0.08, 0.05, 0.32) if selected else Color(0.03, 0.04, 0.1, 0.9)
		var edge_col := Color(0.12, 0.08, 0.05, 0.55) if selected else Color(GameData.COL_CREAM, 0.3)
		UIKit.round_rect(self, bar, track_col, 6, edge_col, 1.5)
		if frac > 0.001:
			var fill_w := maxf(6.0, (bar.size.x - 4.0) * frac)
			UIKit.round_rect(self, Rect2(bar.position.x + 2.0, bar.position.y + 2.0, fill_w, bar.size.y - 4.0), Color("140f20") if selected else GameData.COL_GOLD, 4)
	var vcol := Color("140f20") if selected else GameData.COL_GOLD
	UIKit.text_r(self, GameData.FONT_UI, rect.end.x - 22.0, cy + 7.0, value, 21, vcol, 0 if selected else 3, Color(0.04, 0.03, 0.08))


func _logo(text: String, x: float, baseline: float, fsize: int, fill: Color, accent: Color) -> void:
	var font := GameData.FONT_DISPLAY
	var a: float = 0.94 + 0.06 * sin(t * 7.3)
	draw_string_outline(font, Vector2(x + 11.0, baseline + 12.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 24, Color(0.02, 0.02, 0.05, 0.88))
	draw_string_outline(font, Vector2(x + 6.0, baseline + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 18, Color(accent, a))
	draw_string_outline(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 18, GameData.COL_INK)
	draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(fill, 1.0))
	# Thin highlight sweep on top of the letters.
	draw_string(font, Vector2(x - 2.0, baseline - 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(1, 1, 1, 0.16))


func _draw_row(rect: Rect2, label: String, num: String, selected: bool) -> void:
	# One row style for the main menu (with number) and the submenus (no number).
	var cy := rect.position.y + rect.size.y * 0.5
	var lx := rect.position.x + (74.0 if num != "" else 44.0)
	if selected:
		var pulse: float = 0.5 + 0.5 * sin(t * 6.0)
		var fill := Color("ffb52e").lerp(Color("ffd23f"), 0.3 + 0.25 * pulse)
		UIKit.round_rect(self, Rect2(rect.position.x + 4.0, rect.position.y + 5.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.35), 8)
		UIKit.slanted_frame(self, rect.grow(2.0), fill, Color(1, 1, 1, 0.85), 12.0, 3.0)
		UIKit.slanted_rect(self, Rect2(rect.position.x + 5.0, rect.position.y + 4.0, rect.size.x - 12.0, 10.0), Color(1, 1, 1, 0.22), 9.0)
		if num != "":
			UIKit.text(self, GameData.FONT_UI, Vector2(rect.position.x + 27.0, cy + 6.0), num, 16, Color(0.16, 0.09, 0.05, 0.75))
		UIKit.text(self, GameData.FONT_UI, Vector2(lx, cy + 6.5), label, 21, Color("140f20"))
		UIKit.diamond(self, Vector2(rect.end.x - 30.0, cy), 7.0, 7.0, Color("140f20"))
	else:
		UIKit.slanted_frame(self, rect, Color(0.04, 0.05, 0.12, 0.82), Color(GameData.COL_CREAM, 0.26), 12.0, 2.0)
		if num != "":
			UIKit.text(self, GameData.FONT_UI, Vector2(rect.position.x + 27.0, cy + 5.5), num, 15, Color(GameData.COL_GOLD, 0.78), 3, GameData.COL_INK)
		UIKit.text(self, GameData.FONT_UI, Vector2(lx, cy + 6.0), label, 20, GameData.COL_CREAM, 4, GameData.COL_INK)
		UIKit.diamond(self, Vector2(rect.end.x - 30.0, cy), 5.0, 5.0, Color(GameData.COL_CREAM, 0.32))


func _draw_option(i: int) -> void:
	_draw_row(_option_rect(i), str(OPTIONS[i]["label"]), "0%d" % (i + 1), i == index)

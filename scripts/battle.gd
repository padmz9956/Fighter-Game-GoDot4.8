extends Node2D
## Battle controller: intro -> fight -> KO/time-up -> next round -> match result.
## Builds the whole arena, fighters, HUD and pause/result overlays from code.

const BATTLE_SCENE := "res://scenes/battle.tscn"
const SUPER_FREEZE_TIME := 0.66
const INTRO_ROUND_TIME := 0.95
const PRESS_BUFFER_TIME := 0.45
# Double-tap dash window: the second press of the same direction must land within this
# many seconds of the first press, and the direction must be released to neutral in
# between so motion inputs (walk forward into a quarter circle, for example) never dash.
const DASH_TAP_WINDOW := 0.28
const P1_ACTIONS := {"lp": KEY_F, "hp": KEY_G, "lk": KEY_C, "hk": KEY_V, "super": KEY_H, "jump": KEY_W}
const ATTACK_KEYS := ["lp", "hp", "lk", "hk"]
const P2_ACTIONS := {"lp": KEY_J, "hp": KEY_K, "lk": KEY_N, "hk": KEY_M, "super": KEY_L, "jump": KEY_UP}
const PAD_ACTIONS := {JOY_BUTTON_A: "lp", JOY_BUTTON_B: "hp", JOY_BUTTON_X: "lk", JOY_BUTTON_Y: "hk", JOY_BUTTON_RIGHT_SHOULDER: "super"}
const TRAINING_DUMMY_OPTIONS := [
	{"id": "stand", "label": "STAND"},
	{"id": "block_low", "label": "BLOCK LOW"},
	{"id": "block_high", "label": "BLOCK HIGH"},
	{"id": "cpu", "label": "LIGHT CPU"},
]
const TRAINING_OPTION_ROWS := [
	{"id": "dummy", "label": "DUMMY BEHAVIOR"},
	{"id": "hitboxes", "label": "HITBOXES"},
	{"id": "inputs", "label": "INPUT HISTORY"},
	{"id": "reset", "label": "RESET POSITIONS"},
	{"id": "back", "label": "BACK"},
]
const TRAINING_CPU_SKILL := 0.34
const TRAINING_CPU_SEED := 101
const TRAINING_INPUT_LOG_MAX := 10
const TRAINING_DIR_TOKENS := {1: "DOWN-BACK", 2: "DOWN", 3: "DOWN-FWD", 4: "BACK", 5: "NEUTRAL", 6: "FWD", 7: "UP-BACK", 8: "UP", 9: "UP-FWD"}

var world: Node2D
var stage: Stage
var fx_layer: Node2D
var p1: Fighter
var p2: Fighter
var hud: BattleHUD
var ai: AIController = null
var projectiles: Array = []
var stage_info: Dictionary = {}

var mode: String = "arcade"
var p2_is_cpu: bool = false
var difficulty: float = 0.5
var rounds_to_win: int = GameData.ROUNDS_TO_WIN
var bout_label: String = ""

var round_number: int = 1
var round_wins: Array = [0, 0]
var timer_left: float = 99.0
var round_time: float = 0.0
var elapsed_match: float = 0.0
var phase: String = "intro"
var phase_time: float = 0.0
var slowmo: float = 1.0
var hitstop: float = 0.0
var super_freeze: float = 0.0
var shake: float = 0.0
var shake_clock: float = 0.0
var last_timer_sec: int = 99

var combo_hits: Array = [0, 0]
var combo_dmg: Array = [0.0, 0.0]
var combo_timer: Array = [0.0, 0.0]

var press_buffers: Array = [{}, {}]
var press_clock: float = 0.0
var pad_prev_up: Array = [true, true]
# Double-tap dash tracking, one entry per player. dash_tap_dir is the direction of a
# first tap still waiting for its second press (0 = none, -1 left, +1 right).
var dash_tap_dir: Array = [0, 0]
var dash_tap_time: Array = [0.0, 0.0]
var dash_tap_armed: Array = [false, false]
var dash_tap_prev_l: Array = [false, false]
var dash_tap_prev_r: Array = [false, false]
var p1_pad: int = -1
var p2_pad: int = -1
var frame_count: int = 0

var intro_step: int = 0
var round_winner: int = -1
var round_end_reason: String = ""
var round_end_step: int = 0
var winner_posed: bool = false
var perfect_shown: bool = false
var match_winner_idx: int = 0
var match_overlay_opened: bool = false
var run_cleared: bool = false
var run_new_record: bool = false

var overlay_mode: String = ""
var overlay_delay: float = 0.0
var menu_options_ids: Array = []
var menu_index: int = 0
var controls_from: String = "pause"
var match_overlay_args: Dictionary = {}
var leaving: bool = false

# Training practice room state. The dummy behavior, box overlay and input history live
# here; the HUD and TrainingOverlay read them directly while the battle runs.
var training_dummy: String = "stand"
var training_hitboxes: bool = false
var training_input_history: bool = true
var training_last_hits: int = 0
var training_last_dmg: float = 0.0
var training_best_hits: int = 0
var training_best_dmg: float = 0.0
var training_input_log: Array = []
var training_last_dir: String = "NEUTRAL"
var training_overlay: TrainingOverlay = null

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	mode = str(GameState.mode)
	if mode == "arcade" and GameState.arcade_ladder.is_empty():
		GameState.start_arcade(GameState.p1_char)
	p2_is_cpu = mode in GameState.CPU_MODES
	difficulty = GameState.mode_skill_for(mode)
	rounds_to_win = 1 if mode in GameState.SCORE_MODES else GameData.ROUNDS_TO_WIN
	stage_info = GameData.get_stage(GameState.stage_index)
	bout_label = _make_bout_label()
	_refresh_pads()

	world = Node2D.new()
	world.name = "World"
	add_child(world)

	stage = Stage.new()
	stage.name = "Stage"
	world.add_child(stage)
	stage.setup(GameState.stage_index)

	p1 = Fighter.new()
	p1.name = "Player1"
	world.add_child(p1)
	p1.setup(0, GameState.p1_char, false, self)

	p2 = Fighter.new()
	p2.name = "Player2"
	world.add_child(p2)
	p2.setup(1, GameState.p2_char, GameState.p1_char == GameState.p2_char, self)

	p1.opponent = p2
	p2.opponent = p1

	fx_layer = Node2D.new()
	fx_layer.name = "FX"
	fx_layer.z_index = 12
	fx_layer.z_as_relative = false
	world.add_child(fx_layer)

	training_overlay = TrainingOverlay.new()
	training_overlay.name = "TrainingOverlay"
	training_overlay.z_index = 11
	training_overlay.z_as_relative = false
	training_overlay.battle = self
	training_overlay.visible = false
	world.add_child(training_overlay)

	var layer := CanvasLayer.new()
	layer.name = "HudLayer"
	layer.layer = 20
	add_child(layer)
	hud = BattleHUD.new()
	hud.name = "HUD"
	layer.add_child(hud)
	hud.position = Vector2.ZERO
	hud.size = Vector2(GameData.VIEW_W, GameData.VIEW_H)
	hud.setup(p1, p2, self, stage_info, mode, bout_label)

	if p2_is_cpu:
		ai = AIController.new()
		ai.setup(p2, p1, difficulty, GameState.ai_seed_for(mode))

	AudioDirector.play_music(str(stage_info.get("music", "harbor")), true, 0.25)
	_start_match()
	if mode == "survival":
		_apply_survival_carry()


# ----------------------------------------------------------------------------
# Match / round flow
# ----------------------------------------------------------------------------
func _start_match() -> void:
	round_wins = [0, 0]
	round_number = 1
	elapsed_match = 0.0
	match_overlay_opened = false
	match_winner_idx = 0
	run_cleared = false
	run_new_record = false
	overlay_mode = ""
	menu_options_ids = []
	match_overlay_args = {}
	if mode == "training":
		training_last_hits = 0
		training_last_dmg = 0.0
		training_best_hits = 0
		training_best_dmg = 0.0
		training_input_log.clear()
		training_last_dir = "NEUTRAL"
	_clear_all_press()
	p1.reset_match(GameData.VIEW_W * 0.5 - GameData.START_X_OFFSET, 1)
	p2.reset_match(GameData.VIEW_W * 0.5 + GameData.START_X_OFFSET, -1)
	if mode == "training":
		# Start with a full super meter so every move can be tried right away.
		p1.meter = GameData.METER_MAX
		p2.meter = 0.0
	hud.setup(p1, p2, self, stage_info, mode, bout_label)
	_start_round(1)


func _round_sub() -> String:
	if p2_is_cpu or mode == "training":
		return bout_label
	return "%s  ·  %s" % [str(stage_info.get("name", "")), str(stage_info.get("subtitle", ""))]


func _make_bout_label() -> String:
	match mode:
		"arcade":
			return GameState.current_bout_label()
		"versus_cpu":
			return "VERSUS  ·  VS CPU  ·  %s" % GameState.difficulty_label(GameState.versus_cpu_difficulty)
		"survival":
			return "SURVIVAL  ·  RIVAL %d" % GameState.survival_rival_number()
		"time_attack":
			return "TIME ATTACK  ·  BOUT %d / %d" % [GameState.time_attack_bout_number(), GameState.TIME_ATTACK_BOUTS]
		"training":
			return _training_bout_label()
	return "VERSUS  ·  LOCAL 2P"


func _apply_survival_vitals(health: float, meter: float) -> void:
	p1.health = clampf(health, 1.0, p1.max_health)
	p1.meter = clampf(meter, 0.0, GameData.METER_MAX)
	hud.ghost1 = p1.health
	hud.ghost_delay[0] = 0.0
	hud.queue_redraw()


func _apply_survival_carry() -> void:
	# Survival keeps the player's health (plus a small heal) and meter between rivals.
	if GameState.survival_carry_health <= 0.0:
		return
	_apply_survival_vitals(GameState.survival_carry_health + GameState.SURVIVAL_HEAL_BETWEEN, GameState.survival_carry_meter)


func _start_round(n: int) -> void:
	round_number = n
	p1.reset_round(GameData.VIEW_W * 0.5 - GameData.START_X_OFFSET, 1)
	p2.reset_round(GameData.VIEW_W * 0.5 + GameData.START_X_OFFSET, -1)
	_clear_projectiles()
	for i in 2:
		combo_hits[i] = 0
		combo_dmg[i] = 0.0
		combo_timer[i] = 0.0
	hud.reset_for_round()
	timer_left = float(GameData.ROUND_TIME)
	round_time = 0.0
	last_timer_sec = GameData.ROUND_TIME
	phase = "intro"
	phase_time = 0.0
	intro_step = 0
	round_winner = -1
	round_end_reason = ""
	round_end_step = 0
	winner_posed = false
	perfect_shown = false
	slowmo = 1.0
	hitstop = 0.0
	super_freeze = 0.0
	shake = 0.0
	world.position = Vector2.ZERO
	if fx_layer != null:
		fx_layer.process_mode = Node.PROCESS_MODE_INHERIT
	if ai != null:
		ai.reset_round()
	_clear_all_press()
	var headline := "ROUND %d" % n
	var subtitle := _round_sub()
	var hold := 0.82
	match mode:
		"training":
			headline = "TRAINING"
			subtitle = "DUMMY: %s  ·  PRACTICE SPECIALS AND COMBOS" % training_dummy_label()
			hold = 0.95
		"versus_cpu":
			# Keep the intro line short: it sits between the two fighters.
			subtitle = "VS CPU  ·  %s" % GameState.difficulty_label(GameState.versus_cpu_difficulty)
		"survival":
			headline = "RIVAL %d" % GameState.survival_rival_number()
			subtitle = "VS %s" % str(p2.data.get("name", ""))
		"time_attack":
			headline = "BOUT %d" % GameState.time_attack_bout_number()
			subtitle = "VS %s  ·  ONE ROUND" % str(p2.data.get("name", ""))
	hud.show_announce(headline, subtitle, GameData.COL_GOLD, hold, "round", Color("ff8a1f"))
	AudioDirector.sfx("round_start", 1.0, -2.0)


func _tick_intro(real_dt: float) -> void:
	p1.update(real_dt, {})
	p2.update(real_dt, {})
	_resolve_pushboxes()
	if intro_step == 0 and phase_time >= INTRO_ROUND_TIME:
		intro_step = 1
		hud.show_announce("FIGHT!", "", GameData.COL_GOLD, 0.62, "fight", Color("ff3d4d"))
		AudioDirector.sfx("fight", 1.0, 0.0)
		phase = "fight"
		phase_time = 0.0
		_clear_all_press()
		if ai != null:
			ai.reset_round()


func _tick_fight(dt: float, real_dt: float) -> void:
	press_clock += dt
	round_time += dt
	elapsed_match += real_dt
	var training_mode: bool = mode == "training"
	if not training_mode:
		timer_left = maxf(0.0, timer_left - dt)
		var sec := int(ceil(timer_left))
		if sec != last_timer_sec:
			last_timer_sec = sec
			if sec <= 10 and sec > 0:
				AudioDirector.sfx("timer_tick", 1.0, -4.0)
	hud.show_hint = training_mode or (round_number == 1 and round_time < 9.0 and elapsed_match < 20.0)

	var in1: Dictionary = _human_input(0)
	var in2: Dictionary
	if p2_is_cpu and ai != null:
		in2 = ai.update(dt)
	elif training_mode:
		in2 = _training_dummy_input(dt)
	else:
		in2 = _human_input(1)
	if training_mode:
		_log_training_dir(p1._rel_dir(in1))

	var prev_state1: String = p1.state
	var prev_state2: String = p2.state
	p1.update(dt, in1)
	p2.update(dt, in2)
	# A buffered press is consumed when it starts an action; only that press is removed,
	# so a later press (for example LP, LP, HP) stays buffered for the next gap.
	if p1.state != prev_state1:
		_clear_consumed_press(0, p1)
	if p2.state != prev_state2:
		_clear_consumed_press(1, p2)
	_resolve_pushboxes()
	_reset_broken_combos(dt)
	_resolve_melee_hits()
	if phase == "fight":
		_update_projectiles(dt)
	if phase == "fight":
		if training_mode:
			_training_upkeep(dt)
		else:
			_check_ko_and_timer()
	if phase != "fight":
		hud.show_hint = false


func _training_upkeep(dt: float) -> void:
	# Training never ends: the timer stays at 99, the player recovers and builds meter,
	# and the dummy heals while it is not stunned so combos are easy to repeat.
	timer_left = float(GameData.ROUND_TIME)
	last_timer_sec = GameData.ROUND_TIME
	p1.health = minf(p1.max_health, float(p1.health) + 45.0 * dt)
	p1.meter = minf(GameData.METER_MAX, float(p1.meter) + 26.0 * dt)
	if p2.state in ["idle", "land", "crouch", "block", "block_crouch"] and p2.health < p2.max_health:
		p2.health = minf(p2.max_health, float(p2.health) + 38.0 * dt)


# ----------------------------------------------------------------------------
# Training practice room
# ----------------------------------------------------------------------------
func training_dummy_index() -> int:
	for i in TRAINING_DUMMY_OPTIONS.size():
		if str(TRAINING_DUMMY_OPTIONS[i]["id"]) == training_dummy:
			return i
	return 0


func training_dummy_label() -> String:
	return str(TRAINING_DUMMY_OPTIONS[training_dummy_index()]["label"])


func _training_bout_label() -> String:
	return "TRAINING  ·  DUMMY: %s" % training_dummy_label()


func set_training_dummy_mode(id: String) -> void:
	if mode != "training":
		return
	var valid := false
	for opt in TRAINING_DUMMY_OPTIONS:
		if str(opt["id"]) == id:
			valid = true
	if not valid or id == training_dummy:
		if hud != null:
			hud.queue_redraw()
		return
	training_dummy = id
	if id == "cpu":
		# Start the fighting dummy with an empty bar so it cannot open with a super.
		p2.meter = 0.0
		if ai == null:
			ai = AIController.new()
			ai.setup(p2, p1, TRAINING_CPU_SKILL, TRAINING_CPU_SEED)
		else:
			ai.reset_round()
	elif ai != null:
		ai = null
	bout_label = _training_bout_label()
	if hud != null:
		hud.bout_label = bout_label
		hud.queue_redraw()
	if training_overlay != null:
		training_overlay.refresh()


func cycle_training_dummy(dir: int) -> void:
	if mode != "training":
		return
	var n := TRAINING_DUMMY_OPTIONS.size()
	var next_idx := posmod(training_dummy_index() + dir, n)
	set_training_dummy_mode(str(TRAINING_DUMMY_OPTIONS[next_idx]["id"]))


func _training_dummy_input(dt: float) -> Dictionary:
	match training_dummy:
		"cpu":
			if ai != null:
				return ai.update(dt)
		"block_low", "block_high":
			if not _training_guard_needed(dt):
				return {}
			var back := "left" if p2.facing == 1 else "right"
			var inp := {"left": false, "right": false, "up": false, "down": false}
			inp[back] = true
			if training_dummy == "block_low":
				inp["down"] = true
			return inp
	return {}


func _training_guard_needed(dt: float) -> bool:
	# Hold guard only when a hit could land this frame or the next, so a standing blocker
	# does not walk itself backwards across the stage while the player is idle. The
	# margins grow with the frame time and the projectile speed so slow frames still block.
	if p1 == null or p2 == null:
		return false
	var step: float = minf(dt, 0.05)
	if p1.state in ["attack", "dp"] and not p1.attack.is_empty() and not bool(p1.attack_connected) and p1.attack.has("box"):
		var hb: Rect2 = p2.get_hurtbox()
		var margin: float = 24.0 + 900.0 * step
		if hb.size.x > 0.1 and hb.size.y > 0.1 and p1.box_rect_for(p1.attack).grow(margin).intersects(hb):
			return true
	for proj in projectiles:
		if proj == null or not is_instance_valid(proj) or not proj.alive or proj.owner_fighter != p1:
			continue
		var ph: Rect2 = proj.get_hitbox()
		var pmargin: float = maxf(36.0, float(proj.speed) * step + 12.0)
		if ph.size.x > 0.1 and ph.size.y > 0.1 and ph.grow(pmargin).intersects(p2.get_hurtbox()):
			return true
	return false


func set_training_hitboxes(on: bool) -> void:
	training_hitboxes = on
	if training_overlay != null:
		training_overlay.refresh()
	if hud != null:
		hud.queue_redraw()


func toggle_training_hitboxes() -> void:
	set_training_hitboxes(not training_hitboxes)


func set_training_input_history(on: bool) -> void:
	training_input_history = on
	if hud != null:
		hud.queue_redraw()


func toggle_training_input_history() -> void:
	set_training_input_history(not training_input_history)


func _push_training_input(text: String, kind: String = "button") -> void:
	training_input_log.append({"text": text, "kind": kind, "t": elapsed_match})
	while training_input_log.size() > TRAINING_INPUT_LOG_MAX:
		training_input_log.pop_front()


func _log_training_dir(d: int) -> void:
	# Record a relative direction change for the input history. NEUTRAL clears the last
	# direction but is not listed, so repeating a direction after a gap shows up again.
	var tok := str(TRAINING_DIR_TOKENS.get(d, "NEUTRAL"))
	if tok == training_last_dir:
		return
	training_last_dir = tok
	if tok == "NEUTRAL":
		return
	_push_training_input(tok, "dir")


func reset_training_positions() -> void:
	# Reset positions, health, projectiles and the combo/input readouts. The player's
	# meter and the best combo record stay; the timer and training rules keep running.
	if mode != "training" or p1 == null or p2 == null:
		return
	_clear_projectiles()
	p1.reset_round(GameData.VIEW_W * 0.5 - GameData.START_X_OFFSET, 1)
	p2.reset_round(GameData.VIEW_W * 0.5 + GameData.START_X_OFFSET, -1)
	p2.meter = 0.0
	hitstop = 0.0
	shake = 0.0
	world.position = Vector2.ZERO
	if super_freeze > 0.0 or (hud != null and hud.super_cine_active):
		super_freeze = 0.0
		if hud != null:
			hud.super_cine_active = false
		if fx_layer != null:
			fx_layer.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 2:
		combo_hits[i] = 0
		combo_dmg[i] = 0.0
		combo_timer[i] = 0.0
		if hud != null:
			hud.set_combo(i, 0, 0.0)
	training_last_hits = 0
	training_last_dmg = 0.0
	training_input_log.clear()
	training_last_dir = "NEUTRAL"
	_clear_all_press()
	if ai != null:
		ai.reset_round()
	if hud != null:
		hud.reset_for_round()
	if training_overlay != null:
		training_overlay.queue_redraw()


func _end_round(winner_idx: int, reason: String) -> void:
	if phase != "fight":
		return
	phase = "round_end"
	phase_time = 0.0
	round_winner = winner_idx
	round_end_reason = reason
	round_end_step = 0
	winner_posed = false
	perfect_shown = false
	hud.show_hint = false
	_clear_all_press()
	_clear_projectiles()
	# Supers still in startup must not resolve after the round is over: cancel them,
	# refund the meter, and stop any cut-in so TIME UP / K.O. is shown cleanly.
	p1.cancel_super_startup()
	p2.cancel_super_startup()
	if super_freeze > 0.0 or hud.super_cine_active:
		super_freeze = 0.0
		hud.super_cine_active = false
		if fx_layer != null:
			fx_layer.process_mode = Node.PROCESS_MODE_INHERIT
	if reason == "ko" or reason == "double_ko":
		slowmo = 0.22 if reason == "ko" else 0.26
		hitstop = maxf(hitstop, 0.14)
		if reason == "ko":
			hud.show_announce("K.O.", "", Color("ff4b3e"), 1.35, "ko", Color("ffb03b"))
		else:
			hud.show_announce("DOUBLE K.O.", "", Color("ff4b3e"), 1.1, "ko", Color("ffb03b"))
		AudioDirector.sfx("ko", 1.0, 0.0)
		hud.flash(Color(1, 1, 1, 1), 0.32)
		add_shake(16.0)
	else:
		slowmo = 1.0
		hud.show_announce("TIME UP", "", GameData.COL_CREAM, 1.15, "time", Color("ff8a1f"))
		AudioDirector.sfx("round_start", 0.8, -4.0)


func _tick_round_end(real_dt: float, dt: float) -> void:
	hud.show_hint = false
	p1.update(dt, {})
	p2.update(dt, {})
	if round_winner >= 0:
		var w = p1 if round_winner == 0 else p2
		var pose_at := 0.95 if round_end_reason == "ko" else 0.42
		if not winner_posed and phase_time >= pose_at:
			winner_posed = true
			w.enter_win()
		if round_end_reason == "ko" and not perfect_shown and phase_time >= 1.22:
			if w.health >= w.max_health - 0.01:
				perfect_shown = true
				hud.show_announce("PERFECT!", "", GameData.COL_GOLD, 1.05, "perfect", Color("ff8a1f"))
				AudioDirector.sfx("perfect", 1.0, 0.0)
		var resolve_at := 2.1
		if round_end_reason == "ko" and perfect_shown:
			resolve_at = 2.3
		elif round_end_reason == "time":
			resolve_at = 1.55
		if phase_time >= resolve_at:
			_resolve_round()
		return
	# Draw: replay the round with no points awarded.
	if round_end_step == 0 and phase_time >= 1.15:
		round_end_step = 1
		hud.show_announce("DRAW", "ROUND WILL BE REPLAYED", GameData.COL_CREAM, 0.95, "draw", Color("ff8a1f"))
		AudioDirector.sfx("ui_back", 0.8, -2.0)
	if round_end_step == 1 and phase_time >= 2.15:
		_replay_round()


func _resolve_round() -> void:
	if round_winner < 0:
		_replay_round()
		return
	round_wins[round_winner] = int(round_wins[round_winner]) + 1
	AudioDirector.sfx("ui_confirm", 1.0, -4.0)
	if mode == "survival":
		if round_winner == 0:
			GameState.advance_survival(float(p1.health), float(p1.meter))
			_go_scene(BATTLE_SCENE)
		else:
			_start_match_end()
		return
	if mode == "time_attack":
		if round_winner == 0:
			var more_bouts: bool = GameState.finish_time_attack_bout(round_time)
			if more_bouts:
				_go_scene(BATTLE_SCENE)
			else:
				run_cleared = true
				run_new_record = GameState.submit_time_attack_record()
				_start_match_end()
		else:
			GameState.abandon_time_attack_bout(round_time)
			_start_match_end()
		return
	if int(round_wins[round_winner]) >= rounds_to_win:
		_start_match_end()
	else:
		_start_round(round_number + 1)


func _replay_round() -> void:
	# A Survival draw replays the same rival with the health and meter the player had
	# (at least 1 HP after a double KO), so a draw cannot be used as a free full heal.
	# A Time Attack draw replays the same bout and keeps the fight time already spent.
	var keep_health: float = float(p1.health)
	var keep_meter: float = float(p1.meter)
	var keep_time: float = float(round_time)
	_start_round(round_number)
	if mode == "survival":
		_apply_survival_vitals(maxf(keep_health, 1.0), keep_meter)
	elif mode == "time_attack":
		round_time = keep_time


func _start_match_end() -> void:
	phase = "match_end"
	phase_time = 0.0
	slowmo = 1.0
	match_winner_idx = 0 if int(round_wins[0]) > int(round_wins[1]) else 1
	match_overlay_opened = false
	GameState.last_match_winner = match_winner_idx + 1
	hud.show_hint = false
	_clear_all_press()
	_clear_projectiles()
	var track := "victory"
	if p2_is_cpu and match_winner_idx == 1:
		track = "defeat"
	AudioDirector.play_sting(track)


func _tick_match_end(real_dt: float) -> void:
	p1.update(real_dt, {})
	p2.update(real_dt, {})
	if not match_overlay_opened and phase_time >= 0.85:
		match_overlay_opened = true
		_open_match_menu()


func _check_ko_and_timer() -> void:
	if phase != "fight":
		return
	var p1_down: bool = p1.health <= 0.0
	var p2_down: bool = p2.health <= 0.0
	if p1_down and p2_down:
		_end_round(-1, "double_ko")
	elif p2_down:
		_end_round(0, "ko")
	elif p1_down:
		_end_round(1, "ko")
	elif timer_left <= 0.0:
		var f1: float = float(p1.health) / float(p1.max_health)
		var f2: float = float(p2.health) / float(p2.max_health)
		if absf(f1 - f2) < 0.002:
			_end_round(-1, "time")
		elif f1 > f2:
			_end_round(0, "time")
		else:
			_end_round(1, "time")


# ----------------------------------------------------------------------------
# Frame update
# ----------------------------------------------------------------------------
func _process(delta: float) -> void:
	if leaving:
		return
	var real_dt: float = minf(delta, 0.045)
	frame_count += 1
	if frame_count % 30 == 0:
		_refresh_pads()
	_poll_pad_edges()
	if overlay_mode != "":
		overlay_delay = maxf(0.0, overlay_delay - real_dt)
		return
	if super_freeze > 0.0:
		super_freeze -= real_dt
		var remain := maxf(super_freeze, 0.0)
		hud.super_cine_t = float(hud.super_cine_total) - remain
		if super_freeze <= 0.0:
			super_freeze = 0.0
			hud.super_cine_active = false
			fx_layer.process_mode = Node.PROCESS_MODE_INHERIT
		return
	_update_shake(real_dt)
	if hitstop > 0.0:
		hitstop = maxf(0.0, hitstop - real_dt)
		return
	var dt: float = real_dt * slowmo
	phase_time += real_dt
	if slowmo < 1.0:
		slowmo = move_toward(slowmo, 1.0, real_dt * 2.2)
	match phase:
		"intro":
			_tick_intro(real_dt)
		"fight":
			_tick_fight(dt, real_dt)
		"round_end":
			_tick_round_end(real_dt, dt)
		"match_end":
			_tick_match_end(real_dt)


# ----------------------------------------------------------------------------
# Input
# ----------------------------------------------------------------------------
func _refresh_pads() -> void:
	var pads: Array = Input.get_connected_joypads()
	pads.sort()
	p1_pad = int(pads[0]) if pads.size() >= 1 else -1
	if p2_is_cpu:
		p2_pad = -1
	else:
		p2_pad = int(pads[1]) if pads.size() >= 2 else -1


func _pad_up(pad: int) -> bool:
	if pad == -1:
		return false
	var ay := Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y)
	return ay < -0.45 or Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_UP)


func _poll_pad_edges() -> void:
	for idx in 2:
		var pad := p1_pad if idx == 0 else p2_pad
		var up_now := _pad_up(pad)
		if up_now and not bool(pad_prev_up[idx]) and phase == "fight" and overlay_mode == "" and super_freeze <= 0.0:
			press_buffers[idx]["jump"] = press_clock + PRESS_BUFFER_TIME
		pad_prev_up[idx] = up_now


func _clear_press(idx: int) -> void:
	press_buffers[idx] = {}


func _clear_consumed_press(idx: int, f: Fighter) -> void:
	var b: Dictionary = press_buffers[idx]
	# A dash press is spent once the fighter starts a dash, attack, dp, super or jump.
	if f.state in ["dash", "attack", "dp", "super", "jump"]:
		b.erase("dash_l")
		b.erase("dash_r")
	match f.state:
		"attack":
			if f.attack_key == "special":
				for a in ATTACK_KEYS:
					b.erase(a)
			else:
				var key: String = f.attack_key
				if key.length() >= 2:
					b.erase(key.substr(key.length() - 2))
		"dp":
			for a in ATTACK_KEYS:
				b.erase(a)
		"super":
			b.erase("super")
		"jump":
			b.erase("jump")


func _clear_all_press() -> void:
	press_buffers = [{}, {}]
	pad_prev_up = [true, true]
	for i in 2:
		dash_tap_dir[i] = 0
		dash_tap_time[i] = 0.0
		dash_tap_armed[i] = false
		dash_tap_prev_l[i] = false
		dash_tap_prev_r[i] = false


func _press(idx: int, action: String) -> void:
	if idx < 0 or idx > 1:
		return
	press_buffers[idx][action] = press_clock + PRESS_BUFFER_TIME


func _read_held(idx: int) -> Dictionary:
	var left := false
	var right := false
	var up := false
	var down := false
	# Read physical key positions (US layout), not key labels. The WASD cluster then stays
	# in the same physical place on other layouts (for example ZQSD caps on AZERTY).
	if idx == 0:
		left = Input.is_physical_key_pressed(KEY_A)
		right = Input.is_physical_key_pressed(KEY_D)
		up = Input.is_physical_key_pressed(KEY_W)
		down = Input.is_physical_key_pressed(KEY_S)
	else:
		left = Input.is_physical_key_pressed(KEY_LEFT)
		right = Input.is_physical_key_pressed(KEY_RIGHT)
		up = Input.is_physical_key_pressed(KEY_UP)
		down = Input.is_physical_key_pressed(KEY_DOWN)
	var pad := p1_pad if idx == 0 else p2_pad
	if pad != -1:
		var ax := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y)
		left = left or ax < -0.4 or Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_LEFT)
		right = right or ax > 0.4 or Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_RIGHT)
		up = up or ay < -0.45 or Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_UP)
		down = down or ay > 0.45 or Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_DOWN)
	return {"left": left, "right": right, "up": up, "down": down}


func _human_input(idx: int) -> Dictionary:
	var held := _read_held(idx)
	var b: Dictionary = press_buffers[idx]
	# Presses stay valid for a short window so an attack pressed during recovery comes out
	# on the first free frame instead of being dropped. Attack buttons pressed while a
	# grounded normal attack is still playing (for example a fast LP, LP, HP chain) stay
	# queued until that attack ends, so the follow-up is never lost to the buffer timeout.
	# Air normals, specials and other states keep the plain short window: an air normal
	# ends in the air, so refreshing it would let the press fire after landing.
	var f: Fighter = p1 if idx == 0 else p2
	var chaining: bool = f != null and f.state == "attack" and f.attack_key != "special" and not bool(f.attack.get("air", false))
	for key in b.keys():
		if chaining and key in ATTACK_KEYS:
			b[key] = press_clock + PRESS_BUFFER_TIME
		elif float(b[key]) <= press_clock:
			b.erase(key)
	# Double-tap detection runs before the input is built, so a dash registered on this
	# tick is part of the same input.
	_track_dash_taps(idx, held)
	var dash := 0
	if b.has("dash_l") or b.has("dash_r"):
		if b.has("dash_l") and b.has("dash_r"):
			dash = -1 if float(b["dash_l"]) > float(b["dash_r"]) else 1
		elif b.has("dash_l"):
			dash = -1
		else:
			dash = 1
	var inp := {
		"left": bool(held.left), "right": bool(held.right), "up": bool(held.up), "down": bool(held.down),
		"jump": b.has("jump"), "lp": b.has("lp"), "hp": b.has("hp"), "lk": b.has("lk"), "hk": b.has("hk"),
		"super": b.has("super"), "special": 0, "dash": dash
	}
	return inp


func _track_dash_taps(idx: int, held: Dictionary) -> void:
	# A dash is a double tap: press a direction, release it to neutral (no left, right or
	# down), then press the same direction again within DASH_TAP_WINDOW. Holding a
	# direction is never a tap, and a direction change without a neutral gap (a quarter
	# circle or dragon punch motion) is not a double tap either.
	var left := bool(held.get("left", false))
	var right := bool(held.get("right", false))
	var down := bool(held.get("down", false))
	var press_l: bool = left and not bool(dash_tap_prev_l[idx])
	var press_r: bool = right and not bool(dash_tap_prev_r[idx])
	dash_tap_prev_l[idx] = left
	dash_tap_prev_r[idx] = right
	var dir: int = int(dash_tap_dir[idx])
	if dir != 0 and press_clock - float(dash_tap_time[idx]) > DASH_TAP_WINDOW:
		dir = 0
		dash_tap_armed[idx] = false
	if dir != 0:
		var holding: bool = (dir == -1 and left) or (dir == 1 and right)
		if not holding:
			if not left and not right and not down:
				dash_tap_armed[idx] = true
		elif bool(dash_tap_armed[idx]):
			_register_dash_press(idx, dir)
			dir = 0
			dash_tap_armed[idx] = false
	if press_l or press_r:
		var pressed := -1 if press_l else 1
		if dir != pressed:
			# A new first tap (or the other direction) replaces a pending tap that has
			# not been armed yet.
			dir = pressed
			dash_tap_time[idx] = press_clock
			dash_tap_armed[idx] = false
	dash_tap_dir[idx] = dir


func _dash_input_allowed(f: Fighter) -> bool:
	# Keep a dash press in the short press buffer only when the fighter can dash now or
	# when the current grounded move or landing ends in a free state.
	if f == null:
		return false
	if f.can_start_dash(not f.grounded):
		return true
	if not f.grounded:
		return false
	return f.state == "land" or (f.state == "attack" and not bool(f.attack.get("air", false)))


func _register_dash_press(idx: int, dir: int) -> void:
	var f: Fighter = p1 if idx == 0 else p2
	if not _dash_input_allowed(f):
		return
	_press(idx, "dash_r" if dir > 0 else "dash_l")
	if mode == "training" and idx == 0:
		_push_training_input("DASH FWD" if dir == int(f.facing) else "DASH BACK", "button")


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
	if event is InputEventKey and event.echo:
		return
	if overlay_mode != "":
		_overlay_input(event)
		return
	if event is InputEventKey and event.pressed and _key_is(event, KEY_ESCAPE):
		if phase in ["fight", "intro"] and super_freeze <= 0.0:
			_open_pause()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if phase in ["fight", "intro"] and super_freeze <= 0.0:
			_open_pause()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if phase in ["fight", "intro"] and super_freeze <= 0.0:
			_open_pause()
			get_viewport().set_input_as_handled()
		return
	if mode == "training" and super_freeze <= 0.0 and phase in ["fight", "intro"]:
		if event is InputEventKey and event.pressed:
			var picked := -1
			if _key_is(event, KEY_1):
				picked = 0
			elif _key_is(event, KEY_2):
				picked = 1
			elif _key_is(event, KEY_3):
				picked = 2
			elif _key_is(event, KEY_4):
				picked = 3
			if picked >= 0:
				set_training_dummy_mode(str(TRAINING_DUMMY_OPTIONS[picked]["id"]))
				AudioDirector.sfx("ui_move", 1.0, -5.0)
				get_viewport().set_input_as_handled()
				return
			if _key_is(event, KEY_5):
				toggle_training_hitboxes()
				AudioDirector.sfx("ui_move", 1.0, -5.0)
				get_viewport().set_input_as_handled()
				return
			if _key_is(event, KEY_6):
				toggle_training_input_history()
				AudioDirector.sfx("ui_move", 1.0, -5.0)
				get_viewport().set_input_as_handled()
				return
			if _key_is(event, KEY_R) and phase == "fight":
				reset_training_positions()
				AudioDirector.sfx("ui_confirm", 1.0, -5.0)
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK and phase == "fight":
			if p1_pad != -1 and event.device == p1_pad:
				reset_training_positions()
				AudioDirector.sfx("ui_confirm", 1.0, -5.0)
				get_viewport().set_input_as_handled()
				return
	if phase != "fight" or super_freeze > 0.0:
		return
	if event is InputEventKey and event.pressed:
		for action in P1_ACTIONS.keys():
			if _key_is(event, int(P1_ACTIONS[action])):
				_press(0, str(action))
				if mode == "training" and str(action) in ["lp", "hp", "lk", "hk", "super"]:
					_push_training_input(str(action).to_upper(), "button")
				return
		if not p2_is_cpu:
			for action2 in P2_ACTIONS.keys():
				if _key_is(event, int(P2_ACTIONS[action2])):
					_press(1, str(action2))
					return
	elif event is InputEventJoypadButton and event.pressed:
		var dev: int = event.device
		var btn: int = event.button_index
		if btn == JOY_BUTTON_START:
			return
		if PAD_ACTIONS.has(btn):
			var act := str(PAD_ACTIONS[btn])
			if p1_pad != -1 and dev == p1_pad:
				_press(0, act)
				if mode == "training" and act in ["lp", "hp", "lk", "hk", "super"]:
					_push_training_input(act.to_upper(), "button")
			elif (not p2_is_cpu) and p2_pad != -1 and dev == p2_pad:
				_press(1, act)


func _open_pause() -> void:
	if overlay_mode != "":
		return
	_clear_all_press()
	_show_pause_menu()
	AudioDirector.sfx("pause", 1.0, -2.0)


func is_paused() -> bool:
	# Pause menu, the training options page and the controls page opened from pause
	# freeze the whole fight.
	return overlay_mode == "pause" or overlay_mode == "training_opts" or (overlay_mode == "controls" and controls_from == "pause")


func _apply_pause_state() -> void:
	# Freeze stage particles and effects while paused; the HUD checks is_paused() itself.
	# FX stay disabled if a super cinematic already owns the FX layer.
	var paused := is_paused()
	if stage != null:
		stage.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	if fx_layer != null and super_freeze <= 0.0:
		fx_layer.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT


func _show_pause_menu() -> void:
	overlay_mode = "pause"
	overlay_delay = 0.16
	menu_index = 0
	if mode == "training":
		menu_options_ids = ["resume", "training_options", "controls", "quit"]
		hud.set_menu_index(0)
		hud.show_overlay("pause", ["RESUME", "TRAINING OPTIONS", "CONTROLS", "QUIT TO MENU"], "", "", "", GameData.COL_GOLD)
	else:
		menu_options_ids = ["resume", "controls", "quit"]
		hud.set_menu_index(0)
		hud.show_overlay("pause", ["RESUME", "CONTROLS", "QUIT TO MENU"], "", "", "", GameData.COL_GOLD)
	_apply_pause_state()


func _close_overlay() -> void:
	overlay_mode = ""
	overlay_delay = 0.0
	hud.hide_overlay()
	_clear_all_press()
	_apply_pause_state()


func _option_at(pos: Vector2) -> int:
	var rects: Array = hud.get_option_rects()
	for i in rects.size():
		if (rects[i] as Rect2).has_point(pos):
			return i
	return -1


func _move_menu(dir: int) -> void:
	var count := menu_options_ids.size()
	if count <= 0:
		return
	menu_index = posmod(menu_index + dir, count)
	hud.set_menu_index(menu_index)
	AudioDirector.sfx("ui_move", 1.0, -7.0)


func _activate_current() -> void:
	if overlay_delay > 0.0 or menu_index < 0 or menu_index >= menu_options_ids.size():
		return
	AudioDirector.sfx("ui_confirm", 1.0, -3.0)
	_do_menu_action(str(menu_options_ids[menu_index]))


func _overlay_cancel() -> void:
	if overlay_mode == "pause":
		AudioDirector.sfx("ui_back", 1.0, -4.0)
		_close_overlay()
	elif overlay_mode == "training_opts":
		AudioDirector.sfx("ui_back", 1.0, -4.0)
		_show_pause_menu()
	elif overlay_mode == "controls":
		_controls_back()


func _controls_back() -> void:
	AudioDirector.sfx("ui_back", 1.0, -4.0)
	if controls_from == "pause":
		_show_pause_menu()
	elif controls_from == "match_over":
		_restore_match_menu()
	else:
		_close_overlay()


func _restore_match_menu() -> void:
	overlay_mode = "match_over"
	overlay_delay = 0.2
	menu_index = 0
	menu_options_ids = match_overlay_args.get("ids", [])
	hud.set_menu_index(0)
	hud.show_overlay("match_over",
		match_overlay_args.get("options", []),
		str(match_overlay_args.get("title", "")),
		str(match_overlay_args.get("sub", "")),
		str(match_overlay_args.get("tag", "")),
		match_overlay_args.get("color", GameData.COL_GOLD),
		str(match_overlay_args.get("score", "")),
		match_overlay_args.get("portrait", null),
		str(match_overlay_args.get("char_name", "")),
		str(match_overlay_args.get("char_title", "")))
	_apply_pause_state()


func _open_match_menu() -> void:
	if mode in GameState.SCORE_MODES:
		_open_score_menu()
		return
	var winner = p1 if match_winner_idx == 0 else p2
	var wd: Dictionary = winner.data
	var title := ""
	var sub := ""
	var tag := ""
	var col: Color = wd.get("color", Color("ffd23f"))
	var score := "ROUNDS  %d — %d" % [int(round_wins[0]), int(round_wins[1])]
	var labels: Array = []
	var ids: Array = []
	var st_name := str(stage_info.get("name", ""))
	if mode == "versus_cpu":
		title = "%s WINS!" % str(wd.get("name", ""))
		tag = "VERSUS CPU  ·  %s  ·  %s" % [GameState.difficulty_label(GameState.versus_cpu_difficulty), st_name]
		sub = "\"%s\"\nA clean best-of-three set on %s." % [str(wd.get("win_quote", "")), st_name]
		labels = ["REMATCH", "CHARACTER SELECT", "MAIN MENU"]
		ids = ["rematch", "character_select", "main_menu"]
	elif mode == "arcade":
		if match_winner_idx == 0:
			if GameState.has_next_bout():
				var next_idx: int = GameState.arcade_index + 1
				var next_opp: String = str(GameState.arcade_ladder[next_idx])
				var next_data: Dictionary = GameData.get_char(next_opp)
				title = "%s WINS!" % str(wd.get("name", ""))
				tag = "ARCADE MODE  ·  %s  ·  %s" % [GameState.difficulty_label(GameState.arcade_difficulty), GameState.current_bout_label()]
				sub = "Bout cleared! Next up: %s at %s.\nThe ladder continues — keep your meter hot." % [str(next_data.get("name", "")), str(GameData.get_stage(int(GameState.ARCADE_STAGES[next_idx])).get("name", ""))]
				labels = ["NEXT FIGHT", "MAIN MENU"]
				ids = ["next", "main_menu"]
			else:
				title = "ARCADE CHAMPION!"
				tag = "NEON RIVALS  ·  ARCADE MODE  ·  %s" % GameState.difficulty_label(GameState.arcade_difficulty)
				sub = "You conquered all three bouts of the ladder with %s!\n\"%s\"" % [str(wd.get("name", "")), str(wd.get("win_quote", ""))]
				labels = ["PLAY AGAIN", "MAIN MENU"]
				ids = ["play_again", "main_menu"]
				col = Color("ffd23f")
		else:
			title = "%s WINS!" % str(wd.get("name", ""))
			tag = "ARCADE MODE  ·  %s  ·  %s" % [GameState.difficulty_label(GameState.arcade_difficulty), GameState.current_bout_label()]
			sub = "Your run ends here.\n\"%s\"\nShake it off and step back into the ring." % str(wd.get("win_quote", ""))
			labels = ["RETRY FIGHT", "MAIN MENU"]
			ids = ["retry", "main_menu"]
	else:
		title = "%s WINS!" % str(wd.get("name", ""))
		tag = "VERSUS MODE  ·  %s" % st_name
		sub = "\"%s\"\nA clean best-of-three set on %s." % [str(wd.get("win_quote", "")), st_name]
		labels = ["REMATCH", "CHARACTER SELECT", "MAIN MENU"]
		ids = ["rematch", "character_select", "main_menu"]
	var ptex: Texture2D = hud.p1_portrait if match_winner_idx == 0 else hud.p2_portrait
	match_overlay_args = {
		"options": labels, "ids": ids, "title": title, "sub": sub, "tag": tag, "color": col,
		"score": score, "portrait": ptex, "char_name": str(wd.get("name", "")),
		"char_title": "%s  ·  %s" % [str(wd.get("title", "")), str(wd.get("country", ""))]
	}
	_restore_match_menu()


func _open_score_menu() -> void:
	# Result overlay for the two score modes: Survival and Time Attack.
	var me: Dictionary = p1.data
	var col: Color = Color("ffd23f")
	var title := ""
	var sub := ""
	var tag := ""
	var score := ""
	var labels: Array = ["PLAY AGAIN", "MAIN MENU"]
	var ids: Array = ["play_again", "main_menu"]
	if mode == "survival":
		var wins: int = GameState.survival_wins
		tag = "NEON RIVALS  ·  SURVIVAL MODE"
		title = "SURVIVAL OVER"
		score = "SCORE  %d  ·  RIVALS  %d" % [GameState.survival_score, wins]
		sub = "You beat %d rival%s for %d points." % [wins, "" if wins == 1 else "s", GameState.survival_score]
		if bool(GameState.survival_record_beaten):
			sub += "\nNEW BEST SCORE!"
		elif GameState.best_survival_score > 0:
			sub += "\nBest: %d points  ·  %d rivals" % [GameState.best_survival_score, GameState.best_survival_rivals]
		else:
			sub += "\nBest score: 0"
		col = Color("ff7a1a")
	elif mode == "time_attack":
		tag = "NEON RIVALS  ·  TIME ATTACK"
		var time_txt := GameState.format_time(GameState.time_attack_total)
		score = "TIME  %s" % time_txt
		if run_cleared:
			title = "TIME ATTACK CLEAR!"
			sub = "You cleared all three rivals in %s." % time_txt
			if run_new_record:
				sub += "\nNEW BEST TIME!"
			else:
				sub += "\nBest time: %s" % GameState.format_time(GameState.best_time_attack_time)
			col = Color("4de8f0")
		else:
			title = "TIME ATTACK FAILED"
			var lost_on: int = GameState.time_attack_bout_number()
			sub = "Your run ended on bout %d of %d.\nBeat all three rivals to set a time." % [lost_on, GameState.TIME_ATTACK_BOUTS]
			labels = ["RETRY RUN", "MAIN MENU"]
			col = Color("ff5e7a")
	match_overlay_args = {
		"options": labels, "ids": ids, "title": title, "sub": sub, "tag": tag, "color": col,
		"score": score, "portrait": hud.p1_portrait, "char_name": str(me.get("name", "")),
		"char_title": "%s  ·  %s" % [str(me.get("title", "")), str(me.get("country", ""))]
	}
	_restore_match_menu()


func _do_menu_action(id: String) -> void:
	if overlay_mode == "training_opts":
		_training_option_change(id, 0)
		return
	match id:
		"resume":
			_close_overlay()
		"training_options":
			_open_training_options()
		"controls":
			controls_from = "pause" if overlay_mode == "pause" else overlay_mode
			overlay_mode = "controls"
			overlay_delay = 0.12
			hud.show_overlay("controls")
			hud.set_menu_index(0)
			_apply_pause_state()
		"quit", "main_menu":
			_go_scene("res://scenes/main_menu.tscn")
		"next":
			if GameState.next_bout():
				_go_scene(BATTLE_SCENE)
			else:
				GameState.start_arcade(GameState.arcade_player_char)
				_go_scene(BATTLE_SCENE)
		"retry":
			GameState.retry_bout()
			_go_scene(BATTLE_SCENE)
		"play_again":
			match mode:
				"survival":
					GameState.start_survival(GameState.p1_char)
				"time_attack":
					GameState.start_time_attack(GameState.p1_char)
				_:
					GameState.start_arcade(GameState.arcade_player_char)
			_go_scene(BATTLE_SCENE)
		"rematch":
			_go_scene(BATTLE_SCENE)
		"character_select":
			_go_scene("res://scenes/character_select.tscn")
		_:
			_close_overlay()


func _open_training_options() -> void:
	if mode != "training":
		return
	overlay_mode = "training_opts"
	overlay_delay = 0.12
	menu_index = 0
	menu_options_ids = []
	var labels: Array = []
	for row in TRAINING_OPTION_ROWS:
		menu_options_ids.append(str(row["id"]))
		labels.append(str(row["label"]))
	hud.set_menu_index(0)
	hud.show_overlay("training_opts", labels, "", "", "", GameData.COL_GOLD)
	_apply_pause_state()


func _adjust_menu(dir: int) -> void:
	# Left/right only adjusts rows that hold a value; action rows ignore it.
	var id := str(menu_options_ids[menu_index])
	if id in ["dummy", "hitboxes", "inputs"]:
		AudioDirector.sfx("ui_move", 1.0, -3.0)
		_training_option_change(id, dir)


func _training_option_change(id: String, step: int) -> void:
	# step 0 = confirm (its sound comes from _activate_current); +-1 = left/right adjust.
	match id:
		"dummy":
			cycle_training_dummy(1 if step == 0 else step)
		"hitboxes":
			toggle_training_hitboxes()
		"inputs":
			toggle_training_input_history()
		"reset":
			if step == 0:
				reset_training_positions()
		"back":
			if step == 0:
				_overlay_cancel()


func _go_scene(path: String) -> void:
	leaving = true
	overlay_mode = ""
	if hud != null:
		hud.hide_overlay()
	get_tree().change_scene_to_file(path)


func _overlay_input(event: InputEvent) -> void:
	# Controls overlay: any back gesture returns to the previous overlay.
	if overlay_mode == "controls":
		if overlay_delay > 0.0:
			return
		var back := false
		if event is InputEventKey and event.pressed and (_key_is(event, KEY_ESCAPE) or _key_is(event, KEY_BACKSPACE)):
			back = true
		elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]:
			back = true
		elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			back = true
		if back:
			_controls_back()
		return
	if event is InputEventMouseMotion:
		if overlay_delay > 0.0:
			return
		var mi := _option_at(event.position)
		if mi >= 0 and mi != menu_index:
			menu_index = mi
			hud.set_menu_index(menu_index)
			AudioDirector.sfx("ui_move", 1.0, -8.0)
		return
	if overlay_delay > 0.0:
		return
	# Only the training options page has left/right adjustment on a row.
	var adjusting: bool = overlay_mode == "training_opts"
	if event is InputEventKey and event.pressed:
		if _key_is(event, KEY_UP) or _key_is(event, KEY_W):
			_move_menu(-1)
		elif _key_is(event, KEY_DOWN) or _key_is(event, KEY_S):
			_move_menu(1)
		elif adjusting and (_key_is(event, KEY_LEFT) or _key_is(event, KEY_A)):
			_adjust_menu(-1)
		elif adjusting and (_key_is(event, KEY_RIGHT) or _key_is(event, KEY_D)):
			_adjust_menu(1)
		elif _key_is(event, KEY_ENTER) or _key_is(event, KEY_KP_ENTER) or _key_is(event, KEY_SPACE) or _key_is(event, KEY_F) or _key_is(event, KEY_J):
			_activate_current()
		elif _key_is(event, KEY_ESCAPE) or _key_is(event, KEY_BACKSPACE):
			_overlay_cancel()
	elif event is InputEventJoypadButton and event.pressed:
		var btn: int = event.button_index
		if btn == JOY_BUTTON_DPAD_UP:
			_move_menu(-1)
		elif btn == JOY_BUTTON_DPAD_DOWN:
			_move_menu(1)
		elif adjusting and btn == JOY_BUTTON_DPAD_LEFT:
			_adjust_menu(-1)
		elif adjusting and btn == JOY_BUTTON_DPAD_RIGHT:
			_adjust_menu(1)
		elif btn == JOY_BUTTON_A:
			_activate_current()
		elif btn == JOY_BUTTON_B or btn == JOY_BUTTON_START:
			_overlay_cancel()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var mi2 := _option_at(event.position)
			if mi2 >= 0:
				menu_index = mi2
				hud.set_menu_index(mi2)
				_activate_current()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_overlay_cancel()


# ----------------------------------------------------------------------------
# Physics helpers
# ----------------------------------------------------------------------------
func _resolve_pushboxes() -> void:
	if p1 == null or p2 == null:
		return
	if not (p1.grounded and p2.grounded):
		return
	if p1.state in ["knockdown", "ko", "getup", "win"] or p2.state in ["knockdown", "ko", "getup", "win"]:
		return
	var hw1 := float(p1.data.get("push_w", 34.0))
	var hw2 := float(p2.data.get("push_w", 34.0))
	var lo1 := GameData.ARENA_LEFT + hw1
	var hi1 := GameData.ARENA_RIGHT - hw1
	var lo2 := GameData.ARENA_LEFT + hw2
	var hi2 := GameData.ARENA_RIGHT - hw2
	var min_dist := hw1 + hw2
	for _i in 3:
		p1.x = clampf(p1.x, lo1, hi1)
		p2.x = clampf(p2.x, lo2, hi2)
		var dx: float = p2.x - p1.x
		if absf(dx) >= min_dist:
			break
		var s := signf(dx) if absf(dx) > 0.001 else float(p1.facing)
		var need := min_dist - absf(dx)
		p1.x = clampf(p1.x - s * need * 0.5, lo1, hi1)
		p2.x = clampf(p2.x + s * need * 0.5, lo2, hi2)
	p1.sync_transform()
	p2.sync_transform()


func _reset_broken_combos(dt: float) -> void:
	for i in 2:
		if int(combo_hits[i]) > 0:
			var d = p2 if i == 0 else p1
			var stunned: bool = d.state in ["hit", "hit_crouch", "knockdown", "ko", "getup"]
			if not stunned:
				combo_hits[i] = 0
				combo_dmg[i] = 0.0
				combo_timer[i] = 0.0
				hud.set_combo(i, 0, 0.0)
			else:
				combo_timer[i] = float(combo_timer[i]) - dt
				if float(combo_timer[i]) <= 0.0:
					combo_hits[i] = 0
					combo_dmg[i] = 0.0
					combo_timer[i] = 0.0
					hud.set_combo(i, 0, 0.0)


func _resolve_melee_hits() -> void:
	if phase != "fight":
		return
	# Collect every active hit first so simultaneous hits trade fairly.
	var pending: Array = []
	for i in 2:
		var attacker = p1 if i == 0 else p2
		var defender = p2 if i == 0 else p1
		var abox: Rect2 = attacker.get_active_hitbox()
		if abox.size.x <= 0.1 or abox.size.y <= 0.1:
			continue
		if not defender.can_be_hit():
			continue
		var hbox: Rect2 = defender.get_hurtbox()
		if hbox.size.x <= 0.1 or hbox.size.y <= 0.1:
			continue
		if abox.intersects(hbox):
			var inter: Rect2 = abox.intersection(hbox)
			var contact := inter.get_center() if inter.size.x > 0.0 and inter.size.y > 0.0 else hbox.get_center()
			pending.append({"attacker": attacker, "defender": defender, "atk": attacker.attack, "from_x": float(attacker.x), "contact": contact})
	for h in pending:
		_apply_hit(h.attacker, h.defender, h.atk, float(h.from_x), null, h.contact)


func _apply_hit(attacker, defender, atk: Dictionary, from_x: float, projectile, contact_hint: Vector2) -> Dictionary:
	# Make a final-damage attack copy for projectiles.
	var hit_atk: Dictionary = atk
	var copied: bool = false
	if projectile != null:
		hit_atk = atk.duplicate(true)
		copied = true
		var pw: float = float(attacker.data.get("power", 1.0))
		hit_atk["dmg"] = float(atk.get("dmg", 5.0)) * pw
		hit_atk["chip"] = float(atk.get("chip", 0.0)) * pw
		if projectile.is_super:
			var final_hit: bool = int(projectile.hits_left) <= 1
			hit_atk["knockdown"] = final_hit
			hit_atk["heavy"] = final_hit
			if not final_hit:
				# Hold an airborne target in hitstun so the rest of the hits connect
				# instead of knocking it down and waiting for its wake-up.
				hit_atk["air_hold"] = true
				hit_atk["hitstun"] = maxf(float(hit_atk.get("hitstun", 0.4)), float(projectile.hit_interval) + 0.16)
	# Full-meter aura: a small attack boost for the attacker and a small defense boost
	# for the defender while each of them keeps a full meter. Defense raises the
	# defender's multiplier, so incoming damage is divided by it.
	var aura_mult: float = 1.0
	if attacker != null:
		aura_mult *= attacker.aura_attack_mult()
	if defender != null:
		aura_mult /= defender.aura_defense_mult()
	if not is_equal_approx(aura_mult, 1.0):
		if not copied:
			hit_atk = atk.duplicate(true)
			copied = true
		hit_atk["dmg"] = float(hit_atk.get("dmg", 5.0)) * aura_mult
		hit_atk["chip"] = float(hit_atk.get("chip", 0.0)) * aura_mult
	if mode == "training" and defender != null:
		# Nobody goes down in training: leave at least 1 HP so a combo or a drill can
		# be repeated, including against the player when the dummy is a light CPU.
		var cap: float = maxf(0.0, float(defender.health) - 1.0)
		if float(hit_atk.get("dmg", 0.0)) > cap or float(hit_atk.get("chip", 0.0)) > cap:
			hit_atk = hit_atk.duplicate(true)
			hit_atk["dmg"] = minf(float(hit_atk.get("dmg", 0.0)), cap)
			hit_atk["chip"] = minf(float(hit_atk.get("chip", 0.0)), cap)

	var was_stunned: bool = defender.state in ["hit", "hit_crouch", "knockdown"]
	var res: Dictionary = defender.take_hit(hit_atk, attacker, from_x)
	var result := str(res.get("result", "miss"))
	if result == "miss":
		return res

	if projectile == null:
		attacker.mark_attack_connected()
	else:
		projectile.register_contact(defender)

	var att_idx := int(attacker.player_index)
	var def_idx := int(defender.player_index)
	var contact: Vector2 = res.get("contact", defender._contact_point())
	if contact_hint != Vector2.ZERO:
		contact = contact_hint
	var heavy: bool = bool(hit_atk.get("heavy", false)) or bool(hit_atk.get("knockdown", false))
	var fx_col: Color = attacker.data.get("effect", Color("ffb13b"))
	var fx_col2: Color = attacker.data.get("effect2", Color("fff3d6"))
	if projectile != null:
		fx_col = projectile.color
		fx_col2 = projectile.color2
	var is_super_proj: bool = projectile != null and bool(projectile.is_super)

	if result == "block":
		if int(combo_hits[att_idx]) > 0:
			combo_hits[att_idx] = 0
			combo_dmg[att_idx] = 0.0
			combo_timer[att_idx] = 0.0
			hud.set_combo(att_idx, 0, 0.0)
		var dir_to_att: int = -1 if attacker.x < defender.x else 1
		var base_rot: float = (PI + 0.15) if dir_to_att < 0 else -0.15
		spawn_fx("block", contact, Color("5fe6ff"), Color("f4feff"), 0.3, 1.35 if is_super_proj else (1.0 + (0.22 if heavy else 0.0)), base_rot)
		AudioDirector.sfx("block", 1.0 + rng.randf_range(-0.05, 0.05), -2.0 if heavy else -5.0)
		hitstop = maxf(hitstop, 0.028 if is_super_proj else (0.05 if heavy else 0.032))
		add_shake(4.0 if heavy else 2.0)
		hud.on_damage(def_idx)
		if float(res.get("dmg", 0.0)) > 0.0:
			spawn_fx("spark", contact + Vector2(-float(dir_to_att) * 16.0, -10.0), Color("8ef2ff"), Color.WHITE, 0.24, 0.8, 0.0, Vector2(-float(dir_to_att) * 90.0, -60.0))
		return res

	# Clean hit or KO: combo bookkeeping.
	var ongoing: bool = was_stunned and float(combo_timer[att_idx]) > 0.0 and int(combo_hits[att_idx]) > 0
	if ongoing:
		combo_hits[att_idx] = int(combo_hits[att_idx]) + 1
		combo_dmg[att_idx] = float(combo_dmg[att_idx]) + float(res.get("dmg", 0.0))
	else:
		combo_hits[att_idx] = 1
		combo_dmg[att_idx] = float(res.get("dmg", 0.0))
	combo_timer[att_idx] = 1.25
	hud.set_combo(att_idx, int(combo_hits[att_idx]), float(combo_dmg[att_idx]))
	if mode == "training" and att_idx == 0:
		# Persistent practice readout: the last combo stays on screen after the dummy
		# recovers, and the best combo damage is kept until the match is restarted.
		training_last_hits = int(combo_hits[0])
		training_last_dmg = float(combo_dmg[0])
		if training_last_dmg > training_best_dmg + 0.0001:
			training_best_dmg = training_last_dmg
			training_best_hits = training_last_hits
	hud.on_damage(def_idx)

	# Impact FX.
	var fx_kind := "heavy" if heavy else "hit"
	var fx_scale := 1.18 if heavy else 0.95
	var fx_life := 0.4 if heavy else 0.34
	if is_super_proj:
		if int(projectile.hits_left) <= 0:
			fx_kind = "super_explode"
			fx_scale = 1.05
			fx_life = 0.5
		else:
			fx_kind = "super_hit"
			fx_scale = 1.05
			fx_life = 0.34
	elif projectile != null and bool(hit_atk.get("heavy", false)):
		fx_kind = "heavy"
		fx_scale = 1.1
		fx_life = 0.4
	spawn_fx(fx_kind, contact, fx_col, fx_col2, fx_life, fx_scale, rng.randf_range(0.0, TAU))

	if result == "ko":
		var kpos: Vector2 = Vector2(defender.x, defender.position.y - 165.0 * defender.height_scale)
		spawn_fx("ko", kpos, GameData.COL_GOLD, Color.WHITE, 0.55, 1.1, 0.0)
		AudioDirector.sfx(str(hit_atk.get("sfx", "hit_h")), 0.88, -1.0)
		hitstop = maxf(hitstop, 0.09)
		add_shake(10.0)
	else:
		AudioDirector.sfx(str(hit_atk.get("sfx", "hit_l")), 1.0 + rng.randf_range(-0.04, 0.04), -1.0 if heavy else -4.0)
		if is_super_proj:
			hitstop = maxf(hitstop, 0.085 if heavy else 0.03)
			add_shake(10.0 if heavy else 4.0)
		else:
			hitstop = maxf(hitstop, 0.085 if heavy else 0.05)
			add_shake(7.0 if heavy else 3.2)
	return res


# ----------------------------------------------------------------------------
# Projectiles
# ----------------------------------------------------------------------------
func spawn_projectile(fighter, atk: Dictionary) -> void:
	# Projectiles only exist during a live round: a special that was still in startup
	# when the round ended must not leave a frozen projectile on screen.
	if phase != "fight":
		return
	var proj := Projectile.new()
	world.add_child(proj)
	proj.setup(fighter, atk)
	var px := clampf(fighter.x + float(fighter.facing) * 78.0, -120.0, GameData.VIEW_W + 120.0)
	var py := GameData.GROUND_Y - float(atk.get("height", 190.0))
	proj.place(px, py)
	projectiles.append(proj)
	var is_super := bool(atk.get("is_super", false))
	AudioDirector.sfx(str(atk.get("whoosh", "fireball")), 1.0 + 0.04 * float(fighter.player_index), -2.0 if is_super else -4.0)
	spawn_fx("ring", Vector2(px, py), fighter.data.get("effect", Color("ffd23f")), fighter.data.get("effect2", Color.WHITE), 0.3, 1.8 if is_super else 1.1, 0.0)


func _update_projectiles(dt: float) -> void:
	var i := 0
	while i < projectiles.size():
		var proj = projectiles[i]
		if proj == null or not is_instance_valid(proj):
			projectiles.remove_at(i)
			continue
		var target = p2 if proj.owner_fighter == p1 else p1
		if proj.alive:
			proj.tick(dt, target)
		if not proj.alive:
			projectiles.remove_at(i)
			proj.queue_free()
			continue
		# Projectile-vs-projectile clash.
		var j := i + 1
		while j < projectiles.size():
			var other = projectiles[j]
			if other != null and is_instance_valid(other) and other.alive and other.owner_fighter != proj.owner_fighter:
				if proj.get_hitbox().intersects(other.get_hitbox()):
					_handle_clash(proj, other)
					break
			j += 1
		if not proj.alive:
			projectiles.remove_at(i)
			proj.queue_free()
			continue
		# Projectile vs fighter.
		if proj.cooldown <= 0.0 and target.can_be_hit():
			var hb: Rect2 = target.get_hurtbox()
			if hb.size.x > 0.5 and hb.size.y > 0.5:
				var ph: Rect2 = proj.get_hitbox()
				if ph.intersects(hb):
					var inter: Rect2 = ph.intersection(hb)
					var hint: Vector2 = inter.get_center() if inter.size.x > 0.0 and inter.size.y > 0.0 else proj.position
					# Round end is handled after all projectiles settle.
					_apply_hit(proj.owner_fighter, target, proj.attack, proj.position.x, proj, hint)
		if not proj.alive:
			projectiles.remove_at(i)
			proj.queue_free()
			continue
		i += 1


func _handle_clash(a, b) -> void:
	var a_sup: bool = bool(a.is_super)
	var b_sup: bool = bool(b.is_super)
	var both_sup := a_sup and b_sup
	var any_sup := a_sup or b_sup
	var mid: Vector2 = (a.position + b.position) * 0.5
	var c1: Color = a.color.lerp(b.color2, 0.5)
	var c2: Color = Color("fff3d6")
	if both_sup:
		spawn_fx("super_explode", mid, c1, c2, 0.55, 1.15, 0.0)
		a.alive = false
		b.alive = false
		hitstop = maxf(hitstop, 0.14)
		add_shake(15.0)
		hud.flash(Color(1, 1, 1, 0.8), 0.22)
		AudioDirector.sfx("clash", 0.85, 0.0)
		AudioDirector.sfx("super", 1.2, -4.0)
	elif any_sup:
		spawn_fx("clash", mid, c1, c2, 0.42, 1.35, 0.0)
		hitstop = maxf(hitstop, 0.1)
		add_shake(9.0)
		AudioDirector.sfx("clash", 1.0, 0.0)
		if a_sup:
			b.alive = false
			a.hit_flash = 0.1
			a.owner_fighter.add_meter(4.0)
		else:
			a.alive = false
			b.hit_flash = 0.1
			b.owner_fighter.add_meter(4.0)
	else:
		spawn_fx("clash", mid, c1, c2, 0.36, 1.0, 0.0)
		a.alive = false
		b.alive = false
		hitstop = maxf(hitstop, 0.07)
		add_shake(5.0)
		AudioDirector.sfx("clash", 1.0, 0.0)
		a.owner_fighter.add_meter(3.0)
		b.owner_fighter.add_meter(3.0)


func _clear_projectiles() -> void:
	for p in projectiles:
		if p != null and is_instance_valid(p):
			p.queue_free()
	projectiles.clear()


# ----------------------------------------------------------------------------
# Callbacks from fighters
# ----------------------------------------------------------------------------
func on_super_start(fighter, _atk: Dictionary) -> void:
	if phase != "fight":
		return
	# Two supers started on the same frame share one freeze and one cut-in: keep the
	# first cut-in instead of overwriting it, and let both moves resolve.
	if super_freeze > 0.0 and hud.super_cine_active:
		return
	super_freeze = SUPER_FREEZE_TIME
	if fx_layer != null:
		fx_layer.process_mode = Node.PROCESS_MODE_DISABLED
	var sname := str(fighter.data.get("super", {}).get("name", "SUPER"))
	hud.start_super_cine(int(fighter.player_index), sname)
	hud.super_cine_total = SUPER_FREEZE_TIME
	hud.super_cine_t = 0.0
	AudioDirector.sfx("super", 1.0, 0.0)
	add_shake(6.0)


func on_jump(fighter) -> void:
	spawn_fx("dust", Vector2(fighter.x, GameData.GROUND_Y - 6.0), Color("e8d8c0"), Color("b9a58f"), 0.32, 0.9, 0.0)


func on_dash(fighter, airborne: bool) -> void:
	var col: Color = fighter.data.get("effect", Color("ffd23f"))
	var col2: Color = fighter.data.get("effect2", Color.WHITE)
	var dir: float = float(fighter.dash_dir)
	# Speed lines point away from the dash direction.
	var trail_rot: float = PI if dir > 0.0 else 0.0
	if airborne:
		var cy: float = GameData.GROUND_Y - float(fighter.air_height) - 165.0 * float(fighter.height_scale)
		var p := Vector2(float(fighter.x), cy)
		spawn_fx("ring", p, col, col2, 0.3, 1.7, 0.0)
		spawn_fx("ring", p, col2, col2, 0.22, 1.0, 0.0)
		spawn_fx("spark", p - Vector2(dir * 26.0, 4.0), col2, col, 0.26, 1.5, trail_rot, Vector2(-dir * 150.0, 0.0))
	else:
		# A dust kick and speed lines behind the fighter, opposite the dash direction.
		var bx: float = float(fighter.x) - dir * 26.0
		var fy: float = GameData.GROUND_Y - 6.0
		spawn_fx("dust", Vector2(bx, fy), Color("e8d8c0"), Color("b9a58f"), 0.32, 1.4, 0.0)
		spawn_fx("dust", Vector2(bx - dir * 38.0, fy), Color("e8d8c0"), Color("b9a58f"), 0.26, 0.95, 0.0)
		spawn_fx("spark", Vector2(bx, fy - 30.0), col2, col, 0.22, 1.2, trail_rot, Vector2(-dir * 170.0, -15.0))


func on_land(fighter) -> void:
	spawn_fx("dust", Vector2(fighter.x, GameData.GROUND_Y - 6.0), Color("e8d8c0"), Color("b9a58f"), 0.34, 1.0, 0.0)
	add_shake(1.5)


func on_knockdown_land(fighter, is_ko: bool) -> void:
	spawn_fx("dust", Vector2(fighter.x, GameData.GROUND_Y - 6.0), Color("eadbc5"), Color("b9a58f"), 0.42, 1.6 if is_ko else 1.25, 0.0)
	add_shake(8.0 if is_ko else 4.0)
	AudioDirector.sfx("land", 0.75, 0.0 if is_ko else -3.0)


# ----------------------------------------------------------------------------
# FX + shake
# ----------------------------------------------------------------------------
func spawn_fx(kind: String, pos: Vector2, c1: Color, c2: Color, life: float = 0.34, size: float = 1.0, rot: float = 0.0, vel: Vector2 = Vector2.ZERO) -> FX:
	var fx := FX.new()
	fx_layer.add_child(fx)
	fx.setup(kind, pos, c1, c2, life, size, rot, rng.randi_range(1, 99999))
	fx.vel = vel
	return fx


func add_shake(amount: float) -> void:
	if not GameState.screen_shake:
		return
	shake = clampf(maxf(shake, amount), 0.0, 22.0)


func _update_shake(real_dt: float) -> void:
	shake_clock += real_dt
	if not GameState.screen_shake:
		shake = 0.0
		world.position = Vector2.ZERO
		return
	if shake > 0.05:
		shake = maxf(0.0, shake - real_dt * 42.0)
		world.position = Vector2(sin(shake_clock * 91.0) * shake, cos(shake_clock * 73.0) * shake * 0.7).round()
	else:
		shake = 0.0
		world.position = Vector2.ZERO

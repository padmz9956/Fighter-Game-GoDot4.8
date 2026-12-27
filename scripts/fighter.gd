class_name Fighter
extends Node2D
## Core fighting-game logic: movement, attacks, specials, blocking, hit reactions.

const GRAV := 2050.0
const PUSH_FRICTION := 1500.0
const FREE_STATES := ["idle", "walk_f", "walk_b", "crouch"]
# Full-meter aura: a small, readable reward for holding a full bar instead of spending it.
# Attack and defense both rise by 8%. A higher defense multiplier means less damage taken.
const AURA_ATTACK_BOOST := 1.08
const AURA_DEFENSE_BOOST := 1.08
# Double-tap dash. The speed multipliers scale the fighter's own walk / jump speeds, so
# faster fighters also dash farther; the times are how long each dash burst lasts.
const DASH_FWD_TIME := 0.22
const DASH_BACK_TIME := 0.20
const DASH_FWD_SPEED_MULT := 2.8
const DASH_BACK_SPEED_MULT := 2.6
const AIR_DASH_TIME := 0.16
const AIR_DASH_SPEED_MULT := 2.0

var player_index: int = 0
var char_id: String = "kaito"
var data: Dictionary = {}
var battle = null
var opponent = null
var aura: AuraFX = null
var aura_front: AuraFX = null
var visual: FighterVisual

var facing: int = 1
var x: float = 0.0
var air_height: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var grounded: bool = true
var health: float = 100.0
var max_health: float = 100.0
var meter: float = 0.0
var height_scale: float = 1.0

var state: String = "idle"
var state_time: float = 0.0
var state_total: float = 999.0
var anim_name: String = "idle"
var attack: Dictionary = {}
var attack_key: String = ""
var attack_connected: bool = false
var hitstun: float = 0.0
var blockstun: float = 0.0
var invuln: float = 0.0
var sim_time: float = 0.0

var input: Dictionary = {}
var prev_input: Dictionary = {}
var dir_hist: Array = []

var ko: bool = false
var won: bool = false
var kd_timer: float = 0.0
var kd_landed: bool = false
var kd_launch_time: float = 0.0
var getup_t: float = 0.0
var air_attack_used: bool = false
var dash_dir: int = 0
var dash_air: bool = false
var air_dash_used: bool = false
var air_drift: float = 0.0

# Simple stats for result screens / tests.
var total_damage_dealt: float = 0.0
var max_combo: int = 0


func setup(index: int, id: String, alt: bool, battle_ref) -> void:
	player_index = index
	char_id = id
	data = GameData.get_char(id)
	battle = battle_ref
	max_health = float(data.get("health", 100.0))
	health = max_health
	height_scale = float(data.get("height_scale", 1.0))
	z_index = 4
	# Two aura layers wrap the fighter: a flame crown behind the body (z_index -1)
	# and thin wisps, sparks and glow in front of it (z_index +1). Colours come from
	# the character data, so new fighters get both layers without any extra code.
	var aura_palette: Array = GameData.aura_colors(data)
	var aura_h: float = float(data.get("hurt_h", 315.0)) * height_scale
	var aura_w: float = float(data.get("hurt_w", 64.0)) * float(data.get("bulk", 1.0))
	var aura_seed: int = (index + 1) * 17 + GameData.get_char_index(id) * 31
	aura = AuraFX.new()
	aura.name = "Aura"
	aura.configure(aura_palette[0], aura_palette[1], aura_h, aura_w, aura_seed, false)
	add_child(aura)
	aura_front = AuraFX.new()
	aura_front.name = "AuraFront"
	aura_front.configure(aura_palette[0], aura_palette[1], aura_h, aura_w, aura_seed + 7, true)
	add_child(aura_front)
	visual = FighterVisual.new()
	visual.setup(id, alt)
	visual.auto_advance = false
	add_child(visual)
	visual.knock_angle = 0.0


func _draw() -> void:
	if visual == null:
		return
	var ratio := clampf(air_height / 480.0, 0.0, 0.7)
	var alpha := 0.36 * (1.0 - ratio * 0.8)
	var rad := float(data.get("hurt_w", 64.0)) * 0.86 * (1.0 - ratio * 0.3)
	draw_set_transform(Vector2(0.0, air_height), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, rad, Color(0.0, 0.0, 0.0, alpha), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func sync_transform() -> void:
	position = Vector2(x, GameData.GROUND_Y - air_height)
	if visual != null:
		visual.scale = Vector2(float(facing) * height_scale, height_scale)
	queue_redraw()


func _go(new_state: String, anim: String, total: float = 999.0) -> void:
	state = new_state
	state_time = 0.0
	state_total = maxf(0.02, total)
	anim_name = anim
	if new_state != "dash":
		dash_air = false
	if visual != null:
		visual.play(anim, state_total)


func _loop_state(new_state: String, anim: String) -> void:
	if state != new_state or anim_name != anim:
		_go(new_state, anim, 999.0)


func reset_match(px: float, face: int) -> void:
	meter = 0.0
	total_damage_dealt = 0.0
	max_combo = 0
	_reset_common(px, face)


func reset_round(px: float, face: int) -> void:
	_reset_common(px, face)


func _reset_common(px: float, face: int) -> void:
	x = px
	facing = face
	air_height = 0.0
	vx = 0.0
	vy = 0.0
	grounded = true
	health = max_health
	hitstun = 0.0
	blockstun = 0.0
	invuln = 0.0
	ko = false
	won = false
	kd_timer = 0.0
	kd_landed = false
	kd_launch_time = 0.0
	getup_t = 0.0
	air_attack_used = false
	dash_dir = 0
	dash_air = false
	air_dash_used = false
	air_drift = 0.0
	attack = {}
	attack_key = ""
	attack_connected = false
	state = "idle"
	state_time = 0.0
	state_total = 999.0
	anim_name = "idle"
	input = {}
	prev_input = {}
	dir_hist.clear()
	if visual != null:
		visual.knock_angle = 0.0
		visual.play("idle", 999.0)
	sync_transform()
	_sync_aura(0.0)


func add_meter(amount: float) -> void:
	meter = clampf(meter + amount, 0.0, GameData.METER_MAX)


func has_aura() -> bool:
	# A full meter grants the aura until the super is used: starting the super spends
	# the whole bar, so the aura turns off by itself. KO and win poses stop the glow.
	return meter >= GameData.METER_MAX - 0.001 and state != "super" and not ko and not won


func aura_attack_mult() -> float:
	return AURA_ATTACK_BOOST if has_aura() else 1.0


func aura_defense_mult() -> float:
	# Defense multiplier: incoming damage is divided by this value, so a higher value
	# means a tougher defender. A full bar raises defense; it never lowers it.
	return AURA_DEFENSE_BOOST if has_aura() else 1.0


func set_aura_colors(primary: Color, highlight: Color = Color(0, 0, 0, 0)) -> void:
	# Runtime colour override for both aura layers; the defaults come from the character data.
	if aura != null:
		aura.set_colors(primary, highlight)
	if aura_front != null:
		aura_front.set_colors(primary, highlight)


func _sync_aura(delta: float) -> void:
	if aura == null:
		return
	var on: bool = has_aura()
	aura.active = on
	aura.tick(delta)
	if aura_front != null:
		aura_front.active = on
		aura_front.tick(delta)


func is_free_state() -> bool:
	return state in FREE_STATES


func _back_held() -> bool:
	if facing == 1:
		return bool(input.get("left", false))
	return bool(input.get("right", false))


func _is_crouch_pose() -> bool:
	if state in ["crouch", "block_crouch", "hit_crouch"]:
		return true
	if state == "attack" and bool(attack.get("crouch", false)):
		return true
	return false


func _pressed_attack() -> String:
	for key in ["lp", "hp", "lk", "hk"]:
		if bool(input.get(key, false)):
			return key
	return ""


# ----------------------------------------------------------------------------
# Input / facing / motion helpers
# ----------------------------------------------------------------------------
func _rel_dir(inp: Dictionary) -> int:
	var fwd: bool = (bool(inp.get("right", false)) and facing == 1) or (bool(inp.get("left", false)) and facing == -1)
	var back: bool = (bool(inp.get("left", false)) and facing == 1) or (bool(inp.get("right", false)) and facing == -1)
	var dn: bool = bool(inp.get("down", false))
	var up: bool = bool(inp.get("up", false))
	if up and not dn:
		if fwd:
			return 9
		if back:
			return 7
		return 8
	if dn:
		if fwd:
			return 3
		if back:
			return 1
		return 2
	if fwd:
		return 6
	if back:
		return 4
	return 5


func _record_direction(inp: Dictionary) -> void:
	var d := _rel_dir(inp)
	var last := -1
	if not dir_hist.is_empty():
		last = int(dir_hist.back().get("dir", -1))
	if d != last:
		dir_hist.append({"dir": d, "t": sim_time})
	while not dir_hist.is_empty() and sim_time - float(dir_hist[0].get("t", 0.0)) > 0.6:
		dir_hist.pop_front()


func _recent_dirs(window: float) -> Array:
	var out: Array = []
	for e in dir_hist:
		if sim_time - float(e.get("t", 0.0)) <= window:
			var d := int(e.get("dir", 5))
			if d in [1, 2, 3, 6]:
				out.append(d)
	# Drop consecutive duplicates that can appear after neutral gaps.
	var compact: Array = []
	for d in out:
		if compact.is_empty() or compact.back() != d:
			compact.append(d)
	return compact


func _motion_dp() -> bool:
	# Forward -> down (or down-back) -> down-forward, ending on down-forward. A mere
	# forward -> down-forward (walking forward, then crouching forward) must stay a
	# normal crouch attack, and rolling on to forward is a QCF, not a DP.
	var s := _recent_dirs(0.5)
	if s.is_empty() or int(s.back()) != 3:
		return false
	for i in s.size():
		if int(s[i]) == 6:
			for j in range(i + 1, s.size()):
				if int(s[j]) in [1, 2]:
					for k in range(j + 1, s.size()):
						if int(s[k]) == 3:
							return true
	return false


func _motion_qcf() -> bool:
	# Down (or down-back) -> down-forward -> forward, ending on forward. A forward held
	# from walking before the down is not the start of a DP, so walk -> 2 -> 3 -> 6
	# gives the QCF instead of a stale DP match.
	var s := _recent_dirs(0.45)
	if s.is_empty() or int(s.back()) != 6:
		return false
	for i in s.size():
		if int(s[i]) in [1, 2]:
			for j in range(i + 1, s.size()):
				if int(s[j]) == 3:
					for k in range(j + 1, s.size()):
						if int(s[k]) == 6:
							return true
	return false


func _update_facing() -> void:
	if opponent != null and grounded:
		facing = 1 if opponent.x >= x else -1
	if visual != null:
		visual.scale.x = float(facing) * height_scale


func _clamp_x() -> void:
	var half := float(data.get("push_w", 34.0))
	x = clampf(x, GameData.ARENA_LEFT + half, GameData.ARENA_RIGHT - half)


# ----------------------------------------------------------------------------
# Main update
# ----------------------------------------------------------------------------
func update(delta: float, inp: Dictionary) -> void:
	prev_input = input
	input = inp
	sim_time += delta
	invuln = maxf(0.0, invuln - delta)
	state_time += delta
	_record_direction(inp)
	if visual != null and not visual.auto_advance:
		# The fighter owns visual time, so sprites freeze in pause / hitstop /
		# super freeze and slow down with KO slow motion.
		visual.advance(delta)

	match state:
		"idle", "walk_f", "walk_b", "crouch":
			_update_ground_free(delta)
		"jump":
			_update_jump(delta)
		"dash":
			_update_dash(delta)
		"land":
			if state_time >= state_total:
				_go("idle", "idle", 999.0)
		"block", "block_crouch":
			_update_blockstun(delta)
		"hit", "hit_crouch":
			_update_hitstun(delta)
		"attack":
			_update_attack_state(delta)
		"dp":
			_update_dp(delta)
		"super":
			_update_super(delta)
		"knockdown":
			_update_knockdown(delta, false)
		"ko":
			_update_knockdown(delta, true)
		"getup":
			_update_getup(delta)
		"win":
			pass

	_clamp_x()
	sync_transform()
	_sync_aura(delta)


func _update_ground_free(delta: float) -> void:
	_update_facing()
	if bool(input.get("super", false)) and meter >= GameData.METER_MAX - 0.001:
		if start_super():
			return
	var sp := int(input.get("special", 0))
	if sp == 1:
		if _start_projectile(true):
			return
	elif sp == 2:
		if _start_dp(true):
			return
	var btn := _pressed_attack()
	if btn != "":
		if _try_motion_special(btn):
			return
		if state == "crouch" or bool(input.get("down", false)):
			start_attack("c" + btn)
		else:
			start_attack(btn)
		return
	var dash_in := int(input.get("dash", 0))
	if dash_in != 0 and _start_dash(dash_in, false):
		return
	if bool(input.get("jump", false)) and not bool(input.get("down", false)):
		_start_jump()
		return
	if bool(input.get("down", false)):
		_loop_state("crouch", "crouch")
		return
	var fwd: bool = (bool(input.get("right", false)) and facing == 1) or (bool(input.get("left", false)) and facing == -1)
	var back := _back_held()
	if fwd and not back:
		x += float(facing) * float(data.get("walk_f", 250.0)) * delta
		_loop_state("walk_f", "walk_f")
	elif back:
		x -= float(facing) * float(data.get("walk_b", 200.0)) * delta
		_loop_state("walk_b", "walk_b")
	else:
		if state != "idle":
			_go("idle", "idle", 999.0)


func _try_motion_special(btn: String) -> bool:
	var heavy := btn == "hp" or btn == "hk"
	# Each motion must end on its own last direction, so the two checks cannot both
	# match the same history. Check the quarter circle first.
	if _motion_qcf():
		dir_hist.clear()
		return _start_projectile(heavy)
	if _motion_dp():
		dir_hist.clear()
		return _start_dp(heavy)
	return false


func _start_jump() -> void:
	grounded = false
	air_height = 1.0
	air_attack_used = false
	vy = float(data.get("jump_v", 800.0))
	var move_dir := 0.0
	if bool(input.get("left", false)):
		move_dir = -1.0
	elif bool(input.get("right", false)):
		move_dir = 1.0
	if move_dir == 0.0:
		vx = 0.0
	else:
		vx = move_dir * float(data.get("jump_x", 290.0)) * (1.0 if int(move_dir) == facing else 0.92)
	air_drift = vx
	air_dash_used = false
	_go("jump", "jump", 999.0)
	AudioDirector.sfx("jump", 0.95 + 0.06 * float(player_index), -7.0)
	if battle != null:
		battle.on_jump(self)


func _update_jump(delta: float) -> void:
	var btn := _pressed_attack()
	if btn != "":
		if start_attack("a" + btn):
			return
	var dash_in := int(input.get("dash", 0))
	if dash_in != 0 and _start_dash(dash_in, true):
		return
	air_height += vy * delta
	vy -= GRAV * delta
	x += vx * delta
	if air_height <= 0.0 and vy < 0.0:
		air_height = 0.0
		vy = 0.0
		vx = 0.0
		grounded = true
		_go("land", "land", 0.12)
		AudioDirector.sfx("land", 1.0, -6.0)
		if battle != null:
			battle.on_land(self)


func can_start_dash(airborne: bool) -> bool:
	# Grounded dashes need a free state; an air dash needs a normal jump whose one
	# air dash is still unused.
	if airborne:
		return not grounded and state == "jump" and not air_dash_used
	return grounded and is_free_state()


func ground_dash_distance(dir: int) -> float:
	# How far a grounded dash in the physical direction dir travels, using the same
	# speeds and times as _start_dash.
	var fwd: bool = dir == facing
	var base := float(data.get("walk_f" if fwd else "walk_b", 250.0))
	if fwd:
		return base * DASH_FWD_SPEED_MULT * DASH_FWD_TIME
	return base * DASH_BACK_SPEED_MULT * DASH_BACK_TIME


func _start_dash(dir: int, airborne: bool) -> bool:
	# dir is the physical direction tapped (-1 left, +1 right). On the ground the dash
	# toward the opponent is the forward dash and the one away is the back dash. In the
	# air a jump gets one dash, in the direction tapped, until it lands.
	if dir == 0 or not can_start_dash(airborne):
		return false
	if airborne:
		dash_air = true
		dash_dir = dir
		air_dash_used = true
		vx = float(dir) * float(data.get("jump_x", 290.0)) * AIR_DASH_SPEED_MULT
		_go("dash", "jump", AIR_DASH_TIME)
	else:
		dash_air = false
		dash_dir = dir
		var fwd: bool = dir == facing
		var base := float(data.get("walk_f" if fwd else "walk_b", 250.0))
		vx = float(dir) * base * (DASH_FWD_SPEED_MULT if fwd else DASH_BACK_SPEED_MULT)
		_go("dash", "walk_f" if fwd else "walk_b", DASH_FWD_TIME if fwd else DASH_BACK_TIME)
	AudioDirector.sfx("whoosh_l", 1.2 if airborne else 1.08, -9.0 if airborne else -8.0)
	if battle != null:
		battle.on_dash(self, airborne)
	return true


func _update_dash(delta: float) -> void:
	if dash_air:
		# An air dash is one horizontal burst while gravity keeps pulling. It lands like a
		# jump if the fighter reaches the ground, or ends back in the normal jump with the
		# drift the jump started with.
		air_height += vy * delta
		vy -= GRAV * delta
		x += vx * delta
		if air_height <= 0.0 and vy < 0.0:
			air_height = 0.0
			vy = 0.0
			vx = 0.0
			grounded = true
			_go("land", "land", 0.12)
			AudioDirector.sfx("land", 1.0, -6.0)
			if battle != null:
				battle.on_land(self)
			return
		if state_time >= state_total:
			vx = air_drift
			_go("jump", "jump", 999.0)
		return
	x += vx * delta
	if state_time >= state_total:
		vx = 0.0
		if bool(input.get("down", false)):
			_go("crouch", "crouch", 999.0)
		else:
			_go("idle", "idle", 999.0)


func _update_blockstun(delta: float) -> void:
	blockstun = maxf(0.0, blockstun - delta)
	x += vx * delta
	vx = move_toward(vx, 0.0, PUSH_FRICTION * delta)
	if blockstun <= 0.0:
		vx = 0.0
		_go("idle", "idle", 999.0)


func _update_hitstun(delta: float) -> void:
	hitstun = maxf(0.0, hitstun - delta)
	x += vx * delta
	vx = move_toward(vx, 0.0, PUSH_FRICTION * delta)
	if hitstun <= 0.0:
		vx = 0.0
		if grounded:
			_go("idle", "idle", 999.0)
		else:
			# A target held in the air by a multi-hit super falls again if the hits stop early.
			vy = 0.0
			air_drift = 0.0
			_go("jump", "jump", 999.0)


func _scaled_attack(base: Dictionary) -> Dictionary:
	var atk: Dictionary = base.duplicate(true)
	var spd := maxf(0.5, float(data.get("atk_speed", 1.0)))
	for key in ["startup", "active", "recovery"]:
		if atk.has(key):
			atk[key] = float(atk[key]) / spd
	atk["dmg"] = float(base.get("dmg", 5.0)) * float(data.get("power", 1.0))
	if atk.has("chip"):
		atk["chip"] = float(base.get("chip", 0.0)) * float(data.get("power", 1.0))
	if atk.has("box"):
		var b: Array = base["box"]
		var reach := float(data.get("reach", 1.0))
		atk["box"] = [float(b[0]) * (0.94 + 0.06 * reach), float(b[1]), float(b[2]) * reach, float(b[3])]
	return atk


func start_attack(key: String) -> bool:
	if not GameData.ATTACKS.has(key):
		return false
	var base: Dictionary = GameData.ATTACKS[key]
	var is_air := bool(base.get("air", false))
	if is_air:
		if grounded or state != "jump" or air_attack_used:
			return false
	else:
		if not grounded or not is_free_state():
			return false
	var atk := _scaled_attack(base)
	atk["total"] = float(atk.get("startup", 0.1)) + float(atk.get("active", 0.06)) + float(atk.get("recovery", 0.15))
	attack = atk
	attack_key = key
	attack_connected = false
	if is_air:
		air_attack_used = true
	_go("attack", str(atk.get("anim", "jab")), float(atk.total))
	var sfx_name := str(atk.get("whoosh", "whoosh_l"))
	AudioDirector.sfx(sfx_name, 1.0 + 0.05 * float(player_index), -5.0 if bool(atk.get("heavy", false)) else -9.0)
	return true


func _start_projectile(heavy: bool) -> bool:
	if not grounded or not is_free_state():
		return false
	var atk := GameData.make_projectile_attack(char_id, heavy)
	var spd := maxf(0.5, float(data.get("atk_speed", 1.0)))
	atk["startup"] = float(atk.get("startup", 0.2)) / spd
	atk["recovery"] = float(atk.get("recovery", 0.3)) / spd
	# Damage stays unscaled here; Battle._apply_hit applies the fighter's power once.
	atk["total"] = float(atk.startup) + float(atk.recovery)
	atk["spawned"] = false
	attack = atk
	attack_key = "special"
	attack_connected = false
	_go("attack", "fireball", float(atk.total))
	AudioDirector.sfx("whoosh_l", 0.8, -4.0)
	return true


func _start_dp(heavy: bool) -> bool:
	if not grounded or not is_free_state():
		return false
	var atk := _scaled_attack(GameData.make_dp_attack(heavy))
	atk["total"] = 0.72
	attack = atk
	attack_key = "dp"
	attack_connected = false
	grounded = false
	air_height = 1.0
	vy = 845.0
	vx = float(facing) * 175.0
	invuln = maxf(invuln, 0.16)
	_go("dp", "dp", 0.72)
	AudioDirector.sfx("dp", 1.0, -1.0)
	return true


func start_super() -> bool:
	if not grounded or not is_free_state() or meter < GameData.METER_MAX - 0.001:
		return false
	if battle != null:
		if str(battle.phase) != "fight":
			return false
		# The clock already reached zero this frame, so the round ends before the super
		# can resolve. Do not start it, and do not spend the meter.
		if str(battle.mode) != "training" and float(battle.timer_left) <= 0.0:
			return false
	meter = 0.0
	var atk := GameData.make_super_attack(char_id)
	var spd := maxf(0.5, float(data.get("atk_speed", 1.0)))
	atk["startup"] = float(atk.startup) / spd
	# Damage stays unscaled here; Battle._apply_hit applies the fighter's power once.
	atk["total"] = float(atk.startup) + float(atk.recovery)
	atk["spawned"] = false
	attack = atk
	attack_key = "super"
	attack_connected = false
	# Super armor covers startup and at least 0.5s, so a hit cannot cancel the
	# move before its projectile spawns.
	invuln = maxf(0.5, float(atk.startup))
	_go("super", "super", float(atk.total))
	if battle != null:
		battle.on_super_start(self, atk)
	return true


func cancel_super_startup() -> bool:
	# The round ended before the super projectile spawned: drop the move and give the
	# meter back so a super that never resolved is not lost.
	if state != "super" or attack.is_empty() or bool(attack.get("spawned", false)):
		return false
	meter = GameData.METER_MAX
	attack = {}
	attack_key = ""
	attack_connected = false
	invuln = 0.0
	_go("idle", "idle", 999.0)
	return true


func _spawn_special_if_needed() -> void:
	if attack.is_empty():
		return
	if not attack.has("style"):
		return
	if bool(attack.get("spawned", false)):
		return
	if state_time >= float(attack.get("startup", 0.2)):
		attack["spawned"] = true
		if battle != null:
			battle.spawn_projectile(self, attack)


func _update_attack_state(delta: float) -> void:
	if attack.is_empty():
		_go("idle", "idle", 999.0)
		return
	if bool(attack.get("air", false)):
		air_height += vy * delta
		vy -= GRAV * delta
		x += vx * delta
		if air_height <= 0.0 and vy < 0.0:
			air_height = 0.0
			vy = 0.0
			vx = 0.0
			grounded = true
			_go("land", "land", 0.12)
			AudioDirector.sfx("land", 1.0, -6.0)
			if battle != null:
				battle.on_land(self)
			return
		# An air attack that finishes early keeps falling under jump physics.
		if state_time >= float(attack.get("total", 0.4)) and not grounded:
			_go("jump", "jump", 999.0)
			return
	_spawn_special_if_needed()
	if state_time >= float(attack.get("total", 0.4)):
		_go("idle", "idle", 999.0)


func _update_dp(delta: float) -> void:
	air_height += vy * delta
	vy -= 2350.0 * delta
	x += vx * delta
	_spawn_special_if_needed()
	if air_height <= 0.0 and vy < 0.0:
		air_height = 0.0
		vy = 0.0
		vx = 0.0
		grounded = true
		_go("land", "land", 0.18)
		if battle != null:
			battle.on_land(self)


func _update_super(_delta: float) -> void:
	_spawn_special_if_needed()
	if state_time >= float(attack.get("total", 0.7)):
		_go("idle", "idle", 999.0)


func _begin_knockdown(atk: Dictionary, is_ko: bool, from_x: float) -> void:
	ko = is_ko
	grounded = false
	air_height = maxf(air_height, 4.0)
	vy = 480.0 if is_ko else 425.0
	var toward := 1.0 if x >= from_x else -1.0
	var base_push := 270.0 if is_ko else (245.0 if bool(atk.get("heavy", false)) else 190.0)
	vx = toward * base_push
	hitstun = 0.0
	blockstun = 0.0
	kd_timer = 0.0
	kd_landed = false
	kd_launch_time = 0.0
	getup_t = 0.0
	if visual != null:
		visual.knock_angle = 22.0
	_go("ko" if is_ko else "knockdown", "knockdown", 999.0)


func _update_knockdown(delta: float, is_ko: bool) -> void:
	if not grounded:
		air_height += vy * delta
		vy -= GRAV * delta
		x += vx * delta
		kd_launch_time += delta
		if visual != null:
			visual.knock_angle = clampf(22.0 + kd_launch_time * 210.0, 22.0, 82.0)
		if air_height <= 0.0 and vy < 0.0:
			air_height = 0.0
			vy = 0.0
			vx = 0.0
			grounded = true
			kd_landed = true
			if visual != null:
				visual.knock_angle = 82.0
			if battle != null:
				battle.on_knockdown_land(self, is_ko)
	else:
		if visual != null:
			visual.knock_angle = 82.0
		if is_ko:
			return
		kd_timer += delta
		if kd_timer >= 0.62:
			getup_t = 0.0
			invuln = 0.55
			_go("getup", "getup", 0.36)


func _update_getup(delta: float) -> void:
	getup_t += delta
	var u := clampf(getup_t / 0.36, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	if visual != null:
		visual.knock_angle = lerpf(82.0, 0.0, u)
	if getup_t >= 0.36:
		getup_t = 0.36
		if visual != null:
			visual.knock_angle = 0.0
		invuln = 0.14
		_go("idle", "idle", 999.0)


# ----------------------------------------------------------------------------
# Hit detection / reactions
# ----------------------------------------------------------------------------
func can_be_hit() -> bool:
	if ko or won:
		return false
	if state in ["knockdown", "ko", "getup", "win"]:
		return false
	if invuln > 0.0:
		return false
	if state == "dp" and state_time < 0.12:
		return false
	return true


func _can_block(atk: Dictionary) -> bool:
	if not grounded:
		return false
	if not (state in ["idle", "walk_f", "walk_b", "crouch", "block", "block_crouch"]):
		return false
	if not _back_held():
		return false
	var lvl := str(atk.get("hit_level", "mid"))
	if lvl == "low" and not bool(input.get("down", false)):
		return false
	if lvl == "overhead" and bool(input.get("down", false)):
		return false
	return true


func _push_velocity(push: float) -> float:
	return sqrt(2.0 * PUSH_FRICTION * maxf(16.0, push * 0.6))


func _contact_point() -> Vector2:
	var hb := get_hurtbox()
	if hb.size.x <= 1.0:
		return Vector2(x, GameData.GROUND_Y - air_height - 170.0 * height_scale)
	return Vector2(hb.position.x + hb.size.x * 0.55, hb.position.y + hb.size.y * 0.38)


func take_hit(atk: Dictionary, source, from_x: float) -> Dictionary:
	if not can_be_hit():
		return {"result": "miss", "dmg": 0.0, "contact": _contact_point()}
	# Every attack dictionary reaching take_hit already carries its final damage.
	var contact := _contact_point()
	var crouched := _is_crouch_pose()
	var toward := 1.0 if x >= from_x else -1.0

	if _can_block(atk):
		var chip := float(atk.get("chip", 0.0))
		if chip > 0.0:
			health = maxf(1.0, health - chip)
		blockstun = float(atk.get("blockstun", 0.16))
		vx = toward * _push_velocity(float(atk.get("push_block", 90.0)))
		var anim := "block_crouch" if crouched or bool(input.get("down", false)) else "block"
		_go(anim, anim, 999.0)
		add_meter(2.5 + chip * 0.5)
		if source != null:
			source.add_meter(float(atk.get("meter_gain", 5.0)) * 0.42)
		return {"result": "block", "dmg": chip, "contact": contact, "blocked": true, "crouched": crouched}

	var final_dmg := float(atk.get("dmg", 5.0))
	if source != null:
		source.total_damage_dealt += final_dmg
	health = maxf(0.0, health - final_dmg)
	add_meter(4.0 + final_dmg * 0.38)
	if source != null:
		source.add_meter(float(atk.get("meter_gain", 5.0)))

	if health <= 0.0:
		_begin_knockdown(atk, true, from_x)
		return {"result": "ko", "dmg": final_dmg, "contact": contact, "knockdown": true}

	# A non-final hit of a multi-hit super holds an airborne target in hitstun instead
	# of knocking it down (Battle._apply_hit sets "air_hold" for those hits).
	var must_knock := bool(atk.get("knockdown", false)) or (not grounded and not bool(atk.get("air_hold", false)))
	if must_knock:
		_begin_knockdown(atk, false, from_x)
		return {"result": "hit", "dmg": final_dmg, "contact": contact, "knockdown": true}

	hitstun = float(atk.get("hitstun", 0.25))
	vx = toward * _push_velocity(float(atk.get("push_hit", 90.0)))
	blockstun = 0.0
	_go("hit_crouch" if crouched else "hit", "hit_crouch" if crouched else "hit", hitstun + 0.05)
	return {"result": "hit", "dmg": final_dmg, "contact": contact, "knockdown": false}


func enter_win() -> void:
	if state == "ko":
		return
	grounded = true
	air_height = 0.0
	vx = 0.0
	vy = 0.0
	hitstun = 0.0
	blockstun = 0.0
	attack = {}
	attack_connected = false
	won = true
	if visual != null:
		visual.knock_angle = 0.0
	invuln = 999.0
	_go("win", "win", 999.0)
	sync_transform()


func mark_attack_connected() -> void:
	attack_connected = true


# ----------------------------------------------------------------------------
# Boxes
# ----------------------------------------------------------------------------
func box_rect_for(atk: Dictionary) -> Rect2:
	# World-space box of an attack at any time of the move (no startup/active test).
	if atk.is_empty() or not atk.has("box"):
		return Rect2()
	var b: Array = atk["box"]
	var bx := float(b[0])
	var by := float(b[1])
	var bw := float(b[2])
	var bh := float(b[3])
	var wy := position.y + by
	if facing == 1:
		return Rect2(x + bx, wy, bw, bh)
	return Rect2(x - bx - bw, wy, bw, bh)


func get_active_hitbox() -> Rect2:
	if attack.is_empty() or attack_connected:
		return Rect2()
	if not (state in ["attack", "dp"]):
		return Rect2()
	if not attack.has("box"):
		return Rect2()
	var st := float(attack.get("startup", 0.1))
	var ac := float(attack.get("active", 0.05))
	if state_time < st or state_time > st + ac:
		return Rect2()
	return box_rect_for(attack)


func get_hurtbox() -> Rect2:
	if state in ["knockdown", "ko", "getup"]:
		return Rect2()
	var w := float(data.get("hurt_w", 64.0))
	var h := float(data.get("hurt_h", 315.0))
	if _is_crouch_pose() and state != "jump":
		h = float(data.get("hurt_crouch_h", 255.0))
	var top := GameData.GROUND_Y - air_height - h
	return Rect2(x - w * 0.5, top, w, h)

class_name AIController
extends RefCounted
## CPU opponent brain used in Arcade mode. Skill scales reaction time, blocking and aggression.

# Dash use. A forward dash closes distance and a back dash retreats; both are per-decision
# chances that grow with skill, so low Arcade skills only dash now and then. The CPU uses
# the same dash as the player: it must be free, it cannot block or attack during the dash,
# and it never starts one while an attack or projectile is a threat.
const DASH_FWD_CHANCE_LOW := 0.06
const DASH_FWD_CHANCE_HIGH := 0.34
const DASH_BACK_CHANCE_LOW := 0.05
const DASH_BACK_CHANCE_HIGH := 0.30
# A forward dash is only used from mid or long range, with at least this gap to close.
const DASH_FWD_MIN_DIST := 215.0
# Pause after a dash before the CPU may start another one, so it never chains dashes
# back to back like a machine.
const DASH_COOLDOWN := 0.5

var me = null
var foe = null
var battle = null
var skill: float = 0.5
var rng := RandomNumberGenerator.new()

var move_dir: int = 0          # -1 left, +1 right, 0 stand
var move_timer: float = 0.0
var crouch_timer: float = 0.0
var attack_cd: float = 0.0
var special_cd: float = 0.0
var super_cd: float = 0.0
var dp_cd: float = 0.0
var dash_cd: float = 0.0
var decision_cd: float = 0.0
var block_hold: float = 0.0
var block_crouch: bool = false
var threat_timer: float = -1.0
var no_threat_time: float = 0.0
var jump_plan: bool = false
var jump_attack: String = ""
var jump_attack_done: bool = false
var backoff_timer: float = 0.0
var retreat_timer: float = 0.0
var pending_press: String = ""
var pending_special: int = 0
var pending_super: bool = false
var pending_jump: bool = false


func setup(me_ref, foe_ref, skill_level: float, seed_val: int) -> void:
	me = me_ref
	foe = foe_ref
	battle = me_ref.battle if me_ref != null else null
	skill = clampf(skill_level, 0.0, 1.0)
	rng.seed = seed_val
	reset_round()


func reset_round() -> void:
	move_dir = 0
	move_timer = 0.0
	crouch_timer = 0.0
	attack_cd = 0.35
	special_cd = 0.8
	super_cd = 0.0
	dp_cd = 0.0
	dash_cd = 0.0
	decision_cd = 0.2
	block_hold = 0.0
	block_crouch = false
	threat_timer = -1.0
	no_threat_time = 0.0
	jump_plan = false
	jump_attack = ""
	jump_attack_done = false
	backoff_timer = 0.0
	retreat_timer = 0.0
	pending_press = ""
	pending_special = 0
	pending_super = false
	pending_jump = false


func _toward() -> int:
	if foe == null or me == null:
		return 1
	if foe.x >= me.x:
		return 1
	return -1


func _vision_dist() -> float:
	return absf(foe.x - me.x)


func _is_cornered() -> bool:
	# Cornered: a wall is right behind me and the foe is in front of me. Near the left
	# wall the foe must be to my right (toward == 1); near the right wall, to my left.
	if me == null or foe == null:
		return false
	var toward := _toward()
	return (float(me.x) <= GameData.ARENA_LEFT + 90.0 and toward == 1) or (float(me.x) >= GameData.ARENA_RIGHT - 90.0 and toward == -1)


func _health_frac(f) -> float:
	return float(f.health) / maxf(1.0, float(f.max_health))


func has_health_lead() -> bool:
	# True when the AI's health percentage is higher than the foe's. With the lead a
	# full meter is worth more as the held full-meter aura than as a super.
	if me == null or foe == null:
		return false
	return _health_frac(me) > _health_frac(foe) + 0.0001


func _threat() -> Dictionary:
	# Returns {"level": "high"/"low"/"overhead", "jump": bool, "source": "melee"/"proj", "dist": float} or {}.
	if foe == null:
		return {}
	var dist := _vision_dist()
	# Jumping opponent incoming.
	if foe.state == "jump" or (foe.state == "attack" and foe.attack.get("air", false)):
		if foe.air_height > 20.0 and dist < 230.0:
			var incoming: bool = (_toward() == 1 and float(foe.vx) <= 40.0) or (_toward() == -1 and float(foe.vx) >= -40.0)
			if incoming or foe.air_height > 40.0:
				return {"level": "overhead", "jump": true, "source": "melee", "dist": dist}
	# Melee attack (ground or dp).
	if foe.state == "attack" or foe.state == "dp":
		var atk: Dictionary = foe.attack
		if not atk.is_empty() and atk.has("box") and not bool(foe.attack_connected):
			var reach := 205.0 + float(foe.data.get("reach", 1.0)) * 25.0
			if dist <= reach:
				var st := float(atk.get("startup", 0.1))
				if foe.state_time <= st + float(atk.get("active", 0.06)) + 0.03:
					var lvl := str(atk.get("hit_level", "mid"))
					if foe.state == "dp":
						lvl = "mid"
					return {"level": lvl, "jump": false, "source": "melee", "dist": dist}
	# Projectiles incoming.
	if battle != null:
		for p in battle.projectiles:
			if p == null or not is_instance_valid(p) or not p.alive:
				continue
			if p.owner_fighter == me:
				continue
			if (p.position.x - me.x) * float(p.dir) < 0.0:
				var pdist := absf(p.position.x - me.x)
				if pdist < 360.0:
					return {"level": "high", "jump": false, "source": "proj", "dist": pdist, "super": p.is_super}
	return {}


func _set_move(dir: int, time: float = 0.2) -> void:
	move_dir = dir
	move_timer = time


func _emit_dash(inp: Dictionary, dir: int) -> void:
	# Spend this tick on a grounded dash. The caller returns inp right away, so no move,
	# guard or attack is sent with it. Clearing the move timers lets the AI pick its next
	# action as soon as the dash ends, at the new distance; the dash cooldown keeps the
	# CPU from chaining dashes back to back.
	inp["dash"] = dir
	dash_cd = DASH_COOLDOWN
	move_dir = 0
	move_timer = 0.0
	decision_cd = 0.0
	retreat_timer = 0.0


func _has_back_room(toward: int) -> bool:
	# A back dash is only worth it when the whole burst fits before the wall behind me.
	var push := float(me.data.get("push_w", 34.0))
	var room: float
	if toward == 1:
		room = float(me.x) - (GameData.ARENA_LEFT + push)
	else:
		room = (GameData.ARENA_RIGHT - push) - float(me.x)
	return room >= me.ground_dash_distance(-toward)


func update(delta: float) -> Dictionary:
	# Returns an input dictionary for this simulation tick.
	if me == null or foe == null:
		return {}
	var free: bool = me.is_free_state() and me.grounded
	var toward := _toward()
	var dist := _vision_dist()
	var inp := {"left": false, "right": false, "up": false, "down": false, "jump": false,
		"lp": false, "hp": false, "lk": false, "hk": false, "super": false, "special": 0, "dash": 0}
	if me.state in ["knockdown", "ko", "getup", "hit", "hit_crouch", "block", "block_crouch", "land"]:
		# While recovering, hold guard if possible.
		if me.state in ["hit", "hit_crouch", "block", "block_crouch"] and toward == 1:
			inp["left"] = true
		elif me.state in ["hit", "hit_crouch", "block", "block_crouch"] and toward == -1:
			inp["right"] = true
		return inp

	attack_cd = maxf(0.0, attack_cd - delta)
	special_cd = maxf(0.0, special_cd - delta)
	super_cd = maxf(0.0, super_cd - delta)
	dp_cd = maxf(0.0, dp_cd - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	decision_cd = maxf(0.0, decision_cd - delta)
	move_timer = maxf(0.0, move_timer - delta)
	crouch_timer = maxf(0.0, crouch_timer - delta)
	block_hold = maxf(0.0, block_hold - delta)
	backoff_timer = maxf(0.0, backoff_timer - delta)
	retreat_timer = maxf(0.0, retreat_timer - delta)

	# Airborne states: steer planned jump-in and time an air attack.
	if not me.grounded or me.state == "jump" or (me.state == "attack" and me.attack.get("air", false)):
		if jump_plan and not jump_attack_done and me.state == "jump":
			if toward == 1:
				inp["right"] = true
			else:
				inp["left"] = true
			if jump_attack != "" and me.vy < 140.0 and dist < 215.0:
				inp[jump_attack] = true
				jump_attack_done = true
		return inp
	if me.state == "dp" or me.state == "super":
		return inp
	if me.state == "attack":
		# Recovering from our own move: hold guard only if the foe is threatening.
		return inp
	if me.state == "jump":
		return inp

	# --- Threat detection / blocking ---
	var threat := _threat()
	if not threat.is_empty():
		no_threat_time = 0.0
		if threat_timer < 0.0:
			threat_timer = lerpf(0.30, 0.09, skill) + rng.randf() * 0.07
		threat_timer -= delta
		# Anti-air DP with some probability when grounded and free.
		if bool(threat.get("jump", false)) and free and dp_cd <= 0.0:
			if rng.randf() < (0.14 + skill * 0.3) * delta * 14.0:
				dp_cd = 1.5
				inp["special"] = 2
				return inp
		if threat_timer <= 0.0 and block_hold <= 0.0 and free:
			# Decide whether to guard this attack. One decision per reaction window.
			var will_block := rng.randf() < lerpf(0.38, 0.84, skill)
			if will_block:
				block_hold = 0.24 + rng.randf() * 0.16
				var lvl := str(threat.get("level", "high"))
				block_crouch = lvl == "low" or (lvl == "mid" and rng.randf() < 0.32 and not bool(threat.get("jump", false)))
				if lvl == "overhead":
					block_crouch = false
				threat_timer = -1.0
			else:
				threat_timer = 0.34
		if block_hold > 0.0 and free:
			# Hold back (and sometimes down) to guard.
			if toward == 1:
				inp["left"] = true
			else:
				inp["right"] = true
			inp["down"] = block_crouch
			return inp
	else:
		no_threat_time += delta
		if no_threat_time > 0.12:
			threat_timer = -1.0
	# The CPU never dashes into a seen attack or projectile (a dash cannot block), and it
	# waits out the short dash cooldown between dashes. Both dash chances grow with skill.
	var dash_ok: bool = threat.is_empty() and dash_cd <= 0.0
	var fwd_dash_chance := lerpf(DASH_FWD_CHANCE_LOW, DASH_FWD_CHANCE_HIGH, skill)
	var back_dash_chance := lerpf(DASH_BACK_CHANCE_LOW, DASH_BACK_CHANCE_HIGH, skill)

	# --- Continue an active guard briefly ---
	if block_hold > 0.0 and free:
		if toward == 1:
			inp["left"] = true
		else:
			inp["right"] = true
		inp["down"] = block_crouch
		return inp

	# --- Retreat after our own attack / whiff guard ---
	if retreat_timer > 0.0 and free:
		if toward == 1:
			inp["left"] = true
		else:
			inp["right"] = true
		if decision_cd <= 0.0:
			decision_cd = 0.3
			retreat_timer = 0.0
		return inp

	# --- Defense against corner: jump out or attack ---
	var cornered: bool = _is_cornered()
	if free and cornered and dist < 150.0 and decision_cd <= 0.0 and rng.randf() < (0.35 + skill * 0.3):
		decision_cd = 0.5
		if rng.randf() < 0.45:
			# Jump over the opponent.
			jump_plan = true
			jump_attack = ""
			jump_attack_done = true
			inp["jump"] = true
			if toward == 1:
				inp["right"] = true
			else:
				inp["left"] = true
			return inp
		retreat_timer = 0.0
		backoff_timer = 0.0

	# --- Super usage ---
	# A full bar keeps the full-meter aura (attack and defense boost). With the health
	# lead the AI holds the bar; when it is behind (or level) it still spends the meter
	# on the super as before.
	if free and me.meter >= GameData.METER_MAX - 0.001 and super_cd <= 0.0 and not has_health_lead():
		var use_super := false
		if dist > 240.0 and rng.randf() < (0.35 + skill * 0.5) and decision_cd <= 0.0:
			use_super = true
		elif dist < 200.0 and rng.randf() < (0.25 + skill * 0.45) * delta * 10.0:
			use_super = true
		if use_super:
			super_cd = 2.4
			decision_cd = 0.6
			inp["super"] = true
			return inp

	# --- Spatial decision making ---
	if decision_cd <= 0.0 or move_timer <= 0.0:
		if free:
			if dist > 330.0:
				# Long range: fireball or advance.
				var fire_chance := lerpf(0.22, 0.5, skill)
				if special_cd <= 0.0 and rng.randf() < fire_chance + delta * 3.0:
					special_cd = lerpf(2.0, 0.95, skill) + rng.randf() * 0.5
					decision_cd = 0.35 + rng.randf() * 0.25
					inp["special"] = 1
					return inp
				if rng.randf() < 0.78:
					if dash_ok and rng.randf() < fwd_dash_chance:
						_emit_dash(inp, toward)
						return inp
					_set_move(toward, 0.28 + rng.randf() * 0.38)
				else:
					_set_move(0, 0.16 + rng.randf() * 0.22)
				decision_cd = 0.2 + rng.randf() * lerpf(0.34, 0.12, skill)
			elif dist > 175.0:
				# Mid range: step in, jump-in, or fireball.
				var roll := rng.randf()
				if roll < 0.14 + skill * 0.1 and special_cd <= 0.0 and dist > 230.0:
					special_cd = lerpf(1.9, 1.0, skill) + rng.randf() * 0.4
					decision_cd = 0.4
					inp["special"] = 1
					return inp
				elif roll < 0.25 + skill * 0.08:
					jump_plan = true
					jump_attack = "lk" if dist > 190.0 else "hk"
					if rng.randf() < 0.4:
						jump_attack = "hp"
					jump_attack_done = false
					decision_cd = 0.55
					inp["jump"] = true
					if toward == 1:
						inp["right"] = true
					else:
						inp["left"] = true
					return inp
				elif roll < 0.7:
					if dash_ok and dist >= DASH_FWD_MIN_DIST and rng.randf() < fwd_dash_chance:
						_emit_dash(inp, toward)
						return inp
					_set_move(toward, 0.24 + rng.randf() * 0.26)
					decision_cd = 0.18 + rng.randf() * lerpf(0.3, 0.1, skill)
				else:
					if dash_ok and _has_back_room(toward) and rng.randf() < back_dash_chance:
						_emit_dash(inp, -toward)
						return inp
					_set_move(-toward, 0.18 + rng.randf() * 0.22)
					decision_cd = 0.24 + rng.randf() * 0.2
			else:
				# Close range: pick an attack, a low mix-up, or a short guard step.
				if attack_cd <= 0.0:
					attack_cd = lerpf(0.42, 0.16, skill) + rng.randf() * 0.2
					decision_cd = 0.12
					var r := rng.randf()
					var aggression := lerpf(0.62, 0.9, skill)
					if r < aggression:
						var pick := rng.randf()
						if pick < 0.20:
							# Crouch light into another button.
							crouch_timer = 0.34
							inp["down"] = true
							inp["lp" if rng.randf() < 0.5 else "lk"] = true
							retreat_timer = 0.0
							return inp
						elif pick < 0.36 + skill * 0.08 and dp_cd <= 0.0:
							dp_cd = 1.7
							inp["special"] = 2
							return inp
						elif pick < 0.54:
							inp["lp"] = true
						elif pick < 0.72:
							inp["lk"] = true
						elif pick < 0.86:
							inp["hp"] = true
						else:
							crouch_timer = 0.45
							inp["down"] = true
							inp["hk"] = true  # sweep
							return inp
						# Step slightly forward after deciding to attack.
						_set_move(toward, 0.12)
						return inp
					else:
						# Back off / reset to neutral, sometimes with a back dash.
						var back_chance := rng.randf()
						if back_chance < 0.55:
							if dash_ok and _has_back_room(toward) and rng.randf() < back_dash_chance:
								_emit_dash(inp, -toward)
								return inp
							_set_move(-toward, 0.2 + rng.randf() * 0.25)
							retreat_timer = 0.26 + rng.randf() * 0.2
						else:
							_set_move(0, 0.2)
						decision_cd = 0.26 + rng.randf() * 0.25
		else:
			decision_cd = 0.2

	# --- Apply movement / held down ---
	if not free:
		return inp
	if crouch_timer > 0.0:
		inp["down"] = true
		return inp
	if move_timer > 0.0 and move_dir != 0:
		if move_dir > 0:
			inp["right"] = true
		else:
			inp["left"] = true
	# Safety: never walk past the opponent into a wall forever. The threshold uses the
	# fighter's own push half-width, so big fighters like Titan (push_w 46) also reach it.
	var wall_margin := float(me.data.get("push_w", 34.0)) + 6.0
	if (me.x <= GameData.ARENA_LEFT + wall_margin and inp["left"]) or (me.x >= GameData.ARENA_RIGHT - wall_margin and inp["right"]):
		inp["left"] = false
		inp["right"] = false
	return inp

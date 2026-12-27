extends Node
## Global session state. Autoloaded as `GameState`.

const ARCADE_LADDERS := {
	"kaito": ["reina", "titan", "volt"],
	"titan": ["volt", "kaito", "reina"],
	"reina": ["kaito", "volt", "titan"],
	"volt": ["titan", "reina", "kaito"],
}
const ARCADE_STAGES := [0, 1, 2]
const ARCADE_BOUT_NAMES := ["BOUT 1 · HARBOR CLASH", "BOUT 2 · TEMPLE TRIAL", "FINAL BOUT · COLOSSEUM"]
# AI skill per bout for each Arcade difficulty. Normal keeps the original ladder values.
const ARCADE_DIFFICULTY := {
	"easy": [0.30, 0.40, 0.50],
	"normal": [0.46, 0.6, 0.74],
	"hard": [0.62, 0.76, 0.9],
}
const DIFFICULTY_ORDER := ["easy", "normal", "hard"]
const DIFFICULTY_LABELS := {"easy": "EASY", "normal": "NORMAL", "hard": "HARD"}
const VERSUS_CPU_DIFFICULTY := {"easy": 0.30, "normal": 0.60, "hard": 0.84}
const VERSUS_CPU_SEED := 23
# Survival: an endless line of rivals, one round each. Rivals get tougher and score rises.
const SURVIVAL_BASE_SKILL := 0.42
const SURVIVAL_SKILL_STEP := 0.045
const SURVIVAL_MAX_SKILL := 0.92
const SURVIVAL_KO_BASE := 500
const SURVIVAL_KO_STREAK_BONUS := 250
const SURVIVAL_HEALTH_BONUS := 5
const SURVIVAL_HEAL_BETWEEN := 25.0
# Time Attack: clear three rivals (one round each) as fast as possible.
const TIME_ATTACK_SKILL := 0.55
const TIME_ATTACK_BOUTS := 3
const RECORDS_PATH := "user://records.cfg"
const SETTINGS_PATH := "user://settings.cfg"
# Modes with a CPU opponent, and the score modes (one round per rival, result shows score/time).
const MODES := ["arcade", "versus", "versus_cpu", "training", "survival", "time_attack"]
const CPU_MODES := ["arcade", "versus_cpu", "survival", "time_attack"]
const SCORE_MODES := ["survival", "time_attack"]

var mode: String = "arcade"          # arcade, versus, versus_cpu, training, survival, time_attack
var p1_char: String = "kaito"
var p2_char: String = "volt"
var stage_index: int = 0
var arcade_index: int = 0
var arcade_ladder: Array = []        # opponent char ids
var arcade_player_char: String = "kaito"
var arcade_difficulty: String = "normal"
var versus_cpu_difficulty: String = "normal"
var last_match_winner: int = 0       # 1 or 2
var audio_enabled: bool = true

# Survival run state.
var survival_wins: int = 0
var survival_score: int = 0
var survival_carry_health: float = -1.0
var survival_carry_meter: float = 0.0
var survival_record_beaten: bool = false

# Time Attack run state.
var time_attack_index: int = 0
var time_attack_total: float = 0.0

# Best records, saved to records_path.
var best_survival_score: int = 0
var best_survival_rivals: int = 0
var best_time_attack_time: float = 0.0
var records_path: String = RECORDS_PATH

# Settings, saved to settings_path. The volume values are 0..1; 1.0 keeps the
# original mix level. skip_intro_on_later skips the story once it has played once.
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var fullscreen: bool = false
var screen_shake: bool = true
var skip_intro_on_later: bool = true
var intro_seen: bool = false
var settings_path: String = SETTINGS_PATH


func _ready() -> void:
	randomize()
	load_records()
	load_settings()
	apply_fullscreen()


func build_ladder(player_char: String) -> Array:
	if ARCADE_LADDERS.has(player_char):
		return ARCADE_LADDERS[player_char].duplicate()
	var pool: Array = []
	for c in GameData.CHARACTERS:
		if c["id"] != player_char:
			pool.append(c["id"])
	return pool


func difficulty_label(id: String) -> String:
	return str(DIFFICULTY_LABELS.get(id, "NORMAL"))


func set_arcade_difficulty(id: String) -> void:
	if ARCADE_DIFFICULTY.has(id):
		arcade_difficulty = id


func arcade_difficulty_index() -> int:
	return maxi(0, DIFFICULTY_ORDER.find(arcade_difficulty))


func set_versus_cpu_difficulty(id: String) -> void:
	if VERSUS_CPU_DIFFICULTY.has(id):
		versus_cpu_difficulty = id


func versus_cpu_skill() -> float:
	return float(VERSUS_CPU_DIFFICULTY.get(versus_cpu_difficulty, 0.6))


func start_arcade(player_char: String) -> void:
	mode = "arcade"
	arcade_player_char = player_char
	p1_char = player_char
	arcade_ladder = build_ladder(player_char)
	arcade_index = 0
	_apply_bout()


func _apply_bout() -> void:
	p2_char = arcade_ladder[clampi(arcade_index, 0, arcade_ladder.size() - 1)]
	stage_index = ARCADE_STAGES[clampi(arcade_index, 0, ARCADE_STAGES.size() - 1)]


func current_bout_number() -> int:
	return arcade_index + 1


func current_bout_label() -> String:
	return ARCADE_BOUT_NAMES[clampi(arcade_index, 0, ARCADE_BOUT_NAMES.size() - 1)]


func current_difficulty() -> float:
	var table: Array = ARCADE_DIFFICULTY.get(arcade_difficulty, ARCADE_DIFFICULTY["normal"])
	return float(table[clampi(arcade_index, 0, table.size() - 1)])


func mode_skill_for(mode_id: String) -> float:
	# CPU skill for the current fight of a mode.
	match mode_id:
		"arcade":
			return current_difficulty()
		"versus_cpu":
			return versus_cpu_skill()
		"survival":
			return survival_skill()
		"time_attack":
			return TIME_ATTACK_SKILL
	return 0.6


func ai_seed_for(mode_id: String) -> int:
	# Fixed AI seed per fight, so each rival of a mode plays out the same way.
	var p2i := GameData.get_char_index(p2_char)
	match mode_id:
		"survival":
			return survival_wins * 131 + p2i * 29 + 11
		"time_attack":
			return time_attack_index * 137 + p2i * 29 + 3
		"versus_cpu":
			return GameData.get_char_index(p1_char) * 53 + p2i * 29 + VERSUS_CPU_SEED
	return arcade_index * 137 + p2i * 29 + 7


func has_next_bout() -> bool:
	return arcade_index < arcade_ladder.size() - 1


func next_bout() -> bool:
	if not has_next_bout():
		return false
	arcade_index += 1
	_apply_bout()
	return true


func retry_bout() -> void:
	_apply_bout()


func start_versus(c1: String, c2: String, stage: int) -> void:
	mode = "versus"
	p1_char = c1
	p2_char = c2
	stage_index = posmod(stage, GameData.STAGES.size())


func start_versus_cpu(c1: String, c2: String, stage: int) -> void:
	mode = "versus_cpu"
	p1_char = c1
	p2_char = c2
	stage_index = posmod(stage, GameData.STAGES.size())


func training_dummy_for(player_char: String) -> String:
	# The dummy is simply the next fighter in the roster (never the player's own pick).
	var n := GameData.CHARACTERS.size()
	var idx := GameData.get_char_index(player_char)
	for step in range(1, n):
		var cand := str((GameData.CHARACTERS[(idx + step) % n] as Dictionary).get("id", ""))
		if cand != player_char and cand != "":
			return cand
	return "volt"


func start_training(player_char: String, stage: int = 0) -> void:
	mode = "training"
	p1_char = player_char
	p2_char = training_dummy_for(player_char)
	stage_index = posmod(stage, GameData.STAGES.size())
	arcade_index = 0
	arcade_ladder = []


# ----------------------------------------------------------------------------
# Survival / Time Attack
# ----------------------------------------------------------------------------
func survival_rival_for(player_char: String, wins: int) -> String:
	# Deterministic cycle through the other fighters in roster order, so every run
	# with the same fighter sees the same rivals.
	var pool := build_ladder(player_char)
	if pool.is_empty():
		return player_char
	return str(pool[posmod(wins, pool.size())])


func survival_skill() -> float:
	return minf(SURVIVAL_MAX_SKILL, SURVIVAL_BASE_SKILL + SURVIVAL_SKILL_STEP * float(survival_wins))


func start_survival(player_char: String) -> void:
	mode = "survival"
	p1_char = player_char
	arcade_index = 0
	arcade_ladder = []
	survival_wins = 0
	survival_score = 0
	survival_carry_health = -1.0
	survival_carry_meter = 0.0
	survival_record_beaten = false
	_apply_survival_rival()


func _apply_survival_rival() -> void:
	p2_char = survival_rival_for(p1_char, survival_wins)
	stage_index = survival_wins % GameData.STAGES.size()


func survival_rival_number() -> int:
	return survival_wins + 1


func advance_survival(health: float, meter: float) -> int:
	# Score the defeated rival, keep the player's health and meter for the next fight,
	# save a new best score and set up the next rival.
	var hp: float = maxf(0.0, health)
	var gain: int = SURVIVAL_KO_BASE + SURVIVAL_KO_STREAK_BONUS * survival_wins + int(round(hp)) * SURVIVAL_HEALTH_BONUS
	survival_wins += 1
	survival_score += gain
	survival_carry_health = health
	survival_carry_meter = clampf(meter, 0.0, GameData.METER_MAX)
	if submit_survival_record():
		survival_record_beaten = true
	_apply_survival_rival()
	return gain


func submit_survival_record() -> bool:
	if survival_score > best_survival_score:
		best_survival_score = survival_score
		best_survival_rivals = survival_wins
		save_records()
		return true
	return false


func start_time_attack(player_char: String) -> void:
	mode = "time_attack"
	p1_char = player_char
	arcade_index = 0
	arcade_ladder = []
	time_attack_index = 0
	time_attack_total = 0.0
	_apply_time_attack_bout()


func _apply_time_attack_bout() -> void:
	var lad := build_ladder(p1_char)
	p2_char = str(lad[clampi(time_attack_index, 0, lad.size() - 1)])
	stage_index = int(ARCADE_STAGES[clampi(time_attack_index, 0, ARCADE_STAGES.size() - 1)])


func time_attack_bout_number() -> int:
	return mini(time_attack_index + 1, TIME_ATTACK_BOUTS)


func finish_time_attack_bout(round_elapsed: float) -> bool:
	# Adds the finished bout time. Returns true when another bout remains.
	time_attack_total += maxf(0.0, round_elapsed)
	time_attack_index += 1
	if time_attack_index >= TIME_ATTACK_BOUTS:
		return false
	_apply_time_attack_bout()
	return true


func abandon_time_attack_bout(round_elapsed: float) -> void:
	# A lost bout still adds its fight time so the failure screen shows the real time.
	time_attack_total += maxf(0.0, round_elapsed)


func submit_time_attack_record() -> bool:
	if best_time_attack_time <= 0.0 or time_attack_total < best_time_attack_time - 0.0001:
		best_time_attack_time = time_attack_total
		save_records()
		return true
	return false


func format_time(sec: float) -> String:
	var total: float = maxf(0.0, sec)
	var mins := int(total / 60.0)
	var rem: float = total - float(mins) * 60.0
	if rem >= 59.995:
		mins += 1
		rem = 0.0
	return "%02d:%05.2f" % [mins, rem]


# ----------------------------------------------------------------------------
# Saved records
# ----------------------------------------------------------------------------
func load_records() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(records_path) != OK:
		return
	best_survival_score = int(cfg.get_value("records", "best_survival_score", 0))
	best_survival_rivals = int(cfg.get_value("records", "best_survival_rivals", 0))
	best_time_attack_time = float(cfg.get_value("records", "best_time_attack_time", 0.0))


func save_records() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_survival_score", best_survival_score)
	cfg.set_value("records", "best_survival_rivals", best_survival_rivals)
	cfg.set_value("records", "best_time_attack_time", best_time_attack_time)
	cfg.save(records_path)


func reset_records(erase_file: bool = false) -> void:
	best_survival_score = 0
	best_survival_rivals = 0
	best_time_attack_time = 0.0
	if erase_file:
		var abs_path := ProjectSettings.globalize_path(records_path)
		if FileAccess.file_exists(records_path):
			DirAccess.remove_absolute(abs_path)


# ----------------------------------------------------------------------------
# Saved settings (audio levels, display, screen shake, intro skip)
# ----------------------------------------------------------------------------
func load_settings() -> void:
	reset_settings(false)
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	music_volume = clampf(float(cfg.get_value("settings", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", sfx_volume)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("settings", "fullscreen", fullscreen))
	screen_shake = bool(cfg.get_value("settings", "screen_shake", screen_shake))
	skip_intro_on_later = bool(cfg.get_value("settings", "skip_intro_on_later", skip_intro_on_later))
	intro_seen = bool(cfg.get_value("settings", "intro_seen", intro_seen))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "screen_shake", screen_shake)
	cfg.set_value("settings", "skip_intro_on_later", skip_intro_on_later)
	cfg.set_value("settings", "intro_seen", intro_seen)
	cfg.save(settings_path)


func reset_settings(erase_file: bool = false) -> void:
	music_volume = 1.0
	sfx_volume = 1.0
	fullscreen = false
	screen_shake = true
	skip_intro_on_later = true
	intro_seen = false
	if erase_file:
		var abs_path := ProjectSettings.globalize_path(settings_path)
		if FileAccess.file_exists(settings_path):
			DirAccess.remove_absolute(abs_path)


func set_music_volume(volume: float) -> void:
	music_volume = snappedf(clampf(volume, 0.0, 1.0), 0.001)
	save_settings()
	AudioDirector.apply_volume_settings()


func set_sfx_volume(volume: float) -> void:
	sfx_volume = snappedf(clampf(volume, 0.0, 1.0), 0.001)
	save_settings()
	AudioDirector.apply_volume_settings()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	save_settings()
	apply_fullscreen()


func set_screen_shake(enabled: bool) -> void:
	screen_shake = enabled
	save_settings()


func set_skip_intro_on_later(enabled: bool) -> void:
	skip_intro_on_later = enabled
	save_settings()


func apply_fullscreen() -> void:
	# Headless runs (tests, servers) have no window to switch.
	if DisplayServer.get_name() == "headless":
		return
	var want: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


func should_skip_intro() -> bool:
	# The story still plays the first time; later launches can go straight to the menu.
	return skip_intro_on_later and intro_seen


func mark_intro_seen() -> void:
	if intro_seen:
		return
	intro_seen = true
	save_settings()


func goto_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)

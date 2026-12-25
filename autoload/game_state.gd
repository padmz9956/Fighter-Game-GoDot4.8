extends Node
## Global session state. Autoloaded as `GameState`.

const ARCADE_LADDERS := {
	"kaito": ["reina", "titan", "volt"],
	"titan": ["volt", "kaito", "reina"],
	"reina": ["kaito", "volt", "titan"],
	"volt": ["titan", "reina", "kaito"],
}
const ARCADE_STAGES := [0, 1, 0]
const ARCADE_BOUT_NAMES := ["BOUT 1 · HARBOR CLASH", "BOUT 2 · TEMPLE TRIAL", "FINAL BOUT · MIDNIGHT SHOWDOWN"]
const ARCADE_DIFFICULTY := [0.46, 0.6, 0.74]

var mode: String = "arcade"          # "arcade" or "versus"
var p1_char: String = "kaito"
var p2_char: String = "volt"
var stage_index: int = 0
var arcade_index: int = 0
var arcade_ladder: Array = []        # opponent char ids
var arcade_player_char: String = "kaito"
var last_match_winner: int = 0       # 1 or 2
var audio_enabled: bool = true


func _ready() -> void:
	randomize()


func build_ladder(player_char: String) -> Array:
	if ARCADE_LADDERS.has(player_char):
		return ARCADE_LADDERS[player_char].duplicate()
	var pool: Array = []
	for c in GameData.CHARACTERS:
		if c["id"] != player_char:
			pool.append(c["id"])
	return pool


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
	return ARCADE_DIFFICULTY[clampi(arcade_index, 0, ARCADE_DIFFICULTY.size() - 1)]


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


func training_dummy_for(player_char: String) -> String:
	# The dummy is simply the next fighter in the roster (never the player's own pick).
	var n := GameData.CHARACTERS.size()
	var idx := GameData.get_char_index(player_char)
	for step in range(1, n):
		var cand := str((GameData.CHARACTERS[(idx + step) % n] as Dictionary).get("id", ""))
		if cand != player_char and cand != "":
			return cand
	return "volt"


func start_training(player_char: String) -> void:
	mode = "training"
	p1_char = player_char
	p2_char = training_dummy_for(player_char)
	stage_index = 0
	arcade_index = 0
	arcade_ladder = []


func goto_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)

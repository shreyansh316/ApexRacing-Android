extends Node

## Central game state coordinator. Owns race configuration, active results,
## and high-level transitions without holding heavy scene references.

signal race_config_changed
signal game_paused_changed(is_paused: bool)

var total_laps: int = GameConstants.DEFAULT_TOTAL_LAPS
var selected_track_path: String = "res://resources/tracks/apex_circuit_config.tres"
var selected_vehicle_path: String = "res://resources/vehicles/apex_gt_handling.tres"
var is_paused: bool = false

var last_race_results: Array[Dictionary] = []
var last_player_position: int = 1
var last_race_time_sec: float = 0.0
var last_best_lap_sec: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_paused(paused: bool) -> void:
	if is_paused == paused:
		return
	is_paused = paused
	get_tree().paused = paused
	game_paused_changed.emit(is_paused)


func reset_pause() -> void:
	is_paused = false
	get_tree().paused = false


func record_race_results(
	results: Array[Dictionary],
	player_pos: int,
	total_time: float,
	best_lap: float
) -> void:
	last_race_results = results.duplicate(true)
	last_player_position = player_pos
	last_race_time_sec = total_time
	last_best_lap_sec = best_lap


func start_race() -> void:
	reset_pause()
	SceneManager.change_scene(GameConstants.SCENE_RACE)


func restart_race() -> void:
	reset_pause()
	SceneManager.reload_current_scene()


func return_to_main_menu() -> void:
	reset_pause()
	SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU)


func quit_game() -> void:
	get_tree().quit()

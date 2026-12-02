extends Node

## Central game state coordinator. Owns race configuration, active results,
## and high-level transitions without holding heavy scene references.

signal race_config_changed
signal game_paused_changed(is_paused: bool)

var total_laps: int = GameConstants.DEFAULT_TOTAL_LAPS
var selected_mode: int = 0 # GameModeConfig.ModeType.QUICK_RACE
var custom_ai_count: int = 3
var championship_round: int = 1
var championship_points: Dictionary = {} # racer_name -> int
var championship_total_points: int = 0
var selected_track_path: String = "res://resources/tracks/apex_circuit_config.tres"
var selected_vehicle_path: String = "res://resources/vehicles/apex_gt_handling.tres"
var is_paused: bool = false
var active_world: WorldConditionState = WorldConditionState.new()
var active_world_config: WorldConditionConfig = null
var active_career_event_id: String = ""

var last_race_results: Array[Dictionary] = []
var last_player_position: int = 1
var last_race_time_sec: float = 0.0
var last_best_lap_sec: float = 0.0
var last_mode_summary: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	active_world.apply_preset(SaveProfileManager.preferred_weather, SaveProfileManager.preferred_time_of_day)


func apply_world_condition(weather: int, time_of_day: int) -> void:
	active_world_config = null
	active_world.apply_preset(weather, time_of_day)


func get_track_grip_multiplier(surface_type: StringName) -> float:
	return active_world.get_surface_grip_multiplier(surface_type)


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
	best_lap: float,
	mode_summary: String = ""
) -> void:
	last_race_results = results.duplicate(true)
	last_player_position = player_pos
	last_race_time_sec = total_time
	last_best_lap_sec = best_lap
	last_mode_summary = mode_summary


func record_championship_round(standings: Array[Dictionary]) -> int:
	var pts_table: Array[int] = [25, 18, 15, 12]
	var player_earned: int = 0
	for entry in standings:
		var pos: int = int(entry["position"])
		var rname: String = str(entry["name"])
		var earned: int = pts_table[clampi(pos - 1, 0, pts_table.size() - 1)]
		championship_points[rname] = int(championship_points.get(rname, 0)) + earned
		if bool(entry["is_player"]):
			player_earned = earned
			championship_total_points = int(championship_points[rname])
	return player_earned


func advance_championship_round() -> void:
	if championship_round < 3:
		championship_round += 1
	start_race()


func reset_championship() -> void:
	championship_round = 1
	championship_points.clear()
	championship_total_points = 0


func start_race() -> void:
	reset_pause()
	SceneManager.change_scene(GameConstants.SCENE_RACE)


func launch_career_event(event_id: String) -> bool:
	var ev: CareerEventConfig = CareerCatalog.get_by_id(event_id)
	if ev == null or not CareerCatalog.is_event_unlocked(event_id):
		return false
	active_career_event_id = ev.event_id
	selected_mode = ev.mode_type
	total_laps = ev.laps
	custom_ai_count = ev.ai_count
	if ev.mode_type == GameModeConfig.ModeType.CHAMPIONSHIP:
		reset_championship()
	SaveProfileManager.set_selected_circuit(ev.circuit_id)
	apply_world_condition(ev.weather, ev.time_of_day)
	reset_pause()

	var v_info: Dictionary = VehicleCatalog.get_by_id(SaveProfileManager.selected_vehicle_id)
	var c_name: String = "Coastal Bay GP" if ev.circuit_id == "coastal_bay" else "Apex International Circuit"
	var next_scene: String = GameConstants.SCENE_STAGE_INTRO if (SettingsManager.cinematics_enabled and not SettingsManager.reduced_effects) else GameConstants.SCENE_RACE
	SceneManager.change_scene_async(
		next_scene,
		ev.title,
		str(v_info["name"]),
		c_name,
		ev.laps,
		ev.ai_count + 1,
		ev.description
	)
	return true


func restart_race() -> void:
	reset_pause()
	SceneManager.reload_current_scene()


func return_to_main_menu() -> void:
	reset_pause()
	reset_championship()
	SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU)


func quit_game() -> void:
	get_tree().quit()

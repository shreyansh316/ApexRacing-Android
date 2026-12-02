class_name RaceManager
extends Node3D

## Orchestrates the race lifecycle: Countdown -> Racing -> Finished,
## connecting TrackManager, VehicleManager, AIManager, RaceProgressManager, and UI.

signal countdown_tick(seconds_remaining: int)
signal race_started
signal race_finished(standings: Array[Dictionary])
signal race_state_changed(new_state: int)

@export var post_player_finish_timeout_sec: float = 8.0

var current_state: int = GameConstants.RaceState.PRE_RACE
var race_time_sec: float = 0.0
var _countdown_timer: float = float(GameConstants.COUNTDOWN_SECONDS)
var _last_countdown_int: int = GameConstants.COUNTDOWN_SECONDS + 1
var _standings_timer: float = 0.0
var _player_finished: bool = false
var _post_finish_timer: float = 0.0
var _results_finalized: bool = false
var mode_controller: GameModeController = null
var active_mode_config: GameModeConfig = null

@onready var track_manager: TrackManager = $TrackManager
@onready var vehicle_manager: VehicleManager = $VehicleManager
@onready var ai_manager: AIManager = $AIManager
@onready var progress_manager: RaceProgressManager = $RaceProgressManager
@onready var audio_manager: AudioManager = $AudioManager
@onready var chase_camera: VehicleCamera = $VehicleCamera


func _ready() -> void:
	InputManager.pause_requested.connect(_on_pause_requested)
	progress_manager.racer_finished.connect(_on_racer_finished)
	start_race_setup()


func start_race_setup() -> void:
	active_mode_config = GameModeConfig.create_preset(GameManager.selected_mode as GameModeConfig.ModeType)
	var laps_to_run: int = GameManager.total_laps if active_mode_config.mode_type == GameModeConfig.ModeType.CUSTOM_RACE else active_mode_config.default_laps
	var racer_count: int = 1 + active_mode_config.ai_count

	track_manager.build_circuit()
	var start_last: bool = (active_mode_config.mode_type == GameModeConfig.ModeType.OVERTAKING_CHALLENGE)
	vehicle_manager.spawn_vehicles(track_manager.grid_transforms, racer_count, start_last)

	if vehicle_manager.player_vehicle != null and chase_camera != null:
		chase_camera.set_target(vehicle_manager.player_vehicle)
		chase_camera.snap_to_target()

	progress_manager.setup(
		vehicle_manager.all_vehicles,
		track_manager.checkpoints,
		laps_to_run
	)

	if mode_controller == null:
		mode_controller = GameModeController.new()
		mode_controller.name = "GameModeController"
		add_child(mode_controller)
	mode_controller.setup(active_mode_config, vehicle_manager.player_vehicle)
	if not progress_manager.standings_updated.is_connected(mode_controller.on_standings_updated):
		progress_manager.standings_updated.connect(mode_controller.on_standings_updated)

	if ai_manager != null:
		ai_manager.setup_ai(
			vehicle_manager.ai_vehicles,
			track_manager.waypoints,
			track_manager.curve,
			track_manager.total_length
		)

	if audio_manager != null and vehicle_manager.player_vehicle != null:
		audio_manager.bind_player_vehicle(vehicle_manager.player_vehicle)

	race_time_sec = 0.0
	_player_finished = false
	_post_finish_timer = 0.0
	_results_finalized = false
	if active_mode_config.countdown_enabled:
		_countdown_timer = float(GameConstants.COUNTDOWN_SECONDS)
		_last_countdown_int = GameConstants.COUNTDOWN_SECONDS + 1
		_set_state(GameConstants.RaceState.COUNTDOWN)
		vehicle_manager.set_all_controls_enabled(false)
	else:
		_countdown_timer = 0.0
		_begin_racing()


func _process(delta: float) -> void:
	match current_state:
		GameConstants.RaceState.COUNTDOWN:
			_countdown_timer -= delta
			var secs: int = ceili(_countdown_timer)
			if secs != _last_countdown_int and secs >= 0:
				_last_countdown_int = secs
				countdown_tick.emit(secs)
				if audio_manager != null:
					audio_manager.play_countdown_beep(secs == 0)
			if _countdown_timer <= 0.0:
				_begin_racing()

		GameConstants.RaceState.RACING:
			race_time_sec += delta
			if mode_controller != null:
				mode_controller.update_mode_rules()
			_standings_timer += delta
			if _standings_timer >= 0.1:
				_standings_timer = 0.0
				progress_manager.update_standings()
			if _player_finished and not _results_finalized:
				_post_finish_timer += delta
				if _post_finish_timer >= post_player_finish_timeout_sec:
					_finalize_race()


func _begin_racing() -> void:
	_set_state(GameConstants.RaceState.RACING)
	vehicle_manager.set_all_controls_enabled(true)
	race_started.emit()


func _on_racer_finished(vehicle: RigidBody3D, _finish_time: float) -> void:
	if current_state != GameConstants.RaceState.RACING or _results_finalized:
		return

	if bool(vehicle.get("is_player")):
		_player_finished = true
		_post_finish_timer = 0.0
		vehicle.set("controls_enabled", false)
		if progress_manager.all_racers_finished():
			_finalize_race()
	elif _player_finished and progress_manager.all_racers_finished():
		_finalize_race()


func _finalize_race() -> void:
	if _results_finalized:
		return

	_results_finalized = true
	_set_state(GameConstants.RaceState.FINISHED)
	vehicle_manager.set_all_controls_enabled(false)

	var final_standings: Array[Dictionary] = progress_manager.update_standings()
	var player: RigidBody3D = vehicle_manager.player_vehicle
	var player_state: Dictionary = progress_manager.get_racer_state(player) if player != null else {}
	var player_pos: int = int(player_state.get("position", 1))
	var player_finish_time: float = float(player_state.get("finish_time", race_time_sec))
	var best_lap: float = float(player_state.get("best_lap_time", 0.0))

	var mode_eval: Dictionary = mode_controller.evaluate_finish(player_pos, final_standings) if mode_controller != null else {}
	DifficultyManager.record_race_outcome(player_pos, final_standings.size())
	var reward_info: Dictionary = EconomyManager.award_race_completion(self, player_pos, best_lap, mode_eval)
	var summary_text: String = str(mode_eval.get("summary", ""))
	var earned_cr: int = int(reward_info.get("earned_credits", 0))
	if earned_cr > 0:
		summary_text = ("%s   |   +%d CR" % [summary_text, earned_cr]) if not summary_text.is_empty() else ("+%d CR" % earned_cr)
	if bool(reward_info.get("new_record", false)):
		summary_text += "   |   NEW LAP RECORD!"

	GameManager.record_race_results(
		final_standings,
		player_pos,
		player_finish_time,
		best_lap,
		summary_text
	)
	race_finished.emit(final_standings)


func _on_pause_requested() -> void:
	if current_state == GameConstants.RaceState.FINISHED:
		return
	GameManager.set_paused(not GameManager.is_paused)


func get_race_time() -> float:
	return race_time_sec


func _set_state(new_state: int) -> void:
	current_state = new_state
	race_state_changed.emit(new_state)

extends Control

## Screen 3: Connected Game Mode, Track, and Vehicle Class selection
## with arrow navigation, touch swipe support, Randomize, and validation.

@onready var mode_title: Label = %ModeTitle
@onready var mode_desc: Label = %ModeDesc
@onready var mode_prev: Button = %ModePrev
@onready var mode_next: Button = %ModeNext

@onready var track_title: Label = %TrackTitle
@onready var track_desc: Label = %TrackDesc
@onready var track_prev: Button = %TrackPrev
@onready var track_next: Button = %TrackNext

@onready var class_title: Label = %ClassTitle
@onready var class_desc: Label = %ClassDesc
@onready var class_prev: Button = %ClassPrev
@onready var class_next: Button = %ClassNext

@onready var custom_row: HBoxContainer = %CustomRow
@onready var laps_option: OptionButton = %LapsOption
@onready var ai_option: OptionButton = %AIOption
@onready var weather_option: OptionButton = %WeatherOption
@onready var time_option: OptionButton = %TimeOption
@onready var difficulty_option: OptionButton = %DifficultyOption
@onready var adaptive_check: CheckButton = %AdaptiveCheck

@onready var back_button: Button = %BackButton
@onready var home_button: Button = %HomeButton
@onready var randomize_button: Button = %RandomizeButton
@onready var select_button: Button = %SelectButton

var _mode_idx: int = 0
var _track_idx: int = 0
var _vehicle_idx: int = 0
var _swipe_start_x: float = 0.0

const TRACKS: Array[Dictionary] = [
	{
		"id": "apex_international",
		"path": "res://resources/tracks/apex_circuit_config.tres",
		"summary": "Technical circuit • Hairpin & chicane • Grass runoff",
	},
	{
		"id": "coastal_bay",
		"path": "res://resources/tracks/coastal_bay_config.tres",
		"summary": "High-speed coastal sweepers • Wide road • Gravel runoff",
	},
]


func _ready() -> void:
	_mode_idx = clampi(GameManager.selected_mode, 0, 9)
	_track_idx = 1 if SaveProfileManager.selected_circuit_id == "coastal_bay" else 0
	var vehicles: Array[Dictionary] = VehicleCatalog.get_all()
	for i in range(vehicles.size()):
		if vehicles[i]["id"] == SaveProfileManager.selected_vehicle_id:
			_vehicle_idx = i
			break

	mode_prev.pressed.connect(func() -> void: _step_mode(-1))
	mode_next.pressed.connect(func() -> void: _step_mode(1))
	track_prev.pressed.connect(func() -> void: _step_track(-1))
	track_next.pressed.connect(func() -> void: _step_track(1))
	class_prev.pressed.connect(func() -> void: _step_vehicle(-1))
	class_next.pressed.connect(func() -> void: _step_vehicle(1))

	back_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU))
	home_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU))
	randomize_button.pressed.connect(_randomize_all)
	select_button.pressed.connect(_confirm_and_start)

	laps_option.clear()
	for l in [2, 3, 5]:
		laps_option.add_item("%d Laps" % l, l)
	laps_option.select(1)
	laps_option.item_selected.connect(func(idx: int) -> void: GameManager.total_laps = laps_option.get_item_id(idx))

	ai_option.clear()
	for a in range(4):
		ai_option.add_item("%d AI" % a, a)
	ai_option.select(clampi(GameManager.custom_ai_count, 0, 3))
	ai_option.item_selected.connect(func(idx: int) -> void: GameManager.custom_ai_count = ai_option.get_item_id(idx))

	weather_option.clear()
	for w in range(5):
		weather_option.add_item(WorldConditionConfig.get_weather_name(w), w)
	weather_option.select(SaveProfileManager.preferred_weather)
	weather_option.item_selected.connect(_on_world_changed)

	time_option.clear()
	for t in range(3):
		time_option.add_item(WorldConditionConfig.get_time_name(t), t)
	time_option.select(SaveProfileManager.preferred_time_of_day)
	time_option.item_selected.connect(_on_world_changed)

	difficulty_option.clear()
	for d in range(4):
		difficulty_option.add_item(DifficultyManager.get_preset_name(d), d)
	difficulty_option.select(SaveProfileManager.difficulty_preset)
	difficulty_option.item_selected.connect(func(idx: int) -> void:
		SaveProfileManager.difficulty_preset = difficulty_option.get_item_id(idx)
		SaveProfileManager.save_profile()
	)

	adaptive_check.button_pressed = SaveProfileManager.adaptive_difficulty_enabled
	adaptive_check.toggled.connect(func(on: bool) -> void:
		SaveProfileManager.adaptive_difficulty_enabled = on
		SaveProfileManager.save_profile()
	)

	_refresh_ui()


func _on_world_changed(_idx: int) -> void:
	SaveProfileManager.preferred_weather = weather_option.get_selected_id()
	SaveProfileManager.preferred_time_of_day = time_option.get_selected_id()
	SaveProfileManager.save_profile()
	GameManager.apply_world_condition(SaveProfileManager.preferred_weather, SaveProfileManager.preferred_time_of_day)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_swipe_start_x = t.position.x
		else:
			var dx: float = t.position.x - _swipe_start_x
			if absf(dx) > 65.0:
				_step_track(-1 if dx > 0.0 else 1)


func _step_mode(delta: int) -> void:
	_mode_idx = (_mode_idx + delta + 10) % 10
	GameManager.selected_mode = _mode_idx
	_refresh_ui()


func _step_track(delta: int) -> void:
	_track_idx = (_track_idx + delta + TRACKS.size()) % TRACKS.size()
	SaveProfileManager.set_selected_circuit(str(TRACKS[_track_idx]["id"]))
	_refresh_ui()


func _step_vehicle(delta: int) -> void:
	var vehicles: Array[Dictionary] = VehicleCatalog.get_all()
	_vehicle_idx = (_vehicle_idx + delta + vehicles.size()) % vehicles.size()
	SaveProfileManager.set_selected_vehicle(str(vehicles[_vehicle_idx]["id"]))
	_refresh_ui()


func _randomize_all() -> void:
	_mode_idx = randi() % 10
	_track_idx = randi() % TRACKS.size()
	_vehicle_idx = randi() % VehicleCatalog.get_all().size()
	GameManager.selected_mode = _mode_idx
	SaveProfileManager.set_selected_circuit(str(TRACKS[_track_idx]["id"]))
	SaveProfileManager.set_selected_vehicle(str(VehicleCatalog.get_all()[_vehicle_idx]["id"]))
	_refresh_ui()


func _refresh_ui() -> void:
	var mode_cfg := GameModeConfig.create_preset(_mode_idx as GameModeConfig.ModeType)
	mode_title.text = mode_cfg.mode_name.to_upper()
	mode_desc.text = "Laps: %d  |  AI Opponents: %d  |  Countdown: %s" % [
		mode_cfg.default_laps,
		mode_cfg.ai_count,
		"Yes" if mode_cfg.countdown_enabled else "Free Practice"
	]
	custom_row.visible = (_mode_idx == GameModeConfig.ModeType.CUSTOM_RACE)

	var t_info: Dictionary = TRACKS[_track_idx]
	var t_cfg := load(str(t_info["path"])) as TrackConfig
	track_title.text = t_cfg.track_name.to_upper() if t_cfg != null else str(t_info["id"]).to_upper()
	track_desc.text = str(t_info["summary"])

	var v_info: Dictionary = VehicleCatalog.get_all()[_vehicle_idx]
	var v_cfg: SimHandlingConfig = VehicleCatalog.load_config_for_id(str(v_info["id"]))
	class_title.text = "%s (%s)" % [str(v_info["name"]).to_upper(), str(v_info["class_name"]).to_upper()]
	class_desc.text = "%.0f kg  |  %.0f Nm  |  Peak Grip %.2f" % [
		v_cfg.mass_kg, v_cfg.peak_engine_torque_nm, v_cfg.peak_tire_grip
	]


func _confirm_and_start() -> void:
	var t_id: String = str(TRACKS[_track_idx]["id"])
	var v_id: String = str(VehicleCatalog.get_all()[_vehicle_idx]["id"])
	if not (t_id in SaveProfileManager.unlocked_circuits) or not (v_id in SaveProfileManager.unlocked_vehicles):
		return

	var mode_cfg := GameModeConfig.create_preset(_mode_idx as GameModeConfig.ModeType)
	var v_info: Dictionary = VehicleCatalog.get_by_id(v_id)
	var t_cfg := load(str(TRACKS[_track_idx]["path"])) as TrackConfig
	var c_name: String = t_cfg.track_name if t_cfg != null else t_id
	var next_scene: String = GameConstants.SCENE_STAGE_INTRO if (SettingsManager.cinematics_enabled and not SettingsManager.reduced_effects and mode_cfg.countdown_enabled) else GameConstants.SCENE_RACE
	var objective: String = "Finish 1st across %d laps" % mode_cfg.default_laps
	if mode_cfg.ai_count == 0:
		objective = "Beat target lap time"

	GameManager.reset_pause()
	SceneManager.change_scene_async(
		next_scene,
		mode_cfg.mode_name,
		str(v_info["name"]),
		c_name,
		mode_cfg.default_laps,
		mode_cfg.ai_count + 1,
		objective
	)

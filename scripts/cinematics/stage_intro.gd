extends Node3D

## Pre-race Stage Intro Cinematic (Screen 6): aerial flyover of the selected
## circuit, metallic-white track title reveal, descent to starting grid, and
## clean handoff to the race scene.

@onready var track_manager: TrackManager = $TrackManager
@onready var camera: Camera3D = $Camera3D
@onready var cutscene: CutsceneController = $CutsceneController
@onready var fade_rect: ColorRect = $UI/Control/FadeRect
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var skip_button: Button = %SkipButton


func _ready() -> void:
	track_manager.build_circuit()
	_spawn_grid_showcase_cars()

	var t_name: String = "APEX INTERNATIONAL CIRCUIT"
	if track_manager.track_config != null and not track_manager.track_config.track_name.is_empty():
		t_name = track_manager.track_config.track_name.to_upper()

	var grid_pos: Vector3 = Vector3.ZERO
	var grid_fwd: Vector3 = Vector3.FORWARD
	if track_manager.grid_transforms.size() > 0:
		var xf: Transform3D = track_manager.grid_transforms[0]
		grid_pos = xf.origin
		grid_fwd = -xf.basis.z.normalized()

	var mid_pt: Vector3 = Vector3(40.0, 0.0, -40.0)
	if track_manager.curve != null and track_manager.total_length > 10.0:
		mid_pt = track_manager.curve.sample_baked(track_manager.total_length * 0.35)

	cutscene.setup_ui(camera, fade_rect, title_label, subtitle_label, skip_button)
	cutscene.cutscene_finished.connect(_on_stage_intro_finished)

	var shots: Array[Dictionary] = [
		{
			"start_pos": mid_pt + Vector3(0.0, 52.0, 70.0),
			"end_pos": mid_pt + Vector3(-30.0, 32.0, 20.0),
			"start_look": mid_pt,
			"end_look": grid_pos,
			"start_fov": 60.0,
			"end_fov": 54.0,
			"duration": 2.1,
			"title": "",
			"subtitle": "TRACK FLYOVER",
		},
		{
			"start_pos": grid_pos - grid_fwd * 38.0 + Vector3(14.0, 16.0, 0.0),
			"end_pos": grid_pos - grid_fwd * 18.0 + Vector3(-6.0, 7.0, 0.0),
			"start_look": grid_pos + grid_fwd * 18.0,
			"end_look": grid_pos + grid_fwd * 4.0,
			"start_fov": 54.0,
			"end_fov": 48.0,
			"duration": 2.3,
			"title": t_name,
			"subtitle": "%.0f METERS  •  LIGHTS READY" % track_manager.total_length,
		},
		{
			"start_pos": grid_pos - grid_fwd * 14.0 + Vector3(0.0, 5.5, 0.0),
			"end_pos": grid_pos - grid_fwd * 7.5 + Vector3(0.0, 2.8, 0.0),
			"start_look": grid_pos + Vector3(0.0, 0.8, 0.0),
			"end_look": grid_pos + grid_fwd * 12.0 + Vector3(0.0, 0.8, 0.0),
			"start_fov": 50.0,
			"end_fov": 56.0,
			"duration": 1.8,
			"title": "",
			"subtitle": "STARTING GRID",
		},
	]
	cutscene.play_shots(shots)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode == KEY_SPACE):
		cutscene.skip()


func _spawn_grid_showcase_cars() -> void:
	var colors: Array[Color] = [
		Color(0.86, 0.16, 0.20),
		Color(0.15, 0.39, 0.92),
		Color(0.95, 0.62, 0.04),
		Color(0.09, 0.63, 0.52),
	]
	var count: int = mini(track_manager.grid_transforms.size(), 4)
	for i in range(count):
		var car := Node3D.new()
		car.name = "GridCar_%d" % i
		car.transform = track_manager.grid_transforms[i]
		add_child(car)
		var dummy_wheels: Array[VehicleWheel3D] = []
		CarMeshBuilder.build_car_visuals(car, dummy_wheels, colors[i % colors.size()])


func _on_stage_intro_finished(_was_skipped: bool) -> void:
	SceneManager.change_scene(GameConstants.SCENE_RACE)

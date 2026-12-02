extends Node3D

## First-launch 3D introduction cinematic using the reusable CutsceneController.

@onready var camera: Camera3D = $Camera3D
@onready var car_root: Node3D = $ShowcaseCar
@onready var cutscene: CutsceneController = $CutsceneController
@onready var fade_rect: ColorRect = $UI/FadeRect
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var skip_button: Button = %SkipButton


func _ready() -> void:
	_build_intro_stage()
	cutscene.setup_ui(camera, fade_rect, title_label, subtitle_label, skip_button)
	cutscene.cutscene_finished.connect(_on_intro_finished)

	var shots: Array[Dictionary] = [
		{
			"start_pos": Vector3(-5.5, 1.4, 7.0),
			"end_pos": Vector3(-3.2, 1.1, 4.8),
			"start_look": Vector3(0.0, 0.5, 0.0),
			"end_look": Vector3(0.0, 0.5, 0.6),
			"start_fov": 52.0,
			"end_fov": 46.0,
			"duration": 2.2,
			"title": "",
			"subtitle": "PRECISION MOTORSPORT",
		},
		{
			"start_pos": Vector3(3.4, 0.8, 3.6),
			"end_pos": Vector3(3.6, 1.3, -2.5),
			"start_look": Vector3(0.0, 0.45, 0.8),
			"end_look": Vector3(0.0, 0.55, -0.4),
			"start_fov": 48.0,
			"end_fov": 54.0,
			"duration": 2.4,
			"title": "",
			"subtitle": "SIMULATION PHYSICS  •  ADAPTIVE AI",
		},
		{
			"start_pos": Vector3(0.0, 2.2, 7.5),
			"end_pos": Vector3(0.0, 1.7, 5.2),
			"start_look": Vector3(0.0, 0.7, 0.0),
			"end_look": Vector3(0.0, 0.7, 0.0),
			"start_fov": 58.0,
			"end_fov": 50.0,
			"duration": 2.2,
			"title": "APEX RACING",
			"subtitle": "3D CIRCUIT CHAMPIONSHIP",
		},
	]
	cutscene.play_shots(shots)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode == KEY_SPACE):
		cutscene.skip()


func _build_intro_stage() -> void:
	var dummy_wheels: Array[VehicleWheel3D] = []
	CarMeshBuilder.build_car_visuals(car_root, dummy_wheels, Color(0.86, 0.16, 0.20))

	var floor_mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(50.0, 50.0)
	floor_mi.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.08, 0.10, 0.14)
	floor_mat.roughness = 0.35
	floor_mat.metallic = 0.2
	floor_mi.material_override = floor_mat
	add_child(floor_mi)


func _on_intro_finished(_was_skipped: bool) -> void:
	SaveProfileManager.mark_intro_completed()
	SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU)

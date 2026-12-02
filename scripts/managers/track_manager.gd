class_name TrackManager
extends Node3D

## Builds and manages the active racing circuit, lighting, checkpoints, and waypoints.

signal track_ready

@export var track_config: TrackConfig

var total_length: float = 0.0
var checkpoints: Array[CheckpointGate] = []
var grid_transforms: Array[Transform3D] = []
var waypoints: Array[Dictionary] = []
var curve: Curve3D = null

var _sun_light: DirectionalLight3D = null


func build_circuit() -> void:
	if track_config == null:
		track_config = load(GameManager.selected_track_path)
	if track_config == null:
		track_config = TrackConfig.new()

	var data: Dictionary = TrackBuilder.build_track(
		self,
		track_config,
		SettingsManager.quality_level
	)
	curve = data["curve"]
	total_length = data["total_length"]
	checkpoints = data["checkpoints"]
	grid_transforms = data["grid_transforms"]
	waypoints = data["waypoints"]

	_setup_lighting_and_sky()
	track_ready.emit()


func _setup_lighting_and_sky() -> void:
	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.45, 0.78)
	sky_mat.sky_horizon_color = Color(0.68, 0.80, 0.92)
	sky_mat.ground_bottom_color = Color(0.15, 0.22, 0.14)
	sky_mat.ground_horizon_color = Color(0.45, 0.55, 0.45)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env_node.environment = env
	add_child(env_node)

	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "SunLight"
	_sun_light.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	_sun_light.light_energy = 1.25
	_apply_shadow_quality(SettingsManager.quality_level)
	add_child(_sun_light)

	if not SettingsManager.quality_changed.is_connected(_apply_shadow_quality):
		SettingsManager.quality_changed.connect(_apply_shadow_quality)


func _apply_shadow_quality(level: int) -> void:
	if _sun_light == null:
		return
	match level:
		GameConstants.QualityLevel.LOW:
			_sun_light.shadow_enabled = false
		GameConstants.QualityLevel.MEDIUM:
			_sun_light.shadow_enabled = true
			_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			_sun_light.directional_shadow_max_distance = 120.0
		GameConstants.QualityLevel.HIGH:
			_sun_light.shadow_enabled = true
			_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			_sun_light.directional_shadow_max_distance = 180.0

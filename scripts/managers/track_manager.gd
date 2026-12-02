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
var _world_env: WorldEnvironment = null
var _rain_particles: CPUParticles3D = null
var _road_material: StandardMaterial3D = null


func _process(delta: float) -> void:
	if GameManager.active_world != null and GameManager.active_world._transition_active and not GameManager.is_paused:
		GameManager.active_world.step_transition(delta)
		apply_world_visuals()


func build_circuit() -> void:
	if track_config == null:
		var cid: String = SaveProfileManager.selected_circuit_id
		var path: String = "res://resources/tracks/coastal_bay_config.tres" if cid == "coastal_bay" else "res://resources/tracks/apex_circuit_config.tres"
		track_config = load(path)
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
	_setup_rain_particles()
	apply_world_visuals()
	track_ready.emit()


func _setup_lighting_and_sky() -> void:
	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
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
	_world_env.environment = env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "SunLight"
	_sun_light.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	_sun_light.light_energy = 1.25
	_sun_light.shadow_bias = 0.06
	_sun_light.shadow_normal_bias = 1.5
	_apply_shadow_quality(SettingsManager.quality_level)
	add_child(_sun_light)

	var road_mesh := get_node_or_null("RoadMesh") as MeshInstance3D
	if road_mesh != null and road_mesh.material_override is StandardMaterial3D:
		_road_material = road_mesh.material_override as StandardMaterial3D

	if not SettingsManager.quality_changed.is_connected(_apply_shadow_quality):
		SettingsManager.quality_changed.connect(_apply_shadow_quality)


func _setup_rain_particles() -> void:
	_rain_particles = CPUParticles3D.new()
	_rain_particles.name = "RainParticles"
	_rain_particles.amount = 140 if SettingsManager.quality_level == GameConstants.QualityLevel.LOW else 280
	_rain_particles.lifetime = 0.9
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(26.0, 1.0, 26.0)
	_rain_particles.direction = Vector3(-0.08, -1.0, 0.0)
	_rain_particles.spread = 4.0
	_rain_particles.initial_velocity_min = 18.0
	_rain_particles.initial_velocity_max = 26.0
	_rain_particles.position = Vector3(0.0, 18.0, 0.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector2(0.03, 0.55) if false else Vector3(0.03, 0.55, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.75, 0.85, 0.98, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	_rain_particles.mesh = mesh
	_rain_particles.emitting = false
	add_child(_rain_particles)


func apply_world_visuals() -> void:
	var ws: WorldConditionState = GameManager.active_world
	if ws == null or _world_env == null or _sun_light == null:
		return

	var env: Environment = _world_env.environment
	var sky_mat: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
	var overcast: bool = ws.weather in [
		WorldConditionConfig.WeatherType.CLOUDY,
		WorldConditionConfig.WeatherType.LIGHT_RAIN,
		WorldConditionConfig.WeatherType.HEAVY_RAIN,
		WorldConditionConfig.WeatherType.POST_RAIN,
	]

	match ws.time_of_day:
		WorldConditionConfig.TimeOfDay.DAY:
			_sun_light.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
			_sun_light.light_color = Color(0.85, 0.89, 0.95) if overcast else Color(1.0, 0.98, 0.94)
			_sun_light.light_energy = 0.72 if overcast else 1.25
			env.ambient_light_energy = 0.55 if overcast else 0.75
			if sky_mat != null:
				sky_mat.sky_top_color = Color(0.32, 0.40, 0.50) if overcast else Color(0.22, 0.45, 0.78)
				sky_mat.sky_horizon_color = Color(0.55, 0.62, 0.70) if overcast else Color(0.68, 0.80, 0.92)
		WorldConditionConfig.TimeOfDay.SUNSET:
			_sun_light.rotation_degrees = Vector3(-14.0, 62.0, 0.0)
			_sun_light.light_color = Color(0.95, 0.56, 0.34)
			_sun_light.light_energy = 0.65 if overcast else 0.95
			env.ambient_light_energy = 0.48
			if sky_mat != null:
				sky_mat.sky_top_color = Color(0.18, 0.20, 0.38)
				sky_mat.sky_horizon_color = Color(0.88, 0.46, 0.25)
		WorldConditionConfig.TimeOfDay.NIGHT:
			_sun_light.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
			_sun_light.light_color = Color(0.45, 0.58, 0.85)
			_sun_light.light_energy = 0.28
			env.ambient_light_energy = 0.22
			if sky_mat != null:
				sky_mat.sky_top_color = Color(0.02, 0.04, 0.10)
				sky_mat.sky_horizon_color = Color(0.06, 0.10, 0.20)

	if _road_material != null:
		# Wet asphalt becomes noticeably glossier (lower roughness) and darker
		_road_material.roughness = lerpf(0.82, 0.22, ws.surface_wetness)
		_road_material.metallic = lerpf(0.0, 0.18, ws.surface_wetness)

	if _rain_particles != null:
		var show_rain: bool = (ws.rain_intensity > 0.05) and not SettingsManager.reduced_effects
		_rain_particles.emitting = show_rain
		if show_rain:
			var cam := get_viewport().get_camera_3d()
			if cam != null:
				_rain_particles.global_position = cam.global_position + Vector3(0.0, 14.0, 0.0)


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

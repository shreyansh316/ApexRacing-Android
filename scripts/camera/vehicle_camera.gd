class_name VehicleCamera
extends Camera3D

## Shared 4-perspective vehicle camera rig:
## Third-Person Chase (with collision avoidance), Hood, Cockpit, and Bumper.

@export var target_path: NodePath
@export var follow_distance: float = 6.2
@export var follow_height: float = 2.5
@export var look_ahead_distance: float = 4.5
@export var position_damping: float = 8.5
@export var rotation_damping: float = 10.0
@export var base_fov: float = 68.0
@export var max_fov: float = 82.0

var target_vehicle: RigidBody3D = null
var current_mode: int = GameConstants.CameraMode.THIRD_PERSON
var _initialized: bool = false


func _ready() -> void:
	current_mode = SettingsManager.camera_mode
	if not SettingsManager.camera_mode_changed.is_connected(_on_camera_mode_changed):
		SettingsManager.camera_mode_changed.connect(_on_camera_mode_changed)
	if not target_path.is_empty():
		var node: Node = get_node_or_null(target_path)
		if node is RigidBody3D:
			target_vehicle = node


func set_target(vehicle: RigidBody3D) -> void:
	target_vehicle = vehicle
	_initialized = false
	_apply_cockpit_visibility()


func set_camera_mode(mode: int) -> void:
	current_mode = clampi(mode, GameConstants.CameraMode.THIRD_PERSON, GameConstants.CameraMode.BUMPER)
	_initialized = false
	_apply_cockpit_visibility()


func _on_camera_mode_changed(mode: int) -> void:
	set_camera_mode(mode)


func snap_to_target() -> void:
	if target_vehicle == null:
		return
	var forward: Vector3 = target_vehicle.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.BACK
	forward = forward.normalized()
	global_position = target_vehicle.global_position - forward * follow_distance + Vector3.UP * follow_height
	look_at(target_vehicle.global_position + forward * look_ahead_distance + Vector3.UP * 0.9, Vector3.UP)
	_initialized = true


func _physics_process(delta: float) -> void:
	if target_vehicle == null:
		return

	if current_mode != GameConstants.CameraMode.THIRD_PERSON:
		_update_mounted_camera(delta)
		return

	if not _initialized:
		snap_to_target()
		return

	var forward: Vector3 = target_vehicle.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.BACK
	else:
		forward = forward.normalized()

	var speed_kmh: float = float(target_vehicle.call("get_speed_kmh")) if target_vehicle.has_method("get_speed_kmh") else 0.0
	var speed_t: float = clampf(speed_kmh / 195.0, 0.0, 1.0)

	var desired_pos: Vector3 = (
		target_vehicle.global_position
		- forward * (follow_distance + speed_t * 0.9)
		+ Vector3.UP * (follow_height + speed_t * 0.25)
	)

	# Camera collision avoidance against barriers/world
	var ray_from: Vector3 = target_vehicle.global_position + Vector3.UP * 1.1
	var space_state := get_world_3d().direct_space_state
	if space_state != null:
		var query := PhysicsRayQueryParameters3D.create(
			ray_from, desired_pos, GameConstants.LAYER_WORLD | GameConstants.LAYER_BARRIERS
		)
		var hit: Dictionary = space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit["position"]
			desired_pos = hit_pos + (ray_from - hit_pos).normalized() * 0.35

	global_position = global_position.lerp(desired_pos, 1.0 - exp(-position_damping * delta))

	var look_target: Vector3 = (
		target_vehicle.global_position
		+ forward * look_ahead_distance
		+ Vector3.UP * 0.9
	)
	var desired_xform: Transform3D = global_transform.looking_at(look_target, Vector3.UP)
	global_transform.basis = global_transform.basis.slerp(
		desired_xform.basis,
		1.0 - exp(-rotation_damping * delta)
	)

	fov = lerpf(fov, lerpf(base_fov, max_fov, speed_t), 1.0 - exp(-5.0 * delta))


func _update_mounted_camera(delta: float) -> void:
	var anchor_name: String = "CameraAnchors/HoodAnchor"
	var target_fov: float = 74.0
	match current_mode:
		GameConstants.CameraMode.HOOD:
			anchor_name = "CameraAnchors/HoodAnchor"
			target_fov = 74.0
		GameConstants.CameraMode.COCKPIT:
			anchor_name = "CameraAnchors/CockpitAnchor"
			target_fov = 76.0
		GameConstants.CameraMode.BUMPER:
			anchor_name = "CameraAnchors/BumperAnchor"
			target_fov = 78.0

	var anchor := target_vehicle.get_node_or_null(anchor_name) as Node3D
	if anchor != null:
		global_transform = anchor.global_transform
	else:
		var forward: Vector3 = target_vehicle.global_transform.basis.z.normalized()
		global_position = target_vehicle.global_position + Vector3.UP * 1.0 + forward * 0.8
		look_at(global_position + forward * 10.0, Vector3.UP)

	fov = lerpf(fov, target_fov, 1.0 - exp(-8.0 * delta))


func _apply_cockpit_visibility() -> void:
	if target_vehicle == null:
		return
	var hide_cabin: bool = (current_mode == GameConstants.CameraMode.COCKPIT)
	var visuals := target_vehicle.get_node_or_null("BodyVisuals")
	if visuals == null:
		return
	for part_name in ["Cabin", "Roof"]:
		var part := visuals.get_node_or_null(part_name) as Node3D
		if part != null:
			part.visible = not hide_cabin

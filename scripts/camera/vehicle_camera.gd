class_name VehicleCamera
extends Camera3D

## Smooth third-person chase camera with speed-based FOV and look-ahead.

@export var target_path: NodePath
@export var follow_distance: float = 6.2
@export var follow_height: float = 2.5
@export var look_ahead_distance: float = 4.5
@export var position_damping: float = 8.5
@export var rotation_damping: float = 10.0
@export var base_fov: float = 68.0
@export var max_fov: float = 82.0

var target_vehicle: VehicleController = null
var _initialized: bool = false


func _ready() -> void:
	if not target_path.is_empty():
		var node: Node = get_node_or_null(target_path)
		if node is VehicleController:
			target_vehicle = node


func set_target(vehicle: VehicleController) -> void:
	target_vehicle = vehicle
	_initialized = false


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

	if not _initialized:
		snap_to_target()
		return

	var forward: Vector3 = target_vehicle.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.BACK
	else:
		forward = forward.normalized()

	var speed_kmh: float = target_vehicle.get_speed_kmh()
	var speed_t: float = clampf(speed_kmh / 195.0, 0.0, 1.0)

	var desired_pos: Vector3 = (
		target_vehicle.global_position
		- forward * (follow_distance + speed_t * 0.9)
		+ Vector3.UP * (follow_height + speed_t * 0.25)
	)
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

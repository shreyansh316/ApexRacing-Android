class_name AIDriver
extends Node

## Autonomous AI racing driver controlling a VehicleController via waypoint navigation,
## corner-speed estimation, overtaking lane offsets, and stuck recovery.

@export var speed_skill: float = 0.92
@export var lane_offset: float = 0.0

var vehicle: VehicleController = null
var _waypoints: Array[Dictionary] = []
var _curve: Curve3D = null
var _total_length: float = 0.0
var _current_wp_idx: int = 0
var _all_vehicles: Array[VehicleController] = []

var _stuck_timer: float = 0.0
var _reverse_recovery_timer: float = 0.0
var _overtake_offset: float = 0.0


func setup(
	target_vehicle: VehicleController,
	waypoints: Array[Dictionary],
	curve: Curve3D,
	total_length: float,
	all_vehicles: Array[VehicleController],
	skill: float,
	preferred_lane: float
) -> void:
	vehicle = target_vehicle
	_waypoints = waypoints
	_curve = curve
	_total_length = total_length
	_all_vehicles = all_vehicles
	speed_skill = skill
	lane_offset = preferred_lane
	_current_wp_idx = _find_nearest_waypoint_idx(vehicle.global_position)


func _physics_process(delta: float) -> void:
	if vehicle == null or _waypoints.is_empty():
		return
	if not vehicle.controls_enabled:
		vehicle.set_control_inputs(0.0, 1.0, 0.0)
		return

	# Handle stuck recovery
	if _reverse_recovery_timer > 0.0:
		_reverse_recovery_timer -= delta
		vehicle.set_control_inputs(0.0, 1.0, -0.6)
		if _reverse_recovery_timer <= 0.0:
			_snap_back_to_track_if_still_stuck()
		return

	var speed_kmh: float = vehicle.get_speed_kmh()
	if speed_kmh < 4.0:
		_stuck_timer += delta
		if _stuck_timer > 2.2:
			_stuck_timer = 0.0
			_reverse_recovery_timer = 0.9
			return
	else:
		_stuck_timer = 0.0

	# Advance waypoint when within reach
	var wp_pos: Vector3 = _waypoints[_current_wp_idx]["position"]
	if vehicle.global_position.distance_to(wp_pos) < 14.0:
		_current_wp_idx = (_current_wp_idx + 1) % _waypoints.size()

	# Look-ahead waypoint for smooth steering
	var look_idx: int = (_current_wp_idx + 1) % _waypoints.size()
	var look_wp: Dictionary = _waypoints[look_idx]
	var target_pos: Vector3 = look_wp["position"]
	var tangent: Vector3 = look_wp["tangent"]
	var right: Vector3 = tangent.cross(Vector3.UP).normalized()

	# Basic overtaking: check if another car is directly ahead
	_update_overtake_offset(delta)
	target_pos += right * clampf(lane_offset + _overtake_offset, -4.2, 4.2)

	# Steering calculation (+Z is forward, +steer turns left)
	var to_target: Vector3 = target_pos - vehicle.global_position
	to_target.y = 0.0
	var fwd: Vector3 = vehicle.global_transform.basis.z
	fwd.y = 0.0
	if to_target.length_squared() > 0.01 and fwd.length_squared() > 0.01:
		to_target = to_target.normalized()
		fwd = fwd.normalized()
	else:
		to_target = Vector3.BACK
		fwd = Vector3.BACK

	var cross_y: float = fwd.cross(to_target).y
	var dot_val: float = clampf(fwd.dot(to_target), -1.0, 1.0)
	var angle: float = atan2(cross_y, dot_val)
	var steer: float = clampf(angle / 0.55, -1.0, 1.0)

	# Corner-speed estimation using current & upcoming waypoint
	var next_wp: Dictionary = _waypoints[(_current_wp_idx + 2) % _waypoints.size()]
	var corner_speed: float = minf(
		float(look_wp["target_speed_kmh"]),
		float(next_wp["target_speed_kmh"])
	) * speed_skill

	var throttle: float = 0.0
	var brake_val: float = 0.0
	if speed_kmh > corner_speed + 10.0:
		brake_val = clampf((speed_kmh - corner_speed) / 35.0, 0.25, 1.0)
	elif speed_kmh > corner_speed:
		throttle = 0.25
	else:
		throttle = 1.0 if absf(steer) < 0.65 else 0.72

	vehicle.set_control_inputs(throttle, brake_val, steer)


func _update_overtake_offset(delta: float) -> void:
	var desired_offset: float = 0.0
	var fwd: Vector3 = vehicle.global_transform.basis.z
	var right: Vector3 = vehicle.global_transform.basis.x

	for other in _all_vehicles:
		if other == vehicle or not is_instance_valid(other):
			continue
		var diff: Vector3 = other.global_position - vehicle.global_position
		var dist: float = diff.length()
		if dist < 22.0 and diff.dot(fwd) > 0.5:
			var lateral: float = diff.dot(right)
			if absf(lateral) < 3.5:
				desired_offset = -5.0 if lateral >= 0.0 else 5.0
				break

	_overtake_offset = move_toward(_overtake_offset, desired_offset, 12.0 * delta)


func _snap_back_to_track_if_still_stuck() -> void:
	if vehicle.get_speed_kmh() > 6.0 or _curve == null:
		return
	var offset: float = _curve.get_closest_offset(vehicle.global_position)
	var pos: Vector3 = _curve.sample_baked(offset, true)
	var pos_next: Vector3 = _curve.sample_baked(fposmod(offset + 2.0, _total_length), true)
	var fwd: Vector3 = (pos_next - pos)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = Vector3.UP.cross(fwd).normalized()
	vehicle.reset_vehicle(Transform3D(Basis(right, Vector3.UP, fwd), pos + Vector3(0, 0.45, 0)))
	_current_wp_idx = _find_nearest_waypoint_idx(pos)


func _find_nearest_waypoint_idx(pos: Vector3) -> int:
	var best_idx: int = 0
	var best_dist: float = INF
	for i in range(_waypoints.size()):
		var d: float = pos.distance_squared_to(_waypoints[i]["position"])
		if d < best_dist:
			best_dist = d
			best_idx = i
	return best_idx

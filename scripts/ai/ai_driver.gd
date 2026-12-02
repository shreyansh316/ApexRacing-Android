class_name AIDriver
extends Node

## Autonomous Racing AI Controller driving a RigidBody3D vehicle (SimVehicleController
## or legacy VehicleController) via waypoints, corner braking, OpponentAwareness,
## OvertakingPlanner, AIPersonalityProfile, and off-track recovery.

@export var personality: AIPersonalityProfile
@export var speed_skill: float = 0.94
@export var lane_offset: float = 0.0

var vehicle: RigidBody3D = null
var _waypoints: Array[Dictionary] = []
var _curve: Curve3D = null
var _total_length: float = 0.0
var _current_wp_idx: int = 0
var _all_vehicles: Array[RigidBody3D] = []

var _stuck_timer: float = 0.0
var _reverse_recovery_timer: float = 0.0
var _target_lane_offset: float = 0.0


func setup(
	target_vehicle: RigidBody3D,
	waypoints: Array[Dictionary],
	curve: Curve3D,
	total_length: float,
	all_vehicles: Array[RigidBody3D],
	skill: float,
	preferred_lane: float,
	profile: AIPersonalityProfile = null
) -> void:
	vehicle = target_vehicle
	_waypoints = waypoints
	_curve = curve
	_total_length = total_length
	_all_vehicles = all_vehicles
	speed_skill = skill
	lane_offset = preferred_lane
	_target_lane_offset = preferred_lane
	personality = profile if profile != null else load("res://resources/ai/consistent_profile.tres")
	_current_wp_idx = _find_nearest_waypoint_idx(vehicle.global_position)


func _physics_process(delta: float) -> void:
	if vehicle == null or _waypoints.is_empty():
		return
	if not bool(vehicle.get("controls_enabled")):
		vehicle.call("set_control_inputs", 0.0, 1.0, 0.0)
		return

	# Off-track / stuck recovery
	if _reverse_recovery_timer > 0.0:
		_reverse_recovery_timer -= delta
		vehicle.call("set_control_inputs", 0.0, 1.0, -0.6)
		if _reverse_recovery_timer <= 0.0:
			_snap_back_to_track_if_still_stuck()
		return

	var speed_kmh: float = float(vehicle.call("get_speed_kmh"))
	if speed_kmh < 4.0:
		_stuck_timer += delta
		if _stuck_timer > 2.2:
			_stuck_timer = 0.0
			_reverse_recovery_timer = 0.9
			return
	else:
		_stuck_timer = 0.0

	# Advance waypoint
	var wp_pos: Vector3 = _waypoints[_current_wp_idx]["position"]
	if vehicle.global_position.distance_to(wp_pos) < 14.0:
		_current_wp_idx = (_current_wp_idx + 1) % _waypoints.size()

	var look_idx: int = (_current_wp_idx + 1) % _waypoints.size()
	var look_wp: Dictionary = _waypoints[look_idx]
	var target_pos: Vector3 = look_wp["position"]
	var tangent: Vector3 = look_wp["tangent"]
	var right: Vector3 = Vector3.UP.cross(tangent).normalized()

	# Opponent awareness & personality-driven overtaking/defense
	var awareness: Dictionary = OpponentAwareness.scan(vehicle, _all_vehicles, personality.overtake_trigger_dist)
	var desired_lane: float = OvertakingPlanner.compute_lane_offset(lane_offset, awareness, personality)
	_target_lane_offset = move_toward(_target_lane_offset, desired_lane, 11.0 * delta)
	target_pos += right * _target_lane_offset

	# Steering calculation (+Z forward, +steer turns left)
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
	var steer: float = clampf(angle / 0.52, -1.0, 1.0)

	# Braking point & corner speed estimation modulated by personality + shared weather wetness
	var wetness: float = GameManager.active_world.surface_wetness if GameManager.active_world != null else 0.0
	var weather_corner_factor: float = 1.0 - wetness * 0.22
	var next_wp: Dictionary = _waypoints[(_current_wp_idx + 2) % _waypoints.size()]
	var corner_speed: float = minf(
		float(look_wp["target_speed_kmh"]),
		float(next_wp["target_speed_kmh"])
	) * speed_skill * personality.corner_speed_factor * weather_corner_factor

	# Collision avoidance braking if closing fast on a car directly ahead (extra margin in rain)
	var throttle: float = 0.0
	var brake_val: float = 0.0
	var safe_follow_dist: float = 7.5 + wetness * 4.5
	if awareness["ahead"] != null and float(awareness["ahead_dist"]) < safe_follow_dist and float(awareness["closing_speed"]) > 4.0:
		brake_val = 0.65
	elif speed_kmh > corner_speed + 10.0:
		brake_val = clampf((speed_kmh - corner_speed) / 35.0, 0.25, 1.0)
	elif speed_kmh > corner_speed:
		throttle = 0.28
	else:
		var corner_throttle: float = 0.72 - wetness * 0.14
		throttle = 1.0 if absf(steer) < 0.65 else maxf(0.45, corner_throttle)

	vehicle.call("set_control_inputs", throttle, brake_val, steer)


func _snap_back_to_track_if_still_stuck() -> void:
	if float(vehicle.call("get_speed_kmh")) > 6.0 or _curve == null:
		return
	var offset: float = _curve.get_closest_offset(vehicle.global_position)
	var pos: Vector3 = _curve.sample_baked(offset, true)
	var pos_next: Vector3 = _curve.sample_baked(fposmod(offset + 2.0, _total_length), true)
	var fwd: Vector3 = (pos_next - pos)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = Vector3.UP.cross(fwd).normalized()
	vehicle.call("reset_vehicle", Transform3D(Basis(right, Vector3.UP, fwd), pos + Vector3(0, 0.45, 0)))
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

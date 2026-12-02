class_name SimVehicleController
extends RigidBody3D

## Custom RigidBody3D raycast-based simulation vehicle controller.
## Preserves the VehicleController public interface while providing weight transfer,
## slip-angle tire forces, 5-speed powertrain, differential, ABS, TCS, and telemetry.

signal collided(impact_speed: float)

@export var sim_config: SimHandlingConfig
@export var is_player: bool = true
@export var car_color: Color = Color(0.88, 0.16, 0.20)
@export var racer_name: String = "Player"

var controls_enabled: bool = true

var _throttle_input: float = 0.0
var _brake_input: float = 0.0
var _steer_input: float = 0.0
var _steer_angle_rad: float = 0.0

var _speed_ms: float = 0.0
var _forward_speed_ms: float = 0.0
var _prev_velocity: Vector3 = Vector3.ZERO
var _taillight_mat: StandardMaterial3D = null
var _gear_label: String = "N"
var _rpm_norm: float = 0.0
var _is_braking: bool = false

var _powertrain := PowertrainModel.new()
var _assists := BrakeAndAssists.new()

@onready var wheel_fl: WheelSuspension = $WheelFL
@onready var wheel_fr: WheelSuspension = $WheelFR
@onready var wheel_rl: WheelSuspension = $WheelRL
@onready var wheel_rr: WheelSuspension = $WheelRR
@onready var body_visuals: Node3D = $BodyVisuals


func _ready() -> void:
	if sim_config == null:
		if is_player:
			sim_config = VehicleCatalog.load_config_for_id(SaveProfileManager.selected_vehicle_id)
		else:
			sim_config = load("res://resources/physics/apex_gt_sim_config.tres")

	var custom: Dictionary = {}
	if is_player:
		EconomyManager.apply_upgrades_to_config(sim_config, SaveProfileManager.selected_vehicle_id)
		custom = SaveProfileManager.get_vehicle_customization(SaveProfileManager.selected_vehicle_id)
		sim_config.spring_stiffness *= float(custom.get("suspension_mult", 1.0))
		sim_config.front_brake_bias = float(custom.get("brake_bias", sim_config.front_brake_bias))
		sim_config.differential_lock = float(custom.get("diff_lock", sim_config.differential_lock))

	mass = sim_config.mass_kg
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = sim_config.center_of_mass_offset
	linear_damp = 0.02
	angular_damp = 0.25
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

	var wheels: Array[WheelSuspension] = [wheel_fl, wheel_fr, wheel_rl, wheel_rr]
	for w in wheels:
		w.configure(sim_config)

	_build_visuals(wheels, custom)


func _build_visuals(wheels: Array[WheelSuspension], customization: Dictionary = {}) -> void:
	var dummy_vw: Array[VehicleWheel3D] = []
	var info: Dictionary = CarMeshBuilder.build_car_visuals(body_visuals, dummy_vw, car_color, customization)
	_taillight_mat = info.get("taillight_mat", null)

	for w in wheels:
		var pivot := Node3D.new()
		pivot.name = "WheelPivot"
		w.add_child(pivot)
		w.wheel_mesh_pivot = pivot
		CarMeshBuilder.build_wheel_mesh(pivot, sim_config.wheel_radius, customization)


func set_control_inputs(throttle: float, brake_val: float, steer: float) -> void:
	_throttle_input = clampf(throttle, 0.0, 1.0)
	_brake_input = clampf(brake_val, 0.0, 1.0)
	_steer_input = clampf(steer, -1.0, 1.0)


func set_car_color(new_color: Color) -> void:
	car_color = new_color


func _physics_process(delta: float) -> void:
	_speed_ms = linear_velocity.length()
	_forward_speed_ms = linear_velocity.dot(global_transform.basis.z)
	var speed_kmh: float = get_speed_kmh()

	if not controls_enabled:
		_throttle_input = 0.0
		_brake_input = 0.0
		_steer_input = 0.0
		_steer_angle_rad = 0.0
		_gear_label = "N"
		_rpm_norm = 0.05
		_is_braking = true
		# Hold stationary via suspension + wheel brake
		_step_all_wheels(0.0, 0.0, sim_config.max_brake_torque_nm, delta)
		if _taillight_mat != null:
			_taillight_mat.emission_energy_multiplier = 3.2
		_prev_velocity = linear_velocity
		return

	if is_player:
		_throttle_input = InputManager.get_throttle()
		_brake_input = InputManager.get_brake()
		_steer_input = InputManager.get_steer()

	# Speed-dependent steering geometry
	var speed_t: float = clampf(speed_kmh / maxf(sim_config.steer_falloff_speed_kmh, 1.0), 0.0, 1.0)
	var max_deg: float = lerpf(sim_config.max_steer_angle_deg, sim_config.min_steer_angle_deg, speed_t)
	var target_steer: float = deg_to_rad(max_deg) * _steer_input
	_steer_angle_rad = move_toward(_steer_angle_rad, target_steer, sim_config.steer_response_speed * delta)

	# TCS throttle modulation
	var driven_slip: float = maxf(wheel_rl.last_slip_ratio, wheel_rr.last_slip_ratio)
	var effective_throttle: float = _assists.modulate_throttle(_throttle_input, driven_slip, sim_config)

	var pt: Dictionary = _powertrain.update_and_compute_wheel_torques(
		effective_throttle, _brake_input, _forward_speed_ms, delta, sim_config
	)
	_gear_label = str(pt["gear_label"])
	_rpm_norm = float(pt["rpm_normalized"])
	_is_braking = _brake_input > 0.05 and _forward_speed_ms > 0.8

	_assists.abs_active = false
	_step_all_wheels(
		float(pt["front_axle_torque"]),
		float(pt["rear_axle_torque"]),
		-1.0, # compute per-wheel ABS brake torque
		delta
	)

	# Aerodynamic drag & downforce
	var speed_sq: float = _speed_ms * _speed_ms
	if _speed_ms > 0.1:
		apply_central_force(-linear_velocity.normalized() * (sim_config.aero_drag_coeff * speed_sq))
	apply_central_force(-global_transform.basis.y * (sim_config.aero_downforce_coeff * speed_sq))

	# Stability assist yaw damping
	var yaw_torque: float = _assists.compute_stability_yaw_torque(self, sim_config)
	if absf(yaw_torque) > 0.01:
		apply_torque(global_transform.basis.y * yaw_torque)

	if _taillight_mat != null:
		_taillight_mat.emission_energy_multiplier = 3.2 if _is_braking else 0.8

	_prev_velocity = linear_velocity


func _step_all_wheels(
	front_axle_torque: float,
	rear_axle_torque: float,
	override_brake_nm: float,
	delta: float
) -> void:
	var arb_front: float = (wheel_fl.current_compression - wheel_fr.current_compression) * sim_config.anti_roll_stiffness
	var arb_rear: float = (wheel_rl.current_compression - wheel_rr.current_compression) * sim_config.anti_roll_stiffness

	var f_brk_l: float = override_brake_nm if override_brake_nm >= 0.0 else _assists.compute_wheel_brake_torque(_brake_input, true, wheel_fl.last_slip_ratio, _forward_speed_ms, sim_config)
	var f_brk_r: float = override_brake_nm if override_brake_nm >= 0.0 else _assists.compute_wheel_brake_torque(_brake_input, true, wheel_fr.last_slip_ratio, _forward_speed_ms, sim_config)
	var r_brk_l: float = override_brake_nm if override_brake_nm >= 0.0 else _assists.compute_wheel_brake_torque(_brake_input, false, wheel_rl.last_slip_ratio, _forward_speed_ms, sim_config)
	var r_brk_r: float = override_brake_nm if override_brake_nm >= 0.0 else _assists.compute_wheel_brake_torque(_brake_input, false, wheel_rr.last_slip_ratio, _forward_speed_ms, sim_config)

	var front_split: Vector2 = _split_axle_torque(
		front_axle_torque, wheel_fl.last_slip_ratio, wheel_fr.last_slip_ratio, sim_config.differential_lock
	)
	var rear_split: Vector2 = _split_axle_torque(
		rear_axle_torque, wheel_rl.last_slip_ratio, wheel_rr.last_slip_ratio, sim_config.differential_lock
	)

	wheel_fl.step_suspension(self, arb_front, front_split.x, f_brk_l, _steer_angle_rad, delta, sim_config)
	wheel_fr.step_suspension(self, -arb_front, front_split.y, f_brk_r, _steer_angle_rad, delta, sim_config)
	wheel_rl.step_suspension(self, arb_rear, rear_split.x, r_brk_l, 0.0, delta, sim_config)
	wheel_rr.step_suspension(self, -arb_rear, rear_split.y, r_brk_r, 0.0, delta, sim_config)


static func _split_axle_torque(
	axle_torque: float,
	slip_l: float,
	slip_r: float,
	diff_lock: float
) -> Vector2:
	if absf(axle_torque) < 0.01 or diff_lock <= 0.01:
		return Vector2(axle_torque * 0.5, axle_torque * 0.5)
	var slip_diff: float = clampf(slip_r - slip_l, -1.0, 1.0)
	var bias: float = clampf(0.5 + slip_diff * 0.35 * diff_lock, 0.15, 0.85)
	return Vector2(axle_torque * bias, axle_torque * (1.0 - bias))


func get_speed_ms() -> float:
	return _speed_ms


func get_speed_kmh() -> float:
	return _speed_ms * 3.6


func get_forward_speed_ms() -> float:
	return _forward_speed_ms


func get_current_gear() -> String:
	return _gear_label


func get_rpm_normalized() -> float:
	return _rpm_norm


func is_braking() -> bool:
	return _is_braking


func get_lateral_slip_ratio() -> float:
	return clampf(maxf(wheel_rl.last_slip_angle_rad, wheel_rr.last_slip_angle_rad) / 0.45, 0.0, 1.0)


func get_telemetry() -> Dictionary:
	return {
		"speed_kmh": get_speed_kmh(),
		"rpm": _powertrain.current_rpm,
		"gear": _gear_label,
		"abs_active": _assists.abs_active,
		"tcs_active": _assists.tcs_active,
		"fl_load_n": wheel_fl.last_normal_load_n,
		"fr_load_n": wheel_fr.last_normal_load_n,
		"rl_load_n": wheel_rl.last_normal_load_n,
		"rr_load_n": wheel_rr.last_normal_load_n,
		"surface": wheel_rl.last_surface_type,
	}


func reset_vehicle(spawn_transform: Transform3D) -> void:
	global_transform = spawn_transform.orthonormalized()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_velocity = Vector3.ZERO
	_steer_angle_rad = 0.0
	_powertrain.reset()


func _on_body_entered(_body: Node) -> void:
	var delta_v: float = (_prev_velocity - linear_velocity).length()
	if delta_v > 2.5:
		collided.emit(delta_v)

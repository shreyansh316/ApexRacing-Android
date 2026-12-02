class_name PowertrainModel
extends RefCounted

## Models engine torque curve, RPM, 5-speed transmission + reverse, engine braking,
## and differential torque distribution.

var current_gear_index: int = 0 # 0 = N, 1..5 = Forward, -1 = R
var current_rpm: float = 950.0
var _shift_cooldown: float = 0.0


func reset() -> void:
	current_gear_index = 0
	current_rpm = 950.0
	_shift_cooldown = 0.0


func update_and_compute_wheel_torques(
	throttle: float,
	brake_input: float,
	forward_speed_ms: float,
	delta: float,
	config: SimHandlingConfig
) -> Dictionary:
	_shift_cooldown = maxf(_shift_cooldown - delta, 0.0)

	# Reverse engagement when stopped or moving backward and pressing brake/reverse
	if brake_input > 0.1 and forward_speed_ms <= 1.2 and throttle < 0.05:
		current_gear_index = -1
	elif throttle > 0.05 and current_gear_index <= 0:
		current_gear_index = 1
	elif absf(forward_speed_ms) < 0.6 and throttle < 0.05 and brake_input < 0.05:
		current_gear_index = 0

	# Compute wheel angular velocity
	var wheel_omega: float = forward_speed_ms / maxf(config.wheel_radius, 0.1)
	var gear_ratio: float = _get_active_ratio(config)

	# Automatic shifting with hysteresis
	if current_gear_index >= 1 and _shift_cooldown <= 0.0:
		var est_rpm: float = absf(wheel_omega) * gear_ratio * config.final_drive_ratio * 60.0 / TAU
		if est_rpm > config.redline_rpm * 0.90 and current_gear_index < config.gear_ratios.size():
			current_gear_index += 1
			_shift_cooldown = 0.25
		elif est_rpm < config.redline_rpm * 0.36 and current_gear_index > 1:
			current_gear_index -= 1
			_shift_cooldown = 0.25

	gear_ratio = _get_active_ratio(config)
	var raw_rpm: float = absf(wheel_omega) * gear_ratio * config.final_drive_ratio * 60.0 / TAU
	var at_rev_limiter: bool = raw_rpm >= config.redline_rpm
	current_rpm = clampf(
		maxf(raw_rpm, config.idle_rpm + throttle * 1600.0),
		config.idle_rpm,
		config.redline_rpm
	)

	var rpm_norm: float = clampf(
		(current_rpm - config.idle_rpm) / maxf(config.redline_rpm - config.idle_rpm, 1.0),
		0.0,
		1.0
	)
	# Realistic bell-shaped torque curve (strong mid-range, slight taper at redline)
	var torque_curve: float = 0.65 + 0.35 * sin(rpm_norm * PI * 0.85)
	var engine_torque: float = 0.0

	if not at_rev_limiter:
		if current_gear_index == -1:
			var rev_input: float = brake_input if forward_speed_ms <= 1.2 else 0.0
			engine_torque = -rev_input * config.peak_engine_torque_nm * 0.72 * torque_curve
		elif current_gear_index >= 1:
			if throttle > 0.05:
				engine_torque = throttle * config.peak_engine_torque_nm * torque_curve
			elif forward_speed_ms > 2.0:
				engine_torque = -config.engine_braking_torque
	elif current_gear_index >= 1 and forward_speed_ms > 2.0:
		engine_torque = -config.engine_braking_torque

	var total_wheel_torque: float = engine_torque * gear_ratio * config.final_drive_ratio

	# Differential / drivetrain split
	var front_torque: float = 0.0
	var rear_torque: float = 0.0
	match config.drivetrain:
		SimHandlingConfig.DrivetrainType.RWD:
			rear_torque = total_wheel_torque
		SimHandlingConfig.DrivetrainType.FWD:
			front_torque = total_wheel_torque
		SimHandlingConfig.DrivetrainType.AWD:
			front_torque = total_wheel_torque * config.awd_front_split
			rear_torque = total_wheel_torque * (1.0 - config.awd_front_split)

	return {
		"front_axle_torque": front_torque,
		"rear_axle_torque": rear_torque,
		"rpm_normalized": rpm_norm,
		"gear_label": get_gear_label(),
	}


func get_gear_label() -> String:
	if current_gear_index == -1:
		return "R"
	if current_gear_index == 0:
		return "N"
	return str(current_gear_index)


func _get_active_ratio(config: SimHandlingConfig) -> float:
	if current_gear_index == -1:
		return config.reverse_ratio
	if current_gear_index >= 1 and current_gear_index <= config.gear_ratios.size():
		return config.gear_ratios[current_gear_index - 1]
	return 0.0

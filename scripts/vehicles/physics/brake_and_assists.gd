class_name BrakeAndAssists
extends RefCounted

## Computes ABS brake modulation, TCS throttle modulation, and yaw stability assist.

var abs_active: bool = false
var tcs_active: bool = false


func modulate_throttle(
	throttle: float,
	max_driven_slip: float,
	config: SimHandlingConfig
) -> float:
	tcs_active = false
	if not config.tcs_enabled or throttle <= 0.05:
		return throttle
	if max_driven_slip > config.tcs_slip_threshold:
		tcs_active = true
		var excess: float = clampf((max_driven_slip - config.tcs_slip_threshold) / 0.5, 0.0, 0.75)
		return throttle * (1.0 - excess)
	return throttle


func compute_wheel_brake_torque(
	brake_input: float,
	is_front: bool,
	wheel_slip: float,
	forward_speed_ms: float,
	config: SimHandlingConfig
) -> float:
	if brake_input <= 0.05 or forward_speed_ms <= 0.8:
		return 0.0

	var bias: float = config.front_brake_bias if is_front else (1.0 - config.front_brake_bias)
	var torque: float = brake_input * config.max_brake_torque_nm * bias * 0.5

	if config.abs_enabled and wheel_slip > config.abs_slip_threshold:
		abs_active = true
		torque *= 0.48
	return torque


func compute_stability_yaw_torque(
	body: RigidBody3D,
	config: SimHandlingConfig
) -> float:
	if not config.stability_assist_enabled:
		return 0.0
	var speed: float = body.linear_velocity.length()
	if speed < 6.0:
		return 0.0
	# Dampen excessive yaw spin relative to body mass
	return -body.angular_velocity.y * config.stability_assist_strength * config.mass_kg * 1.8

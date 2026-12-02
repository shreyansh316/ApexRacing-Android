class_name BrakeSystem
extends Node

## Computes braking force when decelerating from forward motion or holding stationary.

var is_braking: bool = false


func compute_brake_force(
	throttle: float,
	brake_input: float,
	forward_speed_ms: float,
	config: VehicleHandlingConfig
) -> float:
	is_braking = false

	if brake_input > 0.05 and forward_speed_ms > 1.5:
		is_braking = true
		return brake_input * config.max_brake_force

	# Gentle rolling drag when coasting
	if throttle <= 0.05 and brake_input <= 0.05:
		return config.coast_drag_force

	return 0.0

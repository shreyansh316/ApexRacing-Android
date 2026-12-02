class_name SteeringSystem
extends Node

## Computes speed-dependent steering angle with smooth response.

var current_steer_rad: float = 0.0


func compute_steering(
	steer_input: float,
	speed_kmh: float,
	delta: float,
	config: VehicleHandlingConfig
) -> float:
	var speed_t: float = clampf(speed_kmh / maxf(config.steer_speed_falloff_kmh, 1.0), 0.0, 1.0)
	var max_deg: float = lerpf(config.max_steer_angle_deg, config.min_steer_angle_deg, speed_t)
	var target_rad: float = deg_to_rad(max_deg) * clampf(steer_input, -1.0, 1.0)
	current_steer_rad = move_toward(current_steer_rad, target_rad, config.steer_response_speed * delta)
	return current_steer_rad

class_name TireModel
extends RefCounted

## Computes physically bounded longitudinal and lateral tire forces using
## slip ratio, slip angle, vertical load, surface grip, and friction-circle clamping.


static func compute_forces(
	normal_load_n: float,
	drive_force_n: float,
	brake_force_n: float,
	local_vel_fwd: float,
	local_vel_lat: float,
	surface_grip: float,
	config: SimHandlingConfig
) -> Dictionary:
	if normal_load_n <= 1.0:
		return {
			"fx": 0.0,
			"fy": 0.0,
			"slip_ratio": 0.0,
			"slip_angle_rad": 0.0,
		}

	var max_grip_n: float = normal_load_n * config.peak_tire_grip * surface_grip
	var speed_ref: float = maxf(absf(local_vel_fwd), 1.5)

	# Longitudinal force from drive minus braking (opposing motion)
	var net_long_req: float = drive_force_n
	if brake_force_n > 0.0:
		if absf(local_vel_fwd) > 0.2:
			net_long_req -= signf(local_vel_fwd) * brake_force_n
		else:
			net_long_req = 0.0

	# Excess slip ratio beyond 85% of available grip (triggers ABS/TCS near tire limit)
	var excess_force: float = maxf(0.0, absf(net_long_req) - max_grip_n * 0.85)
	var slip_ratio: float = clampf(excess_force / maxf(max_grip_n, 1.0), 0.0, 1.5)
	var fx_raw: float = clampf(net_long_req, -max_grip_n, max_grip_n)

	# Lateral force from slip angle with smooth saturation
	var slip_angle: float = atan2(-local_vel_lat, speed_ref)
	var lat_norm: float = tanh(slip_angle * config.lateral_stiffness * 0.25)
	var fy_raw: float = lat_norm * max_grip_n

	# Combined friction-circle clamping (braking/accel reduces available cornering grip)
	var combined_mag: float = sqrt(fx_raw * fx_raw + fy_raw * fy_raw)
	if combined_mag > max_grip_n and combined_mag > 0.001:
		var scale: float = max_grip_n / combined_mag
		fx_raw *= scale
		fy_raw *= scale

	return {
		"fx": fx_raw,
		"fy": fy_raw,
		"slip_ratio": absf(slip_ratio),
		"slip_angle_rad": absf(slip_angle),
	}

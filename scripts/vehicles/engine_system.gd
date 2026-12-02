class_name EngineSystem
extends Node

## Computes engine drive force, simulated gear/RPM, and reverse state.

var current_rpm_normalized: float = 0.15
var current_gear: String = "N"


func compute_engine_force(
	throttle: float,
	brake_input: float,
	forward_speed_ms: float,
	speed_kmh: float,
	config: VehicleHandlingConfig
) -> float:
	var force: float = 0.0

	if throttle > 0.05:
		if speed_kmh < config.max_speed_kmh:
			# Smooth torque curve: strong launch, gradual taper near top speed
			var speed_ratio: float = clampf(speed_kmh / config.max_speed_kmh, 0.0, 1.0)
			var torque_mult: float = lerp(1.0, 0.32, speed_ratio * speed_ratio)
			force = throttle * config.max_engine_force * torque_mult
	elif brake_input > 0.05 and forward_speed_ms <= 1.5:
		# Reverse when nearly stopped or moving backward
		if absf(speed_kmh) < config.max_reverse_kmh:
			force = -brake_input * config.reverse_force

	_update_gear_and_rpm(throttle, forward_speed_ms, speed_kmh, config)
	return force


func _update_gear_and_rpm(
	throttle: float,
	forward_speed_ms: float,
	speed_kmh: float,
	config: VehicleHandlingConfig
) -> void:
	if forward_speed_ms < -0.8:
		current_gear = "R"
		current_rpm_normalized = clampf(absf(speed_kmh) / config.max_reverse_kmh, 0.2, 0.95)
		return

	if speed_kmh < 2.0 and throttle < 0.05:
		current_gear = "N"
		current_rpm_normalized = 0.15
		return

	# 5-speed simulated gearbox
	var gear_thresholds: Array[float] = [38.0, 75.0, 115.0, 155.0, config.max_speed_kmh]
	var gear_idx: int = 1
	var prev_thresh: float = 0.0
	for i in range(gear_thresholds.size()):
		if speed_kmh <= gear_thresholds[i] or i == gear_thresholds.size() - 1:
			gear_idx = i + 1
			var span: float = maxf(gear_thresholds[i] - prev_thresh, 1.0)
			var in_gear: float = clampf((speed_kmh - prev_thresh) / span, 0.0, 1.0)
			current_rpm_normalized = clampf(0.25 + in_gear * 0.7 + throttle * 0.08, 0.18, 1.0)
			break
		prev_thresh = gear_thresholds[i]

	current_gear = str(gear_idx)

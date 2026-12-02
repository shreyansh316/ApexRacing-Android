class_name SuspensionSystem
extends Node

## Configures VehicleWheel3D suspension parameters and applies aerodynamic downforce.


func configure_wheels(wheels: Array[VehicleWheel3D], config: VehicleHandlingConfig) -> void:
	for wheel in wheels:
		if wheel == null:
			continue
		wheel.wheel_radius = config.wheel_radius
		wheel.wheel_rest_length = config.wheel_rest_length
		wheel.suspension_travel = config.suspension_travel
		wheel.suspension_stiffness = config.suspension_stiffness
		wheel.suspension_max_force = config.suspension_max_force
		wheel.damping_compression = config.damping_compression
		wheel.damping_relaxation = config.damping_relaxation
		if wheel.use_as_steering:
			wheel.wheel_friction_slip = config.front_friction_slip
		else:
			wheel.wheel_friction_slip = config.rear_friction_slip


func apply_stability_forces(body: VehicleBody3D, speed_ms: float, config: VehicleHandlingConfig) -> void:
	# Aerodynamic downforce keeps the car planted at high speed
	var downforce: float = config.downforce_factor * absf(speed_ms)
	body.apply_central_force(-body.global_transform.basis.y * downforce)

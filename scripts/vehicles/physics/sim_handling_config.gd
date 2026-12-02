class_name SimHandlingConfig
extends Resource

## Simulation-oriented vehicle handling configuration for RigidBody3D raycast physics.

enum DrivetrainType {
	RWD = 0,
	AWD = 1,
	FWD = 2,
}

@export_group("Chassis & Mass")
@export var mass_kg: float = 1280.0
@export var center_of_mass_offset: Vector3 = Vector3(0.0, -0.28, 0.05)
@export var aero_downforce_coeff: float = 1.4
@export var aero_drag_coeff: float = 0.34

@export_group("Suspension")
@export var wheel_radius: float = 0.34
@export var suspension_rest_length: float = 0.36
@export var suspension_travel: float = 0.18
@export var spring_stiffness: float = 34000.0
@export var damper_compression: float = 3200.0
@export var damper_rebound: float = 3800.0
@export var anti_roll_stiffness: float = 7500.0

@export_group("Tires & Surface Grip")
@export var peak_tire_grip: float = 1.35
@export var lateral_stiffness: float = 11.5
@export var longitudinal_stiffness: float = 14.0
@export var asphalt_grip: float = 1.0
@export var curb_grip: float = 0.88
@export var grass_grip: float = 0.58
@export var gravel_grip: float = 0.64
@export var wet_grip: float = 0.74

@export_group("Steering")
@export var max_steer_angle_deg: float = 32.0
@export var min_steer_angle_deg: float = 11.0
@export var steer_falloff_speed_kmh: float = 165.0
@export var steer_response_speed: float = 8.0

@export_group("Powertrain & Differential")
@export var drivetrain: DrivetrainType = DrivetrainType.AWD
@export var awd_front_split: float = 0.35
@export var differential_lock: float = 0.45
@export var peak_engine_torque_nm: float = 440.0
@export var idle_rpm: float = 950.0
@export var redline_rpm: float = 7400.0
@export var final_drive_ratio: float = 3.75
@export var gear_ratios: PackedFloat32Array = PackedFloat32Array([3.20, 2.15, 1.55, 1.18, 0.94])
@export var reverse_ratio: float = 3.10
@export var engine_braking_torque: float = 75.0

@export_group("Braking & Electronic Assists")
@export var max_brake_torque_nm: float = 3600.0
@export var front_brake_bias: float = 0.62
@export var abs_enabled: bool = true
@export var abs_slip_threshold: float = 0.18
@export var tcs_enabled: bool = true
@export var tcs_slip_threshold: float = 0.22
@export var stability_assist_enabled: bool = true
@export var stability_assist_strength: float = 0.35

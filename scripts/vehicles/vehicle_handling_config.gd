class_name VehicleHandlingConfig
extends Resource

## Reusable vehicle handling and physics configuration resource.

@export_group("Engine & Speed")
@export var max_engine_force: float = 3800.0
@export var max_speed_kmh: float = 195.0
@export var reverse_force: float = 2200.0
@export var max_reverse_kmh: float = 55.0
@export var downforce_factor: float = 18.0

@export_group("Steering")
@export var max_steer_angle_deg: float = 30.0
@export var min_steer_angle_deg: float = 10.0
@export var steer_speed_falloff_kmh: float = 150.0
@export var steer_response_speed: float = 7.5

@export_group("Braking")
@export var max_brake_force: float = 95.0
@export var coast_drag_force: float = 6.0

@export_group("Suspension")
@export var suspension_travel: float = 0.24
@export var suspension_stiffness: float = 48.0
@export var suspension_max_force: float = 9500.0
@export var damping_compression: float = 0.85
@export var damping_relaxation: float = 0.90
@export var front_friction_slip: float = 3.4
@export var rear_friction_slip: float = 3.1
@export var wheel_radius: float = 0.34
@export var wheel_rest_length: float = 0.18

class_name VehicleController
extends VehicleBody3D

## Modular VehicleBody3D controller supporting both player input and AI input.

signal collided(impact_speed: float)

@export var handling_config: VehicleHandlingConfig
@export var is_player: bool = true
@export var car_color: Color = Color(0.88, 0.16, 0.20)
@export var racer_name: String = "Player"

var controls_enabled: bool = true

var _throttle_input: float = 0.0
var _brake_input: float = 0.0
var _steer_input: float = 0.0

var _speed_ms: float = 0.0
var _forward_speed_ms: float = 0.0
var _prev_velocity: Vector3 = Vector3.ZERO
var _taillight_mat: StandardMaterial3D = null

@onready var engine_system: EngineSystem = $EngineSystem
@onready var steering_system: SteeringSystem = $SteeringSystem
@onready var brake_system: BrakeSystem = $BrakeSystem
@onready var suspension_system: SuspensionSystem = $SuspensionSystem
@onready var body_visuals: Node3D = $BodyVisuals
@onready var wheel_fl: VehicleWheel3D = $WheelFL
@onready var wheel_fr: VehicleWheel3D = $WheelFR
@onready var wheel_rl: VehicleWheel3D = $WheelRL
@onready var wheel_rr: VehicleWheel3D = $WheelRR


func _ready() -> void:
	if handling_config == null:
		handling_config = load("res://resources/vehicles/apex_gt_handling.tres")

	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.32, 0.0)
	mass = 1200.0
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

	var wheels: Array[VehicleWheel3D] = [wheel_fl, wheel_fr, wheel_rl, wheel_rr]
	suspension_system.configure_wheels(wheels, handling_config)

	var visuals_info: Dictionary = CarMeshBuilder.build_car_visuals(body_visuals, wheels, car_color)
	_taillight_mat = visuals_info.get("taillight_mat", null)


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
		engine_force = 0.0
		brake = handling_config.max_brake_force
		steering = 0.0
		engine_system.current_gear = "N"
		engine_system.current_rpm_normalized = 0.15
		if _taillight_mat != null:
			_taillight_mat.emission_energy_multiplier = 3.2
		_prev_velocity = linear_velocity
		return

	if is_player:
		_throttle_input = InputManager.get_throttle()
		_brake_input = InputManager.get_brake()
		_steer_input = InputManager.get_steer()

	engine_force = engine_system.compute_engine_force(
		_throttle_input, _brake_input, _forward_speed_ms, speed_kmh, handling_config
	)
	steering = steering_system.compute_steering(_steer_input, speed_kmh, delta, handling_config)
	brake = brake_system.compute_brake_force(
		_throttle_input, _brake_input, _forward_speed_ms, handling_config
	)

	suspension_system.apply_stability_forces(self, _forward_speed_ms, handling_config)

	if _taillight_mat != null:
		_taillight_mat.emission_energy_multiplier = 3.2 if brake_system.is_braking else 0.8

	_prev_velocity = linear_velocity


func get_speed_ms() -> float:
	return _speed_ms


func get_speed_kmh() -> float:
	return _speed_ms * 3.6


func get_forward_speed_ms() -> float:
	return _forward_speed_ms


func get_current_gear() -> String:
	return engine_system.current_gear


func get_rpm_normalized() -> float:
	return engine_system.current_rpm_normalized


func is_braking() -> bool:
	return brake_system.is_braking


func get_lateral_slip_ratio() -> float:
	if _speed_ms < 2.0:
		return 0.0
	var lateral_speed: float = absf(linear_velocity.dot(global_transform.basis.x))
	return clampf(lateral_speed / maxf(_speed_ms, 1.0), 0.0, 1.0)


func reset_vehicle(spawn_transform: Transform3D) -> void:
	global_transform = spawn_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 0.0
	steering = 0.0
	_prev_velocity = Vector3.ZERO


func _on_body_entered(_body: Node) -> void:
	var delta_v: float = (_prev_velocity - linear_velocity).length()
	if delta_v > 2.5:
		collided.emit(delta_v)

class_name WheelSuspension
extends RayCast3D

## Independent raycast-based wheel suspension, contact detection, surface grip,
## and wheel mesh orientation/spin.

@export var is_front: bool = true
@export var is_left: bool = true

var wheel_mesh_pivot: Node3D = null
var current_compression: float = 0.0
var prev_compression: float = 0.0
var last_normal_load_n: float = 0.0
var last_surface_type: StringName = &"asphalt"
var last_slip_ratio: float = 0.0
var last_slip_angle_rad: float = 0.0
var wheel_spin_rad: float = 0.0


func configure(config: SimHandlingConfig) -> void:
	target_position = Vector3(0.0, -(config.suspension_rest_length + config.wheel_radius), 0.0)
	enabled = true
	collision_mask = GameConstants.LAYER_WORLD | GameConstants.LAYER_BARRIERS


func step_suspension(
	body: RigidBody3D,
	anti_roll_force_n: float,
	drive_torque_nm: float,
	brake_torque_nm: float,
	steer_angle_rad: float,
	delta: float,
	config: SimHandlingConfig
) -> void:
	force_raycast_update()

	if wheel_mesh_pivot != null:
		wheel_mesh_pivot.rotation.y = steer_angle_rad if is_front else 0.0

	if not is_colliding():
		prev_compression = current_compression
		current_compression = 0.0
		last_normal_load_n = 0.0
		last_slip_ratio = 0.0
		last_slip_angle_rad = 0.0
		if wheel_mesh_pivot != null:
			wheel_mesh_pivot.position.y = -config.suspension_rest_length
		return

	var hit_point: Vector3 = get_collision_point()
	var distance: float = global_position.distance_to(hit_point)
	var spring_len: float = clampf(
		distance - config.wheel_radius,
		config.suspension_rest_length - config.suspension_travel,
		config.suspension_rest_length
	)
	prev_compression = current_compression
	current_compression = clampf(config.suspension_rest_length - spring_len, 0.0, config.suspension_travel)

	var spring_vel: float = (current_compression - prev_compression) / maxf(delta, 0.001)
	var damper_coeff: float = config.damper_compression if spring_vel >= 0.0 else config.damper_rebound
	var spring_force_n: float = (
		current_compression * config.spring_stiffness
		+ spring_vel * damper_coeff
		+ anti_roll_force_n
	)
	spring_force_n = maxf(spring_force_n, 0.0)
	last_normal_load_n = spring_force_n

	var contact_offset: Vector3 = hit_point - body.global_position
	var up_dir: Vector3 = global_transform.basis.y
	body.apply_force(up_dir * spring_force_n, contact_offset)

	# Wheel basis rotated by steering angle
	var wheel_basis: Basis = body.global_transform.basis
	if is_front and absf(steer_angle_rad) > 0.0001:
		wheel_basis = wheel_basis.rotated(up_dir, steer_angle_rad)

	var wheel_fwd: Vector3 = wheel_basis.z
	var wheel_right: Vector3 = wheel_basis.x
	var point_vel: Vector3 = body.linear_velocity + body.angular_velocity.cross(contact_offset)
	var vel_fwd: float = point_vel.dot(wheel_fwd)
	var vel_lat: float = point_vel.dot(wheel_right)

	var surface_grip: float = _detect_surface_grip(config)
	var drive_force_n: float = drive_torque_nm / maxf(config.wheel_radius, 0.1)
	var brake_force_n: float = brake_torque_nm / maxf(config.wheel_radius, 0.1)

	var tire: Dictionary = TireModel.compute_forces(
		spring_force_n, drive_force_n, brake_force_n, vel_fwd, vel_lat, surface_grip, config
	)
	last_slip_ratio = float(tire["slip_ratio"])
	last_slip_angle_rad = float(tire["slip_angle_rad"])

	var total_planar_force: Vector3 = wheel_fwd * float(tire["fx"]) + wheel_right * float(tire["fy"])
	body.apply_force(total_planar_force, contact_offset)

	if wheel_mesh_pivot != null:
		wheel_mesh_pivot.position.y = -spring_len
		wheel_spin_rad += (vel_fwd / maxf(config.wheel_radius, 0.1)) * delta
		for child in wheel_mesh_pivot.get_children():
			if child is Node3D:
				(child as Node3D).rotation.x = wheel_spin_rad


func _detect_surface_grip(config: SimHandlingConfig) -> float:
	var base_grip: float = config.asphalt_grip
	var collider := get_collider()
	if collider != null and collider.has_meta("surface_type"):
		last_surface_type = collider.get_meta("surface_type")
		match last_surface_type:
			&"curb": base_grip = config.curb_grip
			&"grass": base_grip = config.grass_grip
			&"gravel": base_grip = config.gravel_grip
			&"wet": base_grip = config.wet_grip
			_: base_grip = config.asphalt_grip
	else:
		last_surface_type = &"asphalt"
	return base_grip * GameManager.get_track_grip_multiplier(last_surface_type)

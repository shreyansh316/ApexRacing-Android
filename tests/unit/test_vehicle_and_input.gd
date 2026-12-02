extends RefCounted

## Tests:
## 1. Vehicle acceleration
## 2. Vehicle braking
## 3. Steering
## 4. Reverse
## 5. Camera tracking
## 6. Collision behavior
## 17. Mobile control input


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	# 17. Mobile control input
	InputManager.clear_touch_inputs()
	InputManager.set_touch_accelerate(true)
	var t_val: float = InputManager.get_throttle()
	InputManager.set_touch_accelerate(false)
	InputManager.set_touch_brake(true)
	var b_val: float = InputManager.get_brake()
	InputManager.set_touch_brake(false)
	InputManager.set_touch_steer_left(true)
	var s_raw: float = InputManager.get_raw_steer()
	InputManager.clear_touch_inputs()
	results.append({
		"name": "Mobile control input (throttle/brake/steer)",
		"passed": is_equal_approx(t_val, 1.0) and is_equal_approx(b_val, 1.0) and is_equal_approx(s_raw, 1.0),
		"detail": "throttle=%.1f brake=%.1f steer=%.1f" % [t_val, b_val, s_raw],
	})

	# Create temporary test arena with flat ground + wall + car + camera
	var arena := Node3D.new()
	tree.root.add_child(arena)

	var ground := StaticBody3D.new()
	ground.collision_layer = GameConstants.LAYER_WORLD
	var g_col := CollisionShape3D.new()
	var g_box := BoxShape3D.new()
	g_box.size = Vector3(200.0, 1.0, 400.0)
	g_col.shape = g_box
	g_col.position = Vector3(0.0, -0.5, 0.0)
	ground.add_child(g_col)
	arena.add_child(ground)

	var car_scene: PackedScene = load("res://scenes/vehicles/player_car.tscn")
	var car: VehicleController = car_scene.instantiate() as VehicleController
	car.is_player = false # allow direct set_control_inputs
	car.controls_enabled = true
	arena.add_child(car)
	car.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)))

	var cam := VehicleCamera.new()
	arena.add_child(cam)
	cam.set_target(car)
	cam.snap_to_target()
	var cam_start_pos: Vector3 = cam.global_position

	# 1. Vehicle acceleration
	car.set_control_inputs(1.0, 0.0, 0.0)
	for _i in range(90): # 1.5s of physics
		await tree.physics_frame
	var accel_speed: float = car.get_speed_kmh()
	var fwd_speed: float = car.get_forward_speed_ms()
	results.append({
		"name": "Vehicle acceleration",
		"passed": accel_speed > 25.0 and fwd_speed > 6.0,
		"detail": "speed=%.1f km/h (fwd=%.1f m/s)" % [accel_speed, fwd_speed],
	})

	# 5. Camera tracking
	var cam_moved: float = cam.global_position.distance_to(cam_start_pos)
	results.append({
		"name": "Camera tracking",
		"passed": cam_moved > 3.0 and cam.global_position.distance_to(car.global_position) < 15.0,
		"detail": "cam_moved=%.2fm dist_to_car=%.2fm" % [cam_moved, cam.global_position.distance_to(car.global_position)],
	})

	# 3. Steering
	var heading_before: Vector3 = car.global_transform.basis.z
	car.set_control_inputs(0.8, 0.0, 1.0)
	for _i in range(45):
		await tree.physics_frame
	var heading_after: Vector3 = car.global_transform.basis.z
	var yaw_change: float = heading_before.angle_to(heading_after)
	results.append({
		"name": "Vehicle steering",
		"passed": yaw_change > 0.15,
		"detail": "yaw_change=%.3f rad" % yaw_change,
	})

	# 2. Vehicle braking
	var speed_before_brake: float = car.get_speed_kmh()
	car.set_control_inputs(0.0, 1.0, 0.0)
	for _i in range(60):
		await tree.physics_frame
	var speed_after_brake: float = car.get_speed_kmh()
	results.append({
		"name": "Vehicle braking",
		"passed": speed_after_brake < speed_before_brake - 10.0,
		"detail": "before=%.1f km/h after=%.1f km/h" % [speed_before_brake, speed_after_brake],
	})

	# 4. Reverse
	car.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)))
	car.set_control_inputs(0.0, 1.0, 0.0)
	for _i in range(75):
		await tree.physics_frame
	var rev_fwd_speed: float = car.get_forward_speed_ms()
	results.append({
		"name": "Vehicle reverse",
		"passed": rev_fwd_speed < -2.0 and car.get_current_gear() == "R",
		"detail": "fwd_speed=%.2f m/s gear=%s" % [rev_fwd_speed, car.get_current_gear()],
	})

	# 6. Collision behavior
	var wall := StaticBody3D.new()
	wall.collision_layer = GameConstants.LAYER_BARRIERS
	var w_col := CollisionShape3D.new()
	var w_box := BoxShape3D.new()
	w_box.size = Vector3(12.0, 3.0, 1.0)
	w_col.shape = w_box
	w_col.position = Vector3(0.0, 1.5, 10.0)
	wall.add_child(w_col)
	arena.add_child(wall)

	var collision_fired := [false]
	car.collided.connect(func(_s: float) -> void: collision_fired[0] = true)
	car.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)))
	car.set_control_inputs(1.0, 0.0, 0.0)
	for _i in range(120):
		await tree.physics_frame
		if collision_fired[0]:
			break
	results.append({
		"name": "Vehicle collision behavior",
		"passed": collision_fired[0],
		"detail": "collided_signal=%s" % str(collision_fired[0]),
	})

	arena.queue_free()
	await tree.process_frame
	return results

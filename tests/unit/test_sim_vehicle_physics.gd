extends RefCounted

## Isolated prototype gate tests for SimVehicleController (RigidBody3D raycast physics):
## Straight acceleration, weight transfer, max braking + ABS, reverse, cornering/slalom,
## surface grip variation, suspension contact, and collision.


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	var arena := Node3D.new()
	tree.root.add_child(arena)

	var ground := StaticBody3D.new()
	ground.collision_layer = GameConstants.LAYER_WORLD
	var g_col := CollisionShape3D.new()
	var g_box := BoxShape3D.new()
	g_box.size = Vector3(300.0, 1.0, 500.0)
	g_col.shape = g_box
	g_col.position = Vector3(0.0, -0.5, 0.0)
	ground.add_child(g_col)
	arena.add_child(ground)

	var sim_scene: PackedScene = load("res://scenes/vehicles/sim_sports_car.tscn")
	var car: SimVehicleController = sim_scene.instantiate() as SimVehicleController
	car.is_player = false
	car.controls_enabled = true
	arena.add_child(car)
	car.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.0)))

	# Settle suspension
	car.set_control_inputs(0.0, 0.0, 0.0)
	for _i in range(20):
		await tree.physics_frame

	var wheel_contact_ok: bool = (
		car.wheel_fl.is_colliding()
		and car.wheel_fr.is_colliding()
		and car.wheel_rl.is_colliding()
		and car.wheel_rr.is_colliding()
	)
	results.append({
		"name": "SimPhysics: 4-wheel raycast contact",
		"passed": wheel_contact_ok,
		"detail": "FL=%s FR=%s RL=%s RR=%s" % [
			str(car.wheel_fl.is_colliding()), str(car.wheel_fr.is_colliding()),
			str(car.wheel_rl.is_colliding()), str(car.wheel_rr.is_colliding())
		],
	})

	# 1. Straight acceleration + rear weight transfer
	car.set_control_inputs(1.0, 0.0, 0.0)
	for _i in range(90):
		await tree.physics_frame
	var accel_kmh: float = car.get_speed_kmh()
	var accel_tel: Dictionary = car.get_telemetry()
	var rear_load: float = float(accel_tel["rl_load_n"]) + float(accel_tel["rr_load_n"])
	var front_load: float = float(accel_tel["fl_load_n"]) + float(accel_tel["fr_load_n"])
	results.append({
		"name": "SimPhysics: Acceleration & rear weight transfer",
		"passed": accel_kmh > 45.0 and rear_load > front_load,
		"detail": "spd=%.1fkmh gear=%s F=%.0fN R=%.0fN" % [accel_kmh, str(accel_tel["gear"]), front_load, rear_load],
	})

	# 2. Maximum braking + front weight transfer
	var spd_before_brk: float = car.get_speed_kmh()
	car.set_control_inputs(0.0, 1.0, 0.0)
	for _i in range(20):
		await tree.physics_frame
	var brk_tel: Dictionary = car.get_telemetry()
	var brk_front: float = float(brk_tel["fl_load_n"]) + float(brk_tel["fr_load_n"])
	var brk_rear: float = float(brk_tel["rl_load_n"]) + float(brk_tel["rr_load_n"])
	for _i in range(55):
		await tree.physics_frame
	var spd_after_brk: float = car.get_speed_kmh()
	results.append({
		"name": "SimPhysics: Max braking & front weight transfer",
		"passed": spd_after_brk < spd_before_brk - 20.0 and brk_front > brk_rear,
		"detail": "before=%.1f after=%.1f F=%.0fN R=%.0fN" % [spd_before_brk, spd_after_brk, brk_front, brk_rear],
	})

	# 3. Cornering stability + slalom
	car.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.0)))
	car.set_control_inputs(0.85, 0.0, 1.0)
	for _i in range(60):
		await tree.physics_frame
	var yaw1: float = car.global_transform.basis.z.x
	car.set_control_inputs(0.85, 0.0, -1.0)
	for _i in range(60):
		await tree.physics_frame
	var upright_ok: bool = car.global_transform.basis.y.y > 0.85
	results.append({
		"name": "SimPhysics: Cornering & slalom stability",
		"passed": upright_ok and absf(yaw1) > 0.2,
		"detail": "upright=%.2f yaw_x=%.2f" % [car.global_transform.basis.y.y, yaw1],
	})

	# 4. Reverse
	car.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.0)))
	car.set_control_inputs(0.0, 1.0, 0.0)
	for _i in range(60):
		await tree.physics_frame
	results.append({
		"name": "SimPhysics: Reverse gear",
		"passed": car.get_forward_speed_ms() < -2.0 and car.get_current_gear() == "R",
		"detail": "fwd=%.2fm/s gear=%s" % [car.get_forward_speed_ms(), car.get_current_gear()],
	})

	# 5. Surface grip variation (grass vs asphalt)
	ground.set_meta("surface_type", &"grass")
	car.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.0)))
	car.set_control_inputs(1.0, 0.0, 0.0)
	for _i in range(90):
		await tree.physics_frame
	var grass_kmh: float = car.get_speed_kmh()
	var grass_surf: StringName = car.get_telemetry()["surface"]
	ground.remove_meta("surface_type")
	results.append({
		"name": "SimPhysics: Surface grip variation (grass < asphalt)",
		"passed": grass_surf == &"grass" and grass_kmh < accel_kmh,
		"detail": "surface=%s grass=%.1fkmh vs asphalt=%.1fkmh" % [str(grass_surf), grass_kmh, accel_kmh],
	})

	# 6. Collision signal
	var wall := StaticBody3D.new()
	wall.collision_layer = GameConstants.LAYER_BARRIERS
	var w_col := CollisionShape3D.new()
	var w_box := BoxShape3D.new()
	w_box.size = Vector3(12.0, 3.0, 1.0)
	w_col.shape = w_box
	w_col.position = Vector3(0.0, 1.5, 10.0)
	wall.add_child(w_col)
	arena.add_child(wall)

	var hit := [false]
	car.collided.connect(func(_s: float) -> void: hit[0] = true)
	car.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.0)))
	car.set_control_inputs(1.0, 0.0, 0.0)
	for _i in range(120):
		await tree.physics_frame
		if hit[0]:
			break
	results.append({
		"name": "SimPhysics: Collision detection",
		"passed": hit[0],
		"detail": "collided=%s" % str(hit[0]),
	})

	arena.queue_free()
	await tree.process_frame
	return results

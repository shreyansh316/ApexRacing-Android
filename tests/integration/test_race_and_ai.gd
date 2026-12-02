extends RefCounted

## Integration tests on real RaceScene:
## 10. Race countdown
## 11. Race timer
## 12. AI navigation (all 3 AI opponents drive forward along circuit)
## 15. Restart


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	var race_packed: PackedScene = load("res://scenes/race/race_scene.tscn")
	var race_scene: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(race_scene)

	await tree.process_frame
	await tree.process_frame

	# 10. Race countdown
	var in_countdown: bool = race_scene.current_state == GameConstants.RaceState.COUNTDOWN
	var timer_zero_during_cd: bool = is_zero_approx(race_scene.get_race_time())

	# Wait for countdown using real elapsed ticks (up to 5.0s)
	var start_ms: int = Time.get_ticks_msec()
	while race_scene.current_state == GameConstants.RaceState.COUNTDOWN and (Time.get_ticks_msec() - start_ms) < 5000:
		await tree.process_frame

	var started_ok: bool = (
		in_countdown
		and timer_zero_during_cd
		and race_scene.current_state == GameConstants.RaceState.RACING
	)
	results.append({
		"name": "Race countdown transition",
		"passed": started_ok,
		"detail": "was_countdown=%s now_state=%d" % [str(in_countdown), race_scene.current_state],
	})

	# Record AI start positions, then run 3.5s of physics with player accelerating too
	InputManager.set_touch_accelerate(true)
	var ai_cars: Array[VehicleController] = race_scene.vehicle_manager.ai_vehicles
	var start_positions: Array[Vector3] = []
	for car in ai_cars:
		start_positions.append(car.global_position)

	for _step_i in range(210):
		await tree.physics_frame
	InputManager.clear_touch_inputs()

	# 11. Race timer
	var t_now: float = race_scene.get_race_time()
	results.append({
		"name": "Race timer progression",
		"passed": t_now > 1.5,
		"detail": "race_time=%.2fs" % t_now,
	})

	# 12. AI navigation (3 AI opponents driving)
	var all_moved: bool = ai_cars.size() == 3
	var dists: Array[String] = []
	for i in range(ai_cars.size()):
		var d: float = ai_cars[i].global_position.distance_to(start_positions[i])
		dists.append("%.1fm(%.0fkmh)" % [d, ai_cars[i].get_speed_kmh()])
		if d < 12.0:
			all_moved = false
	results.append({
		"name": "AI navigation (3 opponents driving)",
		"passed": all_moved,
		"detail": "ai_count=%d dists=[%s]" % [ai_cars.size(), ", ".join(dists)],
	})

	# 15. Restart
	race_scene.start_race_setup()
	await tree.process_frame
	var restart_ok: bool = (
		race_scene.current_state == GameConstants.RaceState.COUNTDOWN
		and is_zero_approx(race_scene.get_race_time())
		and race_scene.vehicle_manager.all_vehicles.size() == 4
	)
	results.append({
		"name": "Race restart reset",
		"passed": restart_ok,
		"detail": "state=%d timer=%.2f cars=%d" % [
			race_scene.current_state,
			race_scene.get_race_time(),
			race_scene.vehicle_manager.all_vehicles.size()
		],
	})

	race_scene.queue_free()
	await tree.process_frame
	return results

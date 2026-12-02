extends RefCounted

## Phase 2 + 3 Correction Sprint QA Suite:
## - Real circuit surface_type detection (asphalt, curb, grass)
## - Overtaking Challenge P4 spawn & live overtake counting
## - Championship 3-round progression, AI points, NEXT ROUND button & reset
## - Custom Race Setup AI count propagation
## - Clean-Lap Challenge off-track & collision invalidation + HUD indicator
## - Powertrain rev limiter & LSD differential_lock torque biasing
## - Live 4-personality AI race simulation
## - Isolated microsecond CPU benchmarks for SimVehicleController & AIDriver


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var race_packed: PackedScene = load("res://scenes/race/race_scene.tscn")
	var orig_mode: int = GameManager.selected_mode
	var orig_custom_ai: int = GameManager.custom_ai_count
	GameManager.reset_championship()

	# 1. Real Circuit Surface Detection (asphalt, curb, grass)
	GameManager.selected_mode = GameModeConfig.ModeType.PRACTICE
	var race_scene: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(race_scene)
	await tree.process_frame
	await tree.process_frame

	var player: SimVehicleController = race_scene.vehicle_manager.player_vehicle as SimVehicleController
	for _i in range(15):
		await tree.physics_frame
	var surf_road: StringName = player.get_telemetry()["surface"]

	# Move player so WheelRL (+0.88) lands on curb (7.5..8.6 -> car x=7.15 -> 8.03), then grass (x=14.0)
	player.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(7.15, 0.45, 0.0)))
	for _i in range(15):
		await tree.physics_frame
	var surf_curb: StringName = player.get_telemetry()["surface"]

	player.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(14.0, 0.45, 0.0)))
	for _i in range(15):
		await tree.physics_frame
	var surf_grass: StringName = player.get_telemetry()["surface"]

	results.append({
		"name": "Sprint: Real circuit surface detection (asphalt/curb/grass)",
		"passed": surf_road == &"asphalt" and surf_curb == &"curb" and surf_grass == &"grass",
		"detail": "road=%s curb=%s grass=%s" % [str(surf_road), str(surf_curb), str(surf_grass)],
	})

	# Isolated microsecond CPU benchmarks (SimVehicleController & AIDriver)
	player.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)))
	player.controls_enabled = true
	player.set_control_inputs(1.0, 0.0, 0.1)
	var t_veh0: int = Time.get_ticks_usec()
	for _b in range(500):
		player._physics_process(0.016667)
	var veh_usec: float = float(Time.get_ticks_usec() - t_veh0) / 500.0
	results.append({
		"name": "Benchmark: SimVehicleController CPU physics step",
		"passed": veh_usec < 1000.0,
		"detail": "%.1f usec/step (500 calls)" % veh_usec,
	})

	race_scene.queue_free()
	await tree.process_frame

	# 2. Overtaking Challenge: P4 spawn & overtake counting
	GameManager.selected_mode = GameModeConfig.ModeType.OVERTAKING_CHALLENGE
	var ot_race: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(ot_race)
	await tree.process_frame
	await tree.process_frame

	var ot_player: RigidBody3D = ot_race.vehicle_manager.player_vehicle
	var spawned_behind_all: bool = true
	for ai in ot_race.vehicle_manager.ai_vehicles:
		if ot_player.global_position.z >= ai.global_position.z:
			spawned_behind_all = false

	ot_race.mode_controller.on_standings_updated([{"is_player": true, "position": 2}])
	var ot_eval: Dictionary = ot_race.mode_controller.evaluate_finish(2, [])
	results.append({
		"name": "Sprint: Overtaking Challenge P4 spawn & pass count",
		"passed": spawned_behind_all and ot_race.mode_controller.overtakes_completed == 2 and bool(ot_eval["objective_passed"]),
		"detail": "behind_all=%s overtakes=%d passed=%s" % [
			str(spawned_behind_all), ot_race.mode_controller.overtakes_completed, str(ot_eval["objective_passed"])
		],
	})
	ot_race.queue_free()
	await tree.process_frame

	# 3. Championship 3-round lifecycle, AI points & reset
	GameManager.selected_mode = GameModeConfig.ModeType.CHAMPIONSHIP
	GameManager.reset_championship()
	var ch_race: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(ch_race)
	await tree.process_frame
	await tree.process_frame

	var fake_standings: Array[Dictionary] = [
		{"name": "You", "is_player": true, "position": 1, "finished": true, "finish_time": 40.0},
		{"name": "Viper AI", "is_player": false, "position": 2, "finished": true, "finish_time": 41.0},
	]
	ch_race.mode_controller.evaluate_finish(1, fake_standings)
	var r1_pts_ok: bool = GameManager.championship_total_points == 25 and int(GameManager.championship_points.get("Viper AI", 0)) == 18
	var res_ui: ResultsScreen = ch_race.get_node("UI/ResultsScreen") as ResultsScreen
	res_ui.show_results(fake_standings)
	var next_btn_r1: bool = res_ui.next_round_button.visible

	GameManager.championship_round = 3
	res_ui.show_results(fake_standings)
	var next_btn_r3_hidden: bool = not res_ui.next_round_button.visible
	GameManager.reset_championship()
	var reset_ok: bool = GameManager.championship_round == 1 and GameManager.championship_points.is_empty()

	results.append({
		"name": "Sprint: Championship AI points, NEXT ROUND & reset",
		"passed": r1_pts_ok and next_btn_r1 and next_btn_r3_hidden and reset_ok,
		"detail": "r1_pts=%s btn_r1=%s btn_r3_hide=%s reset=%s" % [
			str(r1_pts_ok), str(next_btn_r1), str(next_btn_r3_hidden), str(reset_ok)
		],
	})
	ch_race.queue_free()
	await tree.process_frame

	# 4. Custom Race AI Count
	GameManager.selected_mode = GameModeConfig.ModeType.CUSTOM_RACE
	GameManager.custom_ai_count = 2
	var cu_race: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(cu_race)
	await tree.process_frame
	await tree.process_frame
	var custom_count_ok: bool = cu_race.vehicle_manager.all_vehicles.size() == 3 and cu_race.vehicle_manager.ai_vehicles.size() == 2
	results.append({
		"name": "Sprint: Custom Race AI count propagation",
		"passed": custom_count_ok,
		"detail": "total=%d ai=%d" % [cu_race.vehicle_manager.all_vehicles.size(), cu_race.vehicle_manager.ai_vehicles.size()],
	})
	cu_race.queue_free()
	await tree.process_frame

	# 5. Clean-Lap Challenge: off-track grass invalidation + HUD indicator
	GameManager.selected_mode = GameModeConfig.ModeType.CLEAN_LAP_CHALLENGE
	var cl_race: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(cl_race)
	await tree.process_frame
	await tree.process_frame
	cl_race._begin_racing()
	var hud: RaceHUD = cl_race.get_node("UI/RaceHUD") as RaceHUD
	await tree.physics_frame
	var initial_clean: bool = cl_race.mode_controller.clean_lap_valid and hud.mode_status_label.text == "CLEAN RUN"

	var cl_player: SimVehicleController = cl_race.vehicle_manager.player_vehicle as SimVehicleController
	cl_player.reset_vehicle(Transform3D(Basis.IDENTITY, Vector3(14.0, 0.45, 0.0)))
	for _i in range(15):
		await tree.physics_frame
	var invalidated_offtrack: bool = (not cl_race.mode_controller.clean_lap_valid) and cl_race.mode_controller.invalid_reason == "Off-Track"
	results.append({
		"name": "Sprint: Clean-Lap off-track invalidation & HUD",
		"passed": initial_clean and invalidated_offtrack and hud.mode_status_label.text.begins_with("INVALID"),
		"detail": "init=%s offtrack=%s hud='%s'" % [str(initial_clean), str(invalidated_offtrack), hud.mode_status_label.text],
	})
	cl_race.queue_free()
	await tree.process_frame

	# 6. Physics: Rev Limiter (top gear 5) + LSD differential_lock
	var pt := PowertrainModel.new()
	var sim_cfg: SimHandlingConfig = load("res://resources/physics/apex_gt_sim_config.tres")
	pt.current_gear_index = sim_cfg.gear_ratios.size()
	var top_ratio: float = sim_cfg.gear_ratios[sim_cfg.gear_ratios.size() - 1]
	var redline_speed_ms: float = (sim_cfg.redline_rpm * TAU / 60.0) / (top_ratio * sim_cfg.final_drive_ratio) * sim_cfg.wheel_radius + 1.0
	var pt_out: Dictionary = pt.update_and_compute_wheel_torques(1.0, 0.0, redline_speed_ms, 0.016, sim_cfg)
	var rev_cut_ok: bool = float(pt_out["rear_axle_torque"]) <= 0.0 and float(pt_out["front_axle_torque"]) <= 0.0
	var lsd_split: Vector2 = SimVehicleController._split_axle_torque(1000.0, 0.05, 0.65, 0.8)
	var lsd_ok: bool = lsd_split.x > lsd_split.y and is_equal_approx(lsd_split.x + lsd_split.y, 1000.0)
	results.append({
		"name": "Sprint: Rev limiter & LSD differential_lock",
		"passed": rev_cut_ok and lsd_ok,
		"detail": "rev_cut=%s lsd=(%.1f, %.1f)" % [str(rev_cut_ok), lsd_split.x, lsd_split.y],
	})

	# 7. Live 4-Personality AI Simulation + AI CPU Benchmark
	GameManager.selected_mode = GameModeConfig.ModeType.QUICK_RACE
	var ai_race: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(ai_race)
	await tree.process_frame
	await tree.process_frame

	# Add a 4th AI car with Consistent profile so all 4 personalities race simultaneously
	var p4: RigidBody3D = ai_race.vehicle_manager.SIM_VEHICLE_SCENE.instantiate() as RigidBody3D
	p4.set("is_player", false)
	p4.set("controls_enabled", false)
	p4.collision_layer = GameConstants.LAYER_AI
	p4.collision_mask = GameConstants.LAYER_WORLD | GameConstants.LAYER_PLAYER | GameConstants.LAYER_AI | GameConstants.LAYER_BARRIERS
	ai_race.vehicle_manager.add_child(p4)
	p4.call("reset_vehicle", ai_race.track_manager.grid_transforms[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -32.0)))
	var d4 := AIDriver.new()
	ai_race.ai_manager.add_child(d4)
	d4.setup(p4, ai_race.track_manager.waypoints, ai_race.track_manager.curve, ai_race.track_manager.total_length, ai_race.vehicle_manager.all_vehicles, 0.92, 0.0, load("res://resources/ai/consistent_profile.tres"))
	ai_race.ai_manager.drivers.append(d4)
	ai_race.vehicle_manager.ai_vehicles.append(p4)
	ai_race.vehicle_manager.all_vehicles.append(p4)

	ai_race._begin_racing()
	var ai_starts: Array[Vector3] = []
	for car in ai_race.vehicle_manager.ai_vehicles:
		ai_starts.append(car.global_position)

	for _i in range(210):
		await tree.physics_frame

	var all_4_drove: bool = true
	var min_d: float = INF
	for idx in range(4):
		var dist: float = ai_race.vehicle_manager.ai_vehicles[idx].global_position.distance_to(ai_starts[idx])
		min_d = minf(min_d, dist)
		if dist < 20.0:
			all_4_drove = false

	var d0: AIDriver = ai_race.ai_manager.drivers[0]
	var t_ai0: int = Time.get_ticks_usec()
	for _b in range(500):
		d0._physics_process(0.016667)
	var ai_usec: float = float(Time.get_ticks_usec() - t_ai0) / 500.0

	results.append({
		"name": "Sprint: Live 4-personality AI race & CPU benchmark",
		"passed": all_4_drove and ai_usec < 500.0,
		"detail": "all4=%s min_dist=%.1fm ai_cpu=%.1f usec/step" % [str(all_4_drove), min_d, ai_usec],
	})

	ai_race.queue_free()
	await tree.process_frame

	GameManager.selected_mode = orig_mode
	GameManager.custom_ai_count = orig_custom_ai
	GameManager.reset_championship()
	return results

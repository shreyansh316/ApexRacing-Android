extends RefCounted

## Phase 2 & Phase 3 integration & stress tests:
## - 4-Camera Rig (Third-Person, Hood, Cockpit visibility, Bumper) & persistence
## - 4 AI Personalities (Aggressive, Defensive, Calculated, Consistent)
## - All 10 Race Modes (Quick Race .. Custom Race Setup)
## - Repeated restart stress test


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	# 1. 4-Camera Rig & Persistence
	var race_packed: PackedScene = load("res://scenes/race/race_scene.tscn")
	var orig_mode: int = GameManager.selected_mode
	var orig_cam: int = SettingsManager.camera_mode

	GameManager.selected_mode = GameModeConfig.ModeType.QUICK_RACE
	var race_scene: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(race_scene)
	await tree.process_frame
	await tree.process_frame

	var cam: VehicleCamera = race_scene.chase_camera
	var player: RigidBody3D = race_scene.vehicle_manager.player_vehicle
	var cabin := player.get_node_or_null("BodyVisuals/Cabin") as Node3D

	var cam_modes_ok: bool = true
	var cockpit_hidden_ok: bool = false
	for expected_mode in [
		GameConstants.CameraMode.HOOD,
		GameConstants.CameraMode.COCKPIT,
		GameConstants.CameraMode.BUMPER,
		GameConstants.CameraMode.THIRD_PERSON,
	]:
		SettingsManager.set_camera_mode(expected_mode)
		await tree.physics_frame
		if cam.current_mode != expected_mode:
			cam_modes_ok = false
		if expected_mode == GameConstants.CameraMode.COCKPIT and cabin != null:
			cockpit_hidden_ok = not cabin.visible

	var cabin_restored_ok: bool = cabin != null and cabin.visible
	SettingsManager.set_camera_mode(orig_cam)

	results.append({
		"name": "Phase 2: 4-Camera Rig & cockpit visibility",
		"passed": cam_modes_ok and cockpit_hidden_ok and cabin_restored_ok,
		"detail": "modes=%s cockpit_hidden=%s restored=%s" % [
			str(cam_modes_ok), str(cockpit_hidden_ok), str(cabin_restored_ok)
		],
	})

	# 2. 4 AI Personalities decision differentiation
	var p_agg: AIPersonalityProfile = load("res://resources/ai/aggressive_profile.tres")
	var p_def: AIPersonalityProfile = load("res://resources/ai/defensive_profile.tres")
	var p_calc: AIPersonalityProfile = load("res://resources/ai/calculated_profile.tres")
	var p_cons: AIPersonalityProfile = load("res://resources/ai/consistent_profile.tres")

	var aw_slow_far := {"ahead": player, "ahead_dist": 18.0, "ahead_lateral": 0.5, "closing_speed": -1.0, "behind": null, "behind_dist": INF, "behind_lateral": 0.0}
	var off_agg: float = OvertakingPlanner.compute_lane_offset(0.0, aw_slow_far, p_agg)
	var off_calc: float = OvertakingPlanner.compute_lane_offset(0.0, aw_slow_far, p_calc)
	var aw_behind := {"ahead": null, "ahead_dist": INF, "ahead_lateral": 0.0, "closing_speed": 0.0, "behind": player, "behind_dist": 6.0, "behind_lateral": 2.0}
	var off_def: float = OvertakingPlanner.compute_lane_offset(0.0, aw_behind, p_def)
	var off_cons: float = OvertakingPlanner.compute_lane_offset(1.5, {"ahead": null, "behind": null}, p_cons)

	var personalities_ok: bool = (
		absf(off_agg) > 3.5
		and is_zero_approx(off_calc)
		and off_def > 0.5
		and is_equal_approx(off_cons, 1.5)
	)
	results.append({
		"name": "Phase 3: 4 AI Personalities decision logic",
		"passed": personalities_ok,
		"detail": "agg=%.2f calc=%.2f def=%.2f cons=%.2f" % [off_agg, off_calc, off_def, off_cons],
	})

	# 3. Stress test: 3 repeated restarts on RaceScene
	var stress_ok: bool = true
	for _r in range(3):
		race_scene.start_race_setup()
		await tree.process_frame
		if race_scene.vehicle_manager.all_vehicles.size() != 4 or not is_zero_approx(race_scene.get_race_time()):
			stress_ok = false
	results.append({
		"name": "Stress: 3x repeated race restarts",
		"passed": stress_ok,
		"detail": "restarts_ok=%s cars=%d" % [str(stress_ok), race_scene.vehicle_manager.all_vehicles.size()],
	})

	race_scene.queue_free()
	await tree.process_frame

	# 4. All 10 Game Modes verification
	var all_modes_ok: bool = true
	var checked_modes: int = 0
	for m in range(10):
		GameManager.selected_mode = m
		var rm: RaceManager = race_packed.instantiate() as RaceManager
		tree.root.add_child(rm)
		await tree.process_frame
		await tree.process_frame

		var cfg: GameModeConfig = rm.active_mode_config
		var expected_cars: int = 1 + cfg.ai_count
		if rm.vehicle_manager.all_vehicles.size() != expected_cars:
			all_modes_ok = false
		if m == GameModeConfig.ModeType.PRACTICE and rm.current_state != GameConstants.RaceState.RACING:
			all_modes_ok = false
		if m == GameModeConfig.ModeType.CLEAN_LAP_CHALLENGE:
			rm.mode_controller._on_player_collided(5.0)
			if rm.mode_controller.clean_lap_valid:
				all_modes_ok = false
		if m == GameModeConfig.ModeType.OVERTAKING_CHALLENGE:
			rm.mode_controller.on_standings_updated([{"is_player": true, "position": 2}])
			if rm.mode_controller.overtakes_completed < 1:
				all_modes_ok = false

		checked_modes += 1
		rm.queue_free()
		await tree.process_frame

	GameManager.selected_mode = orig_mode
	results.append({
		"name": "Phase 3: All 10 Game Modes verified",
		"passed": all_modes_ok and checked_modes == 10,
		"detail": "modes_verified=%d all_ok=%s" % [checked_modes, str(all_modes_ok)],
	})

	return results

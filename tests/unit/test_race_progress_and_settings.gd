extends RefCounted

## Tests:
## 7. Checkpoint ordering
## 8. Invalid checkpoint rejection
## 9. Lap completion
## 13. Race position
## 14. Finish detection
## 16. Save and settings behavior


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	var rpm_node := RaceProgressManager.new()
	tree.root.add_child(rpm_node)

	var car_scene: PackedScene = load("res://scenes/vehicles/player_car.tscn")
	var v1: VehicleController = car_scene.instantiate() as VehicleController
	v1.racer_name = "Player"
	v1.is_player = true
	rpm_node.add_child(v1)
	var v2: VehicleController = car_scene.instantiate() as VehicleController
	v2.racer_name = "AI_1"
	v2.is_player = false
	rpm_node.add_child(v2)

	var gates: Array[CheckpointGate] = []
	for i in range(4):
		var g := CheckpointGate.new()
		g.checkpoint_index = i
		g.position = Vector3(0.0, 0.0, float(i) * 20.0)
		rpm_node.add_child(g)
		gates.append(g)

	var vehicles: Array[VehicleController] = [v1, v2]
	rpm_node.setup(vehicles, gates, 2)

	# 8. Invalid checkpoint rejection (trying checkpoint 2 before 0)
	var rejected_before_start: bool = not rpm_node.process_checkpoint(v1, 2, 1.0)
	results.append({
		"name": "Invalid checkpoint rejection",
		"passed": rejected_before_start,
		"detail": "rejected_out_of_order=%s" % str(rejected_before_start),
	})

	# 7. Checkpoint ordering + 9. Lap completion + 14. Finish detection
	var lap_completed_count := [0]
	var finished_fired := [false]
	rpm_node.lap_completed.connect(func(_v: VehicleController, _l: int, _t: float) -> void: lap_completed_count[0] += 1)
	rpm_node.racer_finished.connect(func(_v: VehicleController, _t: float) -> void: finished_fired[0] = true)

	# Cross start line (0) -> begin lap 1
	var ok_start: bool = rpm_node.process_checkpoint(v1, 0, 1.0)
	# Complete lap 1: 1, 2, 3, 0
	var ok_lap1: bool = (
		rpm_node.process_checkpoint(v1, 1, 5.0)
		and rpm_node.process_checkpoint(v1, 2, 9.0)
		and rpm_node.process_checkpoint(v1, 3, 13.0)
		and rpm_node.process_checkpoint(v1, 0, 17.0)
	)
	results.append({
		"name": "Checkpoint ordering & Lap completion",
		"passed": ok_start and ok_lap1 and lap_completed_count[0] == 1,
		"detail": "ok_start=%s ok_lap1=%s laps_completed=%d" % [str(ok_start), str(ok_lap1), lap_completed_count[0]],
	})

	# 13. Race position (v1 is on lap 2, v2 hasn't crossed start)
	var standings: Array[Dictionary] = rpm_node.update_standings()
	var pos_ok: bool = standings.size() == 2 and standings[0]["vehicle"] == v1 and standings[0]["position"] == 1
	results.append({
		"name": "Race position calculation",
		"passed": pos_ok,
		"detail": "leader=%s pos=%d" % [str(standings[0]["name"]), int(standings[0]["position"])],
	})

	# 14. Finish detection (complete lap 2: 1, 2, 3, 0)
	var ok_lap2: bool = (
		rpm_node.process_checkpoint(v1, 1, 21.0)
		and rpm_node.process_checkpoint(v1, 2, 25.0)
		and rpm_node.process_checkpoint(v1, 3, 29.0)
		and rpm_node.process_checkpoint(v1, 0, 33.0)
	)
	results.append({
		"name": "Finish detection",
		"passed": ok_lap2 and finished_fired[0],
		"detail": "ok_lap2=%s finished_signal=%s" % [str(ok_lap2), str(finished_fired[0])],
	})

	# 16. Save and settings behavior
	var orig_q: int = SettingsManager.quality_level
	var orig_sens: float = SettingsManager.steering_sensitivity
	SettingsManager.set_quality_level(GameConstants.QualityLevel.HIGH)
	SettingsManager.set_steering_sensitivity(1.5)
	SettingsManager.quality_level = GameConstants.QualityLevel.LOW
	SettingsManager.steering_sensitivity = 0.5
	SettingsManager.load_settings()
	var settings_ok: bool = (
		SettingsManager.quality_level == GameConstants.QualityLevel.HIGH
		and is_equal_approx(SettingsManager.steering_sensitivity, 1.5)
	)
	SettingsManager.set_quality_level(orig_q)
	SettingsManager.set_steering_sensitivity(orig_sens)
	results.append({
		"name": "Save and settings persistence",
		"passed": settings_ok,
		"detail": "restored_quality=%d restored_sens=%.1f" % [SettingsManager.quality_level, SettingsManager.steering_sensitivity],
	})

	rpm_node.queue_free()
	await tree.process_frame
	return results

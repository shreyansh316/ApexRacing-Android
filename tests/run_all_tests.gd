extends Node

## Headless automated QA test runner for Apex Racing.

const TestVehicleAndInput = preload("res://tests/unit/test_vehicle_and_input.gd")
const TestRaceProgressAndSettings = preload("res://tests/unit/test_race_progress_and_settings.gd")
const TestRaceAndAI = preload("res://tests/integration/test_race_and_ai.gd")
const TestPerfAndScenes = preload("res://tests/performance/test_performance_and_scenes.gd")
const TestPhase1Regressions = preload("res://tests/unit/test_phase1_regressions.gd")
const TestSimVehiclePhysics = preload("res://tests/unit/test_sim_vehicle_physics.gd")
const TestPhase2And3 = preload("res://tests/integration/test_phase2_and_3.gd")
const TestCorrectionSprint = preload("res://tests/integration/test_correction_sprint.gd")
const TestPhase4 = preload("res://tests/integration/test_phase4.gd")
const TestPhase4UIUX = preload("res://tests/integration/test_phase4_ui_ux.gd")
const TestPhase5SaveProfile = preload("res://tests/unit/test_phase5_save_profile.gd")
const TestPhase5Weather = preload("res://tests/integration/test_phase5_weather.gd")
const TestPhase5Career = preload("res://tests/integration/test_phase5_career.gd")
const TestPhase5Economy = preload("res://tests/integration/test_phase5_economy.gd")
const TestPhase5AIDifficulty = preload("res://tests/integration/test_phase5_ai_difficulty.gd")
const TestPhase5ProfileAchievements = preload("res://tests/integration/test_phase5_profile_achievements.gd")


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== APEX RACING AUTOMATED QA SUITE ===")
	var tree: SceneTree = get_tree()
	var all_results: Array[Dictionary] = []

	all_results.append_array(await TestVehicleAndInput.run(tree))
	all_results.append_array(await TestRaceProgressAndSettings.run(tree))
	all_results.append_array(await TestRaceAndAI.run(tree))
	all_results.append_array(await TestPerfAndScenes.run(tree))
	all_results.append_array(await TestPhase1Regressions.run(tree))
	all_results.append_array(await TestSimVehiclePhysics.run(tree))
	all_results.append_array(await TestPhase2And3.run(tree))
	all_results.append_array(await TestCorrectionSprint.run(tree))
	all_results.append_array(await TestPhase4.run(tree))
	all_results.append_array(await TestPhase4UIUX.run(tree))
	all_results.append_array(await TestPhase5SaveProfile.run(tree))
	all_results.append_array(await TestPhase5Weather.run(tree))
	all_results.append_array(await TestPhase5Career.run(tree))
	all_results.append_array(await TestPhase5Economy.run(tree))
	all_results.append_array(await TestPhase5AIDifficulty.run(tree))
	all_results.append_array(await TestPhase5ProfileAchievements.run(tree))

	var passed_count: int = 0
	var failed_count: int = 0

	for r in all_results:
		var status: String = "PASS" if r["passed"] else "FAIL"
		if r["passed"]:
			passed_count += 1
		else:
			failed_count += 1
		print("[%s] %s — %s" % [status, r["name"], r["detail"]])

	print("=== SUMMARY: %d PASSED, %d FAILED (TOTAL %d) ===" % [passed_count, failed_count, all_results.size()])
	tree.quit(0 if failed_count == 0 else 1)

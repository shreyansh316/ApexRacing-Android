extends Node

## Headless automated QA test runner for Apex Racing.

const TestVehicleAndInput = preload("res://tests/unit/test_vehicle_and_input.gd")
const TestRaceProgressAndSettings = preload("res://tests/unit/test_race_progress_and_settings.gd")
const TestRaceAndAI = preload("res://tests/integration/test_race_and_ai.gd")
const TestPerfAndScenes = preload("res://tests/performance/test_performance_and_scenes.gd")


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

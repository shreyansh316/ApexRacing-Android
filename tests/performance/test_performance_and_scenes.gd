extends RefCounted

## Validates all scene references and measures headless physics/setup performance.


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	# 1. Verify all core scenes load without errors
	var scene_paths: Array[String] = [
		"res://scenes/bootstrap/game_bootstrap.tscn",
		"res://scenes/menus/main_menu.tscn",
		"res://scenes/menus/settings_menu.tscn",
		"res://scenes/vehicles/player_car.tscn",
		"res://scenes/ui/race_hud.tscn",
		"res://scenes/ui/pause_menu.tscn",
		"res://scenes/ui/results_screen.tscn",
		"res://scenes/race/race_scene.tscn",
	]
	var all_loaded: bool = true
	var failed_scenes: Array[String] = []
	for p in scene_paths:
		var res: Resource = load(p)
		if res == null or not (res is PackedScene):
			all_loaded = false
			failed_scenes.append(p)

	results.append({
		"name": "All core scenes load cleanly",
		"passed": all_loaded,
		"detail": "checked=%d failed=%s" % [scene_paths.size(), str(failed_scenes)],
	})

	# 2. Measure RaceScene instantiation + track build + 180 physics frames
	var t0: int = Time.get_ticks_usec()
	var race_packed: PackedScene = load("res://scenes/race/race_scene.tscn")
	var race_scene: RaceManager = race_packed.instantiate() as RaceManager
	tree.root.add_child(race_scene)
	await tree.process_frame
	var setup_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0

	var t1: int = Time.get_ticks_usec()
	for _i in range(180):
		await tree.physics_frame
	var sim_ms: float = float(Time.get_ticks_usec() - t1) / 1000.0
	var avg_step_ms: float = sim_ms / 180.0

	race_scene.queue_free()
	await tree.process_frame

	results.append({
		"name": "RaceScene setup & physics budget",
		"passed": setup_ms < 2000.0 and avg_step_ms < 20.0,
		"detail": "setup=%.1fms avg_tick_interval=%.2fms (180 frames)" % [setup_ms, avg_step_ms],
	})

	return results

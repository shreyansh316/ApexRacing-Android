class_name TestPhase5Weather
extends RefCounted

## Integration tests for Stage 5.2: Dynamic World, 5 Weather States, 3 Time States,
## controlled transitions, and measurable wet-vs-dry SimVehicleController grip.


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	results.append(_test_all_weather_and_time_states())
	results.append(await _test_wet_vs_dry_vehicle_grip(tree))

	return results


static func _test_all_weather_and_time_states() -> Dictionary:
	var ws := WorldConditionState.new()
	var grips: Array[float] = []
	for w in range(5):
		ws.apply_preset(w, w % 3)
		grips.append(ws.grip_multiplier)

	# Heavy Rain (3) < Light Rain (2) < Post-Rain (4) < Clear (0)
	var ordered: bool = (grips[3] < grips[2] and grips[2] < grips[4] and grips[4] < grips[0])

	var cfg := WorldConditionConfig.new()
	cfg.weather = WorldConditionConfig.WeatherType.CLEAR
	cfg.time_of_day = WorldConditionConfig.TimeOfDay.SUNSET
	cfg.dynamic_transition = true
	cfg.target_weather = WorldConditionConfig.WeatherType.HEAVY_RAIN
	cfg.transition_duration_sec = 10.0
	ws.configure_from_resource(cfg)
	ws.step_transition(5.0)
	var mid_wet: float = ws.surface_wetness
	ws.step_transition(5.0)
	var end_weather: int = ws.weather

	var ok: bool = (ordered and mid_wet > 0.2 and mid_wet < 0.8 and end_weather == WorldConditionConfig.WeatherType.HEAVY_RAIN)
	return {
		"name": "Stage 5.2: All 5 weather & 3 time states + transitions",
		"passed": ok,
		"detail": "grips=%s mid_wet=%.2f end_w=%d" % [str(grips), mid_wet, end_weather],
	}


static func _test_wet_vs_dry_vehicle_grip(tree: SceneTree) -> Dictionary:
	var orig_w: int = GameManager.active_world.weather
	var orig_t: int = GameManager.active_world.time_of_day

	var dry_grip: float = 0.0
	var rain_grip: float = 0.0

	GameManager.apply_world_condition(WorldConditionConfig.WeatherType.CLEAR, WorldConditionConfig.TimeOfDay.DAY)
	dry_grip = GameManager.get_track_grip_multiplier(&"asphalt")

	GameManager.apply_world_condition(WorldConditionConfig.WeatherType.HEAVY_RAIN, WorldConditionConfig.TimeOfDay.NIGHT)
	rain_grip = GameManager.get_track_grip_multiplier(&"asphalt")

	# Verify TrackManager builds & applies Night + Heavy Rain visuals without errors
	var tm := TrackManager.new()
	tree.root.add_child(tm)
	tm.build_circuit()
	await tree.process_frame
	var has_rain: bool = (tm._rain_particles != null and tm._sun_light != null)
	tm.queue_free()
	await tree.process_frame

	GameManager.apply_world_condition(orig_w, orig_t)

	var ok: bool = (dry_grip == 1.0 and rain_grip < 0.75 and has_rain)
	return {
		"name": "Stage 5.2: Wet vs Dry track grip & Night/Rain visuals",
		"passed": ok,
		"detail": "dry=%.2f heavy_rain=%.2f visuals=%s" % [dry_grip, rain_grip, str(has_rain)],
	}

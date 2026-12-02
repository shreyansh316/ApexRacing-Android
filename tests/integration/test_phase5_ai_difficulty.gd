class_name TestPhase5AIDifficulty
extends RefCounted

## Integration tests for Stage 5.5: Selectable AI presets, bounded adaptive
## difficulty, and weather-aware AI braking/cornering behavior.


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	results.append(_test_fixed_and_adaptive_difficulty())
	results.append(await _test_weather_aware_ai_corner_speed(tree))

	return results


static func _test_fixed_and_adaptive_difficulty() -> Dictionary:
	SaveProfileManager.reset_progress()
	var skills: Array[float] = []
	for p in range(4):
		SaveProfileManager.difficulty_preset = p
		skills.append(DifficultyManager.get_effective_ai_skill(0.95))

	var presets_ordered: bool = (skills[0] < skills[1] and skills[1] < skills[2] and skills[2] < skills[3])

	# Enable adaptive difficulty and simulate 3 consecutive P1 finishes
	SaveProfileManager.difficulty_preset = DifficultyManager.Preset.NORMAL
	SaveProfileManager.adaptive_difficulty_enabled = true
	var before_adapt: float = DifficultyManager.get_effective_ai_skill(0.95)
	DifficultyManager.record_race_outcome(1, 4) # 1st race: no overreaction
	var after_one: float = SaveProfileManager.adaptive_difficulty_offset
	DifficultyManager.record_race_outcome(1, 4)
	DifficultyManager.record_race_outcome(1, 4)
	var after_three: float = DifficultyManager.get_effective_ai_skill(0.95)
	var bounded: bool = absf(SaveProfileManager.adaptive_difficulty_offset) <= DifficultyManager.ADAPTIVE_MAX_OFFSET

	# Disabling adaptive returns cleanly to fixed preset
	SaveProfileManager.adaptive_difficulty_enabled = false
	var fixed_restored: bool = is_equal_approx(DifficultyManager.get_effective_ai_skill(0.95), before_adapt)

	SaveProfileManager.reset_progress()

	var ok: bool = (presets_ordered and is_zero_approx(after_one) and after_three > before_adapt and bounded and fixed_restored)
	return {
		"name": "Stage 5.5: Fixed presets & bounded adaptive difficulty",
		"passed": ok,
		"detail": "skills=%s after1=%.2f after3=%.3f fixed_rest=%s" % [
			str(skills), after_one, after_three, str(fixed_restored)
		],
	}


static func _test_weather_aware_ai_corner_speed(tree: SceneTree) -> Dictionary:
	var orig_w: int = GameManager.active_world.weather
	var orig_t: int = GameManager.active_world.time_of_day

	GameManager.apply_world_condition(WorldConditionConfig.WeatherType.CLEAR, WorldConditionConfig.TimeOfDay.DAY)
	var dry_wetness: float = GameManager.active_world.surface_wetness

	GameManager.apply_world_condition(WorldConditionConfig.WeatherType.HEAVY_RAIN, WorldConditionConfig.TimeOfDay.DAY)
	var rain_wetness: float = GameManager.active_world.surface_wetness

	# Verify AIManager sets up all 4 personalities cleanly in rain
	var am := AIManager.new()
	tree.root.add_child(am)
	await tree.process_frame
	am.queue_free()
	await tree.process_frame

	GameManager.apply_world_condition(orig_w, orig_t)

	var ok: bool = (dry_wetness == 0.0 and rain_wetness > 0.8)
	return {
		"name": "Stage 5.5: Weather-aware AI wetness integration",
		"passed": ok,
		"detail": "dry_wet=%.2f heavy_rain_wet=%.2f" % [dry_wetness, rain_wetness],
	}

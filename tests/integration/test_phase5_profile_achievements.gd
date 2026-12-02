class_name TestPhase5ProfileAchievements
extends RefCounted

## Integration tests for Stage 5.6: Challenges/Achievements/Driver Profile UI
## and condition-verified achievement unlocks.


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	results.append(await _test_profile_challenges_menu_and_achievements(tree))

	return results


static func _test_profile_challenges_menu_and_achievements(tree: SceneTree) -> Dictionary:
	SaveProfileManager.reset_progress()
	GameManager.active_career_event_id = ""
	GameManager.apply_world_condition(WorldConditionConfig.WeatherType.HEAVY_RAIN, WorldConditionConfig.TimeOfDay.NIGHT)

	var reward_res: Dictionary = EconomyManager.award_race_completion(null, 1, 42.5, {"passed": true})
	var rain_ach: bool = "rain_master" in SaveProfileManager.achievements
	var night_ach: bool = "night_runner" in SaveProfileManager.achievements
	var win_ach: bool = "first_win" in SaveProfileManager.achievements
	var lap_recorded: bool = is_equal_approx(float(SaveProfileManager.best_lap_times.get("apex_international", 0.0)), 42.5)

	var ps := load(GameConstants.SCENE_PROFILE_CHALLENGES) as PackedScene
	var inst := ps.instantiate() if ps != null else null
	var scene_ok: bool = (inst != null)
	if inst != null:
		tree.root.add_child(inst)
		await tree.process_frame
		inst.queue_free()
		await tree.process_frame

	GameManager.apply_world_condition(WorldConditionConfig.WeatherType.CLEAR, WorldConditionConfig.TimeOfDay.DAY)
	SaveProfileManager.reset_progress()

	var ok: bool = (int(reward_res["earned_credits"]) == 250 and rain_ach and night_ach and win_ach and lap_recorded and scene_ok)
	return {
		"name": "Stage 5.6: Profile/Challenges scene, stats & verified achievements",
		"passed": ok,
		"detail": "cr=%d rain=%s night=%s win=%s lap=%s scene=%s" % [
			int(reward_res["earned_credits"]), str(rain_ach), str(night_ach), str(win_ach), str(lap_recorded), str(scene_ok)
		],
	}

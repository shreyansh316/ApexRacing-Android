class_name TestPhase5Career
extends RefCounted

## Integration tests for Stage 5.3: Career catalog, unlock gating,
## deterministic championship tie-breaking, and CareerMenu scene loading.


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	results.append(_test_career_unlock_gating_and_tiebreak())
	results.append(await _test_career_menu_loads(tree))

	return results


static func _test_career_unlock_gating_and_tiebreak() -> Dictionary:
	SaveProfileManager.reset_progress()

	var ch1_open: bool = CareerCatalog.is_event_unlocked("ch1_sprint")
	var ch1_next_locked: bool = not CareerCatalog.is_event_unlocked("ch1_clean")
	var launch_locked_blocked: bool = not GameManager.launch_career_event("ch1_clean")

	SaveProfileManager.mark_event_completed("ch1_sprint")
	var ch1_next_unlocked: bool = CareerCatalog.is_event_unlocked("ch1_clean")

	# Verify Championship deterministic tie-breaking (Player wins tie)
	GameManager.reset_championship()
	GameManager.championship_points = {"Rival 1": 25, "Player": 25, "Rival 2": 18}
	var sorted: Array[Dictionary] = CareerCatalog.get_sorted_championship_standings()
	var tie_player_first: bool = (sorted.size() == 3 and str(sorted[0]["name"]) == "Player")

	GameManager.reset_championship()
	SaveProfileManager.reset_progress()

	var ok: bool = (ch1_open and ch1_next_locked and launch_locked_blocked and ch1_next_unlocked and tie_player_first)
	return {
		"name": "Stage 5.3: Career unlock gating & Championship tie-breaking",
		"passed": ok,
		"detail": "open=%s locked=%s blocked=%s unlocked=%s tie=%s" % [
			str(ch1_open), str(ch1_next_locked), str(launch_locked_blocked), str(ch1_next_unlocked), str(tie_player_first)
		],
	}


static func _test_career_menu_loads(tree: SceneTree) -> Dictionary:
	var ps := load(GameConstants.SCENE_CAREER) as PackedScene
	var inst := ps.instantiate() if ps != null else null
	var loaded_ok: bool = (inst != null)
	if inst != null:
		tree.root.add_child(inst)
		await tree.process_frame
		inst.queue_free()
		await tree.process_frame
	return {
		"name": "Stage 5.3: CareerMenu scene loads & instantiates cleanly",
		"passed": loaded_ok,
		"detail": "loaded=%s" % str(loaded_ok),
	}

class_name TestPhase5SaveProfile
extends RefCounted

## Unit tests for Stage 5.1: versioned local profile, atomic save,
## backup recovery, corrupt-file handling, validation, and idempotent rewards.


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	results.append(_test_atomic_save_and_validation())
	results.append(_test_corrupt_recovery_from_backup())
	results.append(_test_v1_to_v2_migration_and_rewards())

	await tree.process_frame
	return results


static func _test_atomic_save_and_validation() -> Dictionary:
	var path: String = "user://test_p5_save_atomic.cfg"
	_cleanup_save_files(path)

	SaveProfileManager.reset_progress()
	SaveProfileManager.credits = -500
	SaveProfileManager.selected_vehicle_id = "non_existent_car"
	SaveProfileManager.set_upgrade_level("apex_gtr", "engine", 99)
	SaveProfileManager.unlock_achievement("fake_achievement")
	SaveProfileManager.unlock_achievement("first_win")
	var saved_ok: bool = SaveProfileManager.save_profile(path)

	var credits_clamped: bool = (SaveProfileManager.credits == 0)
	var veh_sanitized: bool = (SaveProfileManager.selected_vehicle_id == "apex_gtr")
	var upg_clamped: bool = (int(SaveProfileManager.get_upgrade_levels("apex_gtr")["engine"]) == SaveProfileManager.MAX_UPGRADE_LEVEL)
	var ach_valid: bool = (("first_win" in SaveProfileManager.achievements) and not ("fake_achievement" in SaveProfileManager.achievements))
	var no_tmp_left: bool = not FileAccess.file_exists(path + ".tmp")

	_cleanup_save_files(path)
	SaveProfileManager.reset_progress()

	var ok: bool = (saved_ok and credits_clamped and veh_sanitized and upg_clamped and ach_valid and no_tmp_left)
	return {
		"name": "Stage 5.1: Atomic save & strict profile validation",
		"passed": ok,
		"detail": "saved=%s credits_clamped=%s veh=%s upg=%s ach=%s no_tmp=%s" % [
			str(saved_ok), str(credits_clamped), str(veh_sanitized), str(upg_clamped), str(ach_valid), str(no_tmp_left)
		],
	}


static func _test_corrupt_recovery_from_backup() -> Dictionary:
	var path: String = "user://test_p5_save_recovery.cfg"
	_cleanup_save_files(path)

	SaveProfileManager.reset_progress()
	SaveProfileManager.add_credits(1250)
	SaveProfileManager.save_profile(path)
	# Second save creates the .bak from the first valid save
	SaveProfileManager.add_credits(250)
	SaveProfileManager.save_profile(path)

	# Corrupt the primary save file
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("CORRUPT_GARBAGE_%%%{{{")
	f.close()

	SaveProfileManager.credits = 0
	SaveProfileManager.load_profile(path)
	var recovered_credits: int = SaveProfileManager.credits

	_cleanup_save_files(path)
	SaveProfileManager.reset_progress()

	var ok: bool = (recovered_credits == 1250)
	return {
		"name": "Stage 5.1: Corrupt primary save recovers from .bak",
		"passed": ok,
		"detail": "recovered_credits=%d" % recovered_credits,
	}


static func _test_v1_to_v2_migration_and_rewards() -> Dictionary:
	var path: String = "user://test_p5_save_mig.cfg"
	_cleanup_save_files(path)

	var legacy := ConfigFile.new()
	legacy.set_value("meta", "save_version", 1)
	legacy.set_value("progression", "credits", 600)
	legacy.set_value("progression", "intro_completed", true)
	legacy.set_value("selection", "vehicle_id", "vortex_rs")
	legacy.save(path)

	SaveProfileManager.reset_progress()
	SaveProfileManager.load_profile(path)
	var migrated_ver: bool = (SaveProfileManager.save_version == SaveProfileManager.CURRENT_SAVE_VERSION)
	var kept_credits: bool = (SaveProfileManager.credits == 600)
	var kept_veh: bool = (SaveProfileManager.selected_vehicle_id == "vortex_rs")
	var has_pid: bool = not SaveProfileManager.player_id.is_empty()

	var claim1: bool = SaveProfileManager.claim_event_reward("ev_01", 300)
	var claim2: bool = SaveProfileManager.claim_event_reward("ev_01", 300)
	var reward_ok: bool = (claim1 and not claim2 and SaveProfileManager.credits == 900)

	_cleanup_save_files(path)
	SaveProfileManager.reset_progress()

	var ok: bool = (migrated_ver and kept_credits and kept_veh and has_pid and reward_ok)
	return {
		"name": "Stage 5.1: v1->v2 migration & idempotent event rewards",
		"passed": ok,
		"detail": "ver=%s credits=%s veh=%s pid=%s reward_ok=%s" % [
			str(migrated_ver), str(kept_credits), str(kept_veh), str(has_pid), str(reward_ok)
		],
	}


static func _cleanup_save_files(path: String) -> void:
	for p in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

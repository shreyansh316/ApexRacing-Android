class_name TestPhase5Economy
extends RefCounted

## Integration tests for Stage 5.4: Economy payouts, balance validation,
## duplicate-reward prevention, vehicle ownership, and real upgrade physics effects.


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	results.append(_test_economy_transactions_and_ownership())
	results.append(_test_upgrades_modify_real_sim_config())

	await tree.process_frame
	return results


static func _test_economy_transactions_and_ownership() -> Dictionary:
	SaveProfileManager.reset_progress()
	# Simulate locked vehicle scenario
	SaveProfileManager.unlocked_vehicles = ["apex_gtr"]
	SaveProfileManager.credits = 500

	# Cannot afford Vortex RS (1200 CR)
	var fail_buy: Dictionary = EconomyManager.purchase_vehicle("vortex_rs")
	var rejected_poor: bool = not bool(fail_buy["ok"])

	# Grant credits and buy Vortex RS
	SaveProfileManager.add_credits(800)
	var ok_buy: Dictionary = EconomyManager.purchase_vehicle("vortex_rs")
	var owned_now: bool = EconomyManager.is_vehicle_owned("vortex_rs") and SaveProfileManager.credits == 100

	# Invalid upgrade (only 100 CR left, upgrade costs 250 CR)
	var fail_upg: Dictionary = EconomyManager.purchase_upgrade("vortex_rs", "engine")
	var upg_rejected: bool = not bool(fail_upg["ok"])

	SaveProfileManager.reset_progress()

	var ok: bool = (rejected_poor and bool(ok_buy["ok"]) and owned_now and upg_rejected)
	return {
		"name": "Stage 5.4: Economy balance checks & vehicle ownership",
		"passed": ok,
		"detail": "poor_rej=%s buy=%s owned=%s upg_rej=%s" % [
			str(rejected_poor), str(ok_buy["ok"]), str(owned_now), str(upg_rejected)
		],
	}


static func _test_upgrades_modify_real_sim_config() -> Dictionary:
	SaveProfileManager.reset_progress()
	var stock_cfg: SimHandlingConfig = VehicleCatalog.load_config_for_id("apex_gtr")
	var base_torque: float = stock_cfg.peak_engine_torque_nm
	var base_brake: float = stock_cfg.max_brake_torque_nm
	var base_grip: float = stock_cfg.peak_tire_grip

	SaveProfileManager.add_credits(2000)
	var u_eng: Dictionary = EconomyManager.purchase_upgrade("apex_gtr", "engine")
	var u_brk: Dictionary = EconomyManager.purchase_upgrade("apex_gtr", "brakes")
	var u_tir: Dictionary = EconomyManager.purchase_upgrade("apex_gtr", "tires")

	var upg_cfg: SimHandlingConfig = VehicleCatalog.load_config_for_id("apex_gtr")
	EconomyManager.apply_upgrades_to_config(upg_cfg, "apex_gtr")

	var torque_up: bool = upg_cfg.peak_engine_torque_nm > base_torque
	var brake_up: bool = upg_cfg.max_brake_torque_nm > base_brake
	var grip_up: bool = upg_cfg.peak_tire_grip > base_grip

	SaveProfileManager.reset_progress()

	var ok: bool = (bool(u_eng["ok"]) and bool(u_brk["ok"]) and bool(u_tir["ok"]) and torque_up and brake_up and grip_up)
	return {
		"name": "Stage 5.4: Upgrades modify real SimHandlingConfig parameters",
		"passed": ok,
		"detail": "torque=%.0f->%.0f brake=%.0f->%.0f grip=%.2f->%.2f" % [
			base_torque, upg_cfg.peak_engine_torque_nm,
			base_brake, upg_cfg.max_brake_torque_nm,
			base_grip, upg_cfg.peak_tire_grip
		],
	}

class_name EconomyManager
extends RefCounted

## Offline-first economy, vehicle ownership, validated transactions,
## bounded performance upgrades, and race reward/achievement evaluation.

const UPGRADE_COSTS: Array[int] = [250, 500, 900]
const VEHICLE_PRICES: Dictionary = {
	"apex_gtr": 0,
	"vortex_rs": 1200,
	"titan_v8": 1800,
}


static func get_vehicle_price(vehicle_id: String) -> int:
	return int(VEHICLE_PRICES.get(vehicle_id, 1500))


static func is_vehicle_owned(vehicle_id: String) -> bool:
	return vehicle_id in SaveProfileManager.unlocked_vehicles


static func purchase_vehicle(vehicle_id: String) -> Dictionary:
	if not SaveProfileManager._is_valid_vehicle_id(vehicle_id):
		return {"ok": false, "reason": "Unknown vehicle"}
	if is_vehicle_owned(vehicle_id):
		return {"ok": false, "reason": "Already owned"}
	var price: int = get_vehicle_price(vehicle_id)
	if not SaveProfileManager.spend_credits(price):
		return {"ok": false, "reason": "Insufficient credits"}
	SaveProfileManager.unlocked_vehicles.append(vehicle_id)
	SaveProfileManager.set_selected_vehicle(vehicle_id)
	if SaveProfileManager.unlocked_vehicles.size() >= VehicleCatalog.get_all().size():
		SaveProfileManager.unlock_achievement("collector_all_cars")
	SaveProfileManager.save_profile()
	return {"ok": true, "price": price}


static func get_next_upgrade_cost(vehicle_id: String, category: String) -> int:
	var levels: Dictionary = SaveProfileManager.get_upgrade_levels(vehicle_id)
	var cur: int = int(levels.get(category, 0))
	if cur >= SaveProfileManager.MAX_UPGRADE_LEVEL:
		return -1
	return UPGRADE_COSTS[clampi(cur, 0, UPGRADE_COSTS.size() - 1)]


static func purchase_upgrade(vehicle_id: String, category: String) -> Dictionary:
	if not is_vehicle_owned(vehicle_id):
		return {"ok": false, "reason": "Vehicle not owned"}
	if not (category in SaveProfileManager.UPGRADE_CATEGORIES):
		return {"ok": false, "reason": "Invalid upgrade category"}
	var levels: Dictionary = SaveProfileManager.get_upgrade_levels(vehicle_id)
	var cur: int = int(levels.get(category, 0))
	if cur >= SaveProfileManager.MAX_UPGRADE_LEVEL:
		return {"ok": false, "reason": "Already max level"}
	var cost: int = UPGRADE_COSTS[cur]
	if not SaveProfileManager.spend_credits(cost):
		return {"ok": false, "reason": "Insufficient credits"}
	SaveProfileManager.set_upgrade_level(vehicle_id, category, cur + 1)
	return {"ok": true, "new_level": cur + 1, "cost": cost}


static func apply_upgrades_to_config(cfg: SimHandlingConfig, vehicle_id: String) -> SimHandlingConfig:
	if cfg == null:
		return cfg
	var levels: Dictionary = SaveProfileManager.get_upgrade_levels(vehicle_id)
	var eng_lvl: int = clampi(int(levels.get("engine", 0)), 0, 3)
	var trn_lvl: int = clampi(int(levels.get("transmission", 0)), 0, 3)
	var brk_lvl: int = clampi(int(levels.get("brakes", 0)), 0, 3)
	var sus_lvl: int = clampi(int(levels.get("suspension", 0)), 0, 3)
	var tir_lvl: int = clampi(int(levels.get("tires", 0)), 0, 3)

	cfg.peak_engine_torque_nm *= (1.0 + 0.06 * float(eng_lvl))
	cfg.final_drive_ratio *= (1.0 + 0.04 * float(trn_lvl))
	cfg.max_brake_torque_nm *= (1.0 + 0.08 * float(brk_lvl))
	cfg.spring_stiffness *= (1.0 + 0.06 * float(sus_lvl))
	cfg.anti_roll_stiffness *= (1.0 + 0.06 * float(sus_lvl))
	cfg.peak_tire_grip *= (1.0 + 0.04 * float(tir_lvl))
	cfg.asphalt_grip *= (1.0 + 0.03 * float(tir_lvl))
	return cfg


static func award_race_completion(
	rm: RaceManager,
	player_pos: int,
	best_lap: float,
	mode_eval: Dictionary
) -> Dictionary:
	var earned: int = 0
	var podium_table: Array[int] = [250, 150, 100, 60]
	var mode_passed: bool = bool(mode_eval.get("passed", true))

	# Stats
	var st: Dictionary = SaveProfileManager.driver_stats
	st["races_completed"] = int(st.get("races_completed", 0)) + 1
	if player_pos == 1:
		st["wins"] = int(st.get("wins", 0)) + 1
	if player_pos <= 3:
		st["podiums"] = int(st.get("podiums", 0)) + 1
	if rm != null and rm.mode_controller != null:
		if rm.mode_controller.clean_lap_valid:
			st["clean_laps"] = int(st.get("clean_laps", 0)) + 1
		st["total_overtakes"] = int(st.get("total_overtakes", 0)) + rm.mode_controller.overtakes_completed

	var base_cr: int = podium_table[clampi(player_pos - 1, 0, podium_table.size() - 1)]
	if not mode_passed:
		base_cr = 40
	if SaveProfileManager.add_credits(base_cr):
		earned += base_cr

	# Career event completion & one-time bonus
	var ev_id: String = GameManager.active_career_event_id
	if not ev_id.is_empty():
		var ev: CareerEventConfig = CareerCatalog.get_by_id(ev_id)
		var qualified: bool = mode_passed and (ev.ai_count == 0 or player_pos <= 3)
		if ev != null and qualified:
			SaveProfileManager.mark_event_completed(ev_id)
			if SaveProfileManager.claim_event_reward(ev_id, ev.reward_credits):
				earned += ev.reward_credits
			if ev.chapter >= SaveProfileManager.career_chapter and ev.chapter < 3:
				SaveProfileManager.career_chapter = ev.chapter + 1

	# Best lap record
	var new_record: bool = SaveProfileManager.record_best_lap(SaveProfileManager.selected_circuit_id, best_lap)

	# Verified Achievements
	SaveProfileManager.unlock_achievement("first_finish")
	if player_pos <= 3:
		SaveProfileManager.unlock_achievement("first_podium")
	if player_pos == 1:
		SaveProfileManager.unlock_achievement("first_win")
	if GameManager.active_world.weather in [WorldConditionConfig.WeatherType.LIGHT_RAIN, WorldConditionConfig.WeatherType.HEAVY_RAIN] and player_pos == 1:
		SaveProfileManager.unlock_achievement("rain_master")
	if GameManager.active_world.time_of_day == WorldConditionConfig.TimeOfDay.NIGHT and player_pos == 1:
		SaveProfileManager.unlock_achievement("night_runner")
	if int(st.get("clean_laps", 0)) >= 1 and rm != null and rm.mode_controller != null and rm.mode_controller.config != null and rm.mode_controller.config.require_clean_lap and mode_passed:
		SaveProfileManager.unlock_achievement("clean_lap_master")
	if int(st.get("total_overtakes", 0)) >= 5:
		SaveProfileManager.unlock_achievement("overtake_specialist")

	SaveProfileManager.save_profile()
	return {
		"earned_credits": earned,
		"new_record": new_record,
	}

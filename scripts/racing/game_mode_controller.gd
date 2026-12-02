class_name GameModeController
extends Node

## Evaluates mode-specific rules (overtakes, clean-lap off-track/collision, championship points)
## on top of the shared RaceManager / RaceProgressManager lifecycle.

var config: GameModeConfig = null
var overtakes_completed: int = 0
var clean_lap_valid: bool = true
var invalid_reason: String = ""
var mode_objective_passed: bool = true

var _player_vehicle: RigidBody3D = null
var _prev_player_pos: int = 1


func setup(mode_cfg: GameModeConfig, player_vehicle: RigidBody3D) -> void:
	config = mode_cfg
	_player_vehicle = player_vehicle
	overtakes_completed = 0
	clean_lap_valid = true
	invalid_reason = ""
	mode_objective_passed = true
	_prev_player_pos = (1 + config.ai_count) if config.mode_type == GameModeConfig.ModeType.OVERTAKING_CHALLENGE else 1

	if _player_vehicle != null and not _player_vehicle.is_connected("collided", _on_player_collided):
		_player_vehicle.connect("collided", _on_player_collided)


func update_mode_rules() -> void:
	if config == null or _player_vehicle == null:
		return
	if config.require_clean_lap and clean_lap_valid and _player_vehicle.has_method("get_telemetry"):
		var tel: Dictionary = _player_vehicle.call("get_telemetry")
		var surf: StringName = tel.get("surface", &"asphalt")
		if surf == &"grass":
			clean_lap_valid = false
			invalid_reason = "Off-Track"


func on_standings_updated(standings: Array[Dictionary]) -> void:
	for entry in standings:
		if entry["is_player"]:
			var new_pos: int = int(entry["position"])
			if new_pos < _prev_player_pos:
				overtakes_completed += (_prev_player_pos - new_pos)
			_prev_player_pos = new_pos
			break


func evaluate_finish(_player_pos: int, standings: Array[Dictionary] = []) -> Dictionary:
	if config == null:
		return {"mode_name": "Quick Race", "summary": ""}

	var summary: String = ""
	match config.mode_type:
		GameModeConfig.ModeType.CLEAN_LAP_CHALLENGE:
			mode_objective_passed = clean_lap_valid
			if clean_lap_valid:
				summary = "Clean Run: PASSED"
			else:
				summary = "Clean Run: FAILED (%s)" % (invalid_reason if not invalid_reason.is_empty() else "Collision")
		GameModeConfig.ModeType.OVERTAKING_CHALLENGE:
			mode_objective_passed = overtakes_completed >= config.overtake_target
			summary = "Overtakes: %d / %d (%s)" % [
				overtakes_completed,
				config.overtake_target,
				"PASSED" if mode_objective_passed else "TRY AGAIN"
			]
		GameModeConfig.ModeType.CHAMPIONSHIP:
			var earned: int = GameManager.record_championship_round(standings)
			summary = "Round %d/%d  (+%d pts, Total: %d)" % [
				GameManager.championship_round,
				config.championship_rounds,
				earned,
				GameManager.championship_total_points
			]
		_:
			summary = "Mode: %s" % config.mode_name

	return {
		"mode_name": config.mode_name,
		"objective_passed": mode_objective_passed,
		"summary": summary,
	}


func get_hud_status_text() -> String:
	if config == null:
		return ""
	match config.mode_type:
		GameModeConfig.ModeType.CLEAN_LAP_CHALLENGE:
			return "CLEAN RUN" if clean_lap_valid else ("INVALID (%s)" % invalid_reason)
		GameModeConfig.ModeType.OVERTAKING_CHALLENGE:
			return "OVERTAKES: %d / %d" % [overtakes_completed, config.overtake_target]
		GameModeConfig.ModeType.CHAMPIONSHIP:
			return "ROUND %d / %d" % [GameManager.championship_round, config.championship_rounds]
	return ""


func _on_player_collided(_impact_speed: float) -> void:
	if config != null and config.require_clean_lap and clean_lap_valid:
		clean_lap_valid = false
		invalid_reason = "Collision"

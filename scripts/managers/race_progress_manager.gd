class_name RaceProgressManager
extends Node

## Tracks ordered checkpoint validation, lap counting, race standings, and finish detection.

signal lap_completed(vehicle: RigidBody3D, completed_lap: int, lap_time: float)
signal racer_finished(vehicle: RigidBody3D, finish_time: float)
signal standings_updated(standings: Array[Dictionary])
signal invalid_checkpoint_rejected(vehicle: RigidBody3D, got_idx: int, expected_idx: int)

var total_laps: int = GameConstants.DEFAULT_TOTAL_LAPS
var _checkpoints: Array[CheckpointGate] = []
var _racers: Dictionary = {} # instance_id -> Dictionary


func setup(
	vehicles: Array[RigidBody3D],
	checkpoints: Array[CheckpointGate],
	laps: int
) -> void:
	total_laps = maxi(laps, 1)
	_checkpoints = checkpoints
	_racers.clear()

	for gate in _checkpoints:
		if not gate.vehicle_passed.is_connected(_on_checkpoint_passed):
			gate.vehicle_passed.connect(_on_checkpoint_passed)

	for i in range(vehicles.size()):
		var v: RigidBody3D = vehicles[i]
		_racers[v.get_instance_id()] = {
			"vehicle": v,
			"name": str(v.get("racer_name")),
			"is_player": bool(v.get("is_player")),
			"current_lap": 0, # 0 = before crossing start line for lap 1
			"next_checkpoint": 0,
			"checkpoints_completed": 0,
			"lap_start_time": 0.0,
			"best_lap_time": 0.0,
			"finished": false,
			"finish_time": 0.0,
			"position": i + 1,
		}


func process_checkpoint(vehicle: RigidBody3D, checkpoint_index: int, race_time: float) -> bool:
	var id: int = vehicle.get_instance_id()
	if not _racers.has(id):
		return false

	var state: Dictionary = _racers[id]
	if state["finished"]:
		return false

	var expected: int = state["next_checkpoint"]
	if checkpoint_index != expected:
		invalid_checkpoint_rejected.emit(vehicle, checkpoint_index, expected)
		return false

	var total_cp: int = _checkpoints.size()
	if state["current_lap"] == 0 and checkpoint_index == 0:
		state["current_lap"] = 1
		state["next_checkpoint"] = 1 % total_cp
		state["lap_start_time"] = race_time
		state["checkpoints_completed"] = 1
		return true

	if checkpoint_index == 0 and state["current_lap"] >= 1:
		var lap_time: float = race_time - float(state["lap_start_time"])
		if state["best_lap_time"] <= 0.0 or lap_time < float(state["best_lap_time"]):
			state["best_lap_time"] = lap_time

		var completed_lap: int = state["current_lap"]
		lap_completed.emit(vehicle, completed_lap, lap_time)

		if completed_lap >= total_laps:
			state["finished"] = true
			state["finish_time"] = race_time
			state["checkpoints_completed"] += 1
			racer_finished.emit(vehicle, race_time)
			return true

		state["current_lap"] += 1
		state["next_checkpoint"] = 1 % total_cp
		state["lap_start_time"] = race_time
		state["checkpoints_completed"] += 1
		return true

	state["next_checkpoint"] = (checkpoint_index + 1) % total_cp
	state["checkpoints_completed"] += 1
	return true


func update_standings() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id in _racers:
		var state: Dictionary = _racers[id]
		var v: RigidBody3D = state["vehicle"]
		var next_cp_idx: int = state["next_checkpoint"]
		var dist_to_next: float = 0.0
		if next_cp_idx >= 0 and next_cp_idx < _checkpoints.size():
			dist_to_next = v.global_position.distance_to(_checkpoints[next_cp_idx].global_position)
		state["dist_to_next"] = dist_to_next
		list.append(state)

	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["finished"] != b["finished"]:
			return a["finished"]
		if a["finished"] and b["finished"]:
			return float(a["finish_time"]) < float(b["finish_time"])
		if a["checkpoints_completed"] != b["checkpoints_completed"]:
			return int(a["checkpoints_completed"]) > int(b["checkpoints_completed"])
		return float(a["dist_to_next"]) < float(b["dist_to_next"])
	)

	for i in range(list.size()):
		list[i]["position"] = i + 1

	standings_updated.emit(list)
	return list


func get_racer_state(vehicle: RigidBody3D) -> Dictionary:
	var id: int = vehicle.get_instance_id()
	return _racers.get(id, {})


func all_racers_finished() -> bool:
	if _racers.is_empty():
		return false
	for id in _racers:
		if not bool(_racers[id]["finished"]):
			return false
	return true


func _on_checkpoint_passed(checkpoint_index: int, vehicle: RigidBody3D) -> void:
	var race_manager := get_parent()
	var race_time: float = 0.0
	if race_manager != null and race_manager.has_method("get_race_time"):
		race_time = race_manager.get_race_time()
	process_checkpoint(vehicle, checkpoint_index, race_time)

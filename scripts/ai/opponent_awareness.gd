class_name OpponentAwareness
extends RefCounted

## Scans nearby vehicles for ahead blockers and trailing challengers.


static func scan(
	ego: RigidBody3D,
	all_vehicles: Array[RigidBody3D],
	trigger_dist: float
) -> Dictionary:
	var fwd: Vector3 = ego.global_transform.basis.z
	var right: Vector3 = ego.global_transform.basis.x
	var ego_speed: float = float(ego.call("get_speed_ms")) if ego.has_method("get_speed_ms") else 0.0

	var closest_ahead: RigidBody3D = null
	var ahead_dist: float = INF
	var ahead_lateral: float = 0.0
	var closing_speed: float = 0.0

	var closest_behind: RigidBody3D = null
	var behind_dist: float = INF
	var behind_lateral: float = 0.0

	for other in all_vehicles:
		if other == ego or not is_instance_valid(other):
			continue
		var diff: Vector3 = other.global_position - ego.global_position
		var dist: float = diff.length()
		var fwd_proj: float = diff.dot(fwd)
		var lat_proj: float = diff.dot(right)

		if fwd_proj > 0.5 and dist < trigger_dist and absf(lat_proj) < 3.8:
			if dist < ahead_dist:
				ahead_dist = dist
				closest_ahead = other
				ahead_lateral = lat_proj
				var other_spd: float = float(other.call("get_speed_ms")) if other.has_method("get_speed_ms") else 0.0
				closing_speed = ego_speed - other_spd
		elif fwd_proj < -1.0 and dist < 14.0 and absf(lat_proj) < 4.5:
			if dist < behind_dist:
				behind_dist = dist
				closest_behind = other
				behind_lateral = lat_proj

	return {
		"ahead": closest_ahead,
		"ahead_dist": ahead_dist,
		"ahead_lateral": ahead_lateral,
		"closing_speed": closing_speed,
		"behind": closest_behind,
		"behind_dist": behind_dist,
		"behind_lateral": behind_lateral,
	}

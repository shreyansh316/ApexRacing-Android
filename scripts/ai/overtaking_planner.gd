class_name OvertakingPlanner
extends RefCounted

## Computes target lateral lane offset from OpponentAwareness and AIPersonalityProfile.


static func compute_lane_offset(
	base_lane: float,
	awareness: Dictionary,
	profile: AIPersonalityProfile
) -> float:
	var ahead: RigidBody3D = awareness["ahead"]
	if ahead != null:
		var lat: float = float(awareness["ahead_lateral"])
		var dist: float = float(awareness["ahead_dist"])
		var closing: float = float(awareness["closing_speed"])

		# Calculated waits for positive closing speed or close gap; Aggressive attacks early
		var should_pass: bool = true
		if profile.personality_type == AIPersonalityProfile.PersonalityType.CALCULATED:
			should_pass = (closing > 0.5 or dist < 11.0)
		elif profile.personality_type == AIPersonalityProfile.PersonalityType.DEFENSIVE:
			should_pass = (dist < 10.0)

		if should_pass:
			var side_shift: float = 3.2 + profile.overtake_aggression * 1.6
			return clampf(-side_shift if lat >= 0.0 else side_shift, -4.4, 4.4)

	# Defensive positioning when a rival is close behind
	var behind: RigidBody3D = awareness["behind"]
	if behind != null and profile.defensive_strength >= 0.5:
		var b_lat: float = float(awareness["behind_lateral"])
		return clampf(b_lat * 0.65 * profile.defensive_strength, -3.5, 3.5)

	return clampf(base_lane, -4.2, 4.2)

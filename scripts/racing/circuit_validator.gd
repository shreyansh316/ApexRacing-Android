class_name CircuitValidator
extends RefCounted

## Validates generated circuits for continuity, checkpoints, grid slots,
## AI waypoints, barrier colliders, and surface_type metadata.


static func validate(track_manager: TrackManager) -> Dictionary:
	var errors: Array[String] = []
	if track_manager.curve == null or track_manager.total_length < 100.0:
		errors.append("Invalid curve or track length")
	if track_manager.checkpoints.size() < 4:
		errors.append("Insufficient checkpoints")
	if track_manager.grid_transforms.size() < 4:
		errors.append("Insufficient starting grid transforms")
	if track_manager.waypoints.size() < 12:
		errors.append("Insufficient AI waypoints")

	for node_name in ["GroundPlane", "RoadCollider", "CurbCollider"]:
		var n := track_manager.get_node_or_null(node_name)
		if n == null or not n.has_meta("surface_type"):
			errors.append("Missing surface_type collider: %s" % node_name)

	if track_manager.get_node_or_null("TrackBarriers") == null:
		errors.append("Missing TrackBarriers")

	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"total_length": track_manager.total_length,
		"checkpoint_count": track_manager.checkpoints.size(),
		"waypoint_count": track_manager.waypoints.size(),
	}

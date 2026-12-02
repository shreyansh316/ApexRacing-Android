class_name TrackMinimap
extends Control

## Real-time 2D circuit minimap rendered from TrackManager's baked Curve3D
## and live vehicle transforms.

var _points_2d: PackedVector2Array = PackedVector2Array()
var _bounds_min: Vector2 = Vector2.ZERO
var _bounds_size: Vector2 = Vector2.ONE
var _racer_dots: Array[Dictionary] = []


func set_track_curve(curve: Curve3D) -> void:
	_points_2d.clear()
	if curve == null or curve.get_baked_length() <= 1.0:
		queue_redraw()
		return

	var baked: PackedVector3Array = curve.get_baked_points()
	if baked.is_empty():
		queue_redraw()
		return

	var min_x: float = INF
	var max_x: float = -INF
	var min_z: float = INF
	var max_z: float = -INF
	var step: int = maxi(1, baked.size() / 90)
	for i in range(0, baked.size(), step):
		var p: Vector3 = baked[i]
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z)
		max_z = maxf(max_z, p.z)
		_points_2d.append(Vector2(p.x, p.z))

	_bounds_min = Vector2(min_x, min_z)
	_bounds_size = Vector2(maxf(1.0, max_x - min_x), maxf(1.0, max_z - min_z))
	queue_redraw()


func update_racers(vehicles: Array, player_vehicle: Node3D) -> void:
	_racer_dots.clear()
	for v in vehicles:
		if v == null or not is_instance_valid(v):
			continue
		var n3 := v as Node3D
		var pos: Vector3 = n3.global_position if n3.is_inside_tree() else n3.position
		_racer_dots.append({
			"pos2d": Vector2(pos.x, pos.z),
			"is_player": (v == player_vehicle),
		})
	queue_redraw()


func _world_to_map(p2: Vector2) -> Vector2:
	var pad: float = 12.0
	var avail: Vector2 = Vector2(maxf(10.0, size.x - pad * 2.0), maxf(10.0, size.y - pad * 2.0))
	var scale_f: float = minf(avail.x / _bounds_size.x, avail.y / _bounds_size.y)
	var centered_offset: Vector2 = (avail - _bounds_size * scale_f) * 0.5
	return Vector2(pad, pad) + centered_offset + (p2 - _bounds_min) * scale_f


func _draw() -> void:
	if _points_2d.size() < 3:
		return

	var mapped := PackedVector2Array()
	mapped.resize(_points_2d.size())
	for i in range(_points_2d.size()):
		mapped[i] = _world_to_map(_points_2d[i])
	# Close loop visually
	mapped.append(mapped[0])

	draw_polyline(mapped, Color(0.08, 0.14, 0.25, 0.9), 7.0, true)
	draw_polyline(mapped, Color(0.36, 0.58, 0.95, 0.95), 3.0, true)

	for dot in _racer_dots:
		var pt: Vector2 = _world_to_map(dot["pos2d"])
		if dot["is_player"]:
			draw_circle(pt, 5.5, Color(0.96, 0.62, 0.04, 1.0))
			draw_circle(pt, 2.5, Color(1.0, 1.0, 1.0, 1.0))
		else:
			draw_circle(pt, 4.0, Color(0.86, 0.20, 0.24, 0.95))

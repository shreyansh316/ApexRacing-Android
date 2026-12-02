class_name TrackBuilder
extends RefCounted

## Procedurally generates the closed racing circuit: road surface, curbs,
## collision barriers, start/finish gantry, ordered checkpoints, grid slots,
## AI waypoints, and mobile-optimized trackside environment.


static func build_track(root: Node3D, config: TrackConfig, quality_level: int) -> Dictionary:
	var curve := _build_closed_curve(config.control_points)
	var total_length: float = curve.get_baked_length()
	var n: int = maxi(config.sample_segments, 60)

	var points: Array[Vector3] = []
	var tangents: Array[Vector3] = []
	var rights: Array[Vector3] = []

	for i in range(n):
		var d: float = (float(i) / float(n)) * total_length
		var p: Vector3 = curve.sample_baked(d, true)
		var p_next: Vector3 = curve.sample_baked(fposmod(d + 1.5, total_length), true)
		var fwd: Vector3 = (p_next - p)
		fwd.y = 0.0
		if fwd.length_squared() < 0.0001:
			fwd = Vector3.BACK
		fwd = fwd.normalized()
		var right: Vector3 = Vector3.UP.cross(fwd).normalized()
		points.append(p)
		tangents.append(fwd)
		rights.append(right)

	_build_ground_plane(root, config)
	_build_road_and_curbs(root, points, rights, config)
	_build_barriers(root, points, rights, config)
	_build_start_finish_gantry(root, points[0], tangents[0], rights[0], config.road_width)

	var checkpoints: Array[CheckpointGate] = _build_checkpoints(root, curve, total_length, config)
	var grid_transforms: Array[Transform3D] = _build_starting_grid(curve, total_length)
	var waypoints: Array[Dictionary] = _build_ai_waypoints(points, tangents, n)

	_build_environment_props(root, points, tangents, rights, config, quality_level)

	return {
		"curve": curve,
		"total_length": total_length,
		"checkpoints": checkpoints,
		"grid_transforms": grid_transforms,
		"waypoints": waypoints,
	}


static func _build_closed_curve(control_pts: PackedVector3Array) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	var count: int = control_pts.size()
	for i in range(count):
		var p_prev: Vector3 = control_pts[(i - 1 + count) % count]
		var p_curr: Vector3 = control_pts[i]
		var p_next: Vector3 = control_pts[(i + 1) % count]
		var tangent: Vector3 = (p_next - p_prev) * 0.28
		curve.add_point(p_curr, -tangent, tangent)
	# Close the loop smoothly by duplicating point 0
	var p0_prev: Vector3 = control_pts[count - 1]
	var p0: Vector3 = control_pts[0]
	var p0_next: Vector3 = control_pts[1]
	var t0: Vector3 = (p0_next - p0_prev) * 0.28
	curve.add_point(p0, -t0, t0)
	return curve


static func _build_ground_plane(root: Node3D, config: TrackConfig) -> void:
	var ground_body := StaticBody3D.new()
	ground_body.name = "GroundPlane"
	ground_body.collision_layer = GameConstants.LAYER_WORLD
	ground_body.collision_mask = 0
	ground_body.set_meta("surface_type", config.runoff_surface_type)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(800.0, 1.0, 800.0)
	col.shape = box
	col.position = Vector3(0.0, -0.5, 0.0)
	ground_body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(800.0, 800.0)
	mesh_inst.mesh = plane
	mesh_inst.position = Vector3(0.0, -0.02, 0.0)
	var grass_mat := StandardMaterial3D.new()
	grass_mat.albedo_color = config.ground_color
	grass_mat.roughness = 0.95
	mesh_inst.material_override = grass_mat
	ground_body.add_child(mesh_inst)

	root.add_child(ground_body)


static func _build_road_and_curbs(
	root: Node3D,
	points: Array[Vector3],
	rights: Array[Vector3],
	config: TrackConfig
) -> void:
	var n: int = points.size()
	var half_w: float = config.road_width * 0.5
	var curb_w: float = config.curb_width

	var st_road := SurfaceTool.new()
	st_road.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_curb_a := SurfaceTool.new()
	st_curb_a.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_curb_b := SurfaceTool.new()
	st_curb_b.begin(Mesh.PRIMITIVE_TRIANGLES)

	var road_faces := PackedVector3Array()
	var curb_faces := PackedVector3Array()

	for i in range(n):
		var i_next: int = (i + 1) % n
		var p0: Vector3 = points[i]
		var p1: Vector3 = points[i_next]
		var r0: Vector3 = rights[i]
		var r1: Vector3 = rights[i_next]

		var l0: Vector3 = p0 - r0 * half_w + Vector3(0, 0.02, 0)
		var rr0: Vector3 = p0 + r0 * half_w + Vector3(0, 0.02, 0)
		var l1: Vector3 = p1 - r1 * half_w + Vector3(0, 0.02, 0)
		var rr1: Vector3 = p1 + r1 * half_w + Vector3(0, 0.02, 0)

		_add_quad(st_road, l0, rr0, rr1, l1, Vector3.UP)
		_add_quad_to_faces(road_faces, l0, rr0, rr1, l1)

		# Alternating red/white curbs on both sides
		var target_st: SurfaceTool = st_curb_a if (i % 2 == 0) else st_curb_b
		var cl0_in: Vector3 = p0 - r0 * half_w + Vector3(0, 0.03, 0)
		var cl0_out: Vector3 = p0 - r0 * (half_w + curb_w) + Vector3(0, 0.03, 0)
		var cl1_in: Vector3 = p1 - r1 * half_w + Vector3(0, 0.03, 0)
		var cl1_out: Vector3 = p1 - r1 * (half_w + curb_w) + Vector3(0, 0.03, 0)
		_add_quad(target_st, cl0_out, cl0_in, cl1_in, cl1_out, Vector3.UP)
		_add_quad_to_faces(curb_faces, cl0_out, cl0_in, cl1_in, cl1_out)

		var cr0_in: Vector3 = p0 + r0 * half_w + Vector3(0, 0.03, 0)
		var cr0_out: Vector3 = p0 + r0 * (half_w + curb_w) + Vector3(0, 0.03, 0)
		var cr1_in: Vector3 = p1 + r1 * half_w + Vector3(0, 0.03, 0)
		var cr1_out: Vector3 = p1 + r1 * (half_w + curb_w) + Vector3(0, 0.03, 0)
		_add_quad(target_st, cr0_in, cr0_out, cr1_out, cr1_in, Vector3.UP)
		_add_quad_to_faces(curb_faces, cr0_in, cr0_out, cr1_out, cr1_in)

	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.16, 0.17, 0.19)
	road_mat.roughness = 0.88
	var road_mi := MeshInstance3D.new()
	road_mi.name = "RoadMesh"
	road_mi.mesh = st_road.commit()
	road_mi.material_override = road_mat
	root.add_child(road_mi)

	var curb_red := StandardMaterial3D.new()
	curb_red.albedo_color = Color(0.85, 0.15, 0.15)
	curb_red.roughness = 0.7
	var curb_a_mi := MeshInstance3D.new()
	curb_a_mi.name = "CurbsRed"
	curb_a_mi.mesh = st_curb_a.commit()
	curb_a_mi.material_override = curb_red
	root.add_child(curb_a_mi)

	var curb_white := StandardMaterial3D.new()
	curb_white.albedo_color = Color(0.92, 0.92, 0.92)
	curb_white.roughness = 0.7
	var curb_b_mi := MeshInstance3D.new()
	curb_b_mi.name = "CurbsWhite"
	curb_b_mi.mesh = st_curb_b.commit()
	curb_b_mi.material_override = curb_white
	root.add_child(curb_b_mi)

	_add_surface_collider(root, "RoadCollider", road_faces, &"asphalt")
	_add_surface_collider(root, "CurbCollider", curb_faces, &"curb")


static func _add_surface_collider(
	root: Node3D,
	body_name: String,
	faces: PackedVector3Array,
	surface_type: StringName
) -> void:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = GameConstants.LAYER_WORLD
	body.collision_mask = 0
	body.set_meta("surface_type", surface_type)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	root.add_child(body)


static func _build_barriers(
	root: Node3D,
	points: Array[Vector3],
	rights: Array[Vector3],
	config: TrackConfig
) -> void:
	var n: int = points.size()
	var offset: float = config.road_width * 0.5 + config.barrier_offset
	var thickness: float = 0.45
	var h: float = config.barrier_height

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var barrier_body := StaticBody3D.new()
	barrier_body.name = "TrackBarriers"
	barrier_body.collision_layer = GameConstants.LAYER_BARRIERS
	barrier_body.collision_mask = 0

	var col_faces := PackedVector3Array()

	for i in range(n):
		var i_next: int = (i + 1) % n
		var p0: Vector3 = points[i]
		var p1: Vector3 = points[i_next]
		var r0: Vector3 = rights[i]
		var r1: Vector3 = rights[i_next]

		for side in [-1.0, 1.0]:
			var b0_in: Vector3 = p0 + r0 * (offset * side)
			var b1_in: Vector3 = p1 + r1 * (offset * side)
			var t0_in: Vector3 = b0_in + Vector3(0, h, 0)
			var t1_in: Vector3 = b1_in + Vector3(0, h, 0)

			var b0_out: Vector3 = p0 + r0 * ((offset + thickness) * side)
			var b1_out: Vector3 = p1 + r1 * ((offset + thickness) * side)
			var t0_out: Vector3 = b0_out + Vector3(0, h, 0)
			var t1_out: Vector3 = b1_out + Vector3(0, h, 0)

			var inward: Vector3 = -r0 * side
			var outward: Vector3 = r0 * side

			if side > 0.0:
				# Inner face, outer face, and top cap with proper CCW winding
				_add_quad(st, b0_in, b1_in, t1_in, t0_in, inward)
				_add_quad(st, b1_out, b0_out, t0_out, t1_out, outward)
				_add_quad(st, t0_in, t1_in, t1_out, t0_out, Vector3.UP)
				_add_quad_to_faces(col_faces, b0_in, b1_in, t1_in, t0_in)
			else:
				_add_quad(st, b1_in, b0_in, t0_in, t1_in, inward)
				_add_quad(st, b0_out, b1_out, t1_out, t0_out, outward)
				_add_quad(st, t1_in, t0_in, t0_out, t1_out, Vector3.UP)
				_add_quad_to_faces(col_faces, b1_in, b0_in, t0_in, t1_in)

	var barrier_mat := StandardMaterial3D.new()
	barrier_mat.albedo_color = Color(0.75, 0.78, 0.82)
	barrier_mat.metallic = 0.25
	barrier_mat.roughness = 0.6
	barrier_mat.cull_mode = BaseMaterial3D.CULL_BACK

	var barrier_mi := MeshInstance3D.new()
	barrier_mi.name = "BarrierMesh"
	barrier_mi.mesh = st.commit()
	barrier_mi.material_override = barrier_mat
	barrier_body.add_child(barrier_mi)

	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(col_faces)
	var col := CollisionShape3D.new()
	col.shape = concave
	barrier_body.add_child(col)

	root.add_child(barrier_body)


static func _build_start_finish_gantry(
	root: Node3D,
	origin: Vector3,
	fwd: Vector3,
	right: Vector3,
	road_width: float
) -> void:
	var gantry := Node3D.new()
	gantry.name = "StartFinishGantry"
	var basis := Basis(right, Vector3.UP, fwd)
	gantry.transform = Transform3D(basis, origin)

	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.85, 0.2, 0.2)
	post_mat.roughness = 0.4

	var banner_mat := StandardMaterial3D.new()
	banner_mat.albedo_color = Color(0.1, 0.12, 0.16)
	banner_mat.roughness = 0.3

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.95, 0.95, 0.95)

	var half_w: float = road_width * 0.5 + 0.8
	_add_box_child(gantry, Vector3(0.6, 5.5, 0.6), Vector3(-half_w, 2.75, 0), post_mat)
	_add_box_child(gantry, Vector3(0.6, 5.5, 0.6), Vector3(half_w, 2.75, 0), post_mat)
	_add_box_child(gantry, Vector3(road_width + 2.4, 1.1, 0.7), Vector3(0, 5.2, 0), banner_mat)

	# Start/Finish road line
	var checker_count: int = 10
	var seg_w: float = road_width / float(checker_count)
	for i in range(checker_count):
		if i % 2 == 0:
			var x: float = -road_width * 0.5 + seg_w * (float(i) + 0.5)
			_add_box_child(gantry, Vector3(seg_w, 0.03, 1.4), Vector3(x, 0.035, 0), line_mat)

	root.add_child(gantry)


static func _build_checkpoints(
	root: Node3D,
	curve: Curve3D,
	total_length: float,
	config: TrackConfig
) -> Array[CheckpointGate]:
	var container := Node3D.new()
	container.name = "Checkpoints"
	root.add_child(container)

	var gates: Array[CheckpointGate] = []
	var count: int = config.checkpoint_count
	for i in range(count):
		var d: float = (float(i) / float(count)) * total_length
		var pos: Vector3 = curve.sample_baked(d, true)
		var pos_next: Vector3 = curve.sample_baked(fposmod(d + 1.5, total_length), true)
		var fwd: Vector3 = (pos_next - pos)
		fwd.y = 0.0
		fwd = fwd.normalized()
		var right: Vector3 = Vector3.UP.cross(fwd).normalized()

		var gate := CheckpointGate.new()
		gate.name = "Checkpoint_%02d" % i
		gate.checkpoint_index = i
		gate.transform = Transform3D(Basis(right, Vector3.UP, fwd), pos + Vector3(0, 2.0, 0))

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(config.road_width + 4.0, 4.5, 3.0)
		col.shape = box
		gate.add_child(col)

		container.add_child(gate)
		gates.append(gate)

	return gates


static func _build_starting_grid(curve: Curve3D, total_length: float) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	# 4 staggered grid slots behind the start/finish line (d = 0)
	var offsets_back: Array[float] = [8.0, 14.0, 20.0, 26.0]
	var offsets_side: Array[float] = [-3.2, 3.2, -3.2, 3.2]

	for i in range(4):
		var d: float = fposmod(total_length - offsets_back[i], total_length)
		var pos: Vector3 = curve.sample_baked(d, true)
		var pos_next: Vector3 = curve.sample_baked(fposmod(d + 2.0, total_length), true)
		var fwd: Vector3 = (pos_next - pos)
		fwd.y = 0.0
		fwd = fwd.normalized()
		var right: Vector3 = Vector3.UP.cross(fwd).normalized()
		var spawn_pos: Vector3 = pos + right * offsets_side[i] + Vector3(0, 0.35, 0)
		var basis := Basis(right, Vector3.UP, fwd)
		transforms.append(Transform3D(basis, spawn_pos))

	return transforms


static func _build_ai_waypoints(
	points: Array[Vector3],
	tangents: Array[Vector3],
	n: int
) -> Array[Dictionary]:
	# Downsample to ~45 clean racing waypoints with curvature-based target speed
	var step: int = maxi(1, int(n / 45))
	var waypoints: Array[Dictionary] = []
	for i in range(0, n, step):
		var prev_idx: int = (i - step + n) % n
		var next_idx: int = (i + step) % n
		var t_prev: Vector3 = tangents[prev_idx]
		var t_next: Vector3 = tangents[next_idx]
		var angle_rad: float = acos(clampf(t_prev.dot(t_next), -1.0, 1.0))
		# Estimate target speed: straight ~185 km/h, sharp corner ~68 km/h
		var corner_severity: float = clampf(angle_rad / 0.75, 0.0, 1.0)
		var target_speed_kmh: float = lerpf(185.0, 68.0, corner_severity)
		waypoints.append({
			"position": points[i],
			"tangent": tangents[i],
			"target_speed_kmh": target_speed_kmh,
		})
	return waypoints


static func _build_environment_props(
	root: Node3D,
	points: Array[Vector3],
	tangents: Array[Vector3],
	rights: Array[Vector3],
	config: TrackConfig,
	quality_level: int
) -> void:
	var props := Node3D.new()
	props.name = "TrackEnvironment"
	root.add_child(props)

	var stand_mat := StandardMaterial3D.new()
	stand_mat.albedo_color = Color(0.28, 0.32, 0.38)
	stand_mat.roughness = 0.8

	var tree_mat := StandardMaterial3D.new()
	tree_mat.albedo_color = Color(0.12, 0.42, 0.16)
	tree_mat.roughness = 0.9

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.36, 0.24, 0.14)

	var chevron_mat := StandardMaterial3D.new()
	chevron_mat.albedo_color = Color(0.95, 0.75, 0.1)
	chevron_mat.emission_enabled = true
	chevron_mat.emission = Color(0.95, 0.75, 0.1)
	chevron_mat.emission_energy_multiplier = 0.5

	# Grandstand along main straight
	_add_box_child(props, Vector3(6.0, 4.5, 42.0), Vector3(18.0, 2.25, 10.0), stand_mat)
	_add_box_child(props, Vector3(6.0, 4.5, 32.0), Vector3(-18.0, 2.25, 15.0), stand_mat)

	# Trees & direction indicators spaced around circuit
	var tree_step: int = 18 if quality_level == GameConstants.QualityLevel.LOW else 10
	for i in range(0, points.size(), tree_step):
		var side: float = 1.0 if (i % 2 == 0) else -1.0
		var dist: float = config.road_width * 0.5 + 11.0
		var pos: Vector3 = points[i] + rights[i] * (dist * side)
		_add_box_child(props, Vector3(0.6, 2.2, 0.6), pos + Vector3(0, 1.1, 0), trunk_mat)
		_add_box_child(props, Vector3(2.8, 3.2, 2.8), pos + Vector3(0, 3.6, 0), tree_mat)

	# Corner direction markers at sharp turns
	for i in range(0, points.size(), 6):
		var i_next: int = (i + 6) % points.size()
		var dot_val: float = tangents[i].dot(tangents[i_next])
		if dot_val < 0.88:
			var cross_y: float = tangents[i].cross(tangents[i_next]).y
			var outer_side: float = 1.0 if cross_y > 0.0 else -1.0
			var sign_pos: Vector3 = points[i] + rights[i] * ((config.road_width * 0.5 + 2.8) * outer_side)
			_add_box_child(props, Vector3(0.3, 1.4, 2.2), sign_pos + Vector3(0, 1.8, 0), chevron_mat)


static func _add_box_child(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


static func _add_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	normal: Vector3
) -> void:
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_normal(normal)
	st.add_vertex(c)

	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(c)
	st.set_normal(normal)
	st.add_vertex(d)


static func _add_quad_to_faces(
	faces: PackedVector3Array,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3
) -> void:
	faces.append(a)
	faces.append(b)
	faces.append(c)
	faces.append(a)
	faces.append(c)
	faces.append(d)

class_name CarMeshBuilder
extends RefCounted

## Builds an original low-poly 3D sports car mesh and wheel meshes using Godot primitives.
## Returns a Dictionary containing the taillight StandardMaterial3D for brake-light feedback.


static func build_car_visuals(
	body_root: Node3D,
	wheels: Array[VehicleWheel3D],
	paint_color: Color
) -> Dictionary:
	var paint_mat := StandardMaterial3D.new()
	paint_mat.albedo_color = paint_color
	paint_mat.metallic = 0.55
	paint_mat.roughness = 0.28

	var dark_trim_mat := StandardMaterial3D.new()
	dark_trim_mat.albedo_color = Color(0.08, 0.09, 0.11)
	dark_trim_mat.roughness = 0.7

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.09, 0.14, 0.22)
	glass_mat.metallic = 0.8
	glass_mat.roughness = 0.12

	var headlight_mat := StandardMaterial3D.new()
	headlight_mat.albedo_color = Color(0.98, 0.96, 0.88)
	headlight_mat.emission_enabled = true
	headlight_mat.emission = Color(1.0, 0.96, 0.8)
	headlight_mat.emission_energy_multiplier = 1.6

	var taillight_mat := StandardMaterial3D.new()
	taillight_mat.albedo_color = Color(0.75, 0.08, 0.08)
	taillight_mat.emission_enabled = true
	taillight_mat.emission = Color(0.95, 0.1, 0.1)
	taillight_mat.emission_energy_multiplier = 0.8

	# Lower main chassis
	_add_box(body_root, "ChassisLower", Vector3(1.86, 0.44, 4.35), Vector3(0.0, 0.40, 0.0), paint_mat)
	# Front nose wedge
	_add_box(body_root, "FrontNose", Vector3(1.76, 0.28, 0.95), Vector3(0.0, 0.34, 1.85), paint_mat, Vector3(0.14, 0.0, 0.0))
	# Front splitter
	_add_box(body_root, "FrontSplitter", Vector3(1.90, 0.08, 0.38), Vector3(0.0, 0.18, 2.15), dark_trim_mat)
	# Side skirts
	_add_box(body_root, "SideSkirtL", Vector3(0.10, 0.14, 2.40), Vector3(0.92, 0.22, 0.0), dark_trim_mat)
	_add_box(body_root, "SideSkirtR", Vector3(0.10, 0.14, 2.40), Vector3(-0.92, 0.22, 0.0), dark_trim_mat)
	# Cabin / Roof
	_add_box(body_root, "Cabin", Vector3(1.48, 0.44, 1.85), Vector3(0.0, 0.80, -0.18), glass_mat)
	_add_box(body_root, "Roof", Vector3(1.40, 0.08, 1.25), Vector3(0.0, 1.03, -0.25), paint_mat)
	# Rear wing / spoiler
	_add_box(body_root, "WingStrutL", Vector3(0.08, 0.28, 0.24), Vector3(0.55, 0.76, -1.92), dark_trim_mat)
	_add_box(body_root, "WingStrutR", Vector3(0.08, 0.28, 0.24), Vector3(-0.55, 0.76, -1.92), dark_trim_mat)
	_add_box(body_root, "RearWing", Vector3(1.78, 0.07, 0.36), Vector3(0.0, 0.92, -1.96), paint_mat, Vector3(-0.12, 0.0, 0.0))
	# Rear diffuser
	_add_box(body_root, "RearDiffuser", Vector3(1.70, 0.16, 0.22), Vector3(0.0, 0.22, -2.14), dark_trim_mat)
	# Headlights (+Z is forward)
	_add_box(body_root, "HeadlightL", Vector3(0.38, 0.12, 0.08), Vector3(0.60, 0.42, 2.22), headlight_mat)
	_add_box(body_root, "HeadlightR", Vector3(0.38, 0.12, 0.08), Vector3(-0.60, 0.42, 2.22), headlight_mat)
	# Taillights (-Z is rear)
	_add_box(body_root, "TaillightL", Vector3(0.46, 0.12, 0.08), Vector3(0.58, 0.48, -2.18), taillight_mat)
	_add_box(body_root, "TaillightR", Vector3(0.46, 0.12, 0.08), Vector3(-0.58, 0.48, -2.18), taillight_mat)

	# Build wheel visuals
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.07, 0.07, 0.08)
	tire_mat.roughness = 0.85

	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.78, 0.80, 0.84)
	rim_mat.metallic = 0.85
	rim_mat.roughness = 0.25

	for wheel in wheels:
		if wheel == null:
			continue
		var tire := MeshInstance3D.new()
		tire.name = "TireMesh"
		var tire_mesh := CylinderMesh.new()
		tire_mesh.top_radius = wheel.wheel_radius
		tire_mesh.bottom_radius = wheel.wheel_radius
		tire_mesh.height = 0.26
		tire_mesh.radial_segments = 16
		tire_mesh.rings = 1
		tire.mesh = tire_mesh
		tire.material_override = tire_mat
		tire.rotation.z = PI * 0.5
		wheel.add_child(tire)

		var rim := MeshInstance3D.new()
		rim.name = "RimMesh"
		var rim_mesh := CylinderMesh.new()
		rim_mesh.top_radius = wheel.wheel_radius * 0.62
		rim_mesh.bottom_radius = wheel.wheel_radius * 0.62
		rim_mesh.height = 0.27
		rim_mesh.radial_segments = 12
		rim_mesh.rings = 1
		rim.mesh = rim_mesh
		rim.material_override = rim_mat
		rim.rotation.z = PI * 0.5
		wheel.add_child(rim)

	return {"taillight_mat": taillight_mat}


static func _add_box(
	parent: Node3D,
	node_name: String,
	size: Vector3,
	pos: Vector3,
	mat: Material,
	rot: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

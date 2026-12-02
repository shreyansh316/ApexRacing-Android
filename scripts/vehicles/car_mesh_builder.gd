class_name CarMeshBuilder
extends RefCounted

## Builds an original sculpted low-poly 3D sports car with customization support
## (primary/secondary paint, finish, livery stripes, and wheel styles).


static func build_car_visuals(
	body_root: Node3D,
	wheels: Array[VehicleWheel3D],
	paint_color: Color,
	customization: Dictionary = {}
) -> Dictionary:
	for child in body_root.get_children():
		child.queue_free()

	var primary: Color = customization.get("primary_color", paint_color)
	var secondary: Color = customization.get("secondary_color", Color(0.12, 0.14, 0.18))
	var finish: int = int(customization.get("finish", 0))
	var livery: int = int(customization.get("livery", 0))

	var paint_mat := StandardMaterial3D.new()
	paint_mat.albedo_color = primary
	match finish:
		0: # Gloss
			paint_mat.metallic = 0.25
			paint_mat.roughness = 0.18
		1: # Metallic
			paint_mat.metallic = 0.72
			paint_mat.roughness = 0.26
		2: # Matte
			paint_mat.metallic = 0.10
			paint_mat.roughness = 0.78

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = secondary
	accent_mat.metallic = 0.35
	accent_mat.roughness = 0.35

	var dark_trim_mat := StandardMaterial3D.new()
	dark_trim_mat.albedo_color = Color(0.07, 0.08, 0.10)
	dark_trim_mat.roughness = 0.7

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.07, 0.11, 0.18)
	glass_mat.metallic = 0.85
	glass_mat.roughness = 0.08

	var headlight_mat := StandardMaterial3D.new()
	headlight_mat.albedo_color = Color(0.98, 0.96, 0.88)
	headlight_mat.emission_enabled = true
	headlight_mat.emission = Color(1.0, 0.96, 0.85)
	headlight_mat.emission_energy_multiplier = 2.0

	var taillight_mat := StandardMaterial3D.new()
	taillight_mat.albedo_color = Color(0.75, 0.08, 0.08)
	taillight_mat.emission_enabled = true
	taillight_mat.emission = Color(0.95, 0.1, 0.1)
	taillight_mat.emission_energy_multiplier = 0.9

	# Sculpted multi-part bodywork
	_add_box(body_root, "ChassisLower", Vector3(1.88, 0.40, 4.38), Vector3(0.0, 0.38, 0.0), paint_mat)
	_add_box(body_root, "WheelArchFL", Vector3(0.24, 0.26, 0.98), Vector3(0.86, 0.44, 1.42), paint_mat)
	_add_box(body_root, "WheelArchFR", Vector3(0.24, 0.26, 0.98), Vector3(-0.86, 0.44, 1.42), paint_mat)
	_add_box(body_root, "WheelArchRL", Vector3(0.26, 0.28, 1.02), Vector3(0.87, 0.46, -1.38), paint_mat)
	_add_box(body_root, "WheelArchRR", Vector3(0.26, 0.28, 1.02), Vector3(-0.87, 0.46, -1.38), paint_mat)

	_add_box(body_root, "FrontHood", Vector3(1.72, 0.22, 1.15), Vector3(0.0, 0.46, 1.55), paint_mat, Vector3(0.12, 0.0, 0.0))
	_add_box(body_root, "FrontSplitter", Vector3(1.94, 0.07, 0.44), Vector3(0.0, 0.17, 2.18), dark_trim_mat)
	_add_box(body_root, "FrontGrille", Vector3(1.12, 0.18, 0.08), Vector3(0.0, 0.28, 2.21), dark_trim_mat)
	_add_box(body_root, "SideSkirtL", Vector3(0.12, 0.13, 2.30), Vector3(0.94, 0.21, 0.0), dark_trim_mat)
	_add_box(body_root, "SideSkirtR", Vector3(0.12, 0.13, 2.30), Vector3(-0.94, 0.21, 0.0), dark_trim_mat)

	# Cabin & Roof
	_add_box(body_root, "Cabin", Vector3(1.46, 0.42, 1.82), Vector3(0.0, 0.78, -0.18), glass_mat)
	_add_box(body_root, "Roof", Vector3(1.38, 0.07, 1.22), Vector3(0.0, 1.00, -0.25), paint_mat)

	# Rear GT Wing & Diffuser
	_add_box(body_root, "WingStrutL", Vector3(0.07, 0.28, 0.22), Vector3(0.56, 0.74, -1.94), dark_trim_mat)
	_add_box(body_root, "WingStrutR", Vector3(0.07, 0.28, 0.22), Vector3(-0.56, 0.74, -1.94), dark_trim_mat)
	_add_box(body_root, "RearWing", Vector3(1.82, 0.06, 0.34), Vector3(0.0, 0.90, -1.98), accent_mat, Vector3(-0.10, 0.0, 0.0))
	_add_box(body_root, "RearDiffuser", Vector3(1.72, 0.16, 0.24), Vector3(0.0, 0.22, -2.16), dark_trim_mat)

	# Headlights & Taillights
	_add_box(body_root, "HeadlightL", Vector3(0.40, 0.10, 0.08), Vector3(0.60, 0.42, 2.22), headlight_mat)
	_add_box(body_root, "HeadlightR", Vector3(0.40, 0.10, 0.08), Vector3(-0.60, 0.42, 2.22), headlight_mat)
	_add_box(body_root, "TaillightL", Vector3(0.48, 0.11, 0.08), Vector3(0.58, 0.48, -2.20), taillight_mat)
	_add_box(body_root, "TaillightR", Vector3(0.48, 0.11, 0.08), Vector3(-0.58, 0.48, -2.20), taillight_mat)

	var need_beam: bool = (GameManager.active_world.time_of_day == WorldConditionConfig.TimeOfDay.NIGHT or GameManager.active_world.weather == WorldConditionConfig.WeatherType.HEAVY_RAIN)
	if need_beam and SettingsManager.quality_level != GameConstants.QualityLevel.LOW:
		var spot := SpotLight3D.new()
		spot.name = "HeadlightBeam"
		spot.position = Vector3(0.0, 0.55, 2.28)
		spot.rotation_degrees = Vector3(-6.0, 180.0, 0.0)
		spot.light_color = Color(1.0, 0.96, 0.86)
		spot.light_energy = 4.2
		spot.spot_range = 38.0
		spot.spot_angle = 34.0
		spot.shadow_enabled = false
		body_root.add_child(spot)

	# Livery overlays
	if livery == 1: # Center Racing Stripe
		_add_box(body_root, "LiveryHoodStripe", Vector3(0.34, 0.03, 1.12), Vector3(0.0, 0.58, 1.54), accent_mat, Vector3(0.12, 0.0, 0.0))
		_add_box(body_root, "LiveryRoofStripe", Vector3(0.34, 0.03, 1.22), Vector3(0.0, 1.04, -0.25), accent_mat)
	elif livery == 2: # Side Accent Stripes
		_add_box(body_root, "LiverySideL", Vector3(0.04, 0.14, 3.40), Vector3(0.95, 0.40, 0.0), accent_mat)
		_add_box(body_root, "LiverySideR", Vector3(0.04, 0.14, 3.40), Vector3(-0.95, 0.40, 0.0), accent_mat)

	# Build legacy VehicleWheel3D meshes if provided
	for wheel in wheels:
		if wheel == null:
			continue
		build_wheel_mesh(wheel, wheel.wheel_radius, customization)

	return {"taillight_mat": taillight_mat}


static func build_wheel_mesh(
	parent_pivot: Node3D,
	radius: float,
	customization: Dictionary = {}
) -> void:
	for child in parent_pivot.get_children():
		child.queue_free()

	var wheel_style: int = int(customization.get("wheel_style", 0))
	var wheel_color: Color = customization.get("wheel_color", Color(0.78, 0.80, 0.84))

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.07, 0.07, 0.08)
	tire_mat.roughness = 0.85

	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = wheel_color
	rim_mat.metallic = 0.85
	rim_mat.roughness = 0.22

	var tire := MeshInstance3D.new()
	tire.name = "TireMesh"
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = radius
	tire_mesh.bottom_radius = radius
	tire_mesh.height = 0.26
	tire_mesh.radial_segments = 16
	tire_mesh.rings = 1
	tire.mesh = tire_mesh
	tire.material_override = tire_mat
	tire.rotation.z = PI * 0.5
	parent_pivot.add_child(tire)

	var rim := MeshInstance3D.new()
	rim.name = "RimMesh"
	var rim_mesh := CylinderMesh.new()
	var rim_ratio: float = 0.62 if wheel_style == 0 else (0.68 if wheel_style == 1 else 0.72)
	rim_mesh.top_radius = radius * rim_ratio
	rim_mesh.bottom_radius = radius * rim_ratio
	rim_mesh.height = 0.27
	rim_mesh.radial_segments = 10 if wheel_style == 0 else (16 if wheel_style == 1 else 20)
	rim_mesh.rings = 1
	rim.mesh = rim_mesh
	rim.material_override = rim_mat
	rim.rotation.z = PI * 0.5
	parent_pivot.add_child(rim)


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

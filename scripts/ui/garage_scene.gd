extends Node3D

## 3D Vehicle Garage & Customization Showroom with orbit/preset cameras,
## real SimHandlingConfig specs, paint/wheel/livery/tuning, and local persistence.

@onready var turntable: Node3D = $Showroom/Turntable
@onready var car_root: Node3D = $Showroom/Turntable/CarRoot
@onready var camera: Camera3D = $Showroom/GarageCamera

@onready var vehicle_option: OptionButton = %VehicleOption
@onready var specs_label: Label = %SpecsLabel
@onready var tab_container: TabContainer = %TabContainer

@onready var finish_option: OptionButton = %FinishOption
@onready var livery_option: OptionButton = %LiveryOption
@onready var wheel_style_option: OptionButton = %WheelStyleOption
@onready var susp_slider: HSlider = %SuspSlider
@onready var bias_slider: HSlider = %BiasSlider
@onready var diff_slider: HSlider = %DiffSlider

@onready var view_orbit_btn: Button = %ViewOrbitBtn
@onready var view_front_btn: Button = %ViewFrontBtn
@onready var view_rear_btn: Button = %ViewRearBtn
@onready var view_side_btn: Button = %ViewSideBtn
@onready var back_button: Button = %BackButton

@onready var garage_credits_label: Label = %GarageCreditsLabel
@onready var upg_engine_btn: Button = %UpgEngineBtn
@onready var upg_trans_btn: Button = %UpgTransBtn
@onready var upg_brakes_btn: Button = %UpgBrakesBtn
@onready var upg_susp_btn: Button = %UpgSuspBtn
@onready var upg_tires_btn: Button = %UpgTiresBtn

const PAINT_SWATCHES: Array[Color] = [
	Color(0.86, 0.16, 0.20),
	Color(0.15, 0.39, 0.92),
	Color(0.09, 0.63, 0.52),
	Color(0.95, 0.72, 0.12),
	Color(0.92, 0.93, 0.95),
	Color(0.12, 0.14, 0.18),
]

var _current_vehicle_id: String = "apex_gtr"
var _current_custom: Dictionary = {}
var _orbit_yaw: float = 0.65
var _orbit_pitch: float = 0.22
var _orbit_dist: float = 5.4
var _auto_rotate: bool = true
var _dragging: bool = false


func _ready() -> void:
	_current_vehicle_id = SaveProfileManager.selected_vehicle_id
	_populate_vehicle_list()
	_populate_customization_controls()
	_wire_buttons()
	_load_vehicle(_current_vehicle_id)


func _process(delta: float) -> void:
	if _auto_rotate and not _dragging and not SettingsManager.reduced_effects:
		_orbit_yaw += delta * 0.28
	var cam_pos := Vector3(
		sin(_orbit_yaw) * cos(_orbit_pitch) * _orbit_dist,
		sin(_orbit_pitch) * _orbit_dist + 0.55,
		cos(_orbit_yaw) * cos(_orbit_pitch) * _orbit_dist
	)
	camera.global_position = camera.global_position.lerp(cam_pos, 1.0 - exp(-8.0 * delta))
	camera.look_at(Vector3(0.0, 0.55, 0.0), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_orbit_dist = clampf(_orbit_dist - 0.4, 3.6, 8.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_orbit_dist = clampf(_orbit_dist + 0.4, 3.6, 8.0)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_auto_rotate = false
		_orbit_yaw -= mm.relative.x * 0.008
		_orbit_pitch = clampf(_orbit_pitch + mm.relative.y * 0.006, 0.05, 0.65)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_auto_rotate = false
		_orbit_yaw -= sd.relative.x * 0.008
		_orbit_pitch = clampf(_orbit_pitch + sd.relative.y * 0.006, 0.05, 0.65)


func _populate_vehicle_list() -> void:
	vehicle_option.clear()
	var vehicles: Array[Dictionary] = VehicleCatalog.get_all()
	var sel_idx: int = 0
	for i in range(vehicles.size()):
		var v: Dictionary = vehicles[i]
		vehicle_option.add_item("%s (%s)" % [v["name"], v["class_name"]], i)
		vehicle_option.set_item_metadata(i, v["id"])
		if v["id"] == _current_vehicle_id:
			sel_idx = i
	vehicle_option.select(sel_idx)
	vehicle_option.item_selected.connect(func(idx: int) -> void:
		var vid: String = str(vehicle_option.get_item_metadata(idx))
		SaveProfileManager.set_selected_vehicle(vid)
		_load_vehicle(vid)
	)


func _populate_customization_controls() -> void:
	finish_option.clear()
	finish_option.add_item("Gloss", 0)
	finish_option.add_item("Metallic", 1)
	finish_option.add_item("Matte", 2)
	finish_option.item_selected.connect(func(idx: int) -> void:
		_current_custom["finish"] = finish_option.get_item_id(idx)
		_apply_and_save_custom()
	)

	livery_option.clear()
	livery_option.add_item("Clean", 0)
	livery_option.add_item("Center Stripe", 1)
	livery_option.add_item("Side Accent", 2)
	livery_option.item_selected.connect(func(idx: int) -> void:
		_current_custom["livery"] = livery_option.get_item_id(idx)
		_apply_and_save_custom()
	)

	wheel_style_option.clear()
	wheel_style_option.add_item("Sport 5-Spoke", 0)
	wheel_style_option.add_item("Track Multi-Spoke", 1)
	wheel_style_option.add_item("Aero Dish", 2)
	wheel_style_option.item_selected.connect(func(idx: int) -> void:
		_current_custom["wheel_style"] = wheel_style_option.get_item_id(idx)
		_apply_and_save_custom()
	)

	var swatch_grid: GridContainer = %SwatchGrid
	for i in range(PAINT_SWATCHES.size()):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(42, 34)
		var col: Color = PAINT_SWATCHES[i]
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.corner_radius_top_left = 4
		sb.corner_radius_top_right = 4
		sb.corner_radius_bottom_left = 4
		sb.corner_radius_bottom_right = 4
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.pressed.connect(func() -> void:
			_current_custom["primary_color"] = col
			_apply_and_save_custom()
		)
		swatch_grid.add_child(btn)

	susp_slider.value_changed.connect(func(v: float) -> void:
		_current_custom["suspension_mult"] = v
		_apply_and_save_custom()
	)
	bias_slider.value_changed.connect(func(v: float) -> void:
		_current_custom["brake_bias"] = v
		_apply_and_save_custom()
	)
	diff_slider.value_changed.connect(func(v: float) -> void:
		_current_custom["diff_lock"] = v
		_apply_and_save_custom()
	)


func _wire_buttons() -> void:
	view_orbit_btn.pressed.connect(func() -> void:
		_auto_rotate = true
		_orbit_pitch = 0.22
		_orbit_dist = 5.4
	)
	view_front_btn.pressed.connect(func() -> void:
		_auto_rotate = false
		_orbit_yaw = 0.0
		_orbit_pitch = 0.14
		_orbit_dist = 4.6
	)
	view_rear_btn.pressed.connect(func() -> void:
		_auto_rotate = false
		_orbit_yaw = PI
		_orbit_pitch = 0.16
		_orbit_dist = 4.8
	)
	view_side_btn.pressed.connect(func() -> void:
		_auto_rotate = false
		_orbit_yaw = PI * 0.5
		_orbit_pitch = 0.12
		_orbit_dist = 5.6
	)
	back_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU))

	upg_engine_btn.pressed.connect(func() -> void: _buy_upgrade("engine"))
	upg_trans_btn.pressed.connect(func() -> void: _buy_upgrade("transmission"))
	upg_brakes_btn.pressed.connect(func() -> void: _buy_upgrade("brakes"))
	upg_susp_btn.pressed.connect(func() -> void: _buy_upgrade("suspension"))
	upg_tires_btn.pressed.connect(func() -> void: _buy_upgrade("tires"))


func _buy_upgrade(category: String) -> void:
	EconomyManager.purchase_upgrade(_current_vehicle_id, category)
	_refresh_specs()


func _load_vehicle(vehicle_id: String) -> void:
	_current_vehicle_id = vehicle_id
	_current_custom = SaveProfileManager.get_vehicle_customization(vehicle_id).duplicate(true)

	finish_option.select(int(_current_custom.get("finish", 0)))
	livery_option.select(int(_current_custom.get("livery", 0)))
	wheel_style_option.select(int(_current_custom.get("wheel_style", 0)))
	susp_slider.set_value_no_signal(float(_current_custom.get("suspension_mult", 1.0)))
	bias_slider.set_value_no_signal(float(_current_custom.get("brake_bias", 0.62)))
	diff_slider.set_value_no_signal(float(_current_custom.get("diff_lock", 0.45)))

	_rebuild_preview_mesh()
	_refresh_specs()


func _apply_and_save_custom() -> void:
	SaveProfileManager.set_vehicle_customization(_current_vehicle_id, _current_custom)
	_rebuild_preview_mesh()
	_refresh_specs()


func _rebuild_preview_mesh() -> void:
	for child in car_root.get_children():
		child.queue_free()
	var body_node := Node3D.new()
	car_root.add_child(body_node)
	var dummy_wheels: Array[VehicleWheel3D] = []
	CarMeshBuilder.build_car_visuals(body_node, dummy_wheels, Color.RED, _current_custom)

	for pos in [Vector3(0.88, 0.34, 1.42), Vector3(-0.88, 0.34, 1.42), Vector3(0.88, 0.34, -1.38), Vector3(-0.88, 0.34, -1.38)]:
		var wp := Node3D.new()
		wp.position = pos
		car_root.add_child(wp)
		CarMeshBuilder.build_wheel_mesh(wp, 0.34, _current_custom)


func _refresh_specs() -> void:
	var cfg: SimHandlingConfig = VehicleCatalog.load_config_for_id(_current_vehicle_id)
	EconomyManager.apply_upgrades_to_config(cfg, _current_vehicle_id)
	var entry: Dictionary = VehicleCatalog.get_by_id(_current_vehicle_id)
	var drive_str: String = "AWD" if cfg.drivetrain == SimHandlingConfig.DrivetrainType.AWD else ("RWD" if cfg.drivetrain == SimHandlingConfig.DrivetrainType.RWD else "FWD")
	var eff_spring: float = cfg.spring_stiffness * float(_current_custom.get("suspension_mult", 1.0))
	specs_label.text = (
		"%s  (%s)\n"
		+ "Mass: %.0f kg   |   Drivetrain: %s\n"
		+ "Peak Torque: %.0f Nm @ %.0f RPM max\n"
		+ "Peak Tire Grip: %.2f   |   Spring: %.0f N/m\n"
		+ "Brake Bias: %.0f%% F   |   Diff Lock: %.0f%%"
	) % [
		str(entry["name"]), str(entry["class_name"]),
		cfg.mass_kg, drive_str,
		cfg.peak_engine_torque_nm, cfg.redline_rpm,
		cfg.peak_tire_grip, eff_spring,
		float(_current_custom.get("brake_bias", cfg.front_brake_bias)) * 100.0,
		float(_current_custom.get("diff_lock", cfg.differential_lock)) * 100.0,
	]

	garage_credits_label.text = "CREDITS: %d" % SaveProfileManager.credits
	var levels: Dictionary = SaveProfileManager.get_upgrade_levels(_current_vehicle_id)
	var pairs: Array[Array] = [
		[upg_engine_btn, "Engine", "engine"],
		[upg_trans_btn, "Transmission", "transmission"],
		[upg_brakes_btn, "Brakes", "brakes"],
		[upg_susp_btn, "Suspension", "suspension"],
		[upg_tires_btn, "Tires", "tires"],
	]
	for p in pairs:
		var btn: Button = p[0]
		var label_name: String = p[1]
		var cat: String = p[2]
		var lvl: int = int(levels.get(cat, 0))
		var cost: int = EconomyManager.get_next_upgrade_cost(_current_vehicle_id, cat)
		if cost < 0:
			btn.text = "%s Lv%d (MAX)" % [label_name, lvl]
			btn.disabled = true
		else:
			btn.text = "%s Lv%d -> %d CR" % [label_name, lvl, cost]
			btn.disabled = (SaveProfileManager.credits < cost)

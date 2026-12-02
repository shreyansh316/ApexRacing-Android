extends Node3D

## Screen 2: 3D Garage Main Menu with top navigation bar and 3 bottom mode cards.

@onready var showcase_car: Node3D = $ShowcaseStage/ShowcaseCar
@onready var orbit_camera: Camera3D = $ShowcaseStage/OrbitCamera

@onready var credits_label: Label = %CreditsLabel
@onready var vehicle_badge_label: Label = %VehicleBadgeLabel
@onready var garage_button: Button = %GarageButton
@onready var settings_button: Button = %SettingsButton
@onready var replay_intro_button: Button = %ReplayIntroButton
@onready var exit_button: Button = %ExitButton

@onready var quick_race_card: Button = %QuickRaceCard
@onready var career_card: Button = %CareerCard
@onready var mastery_card: Button = %MasteryCard

var _orbit_angle: float = 0.65
var _dragging: bool = false


func _ready() -> void:
	_build_showroom_car()
	_refresh_header()
	_wire_navigation()


func _process(delta: float) -> void:
	if not _dragging and not SettingsManager.reduced_effects:
		_orbit_angle += delta * 0.22
	var radius: float = 5.4
	orbit_camera.global_position = Vector3(
		sin(_orbit_angle) * radius,
		1.55,
		cos(_orbit_angle) * radius
	)
	orbit_camera.look_at(Vector3(0.0, 0.55, 0.0), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
	elif event is InputEventMouseMotion and _dragging:
		_orbit_angle -= (event as InputEventMouseMotion).relative.x * 0.008
	elif event is InputEventScreenDrag:
		_orbit_angle -= (event as InputEventScreenDrag).relative.x * 0.008


func _build_showroom_car() -> void:
	var vid: String = SaveProfileManager.selected_vehicle_id
	var custom: Dictionary = SaveProfileManager.get_vehicle_customization(vid)
	var dummy_wheels: Array[VehicleWheel3D] = []
	CarMeshBuilder.build_car_visuals(showcase_car, dummy_wheels, Color(0.86, 0.16, 0.20), custom)

	for pos in [Vector3(0.88, 0.34, 1.42), Vector3(-0.88, 0.34, 1.42), Vector3(0.88, 0.34, -1.38), Vector3(-0.88, 0.34, -1.38)]:
		var wp := Node3D.new()
		wp.position = pos
		showcase_car.add_child(wp)
		CarMeshBuilder.build_wheel_mesh(wp, 0.34, custom)


func _refresh_header() -> void:
	credits_label.text = "CREDITS: %d" % SaveProfileManager.credits
	var v_info: Dictionary = VehicleCatalog.get_by_id(SaveProfileManager.selected_vehicle_id)
	var c_name: String = "Coastal Bay GP" if SaveProfileManager.selected_circuit_id == "coastal_bay" else "Apex International"
	vehicle_badge_label.text = "%s  (%s)   •   %s" % [str(v_info["name"]), str(v_info["class_name"]), c_name]


func _wire_navigation() -> void:
	garage_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_GARAGE))
	settings_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_SETTINGS))
	replay_intro_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_INTRO))
	exit_button.pressed.connect(func() -> void: GameManager.quit_game())

	quick_race_card.pressed.connect(func() -> void:
		GameManager.selected_mode = GameModeConfig.ModeType.QUICK_RACE
		SceneManager.change_scene(GameConstants.SCENE_MODE_TRACK_SELECT)
	)
	career_card.pressed.connect(func() -> void:
		SceneManager.change_scene(GameConstants.SCENE_CAREER)
	)
	mastery_card.pressed.connect(func() -> void:
		SceneManager.change_scene(GameConstants.SCENE_PROFILE_CHALLENGES)
	)

extends Node3D

## Screen 1: Full-screen 3D Splash / Loading presentation using real
## ResourceLoader.load_threaded_request progress for the next scene.

@onready var camera: Camera3D = $Stage/Camera3D
@onready var car_root: Node3D = $Stage/HeroCar
@onready var progress_bar: ProgressBar = %ProgressBar
@onready var status_label: Label = %StatusLabel

var _target_path: String = ""
var _progress_arr: Array = []
var _loading_active: bool = false
var _elapsed: float = 0.0
var _loaded_scene: PackedScene = null


func _ready() -> void:
	var dummy_wheels: Array[VehicleWheel3D] = []
	CarMeshBuilder.build_car_visuals(car_root, dummy_wheels, Color(0.86, 0.16, 0.20))

	if not SaveProfileManager.intro_completed and SettingsManager.cinematics_enabled:
		_target_path = GameConstants.SCENE_INTRO
	else:
		_target_path = GameConstants.SCENE_MAIN_MENU

	progress_bar.value = 0.0
	status_label.text = "INITIALIZING SYSTEMS..."

	if ResourceLoader.exists(_target_path):
		var err: Error = ResourceLoader.load_threaded_request(_target_path)
		if err == OK:
			_loading_active = true
		else:
			status_label.text = "LOADING FALLBACK..."
			SceneManager.change_scene(_target_path)
	else:
		status_label.text = "ERROR: TARGET SCENE MISSING"


func _process(delta: float) -> void:
	_elapsed += delta
	if not SettingsManager.reduced_effects:
		camera.global_position = Vector3(sin(_elapsed * 0.3) * 0.6, 1.35, 5.2 - minf(_elapsed * 0.25, 0.8))
		camera.look_at(Vector3(0.0, 0.55, 0.0), Vector3.UP)

	if not _loading_active:
		return

	if _loaded_scene == null:
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_target_path, _progress_arr)
		match status:
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				if _progress_arr.size() > 0:
					progress_bar.value = float(_progress_arr[0]) * 100.0
			ResourceLoader.THREAD_LOAD_LOADED:
				progress_bar.value = 100.0
				_loaded_scene = ResourceLoader.load_threaded_get(_target_path) as PackedScene
				status_label.text = "READY"
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_loading_active = false
				status_label.text = "LOAD ERROR"
				SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU)
				return

	# Wait briefly for splash readability only on first launch, otherwise proceed immediately when loaded
	var min_wait: float = 0.4 if SaveProfileManager.intro_completed else 1.2
	if _loaded_scene != null and _elapsed >= min_wait:
		_loading_active = false
		get_tree().change_scene_to_packed(_loaded_scene)

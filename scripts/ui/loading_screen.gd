extends Control

## Reusable asynchronous loading screen backed by ResourceLoader.load_threaded_request.

signal load_completed(target_path: String)
signal load_failed(target_path: String)

@onready var mode_label: Label = %ModeLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var details_label: Label = %DetailsLabel
@onready var tip_label: Label = %TipLabel
@onready var progress_bar: ProgressBar = %ProgressBar
@onready var status_label: Label = %StatusLabel

var _target_scene_path: String = ""
var _loading_active: bool = false
var _progress_arr: Array = []

const DRIVING_TIPS: Array[String] = [
	"TIP: Brake in a straight line before turning into the apex.",
	"TIP: Grass and gravel reduce tire grip — stay on the asphalt.",
	"TIP: Use CAM (top-right) to switch between Chase, Hood, Cockpit, and Bumper.",
	"TIP: Tune brake bias and differential lock in the Garage.",
]


func _ready() -> void:
	var req: Dictionary = SceneManager.get_pending_load()
	_target_scene_path = str(req.get("scene_path", GameConstants.SCENE_MAIN_MENU))
	mode_label.text = str(req.get("mode_name", "LOADING")).to_upper()
	objective_label.text = str(req.get("objective", "Complete the race"))
	var laps: int = int(req.get("laps", 3))
	var racers: int = int(req.get("racer_count", 4))
	details_label.text = "%s   |   %s   |   %d LAPS   |   %d RACERS" % [
		str(req.get("vehicle_name", "Apex GT-R")),
		str(req.get("circuit_name", "Apex International Circuit")),
		laps,
		racers
	]
	tip_label.text = DRIVING_TIPS[randi() % DRIVING_TIPS.size()]
	progress_bar.value = 0.0
	status_label.text = "Loading..."

	if not ResourceLoader.exists(_target_scene_path):
		_handle_failure("Scene not found: %s" % _target_scene_path)
		return

	var err: Error = ResourceLoader.load_threaded_request(_target_scene_path)
	if err != OK:
		_handle_failure("Failed to start async load (err=%d)" % err)
		return

	_loading_active = true


func _process(_delta: float) -> void:
	if not _loading_active:
		return

	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(
		_target_scene_path, _progress_arr
	)
	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if _progress_arr.size() > 0:
				progress_bar.value = float(_progress_arr[0]) * 100.0
		ResourceLoader.THREAD_LOAD_LOADED:
			_loading_active = false
			progress_bar.value = 100.0
			status_label.text = "Ready"
			var packed: PackedScene = ResourceLoader.load_threaded_get(_target_scene_path) as PackedScene
			if packed == null:
				_handle_failure("Loaded resource is not a PackedScene.")
				return
			load_completed.emit(_target_scene_path)
			get_tree().change_scene_to_packed(packed)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loading_active = false
			_handle_failure("Async resource load failed.")


func _handle_failure(msg: String) -> void:
	push_error("LoadingScreen: %s" % msg)
	status_label.text = "Error: Returning to Menu..."
	load_failed.emit(_target_scene_path)
	if _target_scene_path != GameConstants.SCENE_MAIN_MENU:
		SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU)

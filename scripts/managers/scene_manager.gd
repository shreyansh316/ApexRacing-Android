extends Node

## Handles safe synchronous and asynchronous scene transitions and reloads.

signal scene_changing(scene_path: String)

var _current_scene_path: String = ""
var _pending_load: Dictionary = {}
var _is_transitioning: bool = false


func change_scene(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("SceneManager: Scene does not exist: %s" % scene_path)
		return
	_current_scene_path = scene_path
	scene_changing.emit(scene_path)
	InputManager.clear_touch_inputs()
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("SceneManager: Failed to load scene %s (err=%d)" % [scene_path, err])


func change_scene_async(
	scene_path: String,
	mode_name: String = "LOADING",
	vehicle_name: String = "Apex GT-R",
	circuit_name: String = "Apex International Circuit",
	laps: int = 3,
	racer_count: int = 4,
	objective: String = "Complete the race"
) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_pending_load = {
		"scene_path": scene_path,
		"mode_name": mode_name,
		"vehicle_name": vehicle_name,
		"circuit_name": circuit_name,
		"laps": laps,
		"racer_count": racer_count,
		"objective": objective,
	}
	InputManager.clear_touch_inputs()
	scene_changing.emit(scene_path)
	var err: Error = get_tree().change_scene_to_file(GameConstants.SCENE_LOADING)
	_is_transitioning = false
	if err != OK:
		push_error("SceneManager: Failed to open LoadingScreen (err=%d)" % err)


func get_pending_load() -> Dictionary:
	return _pending_load


func reload_current_scene() -> void:
	InputManager.clear_touch_inputs()
	var err: Error = get_tree().reload_current_scene()
	if err != OK:
		push_error("SceneManager: Failed to reload current scene (err=%d)" % err)

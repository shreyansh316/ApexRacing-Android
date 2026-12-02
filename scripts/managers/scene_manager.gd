extends Node

## Handles safe scene transitions and reloads.

signal scene_changing(scene_path: String)

var _current_scene_path: String = ""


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


func reload_current_scene() -> void:
	InputManager.clear_touch_inputs()
	var err: Error = get_tree().reload_current_scene()
	if err != OK:
		push_error("SceneManager: Failed to reload current scene (err=%d)" % err)

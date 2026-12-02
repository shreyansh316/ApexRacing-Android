extends Node

## Entry point scene that initializes core settings and transitions to the Main Menu.


func _ready() -> void:
	SettingsManager.apply_quality_profile(SettingsManager.quality_level)
	call_deferred("_go_to_main_menu")


func _go_to_main_menu() -> void:
	SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU)

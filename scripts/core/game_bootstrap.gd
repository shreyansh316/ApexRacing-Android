extends Node

## Entry point scene that initializes core settings and transitions to Splash / Loading.


func _ready() -> void:
	SettingsManager.apply_quality_profile(SettingsManager.quality_level)
	call_deferred("_route_startup")


func _route_startup() -> void:
	SceneManager.change_scene(GameConstants.SCENE_SPLASH)

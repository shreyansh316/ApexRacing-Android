extends Node

## Persists user settings (graphics quality, audio volumes, control sensitivity)
## and applies quality profiles at startup and when changed.

signal quality_changed(level: int)
signal audio_settings_changed
signal controls_settings_changed

const SETTINGS_FILE_PATH: String = "user://settings.cfg"

var quality_level: int = GameConstants.QualityLevel.MEDIUM
var master_volume: float = 0.85
var engine_volume: float = 0.80
var sfx_volume: float = 0.85
var steering_sensitivity: float = 1.0
var show_fps: bool = false


func _ready() -> void:
	load_settings()
	apply_quality_profile(quality_level)
	apply_audio_volumes()


func set_quality_level(level: int) -> void:
	quality_level = clampi(level, GameConstants.QualityLevel.LOW, GameConstants.QualityLevel.HIGH)
	apply_quality_profile(quality_level)
	save_settings()
	quality_changed.emit(quality_level)


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply_audio_volumes()
	save_settings()
	audio_settings_changed.emit()


func set_engine_volume(value: float) -> void:
	engine_volume = clampf(value, 0.0, 1.0)
	save_settings()
	audio_settings_changed.emit()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	save_settings()
	audio_settings_changed.emit()


func set_steering_sensitivity(value: float) -> void:
	steering_sensitivity = clampf(value, 0.4, 2.0)
	save_settings()
	controls_settings_changed.emit()


func set_show_fps(enabled: bool) -> void:
	show_fps = enabled
	save_settings()


func apply_quality_profile(level: int) -> void:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return

	match level:
		GameConstants.QualityLevel.LOW:
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			viewport.scaling_3d_scale = 0.70
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(1024, false)
		GameConstants.QualityLevel.MEDIUM:
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			viewport.scaling_3d_scale = 0.85
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
		GameConstants.QualityLevel.HIGH:
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(4096, true)


func apply_audio_volumes() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(master_volume, 0.0001)))
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.001)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality_level", quality_level)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "engine_volume", engine_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("controls", "steering_sensitivity", steering_sensitivity)
	cfg.save(SETTINGS_FILE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_FILE_PATH) != OK:
		return
	quality_level = int(cfg.get_value("graphics", "quality_level", GameConstants.QualityLevel.MEDIUM))
	show_fps = bool(cfg.get_value("graphics", "show_fps", false))
	master_volume = float(cfg.get_value("audio", "master_volume", 0.85))
	engine_volume = float(cfg.get_value("audio", "engine_volume", 0.80))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.85))
	steering_sensitivity = float(cfg.get_value("controls", "steering_sensitivity", 1.0))

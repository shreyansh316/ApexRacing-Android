extends Node

## Persists user settings (graphics quality, audio volumes, control sensitivity)
## and applies quality profiles at startup and when changed.

signal quality_changed(level: int)
signal audio_settings_changed
signal controls_settings_changed
signal camera_mode_changed(mode: int)
signal display_settings_changed
signal language_changed(locale: String)

const SETTINGS_FILE_PATH: String = "user://settings.cfg"

var quality_level: int = GameConstants.QualityLevel.MEDIUM
var master_volume: float = 0.85
var engine_volume: float = 0.80
var sfx_volume: float = 0.85
var steering_sensitivity: float = 1.0
var show_fps: bool = false
var camera_mode: int = GameConstants.CameraMode.THIRD_PERSON
var cinematics_enabled: bool = true
var reduced_effects: bool = false
var speed_unit_mph: bool = false
var control_scheme: int = GameConstants.ControlScheme.TOUCH_BUTTONS
var language_code: String = "en"
var data_sharing_opt_in: bool = false


func _ready() -> void:
	_register_translations()
	load_settings()
	apply_quality_profile(quality_level)
	apply_audio_volumes()
	TranslationServer.set_locale(language_code)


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
	display_settings_changed.emit()


func set_camera_mode(mode: int) -> void:
	camera_mode = clampi(mode, GameConstants.CameraMode.THIRD_PERSON, GameConstants.CameraMode.BUMPER)
	save_settings()
	camera_mode_changed.emit(camera_mode)


func cycle_camera_mode() -> int:
	set_camera_mode((camera_mode + 1) % 4)
	return camera_mode


func set_cinematics_enabled(enabled: bool) -> void:
	cinematics_enabled = enabled
	save_settings()
	display_settings_changed.emit()


func set_reduced_effects(enabled: bool) -> void:
	reduced_effects = enabled
	save_settings()
	display_settings_changed.emit()


func set_speed_unit_mph(enabled: bool) -> void:
	speed_unit_mph = enabled
	save_settings()
	display_settings_changed.emit()


func set_control_scheme(scheme: int) -> void:
	control_scheme = clampi(scheme, GameConstants.ControlScheme.TOUCH_BUTTONS, GameConstants.ControlScheme.TILT_STEER)
	save_settings()
	controls_settings_changed.emit()


func set_language_code(locale: String) -> void:
	if not (locale in ["en", "fr", "de", "es"]):
		locale = "en"
	language_code = locale
	TranslationServer.set_locale(language_code)
	save_settings()
	language_changed.emit(language_code)


func set_data_sharing_opt_in(enabled: bool) -> void:
	data_sharing_opt_in = enabled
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
	cfg.set_value("graphics", "speed_unit_mph", speed_unit_mph)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "engine_volume", engine_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("controls", "steering_sensitivity", steering_sensitivity)
	cfg.set_value("controls", "control_scheme", control_scheme)
	cfg.set_value("camera", "camera_mode", camera_mode)
	cfg.set_value("cinematics", "cinematics_enabled", cinematics_enabled)
	cfg.set_value("cinematics", "reduced_effects", reduced_effects)
	cfg.set_value("localization", "language_code", language_code)
	cfg.set_value("privacy", "data_sharing_opt_in", data_sharing_opt_in)
	cfg.save(SETTINGS_FILE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_FILE_PATH) != OK:
		return
	quality_level = int(cfg.get_value("graphics", "quality_level", GameConstants.QualityLevel.MEDIUM))
	show_fps = bool(cfg.get_value("graphics", "show_fps", false))
	speed_unit_mph = bool(cfg.get_value("graphics", "speed_unit_mph", false))
	master_volume = float(cfg.get_value("audio", "master_volume", 0.85))
	engine_volume = float(cfg.get_value("audio", "engine_volume", 0.80))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.85))
	steering_sensitivity = float(cfg.get_value("controls", "steering_sensitivity", 1.0))
	control_scheme = clampi(int(cfg.get_value("controls", "control_scheme", GameConstants.ControlScheme.TOUCH_BUTTONS)), 0, 2)
	camera_mode = clampi(int(cfg.get_value("camera", "camera_mode", GameConstants.CameraMode.THIRD_PERSON)), 0, 3)
	cinematics_enabled = bool(cfg.get_value("cinematics", "cinematics_enabled", true))
	reduced_effects = bool(cfg.get_value("cinematics", "reduced_effects", false))
	language_code = str(cfg.get_value("localization", "language_code", "en"))
	data_sharing_opt_in = bool(cfg.get_value("privacy", "data_sharing_opt_in", false))


func _register_translations() -> void:
	var locales: Dictionary = {
		"en": {
			"SETTINGS": "SETTINGS",
			"SOUND_DISPLAY": "SOUND & DISPLAY",
			"CONTROLS": "CONTROLS",
			"LANGUAGE": "LANGUAGE",
			"ABOUT_HELP": "ABOUT & HELP",
			"RESET_PROGRESS": "RESET PROGRESS",
			"BACK": "BACK",
			"RESUME": "RESUME",
			"RESTART": "RESTART",
			"OPTIONS": "OPTIONS",
			"QUIT_RACE": "QUIT RACE",
			"QUICK_RACE": "QUICK RACE",
			"CAREER": "CAREER / CHAMPIONSHIPS",
			"CHALLENGES": "MASTERY / CHALLENGES",
		},
		"fr": {
			"SETTINGS": "PARAMÈTRES",
			"SOUND_DISPLAY": "SON ET AFFICHAGE",
			"CONTROLS": "COMMANDES",
			"LANGUAGE": "LANGUE",
			"ABOUT_HELP": "À PROPOS ET AIDE",
			"RESET_PROGRESS": "RÉINITIALISER",
			"BACK": "RETOUR",
			"RESUME": "REPRENDRE",
			"RESTART": "RECOMMENCER",
			"OPTIONS": "OPTIONS",
			"QUIT_RACE": "QUITTER LA COURSE",
			"QUICK_RACE": "COURSE RAPIDE",
			"CAREER": "CARRIÈRE / CHAMPIONNATS",
			"CHALLENGES": "MAÎTRISE / DÉFIS",
		},
		"de": {
			"SETTINGS": "EINSTELLUNGEN",
			"SOUND_DISPLAY": "TON & ANZEIGE",
			"CONTROLS": "STEUERUNG",
			"LANGUAGE": "SPRACHE",
			"ABOUT_HELP": "INFO & HILFE",
			"RESET_PROGRESS": "FORTSCHRITT ZURÜCKSETZEN",
			"BACK": "ZURÜCK",
			"RESUME": "FORTSETZEN",
			"RESTART": "NEUSTART",
			"OPTIONS": "OPTIONEN",
			"QUIT_RACE": "RENNEN BEENDEN",
			"QUICK_RACE": "SCHNELLES RENNEN",
			"CAREER": "KARRIERE / MEISTERSCHAFT",
			"CHALLENGES": "HERAUSFORDERUNGEN",
		},
		"es": {
			"SETTINGS": "AJUSTES",
			"SOUND_DISPLAY": "SONIDO Y PANTALLA",
			"CONTROLS": "CONTROLES",
			"LANGUAGE": "IDIOMA",
			"ABOUT_HELP": "ACERCA DE Y AYUDA",
			"RESET_PROGRESS": "RESTABLECER PROGRESO",
			"BACK": "ATRÁS",
			"RESUME": "REANUDAR",
			"RESTART": "REINICIAR",
			"OPTIONS": "OPCIONES",
			"QUIT_RACE": "SALIR DE CARRERA",
			"QUICK_RACE": "CARRERA RÁPIDA",
			"CAREER": "CARRERA / CAMPEONATOS",
			"CHALLENGES": "MAESTRÍA / DESAFÍOS",
		},
	}
	for loc_key in locales.keys():
		var t := Translation.new()
		t.locale = str(loc_key)
		var dict: Dictionary = locales[loc_key]
		for msg_key in dict.keys():
			t.add_message(str(msg_key), str(dict[msg_key]))
		TranslationServer.add_translation(t)

class_name WorldConditionState
extends RefCounted

## Shared runtime world-condition snapshot used identically by TrackManager,
## WheelSuspension (player & AI), AIDriver, and AudioManager.

var weather: int = WorldConditionConfig.WeatherType.CLEAR
var time_of_day: int = WorldConditionConfig.TimeOfDay.DAY
var surface_wetness: float = 0.0
var grip_multiplier: float = 1.0
var rain_intensity: float = 0.0
var water_accumulation: float = 0.0

var _transition_active: bool = false
var _start_weather: int = 0
var _target_weather: int = 0
var _transition_elapsed: float = 0.0
var _transition_duration: float = 45.0


func apply_preset(w: int, t: int) -> void:
	weather = clampi(w, 0, 4)
	time_of_day = clampi(t, 0, 2)
	_transition_active = false
	var props: Dictionary = _weather_properties(weather)
	surface_wetness = float(props["wetness"])
	grip_multiplier = float(props["grip"])
	rain_intensity = float(props["rain"])
	water_accumulation = float(props["water"])


func configure_from_resource(cfg: WorldConditionConfig) -> void:
	if cfg == null:
		apply_preset(WorldConditionConfig.WeatherType.CLEAR, WorldConditionConfig.TimeOfDay.DAY)
		return
	apply_preset(cfg.weather, cfg.time_of_day)
	if cfg.dynamic_transition and cfg.target_weather != cfg.weather:
		_transition_active = true
		_start_weather = cfg.weather
		_target_weather = cfg.target_weather
		_transition_elapsed = 0.0
		_transition_duration = maxf(5.0, cfg.transition_duration_sec)


func step_transition(delta: float) -> void:
	if not _transition_active:
		return
	_transition_elapsed += delta
	var alpha: float = clampf(_transition_elapsed / _transition_duration, 0.0, 1.0)
	var a: Dictionary = _weather_properties(_start_weather)
	var b: Dictionary = _weather_properties(_target_weather)
	surface_wetness = lerpf(float(a["wetness"]), float(b["wetness"]), alpha)
	grip_multiplier = lerpf(float(a["grip"]), float(b["grip"]), alpha)
	rain_intensity = lerpf(float(a["rain"]), float(b["rain"]), alpha)
	water_accumulation = lerpf(float(a["water"]), float(b["water"]), alpha)
	if alpha >= 1.0:
		weather = _target_weather
		_transition_active = false


func get_surface_grip_multiplier(surface_type: StringName) -> float:
	match surface_type:
		&"grass", &"gravel":
			# Off-track surfaces also lose extra traction when saturated
			return clampf(1.0 - surface_wetness * 0.15, 0.78, 1.0)
		_:
			return clampf(grip_multiplier, 0.65, 1.0)


static func _weather_properties(w: int) -> Dictionary:
	match w:
		WorldConditionConfig.WeatherType.CLEAR:
			return {"wetness": 0.0, "grip": 1.00, "rain": 0.0, "water": 0.0}
		WorldConditionConfig.WeatherType.CLOUDY:
			return {"wetness": 0.0, "grip": 0.98, "rain": 0.0, "water": 0.0}
		WorldConditionConfig.WeatherType.LIGHT_RAIN:
			return {"wetness": 0.45, "grip": 0.84, "rain": 0.5, "water": 0.35}
		WorldConditionConfig.WeatherType.HEAVY_RAIN:
			return {"wetness": 0.88, "grip": 0.72, "rain": 1.0, "water": 0.85}
		WorldConditionConfig.WeatherType.POST_RAIN:
			return {"wetness": 0.32, "grip": 0.89, "rain": 0.0, "water": 0.25}
		_:
			return {"wetness": 0.0, "grip": 1.00, "rain": 0.0, "water": 0.0}

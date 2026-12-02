class_name WorldConditionConfig
extends Resource

## Data-driven world condition configuration (weather, time of day, and optional transition).

enum WeatherType {
	CLEAR = 0,
	CLOUDY = 1,
	LIGHT_RAIN = 2,
	HEAVY_RAIN = 3,
	POST_RAIN = 4,
}

enum TimeOfDay {
	DAY = 0,
	SUNSET = 1,
	NIGHT = 2,
}

@export var weather: WeatherType = WeatherType.CLEAR
@export var time_of_day: TimeOfDay = TimeOfDay.DAY
@export var dynamic_transition: bool = false
@export var target_weather: WeatherType = WeatherType.CLEAR
@export var transition_duration_sec: float = 45.0


static func get_weather_name(w: int) -> String:
	match w:
		WeatherType.CLEAR: return "Clear"
		WeatherType.CLOUDY: return "Cloudy"
		WeatherType.LIGHT_RAIN: return "Light Rain"
		WeatherType.HEAVY_RAIN: return "Heavy Rain"
		WeatherType.POST_RAIN: return "Post-Rain"
		_: return "Clear"


static func get_time_name(t: int) -> String:
	match t:
		TimeOfDay.DAY: return "Day"
		TimeOfDay.SUNSET: return "Sunset"
		TimeOfDay.NIGHT: return "Night"
		_: return "Day"

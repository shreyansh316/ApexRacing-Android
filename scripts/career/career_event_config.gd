class_name CareerEventConfig
extends Resource

## Data-driven definition for a single Career event or Championship milestone.

@export var event_id: String = ""
@export var chapter: int = 1
@export var title: String = ""
@export var description: String = ""
@export var circuit_id: String = "apex_international"
@export var mode_type: int = GameModeConfig.ModeType.QUICK_RACE
@export var laps: int = 3
@export var ai_count: int = 3
@export var weather: int = WorldConditionConfig.WeatherType.CLEAR
@export var time_of_day: int = WorldConditionConfig.TimeOfDay.DAY
@export var difficulty_preset: int = 1
@export var reward_credits: int = 300
@export var required_event_id: String = ""

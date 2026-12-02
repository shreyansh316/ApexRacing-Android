class_name AIPersonalityProfile
extends Resource

## Defines driving decision parameters for an AI opponent personality.
## Personality shapes braking points, overtaking, and defensive positioning
## without bypassing vehicle physics.

enum PersonalityType {
	AGGRESSIVE = 0,
	DEFENSIVE = 1,
	CALCULATED = 2,
	CONSISTENT = 3,
}

@export var personality_name: String = "Consistent"
@export var personality_type: PersonalityType = PersonalityType.CONSISTENT
@export_range(0.80, 1.12, 0.01) var corner_speed_factor: float = 0.96
@export_range(0.0, 1.0, 0.05) var overtake_aggression: float = 0.55
@export_range(0.0, 1.0, 0.05) var defensive_strength: float = 0.30
@export_range(8.0, 26.0, 0.5) var overtake_trigger_dist: float = 18.0
@export_range(0.0, 0.15, 0.01) var pace_variance: float = 0.02

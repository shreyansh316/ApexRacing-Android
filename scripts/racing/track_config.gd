class_name TrackConfig
extends Resource

## Reusable track configuration resource.

@export var track_name: String = "Apex International Circuit"
@export var road_width: float = 15.0
@export var curb_width: float = 1.1
@export var barrier_offset: float = 2.2
@export var barrier_height: float = 1.3
@export var sample_segments: int = 180
@export var checkpoint_count: int = 12
@export var runoff_surface_type: StringName = &"grass"
@export var ground_color: Color = Color(0.18, 0.36, 0.16)
@export var control_points: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0, 0),
	Vector3(0, 0, 75),
	Vector3(-25, 0, 125),
	Vector3(-85, 0, 140),
	Vector3(-140, 0, 110),
	Vector3(-155, 0, 50),
	Vector3(-125, 0, 0),
	Vector3(-165, 0, -55),
	Vector3(-150, 0, -115),
	Vector3(-90, 0, -135),
	Vector3(-30, 0, -110),
	Vector3(-5, 0, -90),
	Vector3(0, 0, -60),
])

class_name VehicleManager
extends Node3D

## Spawns and manages the player vehicle and AI opponent vehicles on the starting grid.
## Supports both Phase 2 SimVehicleController (default) and legacy VehicleController rollback.

const SIM_VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/sim_sports_car.tscn")
const LEGACY_VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/player_car.tscn")

@export var use_simulation_physics: bool = true

var player_vehicle: RigidBody3D = null
var ai_vehicles: Array[RigidBody3D] = []
var all_vehicles: Array[RigidBody3D] = []

const AI_NAMES: Array[String] = ["Viper AI", "Apex AI", "Titan AI"]
const AI_COLORS: Array[Color] = [
	Color(0.15, 0.52, 0.92),
	Color(0.95, 0.72, 0.12),
	Color(0.18, 0.78, 0.42),
]


func spawn_vehicles(
	grid_transforms: Array[Transform3D],
	racer_count: int = 4,
	player_starts_last: bool = false
) -> void:
	_clear_vehicles()
	var scene_to_spawn: PackedScene = SIM_VEHICLE_SCENE if use_simulation_physics else LEGACY_VEHICLE_SCENE
	var total_cars: int = clampi(racer_count, 1, grid_transforms.size())
	var player_slot: int = (total_cars - 1) if (player_starts_last and total_cars > 1) else 0
	var ai_counter: int = 0

	for i in range(total_cars):
		var car: RigidBody3D = scene_to_spawn.instantiate() as RigidBody3D
		var is_p: bool = (i == player_slot)
		car.set("is_player", is_p)
		car.set("controls_enabled", false)

		if is_p:
			car.name = "PlayerCar"
			car.set("racer_name", "You")
			car.call("set_car_color", Color(0.88, 0.16, 0.20))
			car.collision_layer = GameConstants.LAYER_PLAYER
			player_vehicle = car
		else:
			car.name = "AICar_%d" % (ai_counter + 1)
			car.set("racer_name", AI_NAMES[ai_counter % AI_NAMES.size()])
			car.call("set_car_color", AI_COLORS[ai_counter % AI_COLORS.size()])
			car.collision_layer = GameConstants.LAYER_AI
			ai_vehicles.append(car)
			ai_counter += 1

		car.collision_mask = (
			GameConstants.LAYER_WORLD
			| GameConstants.LAYER_PLAYER
			| GameConstants.LAYER_AI
			| GameConstants.LAYER_BARRIERS
		)

		add_child(car)
		if i < grid_transforms.size():
			car.call("reset_vehicle", grid_transforms[i])
		all_vehicles.append(car)


func set_all_controls_enabled(enabled: bool) -> void:
	for v in all_vehicles:
		v.set("controls_enabled", enabled)


func _clear_vehicles() -> void:
	for v in all_vehicles:
		if is_instance_valid(v):
			v.queue_free()
	all_vehicles.clear()
	ai_vehicles.clear()
	player_vehicle = null

class_name VehicleManager
extends Node3D

## Spawns and manages the player vehicle and AI opponent vehicles on the starting grid.

const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/player_car.tscn")

var player_vehicle: VehicleController = null
var ai_vehicles: Array[VehicleController] = []
var all_vehicles: Array[VehicleController] = []

const AI_NAMES: Array[String] = ["Viper AI", "Apex AI", "Titan AI"]
const AI_COLORS: Array[Color] = [
	Color(0.15, 0.52, 0.92),
	Color(0.95, 0.72, 0.12),
	Color(0.18, 0.78, 0.42),
]


func spawn_vehicles(grid_transforms: Array[Transform3D]) -> void:
	_clear_vehicles()

	for i in range(4):
		var car: VehicleController = VEHICLE_SCENE.instantiate() as VehicleController
		var is_p: bool = (i == 0)
		car.is_player = is_p
		car.controls_enabled = false

		if is_p:
			car.name = "PlayerCar"
			car.racer_name = "You"
			car.set_car_color(Color(0.88, 0.16, 0.20))
			car.collision_layer = GameConstants.LAYER_PLAYER
			player_vehicle = car
		else:
			var ai_idx: int = i - 1
			car.name = "AICar_%d" % (ai_idx + 1)
			car.racer_name = AI_NAMES[ai_idx]
			car.set_car_color(AI_COLORS[ai_idx])
			car.collision_layer = GameConstants.LAYER_AI
			ai_vehicles.append(car)

		car.collision_mask = (
			GameConstants.LAYER_WORLD
			| GameConstants.LAYER_PLAYER
			| GameConstants.LAYER_AI
			| GameConstants.LAYER_BARRIERS
		)

		add_child(car)
		if i < grid_transforms.size():
			car.reset_vehicle(grid_transforms[i])
		all_vehicles.append(car)


func set_all_controls_enabled(enabled: bool) -> void:
	for v in all_vehicles:
		v.controls_enabled = enabled


func _clear_vehicles() -> void:
	for v in all_vehicles:
		if is_instance_valid(v):
			v.queue_free()
	all_vehicles.clear()
	ai_vehicles.clear()
	player_vehicle = null

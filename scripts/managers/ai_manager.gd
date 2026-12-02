class_name AIManager
extends Node

## Instantiates and manages AIDriver controllers with distinct personality profiles.

var drivers: Array[AIDriver] = []

const AI_SKILLS: Array[float] = [0.96, 0.93, 0.90, 0.92]
const AI_LANES: Array[float] = [2.6, -2.6, 2.6, -2.6]
const PROFILE_PATHS: Array[String] = [
	"res://resources/ai/aggressive_profile.tres",
	"res://resources/ai/calculated_profile.tres",
	"res://resources/ai/defensive_profile.tres",
	"res://resources/ai/consistent_profile.tres",
]


func setup_ai(
	ai_vehicles: Array[RigidBody3D],
	waypoints: Array[Dictionary],
	curve: Curve3D,
	total_length: float
) -> void:
	for d in drivers:
		if is_instance_valid(d):
			d.queue_free()
	drivers.clear()

	var all_cars: Array[RigidBody3D] = []
	var parent_rm := get_parent()
	if parent_rm != null and parent_rm.has_node("VehicleManager"):
		var vm: VehicleManager = parent_rm.get_node("VehicleManager") as VehicleManager
		if vm != null:
			all_cars = vm.all_vehicles

	for i in range(ai_vehicles.size()):
		var driver := AIDriver.new()
		driver.name = "AIDriver_%d" % (i + 1)
		add_child(driver)
		var base_skill: float = AI_SKILLS[i % AI_SKILLS.size()]
		var skill: float = DifficultyManager.get_effective_ai_skill(base_skill)
		var lane: float = AI_LANES[i % AI_LANES.size()]
		var profile: AIPersonalityProfile = load(PROFILE_PATHS[i % PROFILE_PATHS.size()])
		driver.setup(ai_vehicles[i], waypoints, curve, total_length, all_cars, skill, lane, profile)
		drivers.append(driver)

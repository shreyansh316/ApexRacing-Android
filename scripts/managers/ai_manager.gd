class_name AIManager
extends Node

## Instantiates and manages AIDriver controllers for all AI opponent vehicles.

var drivers: Array[AIDriver] = []

const AI_SKILLS: Array[float] = [0.95, 0.90, 0.85]
const AI_LANES: Array[float] = [-2.2, 2.2, 0.0]


func setup_ai(
	ai_vehicles: Array[VehicleController],
	waypoints: Array[Dictionary],
	curve: Curve3D,
	total_length: float
) -> void:
	for d in drivers:
		if is_instance_valid(d):
			d.queue_free()
	drivers.clear()

	var all_cars: Array[VehicleController] = []
	var parent_rm := get_parent()
	if parent_rm != null and parent_rm.has_node("VehicleManager"):
		var vm: VehicleManager = parent_rm.get_node("VehicleManager") as VehicleManager
		if vm != null:
			all_cars = vm.all_vehicles

	for i in range(ai_vehicles.size()):
		var driver := AIDriver.new()
		driver.name = "AIDriver_%d" % (i + 1)
		add_child(driver)
		var skill: float = AI_SKILLS[i % AI_SKILLS.size()]
		var lane: float = AI_LANES[i % AI_LANES.size()]
		driver.setup(ai_vehicles[i], waypoints, curve, total_length, all_cars, skill, lane)
		drivers.append(driver)

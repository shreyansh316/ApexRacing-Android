class_name VehicleCatalog
extends RefCounted

## Central registry of Apex Racing original vehicles and their real SimHandlingConfig resources.

const VEHICLES: Array[Dictionary] = [
	{
		"id": "apex_gtr",
		"name": "Apex GT-R",
		"class_name": "GT Pro",
		"config_path": "res://resources/physics/apex_gt_sim_config.tres",
		"description": "Balanced AWD circuit GT with predictable turn-in and strong traction.",
	},
	{
		"id": "vortex_rs",
		"name": "Vortex RS",
		"class_name": "Track Light",
		"config_path": "res://resources/physics/vortex_rs_sim_config.tres",
		"description": "Lightweight RWD track coupe with high peak tire grip and sharp agility.",
	},
	{
		"id": "titan_v8",
		"name": "Titan V8",
		"class_name": "GT Muscle",
		"config_path": "res://resources/physics/titan_v8_sim_config.tres",
		"description": "High-torque AWD grand tourer built for long straights and heavy braking.",
	},
]


static func get_all() -> Array[Dictionary]:
	return VEHICLES


static func get_by_id(vehicle_id: String) -> Dictionary:
	for v in VEHICLES:
		if v["id"] == vehicle_id:
			return v
	return VEHICLES[0]


static func load_config_for_id(vehicle_id: String) -> SimHandlingConfig:
	var entry: Dictionary = get_by_id(vehicle_id)
	var cfg := load(str(entry["config_path"])) as SimHandlingConfig
	if cfg != null:
		return cfg.duplicate() as SimHandlingConfig
	return SimHandlingConfig.new()

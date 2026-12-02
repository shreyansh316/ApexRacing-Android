extends Control

## Circuit selection screen with real TrackConfig specs and preview.

@onready var circuit_option: OptionButton = %CircuitOption
@onready var info_label: Label = %InfoLabel
@onready var select_button: Button = %SelectButton
@onready var back_button: Button = %BackButton

const CIRCUITS: Array[Dictionary] = [
	{
		"id": "apex_international",
		"path": "res://resources/tracks/apex_circuit_config.tres",
		"summary": "Technical closed circuit with fast main straight, hairpin, and chicane.",
	},
	{
		"id": "coastal_bay",
		"path": "res://resources/tracks/coastal_bay_config.tres",
		"summary": "Wide high-speed coastal circuit with gravel runoff and sweeping corners.",
	},
]


func _ready() -> void:
	circuit_option.clear()
	var sel_idx: int = 0
	for i in range(CIRCUITS.size()):
		var cfg := load(str(CIRCUITS[i]["path"])) as TrackConfig
		var cname: String = cfg.track_name if cfg != null else CIRCUITS[i]["id"]
		circuit_option.add_item(cname, i)
		circuit_option.set_item_metadata(i, CIRCUITS[i]["id"])
		if CIRCUITS[i]["id"] == SaveProfileManager.selected_circuit_id:
			sel_idx = i
	circuit_option.select(sel_idx)
	circuit_option.item_selected.connect(func(idx: int) -> void:
		SaveProfileManager.set_selected_circuit(str(circuit_option.get_item_metadata(idx)))
		_refresh_info(idx)
	)
	select_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU))
	back_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU))
	_refresh_info(sel_idx)


func _refresh_info(idx: int) -> void:
	var item: Dictionary = CIRCUITS[idx]
	var cfg := load(str(item["path"])) as TrackConfig
	if cfg == null:
		return
	var curve := TrackBuilder._build_closed_curve(cfg.control_points)
	var length_m: float = curve.get_baked_length()
	info_label.text = (
		"%s\n\n"
		+ "Track Length: %.0f m\n"
		+ "Road Width: %.1f m   |   Checkpoints: %d\n"
		+ "Runoff Surface: %s\n\n"
		+ "%s"
	) % [
		cfg.track_name, length_m, cfg.road_width, cfg.checkpoint_count,
		str(cfg.runoff_surface_type).capitalize(), str(item["summary"])
	]

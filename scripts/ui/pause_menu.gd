class_name PauseMenu
extends Control

## Split Pause Menu overlay (Screen 8): Left action column (Resume, Restart,
## Options, Quit Race) and Right live circuit/mode/objective checklist.

@onready var split_box: HBoxContainer = %SplitBox
@onready var menu_panel: PanelContainer = %MenuPanel
@onready var objective_panel: PanelContainer = %ObjectivePanel
@onready var resume_button: Button = %ResumeButton
@onready var restart_button: Button = %RestartButton
@onready var settings_button: Button = %SettingsButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var settings_overlay: Control = %SettingsOverlay

@onready var track_name_label: Label = %TrackNameLabel
@onready var mode_name_label: Label = %ModeNameLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var checklist_label: Label = %ChecklistLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	settings_overlay.visible = false
	settings_overlay.standalone_mode = false
	settings_overlay.back_requested.connect(_on_settings_back)

	resume_button.pressed.connect(func() -> void: GameManager.set_paused(false))
	restart_button.pressed.connect(func() -> void: GameManager.restart_race())
	settings_button.pressed.connect(_on_settings_pressed)
	main_menu_button.pressed.connect(func() -> void: GameManager.return_to_main_menu())

	GameManager.game_paused_changed.connect(_on_paused_changed)


func _on_paused_changed(paused: bool) -> void:
	visible = paused
	if paused:
		split_box.visible = true
		menu_panel.visible = true
		objective_panel.visible = true
		settings_overlay.visible = false
		_refresh_race_summary()


func _refresh_race_summary() -> void:
	var rm: RaceManager = _find_race_manager()
	if rm == null:
		return

	if rm.track_manager != null and rm.track_manager.track_config != null:
		track_name_label.text = rm.track_manager.track_config.track_name.to_upper()

	var total_laps: int = rm.progress_manager.total_laps if rm.progress_manager != null else 3
	var mode_str: String = "QUICK RACE"
	var obj_str: String = "Finish 1st across %d laps" % total_laps
	var status_extra: String = ""

	if rm.mode_controller != null and rm.mode_controller.config != null:
		var cfg: GameModeConfig = rm.mode_controller.config
		mode_str = cfg.mode_name.to_upper()
		if cfg.ai_count == 0:
			obj_str = "Complete %d laps with best pace" % total_laps
		var hud_status: String = rm.mode_controller.get_hud_status_text()
		if not hud_status.is_empty():
			status_extra = "\n• Mode: %s" % hud_status

	mode_name_label.text = mode_str
	objective_label.text = obj_str

	var lap_num: int = 1
	var pos_str: String = "1st / 1"
	if rm.vehicle_manager != null and rm.vehicle_manager.player_vehicle != null and rm.progress_manager != null:
		var p_state: Dictionary = rm.progress_manager.get_racer_state(rm.vehicle_manager.player_vehicle)
		lap_num = maxi(1, int(p_state.get("current_lap", 1)))
		var pos_val: int = maxi(1, int(p_state.get("position", 1)))
		var total_racers: int = maxi(1, rm.vehicle_manager.all_vehicles.size())
		pos_str = "%s / %d" % [RaceHUD._ordinal(pos_val), total_racers]

	checklist_label.text = "• Lap: %d / %d\n• Position: %s\n• Elapsed: %s%s" % [
		lap_num,
		total_laps,
		pos_str,
		FormatUtils.format_time(rm.get_race_time()),
		status_extra
	]


func _find_race_manager() -> RaceManager:
	var p: Node = get_parent()
	while p != null:
		if p is RaceManager:
			return p as RaceManager
		p = p.get_parent()
	return get_tree().current_scene as RaceManager


func _on_settings_pressed() -> void:
	split_box.visible = false
	menu_panel.visible = false
	settings_overlay.visible = true


func _on_settings_back() -> void:
	settings_overlay.visible = false
	split_box.visible = true
	menu_panel.visible = true
	objective_panel.visible = true

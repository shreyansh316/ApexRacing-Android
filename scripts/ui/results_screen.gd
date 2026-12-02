class_name ResultsScreen
extends Control

## Displays final race position, total race time, best lap, and full standings.

@onready var position_title: Label = %PositionTitle
@onready var total_time_label: Label = %TotalTimeLabel
@onready var best_lap_label: Label = %BestLapLabel
@onready var standings_list: VBoxContainer = %StandingsList
@onready var next_round_button: Button = %NextRoundButton
@onready var restart_button: Button = %RestartButton
@onready var main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	next_round_button.pressed.connect(func() -> void: GameManager.advance_championship_round())
	restart_button.pressed.connect(func() -> void: GameManager.restart_race())
	main_menu_button.pressed.connect(func() -> void: GameManager.return_to_main_menu())


func show_results(standings: Array[Dictionary]) -> void:
	visible = true
	var is_champ: bool = (GameManager.selected_mode == GameModeConfig.ModeType.CHAMPIONSHIP)
	next_round_button.visible = is_champ and GameManager.championship_round < 3
	position_title.text = "FINISHED %s!" % FormatUtils.ordinal(GameManager.last_player_position).to_upper()
	total_time_label.text = "Race Time: %s" % FormatUtils.format_time(GameManager.last_race_time_sec)
	if GameManager.last_best_lap_sec > 0.0:
		best_lap_label.text = "Best Lap: %s" % FormatUtils.format_time(GameManager.last_best_lap_sec)
	else:
		best_lap_label.text = "Best Lap: --:--.--"
	if not GameManager.last_mode_summary.is_empty():
		best_lap_label.text += "   |   " + GameManager.last_mode_summary

	for child in standings_list.get_children():
		child.queue_free()

	for entry in standings:
		var lbl := Label.new()
		var pos_str: String = FormatUtils.ordinal(int(entry["position"]))
		var rname: String = str(entry["name"])
		var status_str: String = ""
		if entry["finished"]:
			status_str = FormatUtils.format_time(float(entry["finish_time"]))
		else:
			status_str = "Lap %d / %d (Running)" % [maxi(1, int(entry["current_lap"])), GameManager.total_laps]
		lbl.text = "%s   %-12s   %s" % [pos_str, rname, status_str]
		lbl.add_theme_font_size_override("font_size", 18)
		if entry["is_player"]:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
		standings_list.add_child(lbl)

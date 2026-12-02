class_name ResultsScreen
extends Control

## Displays final race position, total race time, best lap, and full standings.

@onready var position_title: Label = %PositionTitle
@onready var total_time_label: Label = %TotalTimeLabel
@onready var best_lap_label: Label = %BestLapLabel
@onready var standings_list: VBoxContainer = %StandingsList
@onready var restart_button: Button = %RestartButton
@onready var main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	restart_button.pressed.connect(func() -> void: GameManager.restart_race())
	main_menu_button.pressed.connect(func() -> void: GameManager.return_to_main_menu())


func show_results(standings: Array[Dictionary]) -> void:
	visible = true
	position_title.text = "FINISHED %s!" % RaceHUD._ordinal(GameManager.last_player_position).to_upper()
	total_time_label.text = "Race Time: %s" % RaceHUD.format_time(GameManager.last_race_time_sec)
	if GameManager.last_best_lap_sec > 0.0:
		best_lap_label.text = "Best Lap: %s" % RaceHUD.format_time(GameManager.last_best_lap_sec)
	else:
		best_lap_label.text = "Best Lap: --:--.--"

	for child in standings_list.get_children():
		child.queue_free()

	for entry in standings:
		var lbl := Label.new()
		var pos_str: String = RaceHUD._ordinal(int(entry["position"]))
		var rname: String = str(entry["name"])
		var status_str: String = "Finished" if entry["finished"] else "Lap %d" % maxi(1, int(entry["current_lap"]))
		if entry["finished"]:
			status_str = RaceHUD.format_time(float(entry["finish_time"]))
		lbl.text = "%s   %-12s   %s" % [pos_str, rname, status_str]
		lbl.add_theme_font_size_override("font_size", 18)
		if entry["is_player"]:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
		standings_list.add_child(lbl)

extends Control

## Challenges Board, Verified Achievements List, and Persisted Driver Profile.

@onready var back_button: Button = %BackButton
@onready var challenge_list: VBoxContainer = %ChallengeList
@onready var achievement_list: VBoxContainer = %AchievementList
@onready var profile_stats_label: Label = %ProfileStatsLabel

const CHALLENGES: Array[Dictionary] = [
	{
		"title": "TIME TRIAL — APEX INTERNATIONAL (CLEAR DAY)",
		"mode": GameModeConfig.ModeType.TIME_TRIAL,
		"circuit": "apex_international",
		"weather": WorldConditionConfig.WeatherType.CLEAR,
		"time": WorldConditionConfig.TimeOfDay.DAY,
	},
	{
		"title": "CLEAN-LAP PRECISION — COASTAL BAY GP (CLOUDY)",
		"mode": GameModeConfig.ModeType.CLEAN_LAP_CHALLENGE,
		"circuit": "coastal_bay",
		"weather": WorldConditionConfig.WeatherType.CLOUDY,
		"time": WorldConditionConfig.TimeOfDay.DAY,
	},
	{
		"title": "OVERTAKING CHALLENGE — P4 TO P1 (SUNSET)",
		"mode": GameModeConfig.ModeType.OVERTAKING_CHALLENGE,
		"circuit": "apex_international",
		"weather": WorldConditionConfig.WeatherType.CLEAR,
		"time": WorldConditionConfig.TimeOfDay.SUNSET,
	},
	{
		"title": "RAIN SPRINT — COASTAL BAY GP (HEAVY RAIN)",
		"mode": GameModeConfig.ModeType.SPRINT,
		"circuit": "coastal_bay",
		"weather": WorldConditionConfig.WeatherType.HEAVY_RAIN,
		"time": WorldConditionConfig.TimeOfDay.DAY,
	},
]

const ACHIEVEMENT_DESCS: Dictionary = {
	"first_finish": "First Finish — Complete any race.",
	"first_podium": "First Podium — Finish 3rd or higher.",
	"first_win": "Race Winner — Finish 1st in any race.",
	"championship_winner": "Champion — Win a 3-round Championship.",
	"clean_lap_master": "Clean Lap Master — Pass a Clean-Lap Challenge.",
	"time_trial_ace": "Time Trial Ace — Set a recorded lap in Time Trial.",
	"overtake_specialist": "Overtake Specialist — Complete 5 total overtakes.",
	"collector_all_cars": "Collector — Own all vehicles in the catalog.",
	"rain_master": "Rain Master — Win a race in Light or Heavy Rain.",
	"night_runner": "Night Runner — Win a race at Night.",
}


func _ready() -> void:
	back_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU))
	_populate_challenges()
	_populate_achievements()
	_populate_profile()


func _populate_challenges() -> void:
	for child in challenge_list.get_children():
		child.queue_free()
	for ch in CHALLENGES:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 54)
		btn.text = str(ch["title"])
		btn.pressed.connect(_launch_challenge.bind(ch))
		challenge_list.add_child(btn)


func _launch_challenge(ch: Dictionary) -> void:
	GameManager.active_career_event_id = ""
	GameManager.selected_mode = int(ch["mode"])
	SaveProfileManager.set_selected_circuit(str(ch["circuit"]))
	GameManager.apply_world_condition(int(ch["weather"]), int(ch["time"]))
	SceneManager.change_scene(GameConstants.SCENE_MODE_TRACK_SELECT)


func _populate_achievements() -> void:
	for child in achievement_list.get_children():
		child.queue_free()
	for ach_id in SaveProfileManager.RECOGNIZED_ACHIEVEMENTS:
		var unlocked: bool = ach_id in SaveProfileManager.achievements
		var lbl := Label.new()
		lbl.text = "[%s] %s" % ["UNLOCKED" if unlocked else "LOCKED", str(ACHIEVEMENT_DESCS.get(ach_id, ach_id))]
		lbl.add_theme_color_override("font_color", Color(0.30, 0.83, 0.57) if unlocked else Color(0.68, 0.74, 0.84))
		lbl.add_theme_font_size_override("font_size", 16)
		achievement_list.add_child(lbl)


func _populate_profile() -> void:
	var st: Dictionary = SaveProfileManager.driver_stats
	var apex_best: float = float(SaveProfileManager.best_lap_times.get("apex_international", 0.0))
	var coastal_best: float = float(SaveProfileManager.best_lap_times.get("coastal_bay", 0.0))
	var apex_str: String = FormatUtils.format_time(apex_best) if apex_best > 0.0 else "--:--.--"
	var coastal_str: String = FormatUtils.format_time(coastal_best) if coastal_best > 0.0 else "--:--.--"

	profile_stats_label.text = (
		"DRIVER ID: %s\n"
		+ "CREDITS: %d CR   |   OWNED VEHICLES: %d / %d\n\n"
		+ "RACES COMPLETED: %d   |   WINS: %d   |   PODIUMS: %d\n"
		+ "CLEAN LAPS: %d   |   TOTAL OVERTAKES: %d\n"
		+ "ACHIEVEMENTS UNLOCKED: %d / %d\n\n"
		+ "BEST LAP (APEX INTERNATIONAL): %s\n"
		+ "BEST LAP (COASTAL BAY GP): %s"
	) % [
		SaveProfileManager.player_id,
		SaveProfileManager.credits,
		SaveProfileManager.unlocked_vehicles.size(),
		VehicleCatalog.get_all().size(),
		int(st.get("races_completed", 0)),
		int(st.get("wins", 0)),
		int(st.get("podiums", 0)),
		int(st.get("clean_laps", 0)),
		int(st.get("total_overtakes", 0)),
		SaveProfileManager.achievements.size(),
		SaveProfileManager.RECOGNIZED_ACHIEVEMENTS.size(),
		apex_str,
		coastal_str,
	]

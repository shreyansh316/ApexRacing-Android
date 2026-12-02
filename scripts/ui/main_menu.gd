extends Control

## Main Menu UI controller. Handles Play, Settings, Lap count selection, and Exit.

@onready var play_button: Button = %PlayButton
@onready var settings_button: Button = %SettingsButton
@onready var exit_button: Button = %ExitButton
@onready var laps_option: OptionButton = %LapsOption
@onready var version_label: Label = %VersionLabel


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	laps_option.clear()
	laps_option.add_item("2 Laps", 2)
	laps_option.add_item("3 Laps", 3)
	laps_option.add_item("5 Laps", 5)
	var selected_idx: int = 1
	for i in range(laps_option.item_count):
		if laps_option.get_item_id(i) == GameManager.total_laps:
			selected_idx = i
			break
	laps_option.select(selected_idx)
	laps_option.item_selected.connect(_on_laps_selected)

	if OS.get_name() == "Android":
		exit_button.visible = true

	version_label.text = "v1.0  |  GL Compatibility  |  3 AI Opponents"


func _on_laps_selected(index: int) -> void:
	GameManager.total_laps = laps_option.get_item_id(index)


func _on_play_pressed() -> void:
	GameManager.start_race()


func _on_settings_pressed() -> void:
	SceneManager.change_scene(GameConstants.SCENE_SETTINGS)


func _on_exit_pressed() -> void:
	GameManager.quit_game()

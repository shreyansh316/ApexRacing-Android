class_name PauseMenu
extends Control

## Pause Menu overlay supporting Resume, Restart, embedded Settings, and Main Menu.

@onready var resume_button: Button = %ResumeButton
@onready var restart_button: Button = %RestartButton
@onready var settings_button: Button = %SettingsButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var menu_panel: PanelContainer = %MenuPanel
@onready var settings_overlay: Control = %SettingsOverlay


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
		menu_panel.visible = true
		settings_overlay.visible = false


func _on_settings_pressed() -> void:
	menu_panel.visible = false
	settings_overlay.visible = true


func _on_settings_back() -> void:
	settings_overlay.visible = false
	menu_panel.visible = true

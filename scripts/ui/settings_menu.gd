extends Control

## Two-column Settings Menu UI controller. Works both as a standalone scene from
## Main Menu and as an embedded quick-options overlay inside the Pause Menu.

signal back_requested

@export var standalone_mode: bool = true

@onready var title_label: Label = %Title
@onready var sound_display_tab_btn: Button = %SoundDisplayTabBtn
@onready var controls_tab_btn: Button = %ControlsTabBtn
@onready var language_tab_btn: Button = %LanguageTabBtn
@onready var about_tab_btn: Button = %AboutTabBtn
@onready var reset_tab_btn: Button = %ResetTabBtn
@onready var back_button: Button = %BackButton

@onready var sound_display_tab: Control = %SoundDisplayTab
@onready var controls_tab: Control = %ControlsTab
@onready var language_tab: Control = %LanguageTab
@onready var about_tab: Control = %AboutTab
@onready var reset_tab: Control = %ResetTab

@onready var quality_option: OptionButton = %QualityOption
@onready var master_slider: HSlider = %MasterSlider
@onready var engine_slider: HSlider = %EngineSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var camera_option: OptionButton = %CameraOption
@onready var speed_unit_option: OptionButton = %SpeedUnitOption
@onready var cinematics_check: CheckButton = %CinematicsCheck
@onready var reduced_fx_check: CheckButton = %ReducedFxCheck
@onready var fps_check: CheckButton = %FpsCheck

@onready var control_scheme_option: OptionButton = %ControlSchemeOption
@onready var sensitivity_slider: HSlider = %SensitivitySlider

@onready var current_lang_label: Label = %CurrentLangLabel
@onready var lang_en_btn: Button = %LangEnBtn
@onready var lang_fr_btn: Button = %LangFrBtn
@onready var lang_de_btn: Button = %LangDeBtn
@onready var lang_es_btn: Button = %LangEsBtn

@onready var data_sharing_check: CheckButton = %DataSharingCheck
@onready var reset_confirm_open_btn: Button = %ResetConfirmOpenBtn
@onready var reset_status_label: Label = %ResetStatusLabel
@onready var reset_confirm_dialog: ConfirmationDialog = %ResetConfirmDialog

var _tab_buttons: Array[Button] = []
var _tab_panels: Array[Control] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_tab_buttons = [
		sound_display_tab_btn,
		controls_tab_btn,
		language_tab_btn,
		about_tab_btn,
		reset_tab_btn,
	]
	_tab_panels = [
		sound_display_tab,
		controls_tab,
		language_tab,
		about_tab,
		reset_tab,
	]

	for i in range(_tab_buttons.size()):
		_tab_buttons[i].pressed.connect(_on_tab_pressed.bind(i))

	quality_option.clear()
	quality_option.add_item("Low (Battery / Low-End)", GameConstants.QualityLevel.LOW)
	quality_option.add_item("Medium (Balanced)", GameConstants.QualityLevel.MEDIUM)
	quality_option.add_item("High (Best Visuals)", GameConstants.QualityLevel.HIGH)
	quality_option.select(SettingsManager.quality_level)
	quality_option.item_selected.connect(_on_quality_selected)

	master_slider.value = SettingsManager.master_volume
	engine_slider.value = SettingsManager.engine_volume
	sfx_slider.value = SettingsManager.sfx_volume
	sensitivity_slider.value = SettingsManager.steering_sensitivity
	cinematics_check.button_pressed = SettingsManager.cinematics_enabled
	reduced_fx_check.button_pressed = SettingsManager.reduced_effects
	fps_check.button_pressed = SettingsManager.show_fps
	data_sharing_check.button_pressed = SettingsManager.data_sharing_opt_in

	camera_option.clear()
	camera_option.add_item("Third-Person Chase", GameConstants.CameraMode.THIRD_PERSON)
	camera_option.add_item("Hood", GameConstants.CameraMode.HOOD)
	camera_option.add_item("Cockpit", GameConstants.CameraMode.COCKPIT)
	camera_option.add_item("Bumper", GameConstants.CameraMode.BUMPER)
	camera_option.select(SettingsManager.camera_mode)
	camera_option.item_selected.connect(func(idx: int) -> void: SettingsManager.set_camera_mode(camera_option.get_item_id(idx)))

	speed_unit_option.clear()
	speed_unit_option.add_item("KM/H (Metric)", 0)
	speed_unit_option.add_item("MPH (Imperial)", 1)
	speed_unit_option.select(1 if SettingsManager.speed_unit_mph else 0)
	speed_unit_option.item_selected.connect(func(idx: int) -> void: SettingsManager.set_speed_unit_mph(idx == 1))

	control_scheme_option.clear()
	control_scheme_option.add_item("On-Screen Pedals", GameConstants.ControlScheme.TOUCH_BUTTONS)
	control_scheme_option.add_item("Directional Buttons", GameConstants.ControlScheme.DIRECTIONAL)
	control_scheme_option.add_item("Tilt Steering", GameConstants.ControlScheme.TILT_STEER)
	control_scheme_option.select(SettingsManager.control_scheme)
	control_scheme_option.item_selected.connect(func(idx: int) -> void: SettingsManager.set_control_scheme(control_scheme_option.get_item_id(idx)))

	master_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_master_volume(v))
	engine_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_engine_volume(v))
	sfx_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_sfx_volume(v))
	sensitivity_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_steering_sensitivity(v))
	cinematics_check.toggled.connect(func(b: bool) -> void: SettingsManager.set_cinematics_enabled(b))
	reduced_fx_check.toggled.connect(func(b: bool) -> void: SettingsManager.set_reduced_effects(b))
	fps_check.toggled.connect(func(b: bool) -> void: SettingsManager.set_show_fps(b))
	data_sharing_check.toggled.connect(func(b: bool) -> void: SettingsManager.set_data_sharing_opt_in(b))

	lang_en_btn.pressed.connect(func() -> void: _apply_language("en"))
	lang_fr_btn.pressed.connect(func() -> void: _apply_language("fr"))
	lang_de_btn.pressed.connect(func() -> void: _apply_language("de"))
	lang_es_btn.pressed.connect(func() -> void: _apply_language("es"))

	reset_confirm_open_btn.pressed.connect(func() -> void: reset_confirm_dialog.popup_centered())
	reset_confirm_dialog.confirmed.connect(_on_reset_confirmed)
	back_button.pressed.connect(_on_back_pressed)

	# In embedded Pause Quick-Settings mode, hide destructive Reset Progress tab
	if not standalone_mode:
		reset_tab_btn.visible = false

	select_tab(0)
	_refresh_localized_labels()


func select_tab(index: int) -> void:
	var clamped: int = clampi(index, 0, _tab_panels.size() - 1)
	for i in range(_tab_panels.size()):
		_tab_panels[i].visible = (i == clamped)
		_tab_buttons[i].set_pressed_no_signal(i == clamped)


func _on_tab_pressed(index: int) -> void:
	select_tab(index)


func _on_quality_selected(index: int) -> void:
	SettingsManager.set_quality_level(quality_option.get_item_id(index))


func _apply_language(locale: String) -> void:
	SettingsManager.set_language_code(locale)
	_refresh_localized_labels()


func _refresh_localized_labels() -> void:
	title_label.text = tr("SETTINGS")
	sound_display_tab_btn.text = tr("SOUND_DISPLAY")
	controls_tab_btn.text = tr("CONTROLS")
	language_tab_btn.text = tr("LANGUAGE")
	about_tab_btn.text = tr("ABOUT_HELP")
	reset_tab_btn.text = tr("RESET_PROGRESS")
	back_button.text = tr("BACK")
	var names: Dictionary = {
		"en": "English (en)",
		"fr": "Français (fr)",
		"de": "Deutsch (de)",
		"es": "Español (es)",
	}
	current_lang_label.text = "Active Language: %s" % names.get(SettingsManager.language_code, SettingsManager.language_code)


func _on_reset_confirmed() -> void:
	SaveProfileManager.reset_progress()
	reset_status_label.text = "Progress reset completed."


func _on_back_pressed() -> void:
	if standalone_mode:
		SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU)
	else:
		back_requested.emit()

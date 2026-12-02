extends Control

## Settings Menu UI controller. Works both as a standalone scene from Main Menu
## and as an embedded overlay inside the Pause Menu.

signal back_requested

@export var standalone_mode: bool = true

@onready var quality_option: OptionButton = %QualityOption
@onready var master_slider: HSlider = %MasterSlider
@onready var engine_slider: HSlider = %EngineSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sensitivity_slider: HSlider = %SensitivitySlider
@onready var fps_check: CheckButton = %FpsCheck
@onready var back_button: Button = %BackButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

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
	fps_check.button_pressed = SettingsManager.show_fps

	master_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_master_volume(v))
	engine_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_engine_volume(v))
	sfx_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_sfx_volume(v))
	sensitivity_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_steering_sensitivity(v))
	fps_check.toggled.connect(func(b: bool) -> void: SettingsManager.set_show_fps(b))
	back_button.pressed.connect(_on_back_pressed)


func _on_quality_selected(index: int) -> void:
	SettingsManager.set_quality_level(quality_option.get_item_id(index))


func _on_back_pressed() -> void:
	if standalone_mode:
		SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU)
	else:
		back_requested.emit()

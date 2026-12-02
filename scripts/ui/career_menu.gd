extends Control

## Career Overview, Chapter Selector, Event Briefing, and Launch Controller.

@onready var progress_summary_label: Label = %ProgressSummaryLabel
@onready var ch1_btn: Button = %Ch1Btn
@onready var ch2_btn: Button = %Ch2Btn
@onready var ch3_btn: Button = %Ch3Btn
@onready var event_list_vbox: VBoxContainer = %EventListVBox
@onready var event_title_label: Label = %EventTitleLabel
@onready var event_desc_label: Label = %EventDescLabel
@onready var event_meta_label: Label = %EventMetaLabel
@onready var event_status_label: Label = %EventStatusLabel
@onready var back_button: Button = %BackButton
@onready var start_event_button: Button = %StartEventButton

var _active_chapter: int = 1
var _selected_event_id: String = ""
var _chapter_buttons: Array[Button] = []


func _ready() -> void:
	_chapter_buttons = [ch1_btn, ch2_btn, ch3_btn]
	for i in range(_chapter_buttons.size()):
		_chapter_buttons[i].pressed.connect(_select_chapter.bind(i + 1))

	back_button.pressed.connect(func() -> void: SceneManager.change_scene(GameConstants.SCENE_MAIN_MENU))
	start_event_button.pressed.connect(_on_start_event)

	_select_chapter(clampi(SaveProfileManager.career_chapter, 1, 3))


func _select_chapter(chapter: int) -> void:
	_active_chapter = chapter
	for i in range(_chapter_buttons.size()):
		_chapter_buttons[i].set_pressed_no_signal((i + 1) == chapter)

	for child in event_list_vbox.get_children():
		child.queue_free()

	var events: Array[CareerEventConfig] = CareerCatalog.get_events_for_chapter(chapter)
	for i in range(events.size()):
		var ev: CareerEventConfig = events[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 56)
		var tag: String = "DONE" if CareerCatalog.is_event_completed(ev.event_id) else ("OPEN" if CareerCatalog.is_event_unlocked(ev.event_id) else "LOCKED")
		btn.text = "[%s] %s" % [tag, ev.title]
		btn.pressed.connect(_select_event.bind(ev.event_id))
		event_list_vbox.add_child(btn)
		if i == 0:
			_selected_event_id = ev.event_id

	_refresh_briefing()


func _select_event(event_id: String) -> void:
	_selected_event_id = event_id
	_refresh_briefing()


func _refresh_briefing() -> void:
	var all_events: Array[CareerEventConfig] = CareerCatalog.get_all_events()
	progress_summary_label.text = "COMPLETED: %d / %d   •   CREDITS: %d" % [
		SaveProfileManager.completed_events.size(),
		all_events.size(),
		SaveProfileManager.credits
	]

	var ev: CareerEventConfig = CareerCatalog.get_by_id(_selected_event_id)
	if ev == null:
		return

	var c_name: String = "Coastal Bay GP" if ev.circuit_id == "coastal_bay" else "Apex International Circuit"
	var mode_cfg := GameModeConfig.create_preset(ev.mode_type as GameModeConfig.ModeType)
	var unlocked: bool = CareerCatalog.is_event_unlocked(ev.event_id)
	var completed: bool = CareerCatalog.is_event_completed(ev.event_id)

	event_title_label.text = ev.title.to_upper()
	event_desc_label.text = ev.description
	event_meta_label.text = "Circuit: %s\nMode: %s (%d Laps, %d AI)\nConditions: %s • %s\nReward: %d CR" % [
		c_name,
		mode_cfg.mode_name,
		ev.laps,
		ev.ai_count,
		WorldConditionConfig.get_weather_name(ev.weather),
		WorldConditionConfig.get_time_name(ev.time_of_day),
		ev.reward_credits
	]

	if completed:
		event_status_label.text = "STATUS: COMPLETED (REWARD CLAIMED)" if SaveProfileManager.has_claimed_event_reward(ev.event_id) else "STATUS: COMPLETED"
		event_status_label.add_theme_color_override("font_color", Color(0.30, 0.83, 0.57))
	elif unlocked:
		event_status_label.text = "STATUS: AVAILABLE"
		event_status_label.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	else:
		event_status_label.text = "STATUS: LOCKED (Complete previous event first)"
		event_status_label.add_theme_color_override("font_color", Color(0.95, 0.35, 0.35))

	start_event_button.disabled = not unlocked


func _on_start_event() -> void:
	GameManager.launch_career_event(_selected_event_id)

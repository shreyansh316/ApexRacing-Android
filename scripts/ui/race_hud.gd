class_name RaceHUD
extends Control

## In-race HUD displaying speedometer, gear, lap, position, timer,
## countdown banner, FPS counter, and mobile touch controls.

@onready var position_label: Label = %PositionLabel
@onready var lap_label: Label = %LapLabel
@onready var progress_label: Label = %ProgressLabel
@onready var track_minimap: TrackMinimap = %TrackMinimap
@onready var timer_label: Label = %TimerLabel
@onready var fps_label: Label = %FpsLabel
@onready var mode_status_label: Label = %ModeStatusLabel
@onready var callout_label: Label = %CalloutLabel
@onready var speed_label: Label = %SpeedLabel
@onready var unit_label: Label = %UnitLabel
@onready var gear_label: Label = %GearLabel
@onready var countdown_label: Label = %CountdownLabel
@onready var camera_button: Button = %CameraButton
@onready var pause_button: Button = %PauseButton

@onready var left_button: Button = %LeftButton
@onready var right_button: Button = %RightButton
@onready var brake_button: Button = %BrakeButton
@onready var gas_button: Button = %GasButton

var _race_manager: RaceManager = null
var _go_hide_timer: float = 0.0
var _callout_timer: float = 0.0
var _last_lap_shown: int = 1
var _last_player_pos: int = 0
var _drift_cooldown: float = 0.0
var _active_touches: Dictionary = {} # int (finger index) -> StringName


func _ready() -> void:
	pause_button.pressed.connect(_on_pause_pressed)
	camera_button.pressed.connect(_on_camera_pressed)
	GameManager.game_paused_changed.connect(_on_game_paused_changed)
	visibility_changed.connect(_on_visibility_changed)

	# Keep buttons non-blocking for multi-touch pointer tracking in _input
	for btn in [left_button, right_button, brake_button, gas_button]:
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

	fps_label.visible = SettingsManager.show_fps
	countdown_label.visible = true


func _exit_tree() -> void:
	_clear_all_touches()


func _input(event: InputEvent) -> void:
	if not visible or GameManager.is_paused:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			var action: StringName = _hit_test_touch_button(touch.position)
			if action != &"":
				_active_touches[touch.index] = action
				_recompute_touch_inputs()
		else:
			if _active_touches.has(touch.index):
				_active_touches.erase(touch.index)
				_recompute_touch_inputs()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _active_touches.has(drag.index):
			var action: StringName = _hit_test_touch_button(drag.position)
			if action == &"":
				_active_touches.erase(drag.index)
			else:
				_active_touches[drag.index] = action
			_recompute_touch_inputs()


func _hit_test_touch_button(screen_pos: Vector2) -> StringName:
	if left_button.get_global_rect().has_point(screen_pos):
		return &"left"
	if right_button.get_global_rect().has_point(screen_pos):
		return &"right"
	if brake_button.get_global_rect().has_point(screen_pos):
		return &"brake"
	if gas_button.get_global_rect().has_point(screen_pos):
		return &"gas"
	return &""


func _recompute_touch_inputs() -> void:
	var left: bool = false
	var right: bool = false
	var brake: bool = false
	var gas: bool = false
	for action in _active_touches.values():
		match action:
			&"left": left = true
			&"right": right = true
			&"brake": brake = true
			&"gas": gas = true
	InputManager.set_touch_steer_left(left)
	InputManager.set_touch_steer_right(right)
	InputManager.set_touch_brake(brake)
	InputManager.set_touch_accelerate(gas)


func _clear_all_touches() -> void:
	_active_touches.clear()
	InputManager.clear_touch_inputs()


func _on_game_paused_changed(_paused: bool) -> void:
	_clear_all_touches()


func _on_visibility_changed() -> void:
	if not visible:
		_clear_all_touches()


func bind_race_manager(rm: RaceManager) -> void:
	_race_manager = rm
	_race_manager.countdown_tick.connect(_on_countdown_tick)
	_race_manager.race_started.connect(_on_race_started)
	_race_manager.race_finished.connect(_on_race_finished)
	_race_manager.progress_manager.standings_updated.connect(_on_standings_updated)
	if _race_manager.track_manager != null and _race_manager.track_manager.curve != null:
		track_minimap.set_track_curve(_race_manager.track_manager.curve)
	_last_lap_shown = 1
	_last_player_pos = 0


func _process(delta: float) -> void:
	if _race_manager == null:
		return

	fps_label.visible = SettingsManager.show_fps
	if SettingsManager.show_fps:
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

	timer_label.text = FormatUtils.format_time(_race_manager.get_race_time())

	if _race_manager.mode_controller != null:
		var mode_txt: String = _race_manager.mode_controller.get_hud_status_text()
		mode_status_label.visible = not mode_txt.is_empty()
		if mode_status_label.visible:
			mode_status_label.text = mode_txt
			var is_bad: bool = mode_txt.begins_with("INVALID")
			mode_status_label.add_theme_color_override(
				"font_color",
				Color(0.95, 0.30, 0.30) if is_bad else Color(0.45, 0.92, 0.55)
			)

	var player: RigidBody3D = _race_manager.vehicle_manager.player_vehicle
	if player != null:
		var kmh: float = float(player.call("get_speed_kmh"))
		if SettingsManager.speed_unit_mph:
			speed_label.text = "%d" % roundi(kmh * 0.621371)
			unit_label.text = " MPH"
		else:
			speed_label.text = "%d" % roundi(kmh)
			unit_label.text = " KM/H"
		gear_label.text = "GEAR %s" % str(player.call("get_current_gear"))

		var state: Dictionary = _race_manager.progress_manager.get_racer_state(player)
		var lap_num: int = maxi(1, int(state.get("current_lap", 1)))
		var total_laps: int = _race_manager.progress_manager.total_laps
		lap_label.text = "LAP %d / %d" % [lap_num, total_laps]

		var total_race_dist: float = maxf(1.0, _race_manager.track_manager.total_length * float(total_laps))
		var pct: int = clampi(roundi((float(state.get("total_progress", 0.0)) / total_race_dist) * 100.0), 0, 100)
		progress_label.text = "RACE %d%%" % pct

		if lap_num > _last_lap_shown and _race_manager.current_state == GameConstants.RaceState.RACING:
			_last_lap_shown = lap_num
			_show_callout("FINAL LAP!" if lap_num == total_laps else "LAP %d / %d" % [lap_num, total_laps])

		if _drift_cooldown > 0.0:
			_drift_cooldown -= delta
		elif kmh > 45.0 and absf(player.angular_velocity.y) > 0.85 and _race_manager.current_state == GameConstants.RaceState.RACING:
			_drift_cooldown = 3.0
			_show_callout("DRIFT!")

		track_minimap.update_racers(_race_manager.vehicle_manager.all_vehicles, player)

	if _callout_timer > 0.0:
		_callout_timer -= delta
		if _callout_timer <= 0.0:
			callout_label.visible = false

	if _go_hide_timer > 0.0:
		_go_hide_timer -= delta
		if _go_hide_timer <= 0.0:
			countdown_label.visible = false


func _show_callout(text_msg: String) -> void:
	callout_label.text = text_msg
	callout_label.visible = true
	_callout_timer = 1.6


func _on_countdown_tick(seconds_remaining: int) -> void:
	countdown_label.visible = true
	if seconds_remaining > 0:
		countdown_label.text = str(seconds_remaining)
	else:
		countdown_label.text = "GO!"


func _on_race_started() -> void:
	countdown_label.visible = true
	countdown_label.text = "GO!"
	_go_hide_timer = 1.0


func _on_race_finished(_standings: Array[Dictionary]) -> void:
	visible = false


func _on_standings_updated(standings: Array[Dictionary]) -> void:
	for entry in standings:
		if entry["is_player"]:
			var pos: int = int(entry["position"])
			if _last_player_pos > 0 and pos < _last_player_pos and _race_manager != null and _race_manager.current_state == GameConstants.RaceState.RACING:
				_show_callout("OVERTAKE! P%d" % pos)
			_last_player_pos = pos
			position_label.text = "%s / %d" % [_ordinal(pos), standings.size()]
			break


func _on_pause_pressed() -> void:
	GameManager.set_paused(true)


func _on_camera_pressed() -> void:
	SettingsManager.cycle_camera_mode()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		SettingsManager.cycle_camera_mode()


static func _ordinal(n: int) -> String:
	match n:
		1: return "1st"
		2: return "2nd"
		3: return "3rd"
		_: return "%dth" % n


static func format_time(sec: float) -> String:
	var mins: int = int(sec) / 60
	var rem: float = fmod(sec, 60.0)
	return "%02d:%05.2f" % [mins, rem]

extends Node

## Unified input manager combining desktop keyboard input and mobile touch controls.

signal pause_requested

var touch_steer_left: bool = false
var touch_steer_right: bool = false
var touch_accelerate: bool = false
var touch_brake: bool = false

var _smoothed_steer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.game_paused_changed.connect(_on_game_paused_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_touch_inputs()


func _on_game_paused_changed(_paused: bool) -> void:
	clear_touch_inputs()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause_requested.emit()


func _process(delta: float) -> void:
	var raw_steer: float = get_raw_steer()
	var rate: float = 8.0 * SettingsManager.steering_sensitivity
	_smoothed_steer = move_toward(_smoothed_steer, raw_steer, rate * delta)


func get_raw_steer() -> float:
	var left: float = 1.0 if (touch_steer_left or Input.is_action_pressed("steer_left")) else 0.0
	var right: float = 1.0 if (touch_steer_right or Input.is_action_pressed("steer_right")) else 0.0
	var digital: float = left - right
	if SettingsManager.control_scheme == GameConstants.ControlScheme.TILT_STEER and absf(digital) < 0.01:
		var accel: Vector3 = Input.get_accelerometer()
		# Landscape tilt: x or y depending on device orientation; use x with deadzone
		var tilt: float = -accel.x / 4.5
		if absf(tilt) > 0.08:
			return clampf(tilt, -1.0, 1.0)
	return digital


func get_steer() -> float:
	return _smoothed_steer


func get_throttle() -> float:
	if touch_accelerate or Input.is_action_pressed("accelerate"):
		return 1.0
	return 0.0


func get_brake() -> float:
	if touch_brake or Input.is_action_pressed("brake_reverse"):
		return 1.0
	return 0.0


func set_touch_steer_left(pressed: bool) -> void:
	touch_steer_left = pressed


func set_touch_steer_right(pressed: bool) -> void:
	touch_steer_right = pressed


func set_touch_accelerate(pressed: bool) -> void:
	touch_accelerate = pressed


func set_touch_brake(pressed: bool) -> void:
	touch_brake = pressed


func clear_touch_inputs() -> void:
	touch_steer_left = false
	touch_steer_right = false
	touch_accelerate = false
	touch_brake = false
	_smoothed_steer = 0.0

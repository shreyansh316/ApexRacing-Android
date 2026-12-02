extends Node

## Unified input manager combining desktop keyboard input and mobile touch controls.

signal pause_requested

var touch_steer_left: bool = false
var touch_steer_right: bool = false
var touch_accelerate: bool = false
var touch_brake: bool = false

var _smoothed_steer: float = 0.0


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
	return left - right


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

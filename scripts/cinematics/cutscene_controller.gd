class_name CutsceneController
extends Node

## Reusable cutscene sequencer driving a Camera3D through shot keyframes,
## fade transitions, title overlays, and skippable playback.

signal cutscene_started
signal shot_changed(shot_index: int)
signal cutscene_finished(was_skipped: bool)

var _camera: Camera3D = null
var _fade_rect: ColorRect = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _skip_button: Button = null

var _shots: Array[Dictionary] = []
var _is_playing: bool = false
var _shot_idx: int = 0
var _shot_elapsed: float = 0.0
var _was_skipped: bool = false


func setup_ui(
	camera: Camera3D,
	fade_rect: ColorRect,
	title_label: Label,
	subtitle_label: Label,
	skip_button: Button
) -> void:
	_camera = camera
	_fade_rect = fade_rect
	_title_label = title_label
	_subtitle_label = subtitle_label
	_skip_button = skip_button
	if _skip_button != null and not _skip_button.pressed.is_connected(skip):
		_skip_button.pressed.connect(skip)


func play_shots(shots: Array[Dictionary]) -> void:
	if shots.is_empty():
		cutscene_finished.emit(false)
		return

	_shots = shots
	_shot_idx = 0
	_shot_elapsed = 0.0
	_was_skipped = false
	_is_playing = true

	if SettingsManager.reduced_effects:
		# Honor reduced-effects by jumping to the final shot briefly
		_shot_idx = _shots.size() - 1

	_apply_shot(_shot_idx, 0.0)
	if _skip_button != null:
		_skip_button.visible = true
	cutscene_started.emit()
	shot_changed.emit(_shot_idx)


func skip() -> void:
	if not _is_playing:
		return
	_was_skipped = true
	_finish()


func is_playing() -> bool:
	return _is_playing


func _process(delta: float) -> void:
	if not _is_playing:
		return

	var shot: Dictionary = _shots[_shot_idx]
	var dur: float = maxf(float(shot.get("duration", 2.0)), 0.25)
	_shot_elapsed += delta
	var t: float = clampf(_shot_elapsed / dur, 0.0, 1.0)
	_apply_shot(_shot_idx, t)

	if _shot_elapsed >= dur:
		_shot_idx += 1
		_shot_elapsed = 0.0
		if _shot_idx >= _shots.size():
			_finish()
		else:
			shot_changed.emit(_shot_idx)


func _apply_shot(idx: int, t: float) -> void:
	var shot: Dictionary = _shots[idx]
	var ease_t: float = smoothstep(0.0, 1.0, t)

	if _camera != null:
		var pos_a: Vector3 = shot.get("start_pos", Vector3(0, 2, 5))
		var pos_b: Vector3 = shot.get("end_pos", pos_a)
		var look_a: Vector3 = shot.get("start_look", Vector3.ZERO)
		var look_b: Vector3 = shot.get("end_look", look_a)
		var fov_a: float = float(shot.get("start_fov", 55.0))
		var fov_b: float = float(shot.get("end_fov", fov_a))

		_camera.global_position = pos_a.lerp(pos_b, ease_t)
		var look_pt: Vector3 = look_a.lerp(look_b, ease_t)
		if _camera.global_position.distance_squared_to(look_pt) > 0.001:
			_camera.look_at(look_pt, Vector3.UP)
		_camera.fov = lerpf(fov_a, fov_b, ease_t)

	if _title_label != null:
		_title_label.text = str(shot.get("title", ""))
	if _subtitle_label != null:
		_subtitle_label.text = str(shot.get("subtitle", ""))

	if _fade_rect != null:
		var alpha: float = 0.0
		if t < 0.15 and idx == 0:
			alpha = 1.0 - (t / 0.15)
		elif t > 0.85 and idx == _shots.size() - 1:
			alpha = (t - 0.85) / 0.15
		_fade_rect.color.a = clampf(alpha, 0.0, 1.0)


func _finish() -> void:
	_is_playing = false
	if _skip_button != null:
		_skip_button.visible = false
	if _fade_rect != null:
		_fade_rect.color.a = 0.0
	InputManager.clear_touch_inputs()
	cutscene_finished.emit(_was_skipped)

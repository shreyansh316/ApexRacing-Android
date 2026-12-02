extends RefCounted

## Phase 1 regression tests:
## 1. Multi-touch RaceHUD simultaneous steering + gas/brake, independent release, drag-off, and pause clear
## 2. RaceManager finish guard, all-vehicles stop, and accurate AI finish/in-progress state


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	# 1. Multi-touch RaceHUD regression test
	var hud_scene: PackedScene = load("res://scenes/ui/race_hud.tscn")
	var hud: RaceHUD = hud_scene.instantiate() as RaceHUD
	tree.root.add_child(hud)
	await tree.process_frame

	var left_center: Vector2 = hud.left_button.get_global_rect().get_center()
	var right_center: Vector2 = hud.right_button.get_global_rect().get_center()
	var gas_center: Vector2 = hud.gas_button.get_global_rect().get_center()
	var brake_center: Vector2 = hud.brake_button.get_global_rect().get_center()

	# Simultaneous Left (index 0) + Gas (index 1)
	_send_touch(hud, 0, true, left_center)
	_send_touch(hud, 1, true, gas_center)
	var sim_left_gas: bool = InputManager.touch_steer_left and InputManager.touch_accelerate

	# Release Left (index 0) independently -> Gas (index 1) stays active
	_send_touch(hud, 0, false, left_center)
	var indep_release_ok: bool = (not InputManager.touch_steer_left) and InputManager.touch_accelerate

	# Simultaneous Right (index 2) + Brake (index 3)
	_send_touch(hud, 1, false, gas_center)
	_send_touch(hud, 2, true, right_center)
	_send_touch(hud, 3, true, brake_center)
	var sim_right_brake: bool = InputManager.touch_steer_right and InputManager.touch_brake

	# Drag finger 2 off RightButton -> Right releases while Brake stays active
	var drag_off := InputEventScreenDrag.new()
	drag_off.index = 2
	drag_off.position = Vector2(10.0, 10.0)
	hud._input(drag_off)
	var drag_release_ok: bool = (not InputManager.touch_steer_right) and InputManager.touch_brake

	# Pause clears remaining touch inputs
	GameManager.set_paused(true)
	var pause_cleared: bool = (
		not InputManager.touch_steer_left
		and not InputManager.touch_steer_right
		and not InputManager.touch_accelerate
		and not InputManager.touch_brake
	)
	GameManager.reset_pause()

	hud.queue_free()
	await tree.process_frame

	results.append({
		"name": "Multi-touch HUD simultaneous & release",
		"passed": sim_left_gas and indep_release_ok and sim_right_brake and drag_release_ok and pause_cleared,
		"detail": "L+G=%s indep=%s R+B=%s drag=%s pause_clr=%s" % [
			str(sim_left_gas), str(indep_release_ok), str(sim_right_brake), str(drag_release_ok), str(pause_cleared)
		],
	})

	# 2. RaceManager finish lifecycle, AI continuation, order, timeout & duplicate guard
	var race_packed: PackedScene = load("res://scenes/race/race_scene.tscn")
	var race_scene: RaceManager = race_packed.instantiate() as RaceManager
	race_scene.post_player_finish_timeout_sec = 0.25
	tree.root.add_child(race_scene)
	await tree.process_frame
	await tree.process_frame

	# Verify vehicles stay stationary (not reversing) during COUNTDOWN
	for _i in range(45):
		await tree.physics_frame
	var countdown_stationary: bool = true
	for v in race_scene.vehicle_manager.all_vehicles:
		var eng_f: float = float(v.get("engine_force")) if "engine_force" in v else 0.0
		if absf(v.get_forward_speed_ms()) > 0.25 or v.get_current_gear() == "R" or not is_zero_approx(eng_f):
			countdown_stationary = false
	results.append({
		"name": "Countdown holds all vehicles stationary (no reverse)",
		"passed": countdown_stationary,
		"detail": "stationary=%s" % str(countdown_stationary),
	})

	race_scene._begin_racing()

	# Pause & Resume verification: accelerate, then pause and verify freeze
	InputManager.set_touch_accelerate(true)
	for _i in range(60):
		await tree.physics_frame
	var speed_before_pause: float = race_scene.vehicle_manager.player_vehicle.get_speed_kmh()
	var player_pos_at_pause: Vector3 = race_scene.vehicle_manager.player_vehicle.global_position
	var ai_pos_at_pause: Vector3 = race_scene.vehicle_manager.ai_vehicles[0].global_position
	var timer_at_pause: float = race_scene.get_race_time()

	GameManager.set_paused(true)
	for _i in range(30):
		await tree.process_frame

	var frozen_player: bool = race_scene.vehicle_manager.player_vehicle.global_position.distance_to(player_pos_at_pause) < 0.001
	var frozen_ai: bool = race_scene.vehicle_manager.ai_vehicles[0].global_position.distance_to(ai_pos_at_pause) < 0.001
	var frozen_timer: bool = is_equal_approx(race_scene.get_race_time(), timer_at_pause)
	var audio_paused: bool = race_scene.audio_manager._engine_player.stream_paused
	var inputs_cleared: bool = not InputManager.touch_accelerate

	GameManager.set_paused(false)
	InputManager.set_touch_accelerate(true)
	for _i in range(30):
		await tree.physics_frame
	InputManager.clear_touch_inputs()

	var resumed_player_moved: bool = race_scene.vehicle_manager.player_vehicle.global_position.distance_to(player_pos_at_pause) > 1.0
	var resumed_timer_ticked: bool = race_scene.get_race_time() > timer_at_pause + 0.1
	var audio_unpaused: bool = not race_scene.audio_manager._engine_player.stream_paused

	results.append({
		"name": "Pause freezes physics/AI/timer/audio & Resume restores",
		"passed": (
			speed_before_pause > 20.0
			and frozen_player
			and frozen_ai
			and frozen_timer
			and audio_paused
			and inputs_cleared
			and resumed_player_moved
			and resumed_timer_ticked
			and audio_unpaused
		),
		"detail": "spd=%.1f frzP=%s frzAI=%s frzT=%s audP=%s clr=%s resP=%s resT=%s audR=%s" % [
			speed_before_pause, str(frozen_player), str(frozen_ai), str(frozen_timer),
			str(audio_paused), str(inputs_cleared), str(resumed_player_moved),
			str(resumed_timer_ticked), str(audio_unpaused)
		],
	})
	var finished_count := [0]
	var captured_standings: Array[Array] = []
	race_scene.race_finished.connect(func(s: Array[Dictionary]) -> void:
		finished_count[0] += 1
		captured_standings.append(s)
	)

	var player: RigidBody3D = race_scene.vehicle_manager.player_vehicle
	var ai0: RigidBody3D = race_scene.vehicle_manager.ai_vehicles[0]
	var ai1: RigidBody3D = race_scene.vehicle_manager.ai_vehicles[1]
	var ai2: RigidBody3D = race_scene.vehicle_manager.ai_vehicles[2]

	var pm: RaceProgressManager = race_scene.progress_manager
	var total_cp: int = race_scene.track_manager.checkpoints.size()

	# Player finishes first at t=42.5s
	_complete_all_laps(pm, player, total_cp, 42.5)
	# Duplicate player finish event should be ignored
	race_scene._on_racer_finished(player, 42.6)

	var player_stopped: bool = not player.controls_enabled
	var ai_still_driving: bool = ai0.controls_enabled and ai1.controls_enabled and ai2.controls_enabled
	var not_finalized_yet: bool = finished_count[0] == 0 and race_scene.current_state == GameConstants.RaceState.RACING

	# AI2 finishes second at t=43.1s, AI0 finishes third at t=44.2s (different order than spawn!)
	_complete_all_laps(pm, ai2, total_cp, 43.1)
	_complete_all_laps(pm, ai0, total_cp, 44.2)

	# AI1 does not finish; wait for post_player_finish_timeout_sec (0.25s)
	var wait_ms: int = Time.get_ticks_msec()
	while finished_count[0] == 0 and (Time.get_ticks_msec() - wait_ms) < 1500:
		await tree.process_frame

	# Extra duplicate finalize call must not emit again
	race_scene._finalize_race()

	var all_stopped_after_finalize: bool = true
	for v in race_scene.vehicle_manager.all_vehicles:
		if v.controls_enabled:
			all_stopped_after_finalize = false

	var ai2_state: Dictionary = pm.get_racer_state(ai2)
	var ai0_state: Dictionary = pm.get_racer_state(ai0)
	var ai1_state: Dictionary = pm.get_racer_state(ai1)

	var order_ok: bool = false
	if captured_standings.size() == 1 and captured_standings[0].size() == 4:
		var st: Array[Dictionary] = captured_standings[0]
		order_ok = (
			st[0]["vehicle"] == player
			and st[1]["vehicle"] == ai2
			and st[2]["vehicle"] == ai0
			and st[3]["vehicle"] == ai1
		)

	var times_ok: bool = (
		ai2_state["finished"] and is_equal_approx(float(ai2_state["finish_time"]), 43.1)
		and ai0_state["finished"] and is_equal_approx(float(ai0_state["finish_time"]), 44.2)
		and (not ai1_state["finished"]) and is_zero_approx(float(ai1_state["finish_time"]))
		and is_equal_approx(GameManager.last_race_time_sec, 42.5)
	)

	race_scene.queue_free()
	await tree.process_frame

	results.append({
		"name": "Race completion, AI continuation, timeout & order",
		"passed": (
			player_stopped
			and ai_still_driving
			and not_finalized_yet
			and finished_count[0] == 1
			and all_stopped_after_finalize
			and order_ok
			and times_ok
		),
		"detail": "p_stop=%s ai_cont=%s wait=%s emits=%d all_stop=%s order=%s times=%s" % [
			str(player_stopped), str(ai_still_driving), str(not_finalized_yet),
			finished_count[0], str(all_stopped_after_finalize), str(order_ok), str(times_ok)
		],
	})

	return results


static func _complete_all_laps(
	pm: RaceProgressManager,
	vehicle: RigidBody3D,
	total_cp: int,
	finish_t: float
) -> void:
	pm.process_checkpoint(vehicle, 0, 1.0)
	for lap in range(pm.total_laps):
		for cp in range(1, total_cp):
			pm.process_checkpoint(vehicle, cp, finish_t - 1.0)
		var cross_t: float = finish_t if lap == pm.total_laps - 1 else 20.0
		pm.process_checkpoint(vehicle, 0, cross_t)


static func _send_touch(hud: RaceHUD, idx: int, pressed: bool, pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.pressed = pressed
	ev.position = pos
	hud._input(ev)

class_name RaceHUD
extends Control

## In-race HUD displaying speedometer, gear, lap, position, timer,
## countdown banner, FPS counter, and mobile touch controls.

@onready var position_label: Label = %PositionLabel
@onready var lap_label: Label = %LapLabel
@onready var timer_label: Label = %TimerLabel
@onready var fps_label: Label = %FpsLabel
@onready var speed_label: Label = %SpeedLabel
@onready var gear_label: Label = %GearLabel
@onready var countdown_label: Label = %CountdownLabel
@onready var pause_button: Button = %PauseButton

@onready var left_button: Button = %LeftButton
@onready var right_button: Button = %RightButton
@onready var brake_button: Button = %BrakeButton
@onready var gas_button: Button = %GasButton

var _race_manager: RaceManager = null
var _go_hide_timer: float = 0.0


func _ready() -> void:
	pause_button.pressed.connect(_on_pause_pressed)

	left_button.button_down.connect(func() -> void: InputManager.set_touch_steer_left(true))
	left_button.button_up.connect(func() -> void: InputManager.set_touch_steer_left(false))
	right_button.button_down.connect(func() -> void: InputManager.set_touch_steer_right(true))
	right_button.button_up.connect(func() -> void: InputManager.set_touch_steer_right(false))
	brake_button.button_down.connect(func() -> void: InputManager.set_touch_brake(true))
	brake_button.button_up.connect(func() -> void: InputManager.set_touch_brake(false))
	gas_button.button_down.connect(func() -> void: InputManager.set_touch_accelerate(true))
	gas_button.button_up.connect(func() -> void: InputManager.set_touch_accelerate(false))

	fps_label.visible = SettingsManager.show_fps
	countdown_label.visible = true


func bind_race_manager(rm: RaceManager) -> void:
	_race_manager = rm
	_race_manager.countdown_tick.connect(_on_countdown_tick)
	_race_manager.race_started.connect(_on_race_started)
	_race_manager.race_finished.connect(_on_race_finished)
	_race_manager.progress_manager.standings_updated.connect(_on_standings_updated)


func _process(delta: float) -> void:
	if _race_manager == null:
		return

	fps_label.visible = SettingsManager.show_fps
	if SettingsManager.show_fps:
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

	timer_label.text = format_time(_race_manager.get_race_time())

	var player: VehicleController = _race_manager.vehicle_manager.player_vehicle
	if player != null:
		speed_label.text = "%d" % roundi(player.get_speed_kmh())
		gear_label.text = "GEAR %s" % player.get_current_gear()

		var state: Dictionary = _race_manager.progress_manager.get_racer_state(player)
		var lap_num: int = maxi(1, int(state.get("current_lap", 1)))
		lap_label.text = "LAP %d / %d" % [lap_num, _race_manager.progress_manager.total_laps]

	if _go_hide_timer > 0.0:
		_go_hide_timer -= delta
		if _go_hide_timer <= 0.0:
			countdown_label.visible = false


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
			position_label.text = "%s / %d" % [_ordinal(pos), standings.size()]
			break


func _on_pause_pressed() -> void:
	GameManager.set_paused(true)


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

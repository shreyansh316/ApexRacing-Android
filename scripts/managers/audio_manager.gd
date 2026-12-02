class_name AudioManager
extends Node

## Manages engine, tire, brake, collision, countdown, and UI audio playback.

var _player_vehicle: RigidBody3D = null

var _engine_player: AudioStreamPlayer
var _tire_player: AudioStreamPlayer
var _brake_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer

var _impact_stream: AudioStreamWAV
var _beep_low: AudioStreamWAV
var _beep_high: AudioStreamWAV
var _ui_click: AudioStreamWAV


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_engine_player = AudioStreamPlayer.new()
	_engine_player.stream = ProceduralAudio.create_engine_loop()
	_engine_player.volume_db = -12.0
	add_child(_engine_player)

	_tire_player = AudioStreamPlayer.new()
	_tire_player.stream = ProceduralAudio.create_noise_loop(1100.0)
	_tire_player.volume_db = -60.0
	add_child(_tire_player)

	_brake_player = AudioStreamPlayer.new()
	_brake_player.stream = ProceduralAudio.create_noise_loop(2400.0)
	_brake_player.volume_db = -60.0
	add_child(_brake_player)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.stream = ProceduralAudio.create_noise_loop(680.0)
	_rain_player.volume_db = -60.0
	add_child(_rain_player)

	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)

	_ui_player = AudioStreamPlayer.new()
	add_child(_ui_player)

	_impact_stream = ProceduralAudio.create_impact_sfx()
	_beep_low = ProceduralAudio.create_beep_sfx(520.0, 0.14)
	_beep_high = ProceduralAudio.create_beep_sfx(880.0, 0.24)
	_ui_click = ProceduralAudio.create_beep_sfx(740.0, 0.06)


func _exit_tree() -> void:
	for player_node in [_engine_player, _tire_player, _brake_player, _rain_player, _sfx_player, _ui_player]:
		if player_node != null:
			player_node.stop()
			player_node.stream = null
	_impact_stream = null
	_beep_low = null
	_beep_high = null
	_ui_click = null


func bind_player_vehicle(vehicle: RigidBody3D) -> void:
	_player_vehicle = vehicle
	if not _player_vehicle.is_connected("collided", _on_vehicle_collided):
		_player_vehicle.connect("collided", _on_vehicle_collided)
	_engine_player.play()
	_tire_player.play()
	_brake_player.play()
	if _rain_player != null:
		_rain_player.play()


func _process(_delta: float) -> void:
	if _player_vehicle == null or get_tree().paused:
		_engine_player.stream_paused = true
		_tire_player.stream_paused = true
		_brake_player.stream_paused = true
		if _rain_player != null:
			_rain_player.stream_paused = true
		return

	_engine_player.stream_paused = false
	_tire_player.stream_paused = false
	_brake_player.stream_paused = false
	if _rain_player != null:
		_rain_player.stream_paused = false

	var eng_vol: float = maxf(SettingsManager.engine_volume, 0.001)
	var sfx_vol: float = maxf(SettingsManager.sfx_volume, 0.001)

	# Engine pitch & volume from RPM
	var rpm: float = _player_vehicle.get_rpm_normalized()
	_engine_player.pitch_scale = lerpf(0.75, 2.35, rpm)
	_engine_player.volume_db = linear_to_db(eng_vol * lerpf(0.28, 0.65, rpm))

	# Tire skid audio from lateral slip
	var slip: float = _player_vehicle.get_lateral_slip_ratio()
	if slip > 0.22 and _player_vehicle.get_speed_kmh() > 25.0:
		var slip_t: float = clampf((slip - 0.22) / 0.5, 0.0, 1.0)
		_tire_player.volume_db = linear_to_db(sfx_vol * slip_t * 0.45)
	else:
		_tire_player.volume_db = -60.0

	# Braking sound
	if _player_vehicle.is_braking() and _player_vehicle.get_speed_kmh() > 18.0:
		_brake_player.volume_db = linear_to_db(sfx_vol * 0.28)
	else:
		_brake_player.volume_db = -60.0

	# Weather-dependent rain ambience
	if _rain_player != null:
		var rain_i: float = GameManager.active_world.rain_intensity if GameManager.active_world != null else 0.0
		if rain_i > 0.05:
			_rain_player.volume_db = linear_to_db(sfx_vol * rain_i * 0.22)
		else:
			_rain_player.volume_db = -60.0


func _on_vehicle_collided(impact_speed: float) -> void:
	var sfx_vol: float = maxf(SettingsManager.sfx_volume, 0.001)
	var intensity: float = clampf(impact_speed / 25.0, 0.25, 1.0)
	_sfx_player.stream = _impact_stream
	_sfx_player.volume_db = linear_to_db(sfx_vol * intensity * 0.8)
	_sfx_player.play()


func play_countdown_beep(is_go: bool) -> void:
	var sfx_vol: float = maxf(SettingsManager.sfx_volume, 0.001)
	_sfx_player.stream = _beep_high if is_go else _beep_low
	_sfx_player.volume_db = linear_to_db(sfx_vol * 0.65)
	_sfx_player.play()


func play_ui_click() -> void:
	var sfx_vol: float = maxf(SettingsManager.sfx_volume, 0.001)
	_ui_player.stream = _ui_click
	_ui_player.volume_db = linear_to_db(sfx_vol * 0.4)
	_ui_player.play()

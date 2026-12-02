extends Node

## Versioned local save profile (schema v2) with atomic temp-file saving,
## backup recovery, corrupt-file handling, strict validation, and idempotent rewards.

signal profile_loaded
signal customization_changed(vehicle_id: String)
signal save_failed(error_code: int, message: String)
signal profile_recovered(source: String)
signal credits_changed(new_balance: int)
signal achievement_unlocked(achievement_id: String)

const SAVE_FILE_PATH: String = "user://profile_save.cfg"
const CURRENT_SAVE_VERSION: int = 2
const MAX_UPGRADE_LEVEL: int = 3

const KNOWN_CIRCUITS: Array[String] = ["apex_international", "coastal_bay"]
const UPGRADE_CATEGORIES: Array[String] = ["engine", "transmission", "brakes", "suspension", "tires"]
const RECOGNIZED_ACHIEVEMENTS: Array[String] = [
	"first_finish",
	"first_podium",
	"first_win",
	"championship_winner",
	"clean_lap_master",
	"time_trial_ace",
	"overtake_specialist",
	"collector_all_cars",
	"rain_master",
	"night_runner",
]

var save_version: int = CURRENT_SAVE_VERSION
var player_id: String = ""
var created_at_unix: int = 0
var last_saved_at_unix: int = 0
var intro_completed: bool = false
var selected_vehicle_id: String = "apex_gtr"
var selected_circuit_id: String = "apex_international"
var unlocked_vehicles: Array[String] = ["apex_gtr", "vortex_rs", "titan_v8"]
var unlocked_circuits: Array[String] = ["apex_international", "coastal_bay"]
var credits: int = 0
var has_saved_session: bool = false

# vehicle_id -> Dictionary of customization & tuning
var vehicle_customs: Dictionary = {}
# vehicle_id -> Dictionary of upgrade category -> int (0..MAX_UPGRADE_LEVEL)
var upgrade_levels: Dictionary = {}
# Career, records, stats, achievements
var career_chapter: int = 1
var completed_events: Array[String] = []
var claimed_event_rewards: Array[String] = []
var championship_titles: int = 0
var best_lap_times: Dictionary = {} # circuit_id -> float
var achievements: Array[String] = []
var driver_stats: Dictionary = {
	"races_completed": 0,
	"wins": 0,
	"podiums": 0,
	"clean_laps": 0,
	"total_overtakes": 0,
}

# Difficulty & world preferences
var difficulty_preset: int = 1 # 0=Easy, 1=Normal, 2=Hard, 3=Expert
var adaptive_difficulty_enabled: bool = false
var adaptive_difficulty_offset: float = 0.0
var recent_race_positions: Array[int] = []
var preferred_weather: int = 0
var preferred_time_of_day: int = 0


func _ready() -> void:
	load_profile()


func _ensure_identity() -> void:
	if player_id.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		player_id = "APX-%08X-%08X" % [rng.randi(), int(Time.get_unix_time_from_system()) & 0xFFFFFFFF]
	if created_at_unix <= 0:
		created_at_unix = int(Time.get_unix_time_from_system())


func get_vehicle_customization(vehicle_id: String) -> Dictionary:
	if not vehicle_customs.has(vehicle_id):
		vehicle_customs[vehicle_id] = _default_customization(vehicle_id)
	return vehicle_customs[vehicle_id]


func set_vehicle_customization(vehicle_id: String, data: Dictionary) -> void:
	vehicle_customs[vehicle_id] = data.duplicate(true)
	save_profile()
	customization_changed.emit(vehicle_id)


func get_upgrade_levels(vehicle_id: String) -> Dictionary:
	if not upgrade_levels.has(vehicle_id):
		upgrade_levels[vehicle_id] = _default_upgrades()
	return upgrade_levels[vehicle_id]


func set_upgrade_level(vehicle_id: String, category: String, level: int) -> bool:
	if not (category in UPGRADE_CATEGORIES) or not _is_valid_vehicle_id(vehicle_id):
		return false
	var clamped: int = clampi(level, 0, MAX_UPGRADE_LEVEL)
	var upg: Dictionary = get_upgrade_levels(vehicle_id)
	upg[category] = clamped
	upgrade_levels[vehicle_id] = upg
	save_profile()
	return true


func add_credits(amount: int) -> bool:
	if amount <= 0:
		return false
	credits = maxi(0, credits + amount)
	save_profile()
	credits_changed.emit(credits)
	return true


func spend_credits(amount: int) -> bool:
	if amount <= 0 or credits < amount:
		return false
	credits = maxi(0, credits - amount)
	save_profile()
	credits_changed.emit(credits)
	return true


func has_claimed_event_reward(event_id: String) -> bool:
	return event_id in claimed_event_rewards


func claim_event_reward(event_id: String, amount: int) -> bool:
	if event_id.is_empty() or amount <= 0 or has_claimed_event_reward(event_id):
		return false
	claimed_event_rewards.append(event_id)
	credits = maxi(0, credits + amount)
	save_profile()
	credits_changed.emit(credits)
	return true


func mark_event_completed(event_id: String) -> void:
	if not event_id.is_empty() and not (event_id in completed_events):
		completed_events.append(event_id)
		save_profile()


func record_best_lap(circuit_id: String, lap_time: float) -> bool:
	if not (circuit_id in KNOWN_CIRCUITS) or lap_time <= 0.0:
		return false
	var prev: float = float(best_lap_times.get(circuit_id, 0.0))
	if prev <= 0.0 or lap_time < prev:
		best_lap_times[circuit_id] = lap_time
		save_profile()
		return true
	return false


func unlock_achievement(achievement_id: String) -> bool:
	if not (achievement_id in RECOGNIZED_ACHIEVEMENTS):
		return false
	if achievement_id in achievements:
		return false
	achievements.append(achievement_id)
	save_profile()
	achievement_unlocked.emit(achievement_id)
	return true


func mark_intro_completed() -> void:
	intro_completed = true
	save_profile()


func set_selected_vehicle(vehicle_id: String) -> void:
	if _is_valid_vehicle_id(vehicle_id) and (vehicle_id in unlocked_vehicles):
		selected_vehicle_id = vehicle_id
		has_saved_session = true
		save_profile()


func set_selected_circuit(circuit_id: String) -> void:
	if (circuit_id in KNOWN_CIRCUITS) and (circuit_id in unlocked_circuits):
		selected_circuit_id = circuit_id
		has_saved_session = true
		save_profile()


func reset_progress() -> void:
	intro_completed = false
	credits = 0
	has_saved_session = false
	selected_vehicle_id = "apex_gtr"
	selected_circuit_id = "apex_international"
	unlocked_vehicles = ["apex_gtr", "vortex_rs", "titan_v8"]
	unlocked_circuits = ["apex_international", "coastal_bay"]
	vehicle_customs.clear()
	upgrade_levels.clear()
	career_chapter = 1
	completed_events.clear()
	claimed_event_rewards.clear()
	championship_titles = 0
	best_lap_times.clear()
	achievements.clear()
	driver_stats = {
		"races_completed": 0,
		"wins": 0,
		"podiums": 0,
		"clean_laps": 0,
		"total_overtakes": 0,
	}
	difficulty_preset = 1
	adaptive_difficulty_enabled = false
	adaptive_difficulty_offset = 0.0
	recent_race_positions.clear()
	preferred_weather = 0
	preferred_time_of_day = 0
	save_profile()
	credits_changed.emit(credits)
	profile_loaded.emit()


func save_profile(path: String = SAVE_FILE_PATH) -> bool:
	_ensure_identity()
	_sanitize_all()
	last_saved_at_unix = int(Time.get_unix_time_from_system())

	var cfg := ConfigFile.new()
	cfg.set_value("meta", "save_version", CURRENT_SAVE_VERSION)
	cfg.set_value("meta", "player_id", player_id)
	cfg.set_value("meta", "created_at_unix", created_at_unix)
	cfg.set_value("meta", "last_saved_at_unix", last_saved_at_unix)
	cfg.set_value("meta", "has_saved_session", has_saved_session)

	cfg.set_value("progression", "intro_completed", intro_completed)
	cfg.set_value("progression", "credits", credits)
	cfg.set_value("progression", "career_chapter", career_chapter)
	cfg.set_value("progression", "completed_events", completed_events)
	cfg.set_value("progression", "claimed_event_rewards", claimed_event_rewards)
	cfg.set_value("progression", "championship_titles", championship_titles)

	cfg.set_value("selection", "vehicle_id", selected_vehicle_id)
	cfg.set_value("selection", "circuit_id", selected_circuit_id)
	cfg.set_value("unlocks", "vehicles", unlocked_vehicles)
	cfg.set_value("unlocks", "circuits", unlocked_circuits)
	cfg.set_value("customization", "data", vehicle_customs)
	cfg.set_value("upgrades", "levels", upgrade_levels)

	cfg.set_value("records", "best_lap_times", best_lap_times)
	cfg.set_value("records", "achievements", achievements)
	cfg.set_value("stats", "driver_stats", driver_stats)

	cfg.set_value("difficulty", "preset", difficulty_preset)
	cfg.set_value("difficulty", "adaptive_enabled", adaptive_difficulty_enabled)
	cfg.set_value("difficulty", "adaptive_offset", adaptive_difficulty_offset)
	cfg.set_value("difficulty", "recent_positions", recent_race_positions)
	cfg.set_value("world", "preferred_weather", preferred_weather)
	cfg.set_value("world", "preferred_time_of_day", preferred_time_of_day)

	var tmp_path: String = path + ".tmp"
	var bak_path: String = path + ".bak"

	var err: Error = cfg.save(tmp_path)
	if err != OK:
		save_failed.emit(err, "Failed to write temporary save file: %s" % tmp_path)
		return false

	# Backup existing valid save before replacing it
	if FileAccess.file_exists(path):
		var existing_check := ConfigFile.new()
		if existing_check.load(path) == OK and existing_check.has_section("meta"):
			var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
			if not bytes.is_empty():
				var bf := FileAccess.open(bak_path, FileAccess.WRITE)
				if bf != null:
					bf.store_buffer(bytes)
					bf.close()

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_dst)
	var ren_err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if ren_err != OK:
		# Fallback direct save if rename across virtual FS fails
		var fallback_err: Error = cfg.save(path)
		if fallback_err != OK:
			save_failed.emit(fallback_err, "Failed to finalize save file: %s" % path)
			return false
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(abs_tmp)
	return true


func load_profile(path: String = SAVE_FILE_PATH) -> void:
	var cfg := ConfigFile.new()
	var bak_path: String = path + ".bak"
	var load_err: Error = cfg.load(path)
	var loaded_ok: bool = (load_err == OK and (cfg.has_section("meta") or cfg.has_section("progression") or cfg.has_section("selection")))

	if not loaded_ok:
		var recovered_from_bak: bool = false
		if FileAccess.file_exists(bak_path):
			var bak_cfg := ConfigFile.new()
			if bak_cfg.load(bak_path) == OK and (bak_cfg.has_section("meta") or bak_cfg.has_section("progression")):
				cfg = bak_cfg
				loaded_ok = true
				recovered_from_bak = true
				profile_recovered.emit("backup")

		if not loaded_ok:
			if FileAccess.file_exists(path):
				profile_recovered.emit("reset_corrupt")
			_ensure_identity()
			save_version = CURRENT_SAVE_VERSION
			_sanitize_all()
			profile_loaded.emit()
			return

		if recovered_from_bak:
			_apply_config(cfg)
			save_profile(path)
			profile_loaded.emit()
			return

	_apply_config(cfg)
	var loaded_ver: int = int(cfg.get_value("meta", "save_version", 0))
	if loaded_ver < CURRENT_SAVE_VERSION:
		save_version = CURRENT_SAVE_VERSION
		save_profile(path)
	profile_loaded.emit()


func _apply_config(cfg: ConfigFile) -> void:
	player_id = str(cfg.get_value("meta", "player_id", ""))
	created_at_unix = int(cfg.get_value("meta", "created_at_unix", 0))
	last_saved_at_unix = int(cfg.get_value("meta", "last_saved_at_unix", 0))
	_ensure_identity()

	has_saved_session = bool(cfg.get_value("meta", "has_saved_session", false))
	intro_completed = bool(cfg.get_value("progression", "intro_completed", false))
	credits = maxi(0, int(cfg.get_value("progression", "credits", 0)))
	career_chapter = maxi(1, int(cfg.get_value("progression", "career_chapter", 1)))
	championship_titles = maxi(0, int(cfg.get_value("progression", "championship_titles", 0)))

	completed_events = _read_string_array(cfg.get_value("progression", "completed_events", []))
	claimed_event_rewards = _read_string_array(cfg.get_value("progression", "claimed_event_rewards", []))

	selected_vehicle_id = str(cfg.get_value("selection", "vehicle_id", "apex_gtr"))
	selected_circuit_id = str(cfg.get_value("selection", "circuit_id", "apex_international"))

	var uv: Variant = cfg.get_value("unlocks", "vehicles", ["apex_gtr", "vortex_rs", "titan_v8"])
	if uv is Array:
		unlocked_vehicles = _read_string_array(uv)
	var uc: Variant = cfg.get_value("unlocks", "circuits", ["apex_international", "coastal_bay"])
	if uc is Array:
		unlocked_circuits = _read_string_array(uc)

	var cust: Variant = cfg.get_value("customization", "data", {})
	if cust is Dictionary:
		vehicle_customs = cust.duplicate(true)

	var upg: Variant = cfg.get_value("upgrades", "levels", {})
	if upg is Dictionary:
		upgrade_levels = upg.duplicate(true)

	var laps: Variant = cfg.get_value("records", "best_lap_times", {})
	if laps is Dictionary:
		best_lap_times = laps.duplicate(true)

	achievements = _read_string_array(cfg.get_value("records", "achievements", []))

	var st: Variant = cfg.get_value("stats", "driver_stats", {})
	if st is Dictionary:
		for k in driver_stats.keys():
			driver_stats[k] = maxi(0, int(st.get(k, 0)))

	difficulty_preset = clampi(int(cfg.get_value("difficulty", "preset", 1)), 0, 3)
	adaptive_difficulty_enabled = bool(cfg.get_value("difficulty", "adaptive_enabled", false))
	adaptive_difficulty_offset = clampf(float(cfg.get_value("difficulty", "adaptive_offset", 0.0)), -0.20, 0.20)
	var rec_pos: Variant = cfg.get_value("difficulty", "recent_positions", [])
	recent_race_positions.clear()
	if rec_pos is Array:
		for p in rec_pos:
			recent_race_positions.append(clampi(int(p), 1, 8))

	preferred_weather = clampi(int(cfg.get_value("world", "preferred_weather", 0)), 0, 4)
	preferred_time_of_day = clampi(int(cfg.get_value("world", "preferred_time_of_day", 0)), 0, 2)

	_sanitize_all()


func _sanitize_all() -> void:
	credits = maxi(0, credits)
	career_chapter = maxi(1, career_chapter)
	championship_titles = maxi(0, championship_titles)
	difficulty_preset = clampi(difficulty_preset, 0, 3)
	adaptive_difficulty_offset = clampf(adaptive_difficulty_offset, -0.20, 0.20)
	preferred_weather = clampi(preferred_weather, 0, 4)
	preferred_time_of_day = clampi(preferred_time_of_day, 0, 2)

	# Validate unlocked vehicles against catalog
	var valid_uv: Array[String] = []
	for vid in unlocked_vehicles:
		if _is_valid_vehicle_id(vid) and not (vid in valid_uv):
			valid_uv.append(vid)
	if not ("apex_gtr" in valid_uv):
		valid_uv.append("apex_gtr")
	unlocked_vehicles = valid_uv

	if not _is_valid_vehicle_id(selected_vehicle_id) or not (selected_vehicle_id in unlocked_vehicles):
		selected_vehicle_id = "apex_gtr"

	# Validate unlocked circuits
	var valid_uc: Array[String] = []
	for cid in unlocked_circuits:
		if (cid in KNOWN_CIRCUITS) and not (cid in valid_uc):
			valid_uc.append(cid)
	if not ("apex_international" in valid_uc):
		valid_uc.append("apex_international")
	unlocked_circuits = valid_uc

	if not (selected_circuit_id in KNOWN_CIRCUITS) or not (selected_circuit_id in unlocked_circuits):
		selected_circuit_id = "apex_international"

	# Validate upgrade levels
	for vid in upgrade_levels.keys():
		if not _is_valid_vehicle_id(str(vid)) or not (upgrade_levels[vid] is Dictionary):
			upgrade_levels.erase(vid)
			continue
		var d: Dictionary = upgrade_levels[vid]
		for cat in UPGRADE_CATEGORIES:
			d[cat] = clampi(int(d.get(cat, 0)), 0, MAX_UPGRADE_LEVEL)

	# Validate achievements
	var valid_ach: Array[String] = []
	for a in achievements:
		if (a in RECOGNIZED_ACHIEVEMENTS) and not (a in valid_ach):
			valid_ach.append(a)
	achievements = valid_ach

	# Validate best lap times
	for cid in best_lap_times.keys():
		if not (cid in KNOWN_CIRCUITS) or float(best_lap_times[cid]) <= 0.0:
			best_lap_times.erase(cid)


static func _is_valid_vehicle_id(vehicle_id: String) -> bool:
	for entry in VehicleCatalog.get_all():
		if str(entry["id"]) == vehicle_id:
			return true
	return false


static func _read_string_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for item in raw:
			var s: String = str(item)
			if not s.is_empty() and not (s in out):
				out.append(s)
	return out


static func _default_upgrades() -> Dictionary:
	return {
		"engine": 0,
		"transmission": 0,
		"brakes": 0,
		"suspension": 0,
		"tires": 0,
	}


static func _default_customization(vehicle_id: String) -> Dictionary:
	var base_color: Color = Color(0.86, 0.16, 0.20)
	match vehicle_id:
		"vortex_rs":
			base_color = Color(0.15, 0.39, 0.92)
		"titan_v8":
			base_color = Color(0.09, 0.63, 0.52)
	return {
		"primary_color": base_color,
		"secondary_color": Color(0.12, 0.14, 0.18),
		"finish": 0,
		"wheel_style": 0,
		"wheel_color": Color(0.78, 0.80, 0.84),
		"livery": 0,
		"suspension_mult": 1.0,
		"brake_bias": 0.62,
		"diff_lock": 0.45,
	}

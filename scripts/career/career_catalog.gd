class_name CareerCatalog
extends RefCounted

## Central data-driven catalog of Career chapters, events, unlock rules, and
## deterministic Championship tie-breaking.

static var _cached_events: Array[CareerEventConfig] = []


static func get_all_events() -> Array[CareerEventConfig]:
	if not _cached_events.is_empty():
		return _cached_events

	var defs: Array[Dictionary] = [
		{
			"id": "ch1_sprint", "ch": 1, "title": "Club Sprint Opener",
			"desc": "2-lap sprint on Apex International Circuit under clear skies.",
			"circuit": "apex_international", "mode": GameModeConfig.ModeType.SPRINT,
			"laps": 2, "ai": 3, "w": 0, "t": 0, "diff": 0, "cr": 300, "req": "",
		},
		{
			"id": "ch1_clean", "ch": 1, "title": "Precision Clean-Lap",
			"desc": "Stay strictly on-track for 2 clean laps to prove control.",
			"circuit": "apex_international", "mode": GameModeConfig.ModeType.CLEAN_LAP_CHALLENGE,
			"laps": 2, "ai": 0, "w": 1, "t": 0, "diff": 1, "cr": 350, "req": "ch1_sprint",
		},
		{
			"id": "ch1_overtake", "ch": 1, "title": "Coastal Overtake",
			"desc": "Start P4 at sunset and overtake rivals on Coastal Bay GP.",
			"circuit": "coastal_bay", "mode": GameModeConfig.ModeType.OVERTAKING_CHALLENGE,
			"laps": 2, "ai": 3, "w": 0, "t": 1, "diff": 1, "cr": 450, "req": "ch1_clean",
		},
		{
			"id": "ch2_qualifying", "ch": 2, "title": "Twilight Qualifying",
			"desc": "Single-lap qualifying shootout at dusk.",
			"circuit": "apex_international", "mode": GameModeConfig.ModeType.QUALIFYING,
			"laps": 1, "ai": 3, "w": 1, "t": 1, "diff": 1, "cr": 400, "req": "ch1_overtake",
		},
		{
			"id": "ch2_rain_race", "ch": 2, "title": "Coastal Storm GP",
			"desc": "3-lap GT race in Light Rain with reduced wet asphalt grip.",
			"circuit": "coastal_bay", "mode": GameModeConfig.ModeType.QUICK_RACE,
			"laps": 3, "ai": 3, "w": 2, "t": 0, "diff": 1, "cr": 600, "req": "ch2_qualifying",
		},
		{
			"id": "ch2_time_trial", "ch": 2, "title": "Night Time Attack",
			"desc": "Solo 3-lap night run under headlights.",
			"circuit": "apex_international", "mode": GameModeConfig.ModeType.TIME_TRIAL,
			"laps": 3, "ai": 0, "w": 0, "t": 2, "diff": 2, "cr": 550, "req": "ch2_rain_race",
		},
		{
			"id": "ch3_endurance", "ch": 3, "title": "Endurance Under Lights",
			"desc": "5-lap endurance test on damp Post-Rain tarmac at night.",
			"circuit": "coastal_bay", "mode": GameModeConfig.ModeType.ENDURANCE,
			"laps": 5, "ai": 3, "w": 4, "t": 2, "diff": 2, "cr": 800, "req": "ch2_time_trial",
		},
		{
			"id": "ch3_heavy_rain", "ch": 3, "title": "Monsoon Showdown",
			"desc": "High-stakes Heavy Rain battle against Hard AI.",
			"circuit": "apex_international", "mode": GameModeConfig.ModeType.QUICK_RACE,
			"laps": 3, "ai": 3, "w": 3, "t": 0, "diff": 2, "cr": 900, "req": "ch3_endurance",
		},
		{
			"id": "ch3_championship", "ch": 3, "title": "Apex Grand Championship",
			"desc": "3-round Championship finale across Apex International.",
			"circuit": "apex_international", "mode": GameModeConfig.ModeType.CHAMPIONSHIP,
			"laps": 3, "ai": 3, "w": 0, "t": 1, "diff": 2, "cr": 1500, "req": "ch3_heavy_rain",
		},
	]

	for d in defs:
		var ev := CareerEventConfig.new()
		ev.event_id = str(d["id"])
		ev.chapter = int(d["ch"])
		ev.title = str(d["title"])
		ev.description = str(d["desc"])
		ev.circuit_id = str(d["circuit"])
		ev.mode_type = int(d["mode"])
		ev.laps = int(d["laps"])
		ev.ai_count = int(d["ai"])
		ev.weather = int(d["w"])
		ev.time_of_day = int(d["t"])
		ev.difficulty_preset = int(d["diff"])
		ev.reward_credits = int(d["cr"])
		ev.required_event_id = str(d["req"])
		_cached_events.append(ev)

	return _cached_events


static func get_events_for_chapter(chapter: int) -> Array[CareerEventConfig]:
	var out: Array[CareerEventConfig] = []
	for ev in get_all_events():
		if ev.chapter == chapter:
			out.append(ev)
	return out


static func get_by_id(event_id: String) -> CareerEventConfig:
	for ev in get_all_events():
		if ev.event_id == event_id:
			return ev
	return null


static func is_event_completed(event_id: String) -> bool:
	return event_id in SaveProfileManager.completed_events


static func is_event_unlocked(event_id: String) -> bool:
	var ev: CareerEventConfig = get_by_id(event_id)
	if ev == null:
		return false
	if ev.required_event_id.is_empty():
		return true
	return is_event_completed(ev.required_event_id)


static func get_sorted_championship_standings() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for rname in GameManager.championship_points.keys():
		rows.append({
			"name": str(rname),
			"points": int(GameManager.championship_points[rname]),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["points"]) != int(b["points"]):
			return int(a["points"]) > int(b["points"])
		return str(a["name"]) == "Player"
	)
	return rows

class_name GameModeConfig
extends Resource

## Configuration resource describing rules for each of the 10 Apex Racing 2.0 modes.

enum ModeType {
	QUICK_RACE = 0,
	TIME_TRIAL = 1,
	CHAMPIONSHIP = 2,
	PRACTICE = 3,
	QUALIFYING = 4,
	SPRINT = 5,
	ENDURANCE = 6,
	OVERTAKING_CHALLENGE = 7,
	CLEAN_LAP_CHALLENGE = 8,
	CUSTOM_RACE = 9,
}

@export var mode_type: ModeType = ModeType.QUICK_RACE
@export var mode_name: String = "Quick Race"
@export var default_laps: int = 3
@export var ai_count: int = 3
@export var countdown_enabled: bool = true
@export var require_clean_lap: bool = false
@export var overtake_target: int = 0
@export var championship_rounds: int = 1


static func create_preset(mode: ModeType) -> GameModeConfig:
	var cfg := GameModeConfig.new()
	cfg.mode_type = mode
	match mode:
		ModeType.QUICK_RACE:
			cfg.mode_name = "Quick Race"
			cfg.default_laps = 3
			cfg.ai_count = 3
		ModeType.TIME_TRIAL:
			cfg.mode_name = "Time Trial"
			cfg.default_laps = 3
			cfg.ai_count = 0
		ModeType.CHAMPIONSHIP:
			cfg.mode_name = "Championships"
			cfg.default_laps = 3
			cfg.ai_count = 3
			cfg.championship_rounds = 3
		ModeType.PRACTICE:
			cfg.mode_name = "Practice"
			cfg.default_laps = 3
			cfg.ai_count = 0
			cfg.countdown_enabled = false
		ModeType.QUALIFYING:
			cfg.mode_name = "Qualifying"
			cfg.default_laps = 1
			cfg.ai_count = 3
		ModeType.SPRINT:
			cfg.mode_name = "Sprint"
			cfg.default_laps = 2
			cfg.ai_count = 3
		ModeType.ENDURANCE:
			cfg.mode_name = "Endurance"
			cfg.default_laps = 5
			cfg.ai_count = 3
		ModeType.OVERTAKING_CHALLENGE:
			cfg.mode_name = "Overtaking Challenge"
			cfg.default_laps = 2
			cfg.ai_count = 3
			cfg.overtake_target = 2
		ModeType.CLEAN_LAP_CHALLENGE:
			cfg.mode_name = "Clean-Lap Challenge"
			cfg.default_laps = 2
			cfg.ai_count = 0
			cfg.require_clean_lap = true
		ModeType.CUSTOM_RACE:
			cfg.mode_name = "Custom Race"
			cfg.default_laps = GameManager.total_laps
			cfg.ai_count = GameManager.custom_ai_count
	return cfg

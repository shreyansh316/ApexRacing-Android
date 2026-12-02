class_name DifficultyManager
extends RefCounted

## Selectable fixed AI difficulty presets (Easy, Normal, Hard, Expert) and
## optional, bounded, multi-race adaptive difficulty assessment.

enum Preset {
	EASY = 0,
	NORMAL = 1,
	HARD = 2,
	EXPERT = 3,
}

const PRESET_NAMES: Array[String] = ["Easy", "Normal", "Hard", "Expert"]
const PRESET_SKILL_MULTS: Array[float] = [0.84, 0.94, 1.00, 1.05]
const ADAPTIVE_MIN_OFFSET: float = -0.12
const ADAPTIVE_MAX_OFFSET: float = 0.12


static func get_preset_name(preset: int) -> String:
	return PRESET_NAMES[clampi(preset, 0, PRESET_NAMES.size() - 1)]


static func get_effective_ai_skill(base_skill: float) -> float:
	var preset_idx: int = clampi(SaveProfileManager.difficulty_preset, 0, PRESET_SKILL_MULTS.size() - 1)
	var mult: float = PRESET_SKILL_MULTS[preset_idx]
	var adaptive: float = SaveProfileManager.adaptive_difficulty_offset if SaveProfileManager.adaptive_difficulty_enabled else 0.0
	return clampf(base_skill * mult + adaptive, 0.72, 1.10)


static func record_race_outcome(player_pos: int, total_racers: int) -> void:
	if total_racers <= 1 or not SaveProfileManager.adaptive_difficulty_enabled:
		return

	var hist: Array[int] = SaveProfileManager.recent_race_positions
	hist.append(clampi(player_pos, 1, total_racers))
	while hist.size() > 5:
		hist.remove_at(0)
	SaveProfileManager.recent_race_positions = hist

	# Do not overreact to a single race; require at least 2 races in window
	if hist.size() < 2:
		SaveProfileManager.save_profile()
		return

	var sum_pos: float = 0.0
	for p in hist:
		sum_pos += float(p)
	var avg_pos: float = sum_pos / float(hist.size())

	var step: float = 0.0
	if avg_pos <= 1.5:
		step = 0.03
	elif avg_pos >= float(total_racers) - 0.8:
		step = -0.03

	SaveProfileManager.adaptive_difficulty_offset = clampf(
		SaveProfileManager.adaptive_difficulty_offset + step,
		ADAPTIVE_MIN_OFFSET,
		ADAPTIVE_MAX_OFFSET
	)
	SaveProfileManager.save_profile()

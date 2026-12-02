class_name GameConstants
extends RefCounted

## Shared game constants, physics layers, and quality profile enums.

enum QualityLevel {
	LOW = 0,
	MEDIUM = 1,
	HIGH = 2,
}

enum RaceState {
	PRE_RACE = 0,
	COUNTDOWN = 1,
	RACING = 2,
	PAUSED = 3,
	FINISHED = 4,
}

enum ControlScheme {
	TOUCH_BUTTONS = 0,
	DIRECTIONAL = 1,
	TILT_STEER = 2,
}

enum CameraMode {
	THIRD_PERSON = 0,
	HOOD = 1,
	COCKPIT = 2,
	BUMPER = 3,
}

const LAYER_WORLD: int = 1
const LAYER_PLAYER: int = 2
const LAYER_AI: int = 4
const LAYER_CHECKPOINTS: int = 8
const LAYER_BARRIERS: int = 16

const DEFAULT_TOTAL_LAPS: int = 3
const AI_OPPONENT_COUNT: int = 3
const COUNTDOWN_SECONDS: int = 3

const SCENE_MAIN_MENU: String = "res://scenes/menus/main_menu.tscn"
const SCENE_RACE: String = "res://scenes/race/race_scene.tscn"
const SCENE_SETTINGS: String = "res://scenes/menus/settings_menu.tscn"
const SCENE_INTRO: String = "res://scenes/cinematics/intro_cinematic.tscn"
const SCENE_SPLASH: String = "res://scenes/ui/splash_loading.tscn"
const SCENE_LOADING: String = "res://scenes/ui/loading_screen.tscn"
const SCENE_GARAGE: String = "res://scenes/menus/garage_scene.tscn"
const SCENE_CIRCUIT_SELECT: String = "res://scenes/menus/circuit_select.tscn"
const SCENE_MODE_TRACK_SELECT: String = "res://scenes/menus/mode_track_select.tscn"
const SCENE_STAGE_INTRO: String = "res://scenes/cinematics/stage_intro.tscn"
const SCENE_CAREER: String = "res://scenes/menus/career_menu.tscn"
const SCENE_PROFILE_CHALLENGES: String = "res://scenes/menus/profile_challenges_menu.tscn"

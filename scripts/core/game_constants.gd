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
	KEYBOARD = 1,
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

# Apex Racing — System Architecture

## Overview

Apex Racing follows a modular scene-and-script architecture using Godot 4.7.2 (`GL Compatibility` renderer) and typed GDScript.

## Core Hierarchy

### 1. Game Bootstrap & Autoloads
- `GameBootstrap` (`scenes/bootstrap/game_bootstrap.tscn`): Applies persisted quality settings and transitions to `MainMenu`.
- `GameManager` (`scripts/managers/game_manager.gd`): Owns race config (laps, track/vehicle selection), pause state, and last race results.
- `SettingsManager` (`scripts/managers/settings_manager.gd`): Persists graphics quality (`LOW`, `MEDIUM`, `HIGH`), audio volumes, steering sensitivity, and FPS toggle to `user://settings.cfg`.
- `InputManager` (`scripts/managers/input_manager.gd`): Unifies keyboard (`WASD` / Arrow keys / `Esc`) and mobile touchscreen button states with smoothed steering.
- `SceneManager` (`scripts/managers/scene_manager.gd`): Handles scene transitions and reloads while clearing transient touch inputs.

### 2. Race Lifecycle (`scenes/race/race_scene.tscn`)
- `RaceManager` (`scripts/managers/race_manager.gd`): State machine (`PRE_RACE` -> `COUNTDOWN` -> `RACING` -> `FINISHED`) and race timer.
- `TrackManager` (`scripts/managers/track_manager.gd`): Invokes `TrackBuilder` to generate the closed circuit, lighting, shadows, checkpoints, starting grid, and AI waypoints.
- `VehicleManager` (`scripts/managers/vehicle_manager.gd`): Spawns 1 player `VehicleController` and 3 AI `VehicleController` instances on the staggered grid.
- `AIManager` (`scripts/managers/ai_manager.gd`) & `AIDriver` (`scripts/ai/ai_driver.gd`): Autonomous waypoint navigation, corner-speed braking, overtaking lane offsets, and stuck recovery.
- `RaceProgressManager` (`scripts/managers/race_progress_manager.gd`): Sequential checkpoint validation, out-of-order rejection, lap timing, live standings sorting, and finish detection.
- `AudioManager` (`scripts/managers/audio_manager.gd`): Procedural WAV synthesis (`ProceduralAudio`) for engine RPM, tire slip, braking, collisions, and countdown/UI beeps.

### 3. Vehicle Controller (`scenes/vehicles/player_car.tscn`)
- `VehicleController` (`scripts/vehicles/vehicle_controller.gd`, extends `VehicleBody3D`)
  - `EngineSystem` (`scripts/vehicles/engine_system.gd`)
  - `SteeringSystem` (`scripts/vehicles/steering_system.gd`)
  - `BrakeSystem` (`scripts/vehicles/brake_system.gd`)
  - `SuspensionSystem` (`scripts/vehicles/suspension_system.gd`)
  - `VehicleCamera` (`scripts/camera/vehicle_camera.gd`)
  - Configured via `VehicleHandlingConfig` (`resources/vehicles/apex_gt_handling.tres`).

### 4. User Interface
- `MainMenu` (`scenes/menus/main_menu.tscn`)
- `SettingsMenu` (`scenes/menus/settings_menu.tscn` — reusable standalone and pause-overlay)
- `RaceHUD` (`scenes/ui/race_hud.tscn` — speedometer, gear, lap, position, timer, FPS, touch controls)
- `PauseMenu` (`scenes/ui/pause_menu.tscn`)
- `ResultsScreen` (`scenes/ui/results_screen.tscn`)

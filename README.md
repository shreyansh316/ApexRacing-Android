# Apex Racing

A 3D mobile circuit racing game built with **Godot 4.7.2 (GL Compatibility)** and **GDScript**, targeting Android and desktop testing.

> **Workspace Note:** The development environment on this machine has `C:\` and `D:\` drives (no `E:\` drive), so the project is located at `d:\games\game\ApexRacing`.

## Project Structure

- `assets/` — 3D meshes, textures, materials, procedural/CC0 audio, UI icons
- `scenes/` — Bootstrap, menus, vehicles, tracks, AI, race, and HUD/UI scenes
- `scripts/` — Modular typed GDScript (`core/`, `managers/`, `vehicles/`, `ai/`, `racing/`, `camera/`, `audio/`, `ui/`, `utilities/`)
- `resources/` — Reusable `.tres` configurations for vehicle handling, tracks, physics, and settings
- `tests/` — Automated unit, integration, and performance validation scripts
- `docs/` — Architecture, asset license manifest, testing reports, and bug log

## Controls

### Desktop (Keyboard)
- **W / Up Arrow**: Accelerate
- **S / Down Arrow**: Brake / Reverse
- **A / Left Arrow**: Steer Left
- **D / Right Arrow**: Steer Right
- **Escape**: Pause / Resume

### Android (Touchscreen)
- **Left / Right buttons** (bottom-left): Steering
- **Brake / Gas pedals** (bottom-right): Brake/Reverse and Accelerate
- **Pause button** (top-right): Pause menu

## Running Tests

Run headless tests with Godot 4 console binary:
```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path d:\games\game\ApexRacing --script res://tests/run_all_tests.gd
```

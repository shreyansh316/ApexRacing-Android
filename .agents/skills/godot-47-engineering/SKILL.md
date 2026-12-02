---
name: godot-47-engineering
description: Godot 4.7.2 APIs, typed GDScript conventions, scenes, resources, signals, node lifecycle, and headless debugging for Apex Racing.
---

# Godot 4.7.2 Engineering

## Core Rules
- Target **Godot 4.7.2** (`GL Compatibility` renderer, Jolt Physics at 60 Hz).
- Always use typed GDScript (`var x: float = 0.0`, `-> void`, `class_name`).
- Verify API signatures against Godot 4.7.2 headless (`Godot_v4.7.2-stable_win64_console.exe --headless --path D:\games\game\ApexRacing --import --quit`).
- Respect node lifecycle order: child `_ready()` executes before parent `_ready()`; use `call_deferred` when binding sibling/parent `@onready` references.
- Use `Resource` subclasses (`.tres`) for vehicle handling, AI personalities, track configs, and game modes.
- Keep `PROCESS_MODE_ALWAYS` only on pause/audio/input managers; freeze gameplay nodes cleanly via `get_tree().paused`.

## Verification Checklist
- [ ] Zero GDScript parser or compile errors in `--headless --quit`.
- [ ] All `.tscn` external resource paths resolve without missing UIDs.
- [ ] Signals disconnected or guarded when nodes leave the tree (`_exit_tree`).

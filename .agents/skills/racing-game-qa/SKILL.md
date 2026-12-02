---
name: racing-game-qa
description: Unit testing, integration testing, race simulation, regression testing, lap validation, AI testing, stress testing, and release verification.
---

# Racing Game QA

## Test Harness
- Entry point: `tests/test_runner.tscn` (`tests/run_all_tests.gd`).
- Run headless: `Godot_v4.7.2-stable_win64_console.exe --headless --path D:\games\game\ApexRacing tests/test_runner.tscn`.

## Coverage Standards
- Never hide or disable failing tests to obtain a green run.
- Add a focused regression test for every confirmed bug fix.
- Verify: vehicle physics, 4 cameras, all 4 AI personalities, all implemented race modes, pause/resume/restart, repeated restarts, and stress grids.

## Verification Checklist
- [ ] All baseline + new regression tests pass with `ExitCode=0`.
- [ ] Stress tests verify repeated restarts and scene transitions without crashes.
- [ ] Desktop, emulator, and physical-device results are reported separately.

# Apex Racing — Testing Report (Phase 1 Stabilization)

## Automated Headless QA Suite (Desktop — Godot 4.7.2)

Executed via:
```powershell
D:\games\game\_tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path D:\games\game\ApexRacing tests/test_runner.tscn
```

### Results (`20 PASSED, 0 FAILED`, `ExitCode=0`)

| # | Test Case | Status | Observed Evidence |
|---|---|---|---|
| 1 | Mobile control input | PASS | `throttle=1.0 brake=1.0 steer=1.0` |
| 2 | Vehicle acceleration | PASS | `speed=60.5 km/h (fwd=16.8 m/s)` |
| 3 | Camera tracking | PASS | `cam_moved=8.80m dist_to_car=8.80m` |
| 4 | Vehicle steering | PASS | `yaw_change=1.721 rad` |
| 5 | Vehicle braking | PASS | `before=51.3 km/h after=1.8 km/h` |
| 6 | Vehicle reverse | PASS | `fwd_speed=-6.39 m/s gear=R` |
| 7 | Vehicle collision behavior | PASS | `collided_signal=true` |
| 8 | Invalid checkpoint rejection | PASS | `rejected_out_of_order=true` |
| 9 | Checkpoint ordering & Lap completion | PASS | `ok_start=true ok_lap1=true laps_completed=1` |
| 10 | Race position calculation | PASS | `leader=Player pos=1` |
| 11 | Finish detection | PASS | `ok_lap2=true finished_signal=true` |
| 12 | Save and settings persistence | PASS | `restored_quality=1 restored_sens=1.0` |
| 13 | Race countdown transition | PASS | `was_countdown=true now_state=2` |
| 14 | Race timer progression | PASS | `race_time=3.49s` |
| 15 | AI navigation (3 opponents driving) | PASS | `ai_count=3 dists=[24.0m(100kmh), 24.6m(101kmh), 25.5m(102kmh)]` |
| 16 | Race restart reset | PASS | `state=1 timer=0.00 cars=4` |
| 17 | All core scenes load cleanly | PASS | `checked=8 failed=[]` |
| 18 | RaceScene setup & physics budget | PASS | `setup=29.8ms avg_tick_interval=16.59ms (180 frames)` |
| 19 | Multi-touch HUD simultaneous & release (Phase 1) | PASS | `L+G=true indep=true R+B=true drag=true pause_clr=true` |
| 20 | Race finish guard, AI stop & result accuracy (Phase 1) | PASS | `emits=1 all_stopped=true ai0_ok=true ai1_ok=true` |

## Android Debug APK Export

- **Status:** PASS
- **Output File:** `D:\games\game\ApexRacing\builds\ApexRacing-debug.apk` (`57,747,115` bytes / `55.07 MB`)
- **Package / Architectures:** `com.apexracing.game` (`arm64-v8a`, `armeabi-v7a`)
- **Verification:** `apksigner.bat verify --print-certs` confirmed valid signature (`CN=Godot, OU=Godot Engine, O=Stichting Godot, C=NL`, SHA-256 `71efad9fdabbaa7aed4d1b467b874cfe4e9d2bb086b6dc0ddeda88f139eefa6b`).

## Physical Android Device Testing

- **Status:** BLOCKED / PENDING HARDWARE
- **Evidence:** `D:\games\game\_tools\android_sdk\platform-tools\adb.exe devices -l` returned `List of devices attached` (no physical device or emulator connected).
- **Manual Testing Procedure:**
  1. Enable **USB Debugging** on the Android phone and connect via USB (or copy `builds/ApexRacing-debug.apk` directly to the phone).
  2. Install via ADB: `D:\games\game\_tools\android_sdk\platform-tools\adb.exe install -r D:\games\game\ApexRacing\builds\ApexRacing-debug.apk`
  3. Verify: startup, landscape orientation, Main Menu, Settings, countdown, simultaneous Left/Right + Gas/Brake touch, AI opponents, lap completion, Pause/Resume, Results, Restart, and sustained gameplay FPS.


---

## Phase 5 — World, Weather, Career & Progression QA Report (`v0.2.0`)

### Automated Headless QA Suite (`62 PASSED, 0 FAILED`, `ExitCode=0`)
Executed via `Godot_v4.7.2-stable_win64_console.exe --headless --path D:\games\game\ApexRacing tests/test_runner.tscn`:
- **Stage 5.1 (Save & Profile v2):** Atomic `.tmp` -> `.bak` -> `.cfg` save, corrupt primary `.cfg` recovery from `.bak`, `v0/v1 -> v2` migration, strict bounds/catalog validation, and idempotent event reward claims (`3/3 PASS`).
- **Stage 5.2 (Dynamic World & Weather):** All 5 weather states (`Clear`, `Cloudy`, `Light Rain`, `Heavy Rain`, `Post-Rain`), 3 time-of-day states (`Day`, `Sunset`, `Night`), controlled transitions, wet-vs-dry `WheelSuspension` grip (`1.00` vs `0.72` Heavy Rain), Night headlights, and scalable rain particles (`2/2 PASS`).
- **Stage 5.3 (Hybrid Career & Championships):** 3-chapter, 9-event `CareerCatalog`, sequential unlock gating, deterministic Championship tie-breaking, and `CareerMenu` scene (`2/2 PASS`).
- **Stage 5.4 (Economy, Ownership & Upgrades):** Balance/ownership validation, duplicate-reward guards, and real `SimHandlingConfig` upgrades (`Engine`, `Transmission`, `Brakes`, `Suspension`, `Tires`) (`2/2 PASS`).
- **Stage 5.5 (Selectable & Adaptive AI Difficulty):** `Easy`/`Normal`/`Hard`/`Expert` presets, bounded multi-race `DifficultyManager` adaptive assessment, and weather-aware `AIDriver` braking/cornering (`2/2 PASS`).
- **Stage 5.6 (Challenges, Achievements & Driver Profile):** `ProfileChallengesMenu`, condition-verified achievements (`rain_master`, `night_runner`, `first_win`, etc.), persisted `driver_stats`, `best_lap_times`, and `AudioManager` rain ambience (`1/1 PASS`).
- **All Phase 1–4 Regression Suites:** `50/50 PASS`.

### Measured Performance (Separated by Environment)
- **Desktop (Godot 4.7.2 Headless):**
  - `SimVehicleController` CPU physics step: `16.5–28.9 usec/step` across 500 calls.
  - `RaceScene` setup: `60.1–100.2 ms`; average fixed tick interval: `16.50–16.60 ms` over 180 frames.
  - Live 4-personality AI CPU step: `8.0–12.6 usec/step`.
- **Android Emulator (`emulator-5554`, `sdk_gphone16k_x86_64`, Android 16, `2400x1080` landscape):**
  - APK: `builds/ApexRacing-debug.apk` (debug-signed via `debug.keystore`; `apksigner` v2 & v3 verified).
  - Launch & GLES3 OpenGL ES 3.1 shader compilation: ~24–34s on cold install; subsequent scene transitions `<1–2s`; 0 crashes, 0 ANRs, 0 GDScript errors in `logcat`.
- **Physical Android Device:** `NOT TESTED` (no physical device connected).

# Apex Racing — Testing Report

## Automated Headless QA Suite (Desktop — Godot 4.7.2)

Executed via:
```powershell
D:\games\game\_tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path D:\games\game\ApexRacing tests/test_runner.tscn
```

### Results (`18 PASSED, 0 FAILED`, `ExitCode=0`)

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
| 18 | RaceScene setup & physics budget | PASS | `setup=28.3ms avg_tick_interval=16.56ms (180 frames)` |

## Android Debug APK Export

- **Status:** PASS
- **Output File:** `D:\games\game\ApexRacing\builds\ApexRacing-debug.apk` (`55.07 MB`)
- **Tooling Configured:**
  - Godot Export Templates: `C:\Users\shrey\AppData\Roaming\Godot\export_templates\4.7.2.stable`
  - Android SDK (`platform-tools` + `build-tools;34.0.0`): `D:\games\game\_tools\android_sdk`
  - Java SDK: `C:\Program Files\Java\jdk-27`
  - Debug Keystore: `C:\Users\shrey\AppData\Roaming\Godot\keystores\debug.keystore`
- **Verification:** `apksigner.bat verify --print-certs` confirmed valid signature (`CN=Godot, OU=Godot Engine, O=Stichting Godot, C=NL`, SHA-256 `71efad9fdabbaa7aed4d1b467b874cfe4e9d2bb086b6dc0ddeda88f139eefa6b`).

## Physical Android Device Testing

- **Status:** BLOCKED
- **Evidence:** `D:\games\game\_tools\android_sdk\platform-tools\adb.exe devices -l` returned `List of devices attached` (no physical device or emulator connected).
- **Remaining Steps to Test on Device:**
  1. Enable **USB Debugging** in Android Developer Options and connect the phone via USB.
  2. Verify detection: `D:\games\game\_tools\android_sdk\platform-tools\adb.exe devices -l`
  3. Install APK: `D:\games\game\_tools\android_sdk\platform-tools\adb.exe install -r D:\games\game\ApexRacing\builds\ApexRacing-debug.apk`
  4. Launch and capture logs: `adb logcat -s godot`

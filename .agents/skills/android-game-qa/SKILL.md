---
name: android-game-qa
description: ADB, emulator-5554 testing, APK export, apksigner verification, logcat diagnostics, orientation, and touch input validation.
---

# Android Game QA

## Tooling Paths
- ADB: `D:\games\game\_tools\android_sdk\platform-tools\adb.exe`
- `apksigner`: `D:\games\game\_tools\android_sdk\build-tools\34.0.0\apksigner.bat`
- Export command: `Godot_v4.7.2-stable_win64_console.exe --headless --path D:\games\game\ApexRacing --export-debug "Android" "builds/ApexRacing-debug.apk"`

## Rules
- Never confuse `emulator-5554` verification with physical-phone verification.
- Always verify APK signature with `apksigner.bat verify --print-certs`.
- Inspect `adb logcat -d -s godot AndroidRuntime` for runtime errors, shader issues, and ANRs.
- Capture and visually inspect screenshots via `adb shell screencap -p`.

## Verification Checklist
- [ ] APK exports with `ExitCode=0` and passes `apksigner` verification.
- [ ] Installs cleanly on `emulator-5554`, launches in landscape, and renders without crashes.
- [ ] Physical-device-only items (capacitive multi-touch, hardware FPS) are labeled `NOT TESTED` if no phone is attached.

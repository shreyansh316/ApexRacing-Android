# Apex Racing — Bug Log

| ID | Milestone | Symptom | Root Cause | Resolution | Status |
|---|---|---|---|---|---|
| BUG-001 | M3–M5 | `Invalid access to property 'standings_updated' on base 'Nil'` in `RaceHUD.bind_race_manager` | Child `RaceSceneController._ready()` executed before parent `RaceManager._ready()` populated `@onready var progress_manager`. | Deferred binding via `call_deferred("_bind")` in `RaceSceneController._ready()`. | FIXED |
| BUG-002 | M4/M7 | `Basis(right, Vector3.UP, fwd)` produced `det = -1` (left-handed/mirrored basis) when `right = fwd.cross(UP)`. | Cross product order yielded `-X` instead of `+X` for `fwd = +Z`. | Changed to `Vector3.UP.cross(fwd).normalized()` in `TrackBuilder` and `AIDriver`. | FIXED |
| BUG-003 | M4/M7 | AI car steered into barrier on launch (`dists=[2.3m, 3.2m, 5.7m]`). | `control_points[0]` was placed at `(0,0,-60)` right after corner `P12`, placing the starting grid inside the final turn; overtakes also targeted `+7.6m` near the `9.7m` barrier. | Rotated `control_points` so `(0,0,0)` is index 0 (putting the grid on the 135m main straight) and clamped AI lateral offset to `[-4.2, +4.2]`. | FIXED |

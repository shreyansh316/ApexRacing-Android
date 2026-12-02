---
name: game-performance-engineering
description: Frame-time measurement, rendering workload, physics optimization, memory, mesh batching, LOD, and low-end Android profiling.
---

# Game Performance Engineering

## Core Principles
- **Measure before optimizing.** Separate desktop, emulator, and physical-device measurements.
- Target `30 FPS` on low-end Android and `60 FPS` on mid-range Android (`GL Compatibility`).
- Keep draw calls low (`MultiMeshInstance3D` for repeated props, merged static road/curb/barrier meshes).
- Avoid per-frame heap allocations in `_physics_process` and `_process`.

## Quality Profiles (`SettingsManager`)
- `LOW`: 0.70x 3D scale, MSAA off, shadows disabled, reduced prop density.
- `MEDIUM`: 0.85x 3D scale, MSAA off, 2-split directional shadows.
- `HIGH`: 1.0x 3D scale, MSAA 2x, 4-split directional shadows.

## Verification Checklist
- [ ] Physics step and setup budgets measured in `tests/performance/`.
- [ ] On-device or emulator frame timings recorded without fabrication.

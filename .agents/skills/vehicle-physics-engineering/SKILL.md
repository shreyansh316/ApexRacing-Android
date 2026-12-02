---
name: vehicle-physics-engineering
description: Custom RigidBody3D vehicle physics, raycast suspension, tire slip/grip forces, steering, braking, drivetrain, differential, weight transfer, ABS, and traction control.
---

# Vehicle Physics Engineering

## Core Architecture
- Custom `RigidBody3D` chassis with 4 independent raycast-based `WheelSuspension` nodes.
- Modular subsystems: `TireModel`, `SteeringModel`, `EngineModel`, `TransmissionModel`, `DifferentialModel`, `BrakeModel`, `VehicleAssistSystem`, `VehicleHandlingConfig`.
- Use physically grounded units (kg, N, m/s, Nm, rad/s) and `basis.orthonormalized()`.
- Never use arbitrary magic multipliers that cause NaN or runaway impulse spikes on low-FPS frames.

## Required Capabilities
- Spring + damper suspension with anti-roll bar and surface-dependent grip (`asphalt`, `curb`, `grass`, `wet`).
- Combined longitudinal & lateral tire force clamping (friction circle).
- Weight transfer under acceleration, braking, and cornering.
- Configurable ABS, TCS, and stability assist.

## Verification Checklist
- [ ] Straight acceleration, braking distance, reverse, and slalom pass numerical tests.
- [ ] Constant-radius cornering remains stable without flipping or spin-out spikes.
- [ ] Surface grip variation and ABS/TCS modulation produce measurable differences.
- [ ] Isolated prototype passes before replacing player/AI vehicles.

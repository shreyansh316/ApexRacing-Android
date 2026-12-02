---
name: racing-ai-engineering
description: Modular racing AI with racing lines, braking points, opponent awareness, overtaking, collision avoidance, recovery, and 4 distinct personality profiles.
---

# Racing AI Engineering

## Core Architecture
- `RacingAIController` driving the **exact same** `VehiclePhysicsController` as the player.
- Subsystems: `RacingLine`, `BrakingPointSystem`, `OpponentAwareness`, `OvertakingPlanner`, `CollisionAvoidance`, `AIRecoverySystem`, `AIPersonalityProfile`.
- Four personalities: `AGGRESSIVE`, `DEFENSIVE`, `CALCULATED`, `CONSISTENT`.

## Fairness Rules
- No teleporting during normal racing; recovery only when stuck/off-track.
- No hidden speed multipliers or fabricated finish times.
- AI must pass sequential `CheckpointGate`s and obey all race mode rules.

## Verification Checklist
- [ ] All 4 personalities complete laps using the shared physics controller.
- [ ] AI brakes for corners, avoids collisions, overtakes/defends, and recovers if stuck.
- [ ] Post-player finish continuation and timeout behave deterministically.
